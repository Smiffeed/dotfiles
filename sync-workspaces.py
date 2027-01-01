#!/usr/bin/env python3
"""Clone/update active dev repos from workspaces.toml and register them in Orca.

Uses quiet git flags (-q) and skips dirty working trees so local work is never
clobbered. Works on Linux, macOS, and Windows with stdlib Python 3.11+ only.

Usage:
  python3 sync-workspaces.py             # clone missing, ff-only pull clean repos, register in Orca
  python3 sync-workspaces.py --dry-run   # preview actions without changing git or Orca
  python3 sync-workspaces.py --ssh       # clone new repos over SSH instead of HTTPS
  python3 sync-workspaces.py --no-orca   # skip Orca registration
"""
from __future__ import annotations

import argparse
import json
import os
import shutil
import subprocess
import sys
import tomllib
from pathlib import Path

DEFAULT_MANIFEST = Path(__file__).resolve().parent / "workspaces.toml"


def resolve_orca() -> str | None:
    env_cmd = os.environ.get("ORCA_CLI_COMMAND")
    if env_cmd:
        return env_cmd
    preferred = "orca" if os.name == "nt" else "orca-ide"
    return shutil.which(preferred)


def _run(cmd: list[str], cwd: Path | None = None) -> subprocess.CompletedProcess[str]:
    return subprocess.run(cmd, cwd=str(cwd) if cwd else None, capture_output=True, text=True, check=False)


def _is_dirty(repo_dir: Path) -> bool:
    proc = _run(["git", "-C", str(repo_dir), "status", "--porcelain"])
    return proc.returncode == 0 and bool(proc.stdout.strip())


def _clone_url(slug: str, ssh: bool) -> str:
    if ssh:
        return f"git@github.com:{slug}.git"
    return f"https://github.com/{slug}.git"


def sync_repo(entry: dict, root: Path, ssh: bool, dry_run: bool) -> tuple[str, Path]:
    slug = entry["repo"]
    dirname = entry.get("dir") or slug.rsplit("/", 1)[-1]
    target = root / dirname
    url = _clone_url(slug, ssh)

    if not target.exists():
        if dry_run:
            return f"clone  {dirname} <- {slug}", target
        root.mkdir(parents=True, exist_ok=True)
        proc = _run(["git", "clone", "-q", url, str(target)])
        if proc.returncode != 0:
            return f"ERROR  {dirname} (clone failed: {proc.stderr.strip()})", target
        return f"cloned {dirname} <- {slug}", target

    if not (target / ".git").exists():
        return f"skip   {dirname} (exists, not a git repo)", target

    if _is_dirty(target):
        return f"skip   {dirname} (dirty working tree)", target

    if dry_run:
        return f"pull   {dirname} (--ff-only)", target

    proc = _run(["git", "-C", str(target), "pull", "--ff-only", "-q"])
    if proc.returncode != 0:
        return f"WARN   {dirname} (pull failed: {(proc.stderr or proc.stdout).strip()})", target
    head = _run(["git", "-C", str(target), "rev-parse", "--short", "HEAD"]).stdout.strip()
    return f"ok     {dirname} ({head})", target


def get_orca_paths(orca: str) -> set[Path] | None:
    proc = _run([orca, "repo", "list", "--json"])
    if proc.returncode != 0:
        return None
    try:
        data = json.loads(proc.stdout)
    except json.JSONDecodeError:
        return None
    if not data.get("ok"):
        return None
    return {Path(r["path"]).resolve() for r in data.get("result", {}).get("repos", []) if "path" in r}


def main(argv: list[str] | None = None) -> int:
    if hasattr(sys.stdout, "reconfigure"):
        sys.stdout.reconfigure(encoding="utf-8")
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("--manifest", default=str(DEFAULT_MANIFEST), help="Path to workspaces.toml")
    parser.add_argument("--dry-run", action="store_true", help="Show planned actions without modifying anything.")
    parser.add_argument("--ssh", action="store_true", help="Clone new repos using SSH instead of HTTPS.")
    parser.add_argument("--no-orca", action="store_true", help="Skip Orca registration.")
    args = parser.parse_args(argv)

    manifest_path = Path(args.manifest).expanduser().resolve()
    with manifest_path.open("rb") as fp:
        cfg = tomllib.load(fp)

    root = Path(cfg.get("root", "~/Workspaces")).expanduser().resolve()
    repos = cfg.get("repos", [])
    prefix = "[dry-run] " if args.dry_run else ""

    orca_candidates: list[tuple[str, Path]] = []
    for entry in repos:
        msg, target = sync_repo(entry, root, ssh=args.ssh, dry_run=args.dry_run)
        print(f"{prefix}{msg}")
        if entry.get("orca", True):
            orca_candidates.append((entry.get("dir") or target.name, target))

    if args.no_orca or not orca_candidates:
        return 0

    orca = resolve_orca()
    if not orca:
        print(f"{prefix}orca   skipped (CLI not found)")
        return 0

    existing = get_orca_paths(orca)
    if existing is None:
        print(f"{prefix}orca   skipped (Orca runtime unavailable)")
        return 0

    added = 0
    for name, target in orca_candidates:
        resolved = target.resolve()
        if resolved in existing:
            continue
        if not target.exists() and not args.dry_run:
            continue
        if args.dry_run:
            print(f"{prefix}orca+  {name} ({target})")
            added += 1
            continue
        proc = _run([orca, "repo", "add", "--path", str(target), "--kind", "git", "--json"])
        if proc.returncode == 0:
            print(f"orca+  {name}")
            added += 1
        else:
            print(f"WARN   orca add {name} failed: {(proc.stderr or proc.stdout).strip()}")

    if added == 0:
        print(f"{prefix}orca   all {len(orca_candidates)} repos already registered")
    return 0


if __name__ == "__main__":
    sys.exit(main())
