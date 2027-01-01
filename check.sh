#!/usr/bin/env bash

REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
ERRORS=0

echo "==> Running dotfiles validation checks..."

# 1. Validate Niri Configuration
if command -v niri >/dev/null 2>&1; then
    echo -n "Checking Niri configuration... "
    if niri validate -c "$REPO_DIR/niri/.config/niri/config.kdl" >/dev/null 2>&1; then
        echo "OK"
    else
        echo "FAILED"
        niri validate -c "$REPO_DIR/niri/.config/niri/config.kdl"
        ERRORS=$((ERRORS + 1))
    fi
fi

# 2. Validate Fuzzel Configuration
if command -v fuzzel >/dev/null 2>&1; then
    echo -n "Checking Fuzzel configuration... "
    if fuzzel --config "$REPO_DIR/fuzzel/.config/fuzzel/fuzzel.ini" --check-config >/dev/null 2>&1; then
        echo "OK"
    else
        echo "FAILED"
        fuzzel --config "$REPO_DIR/fuzzel/.config/fuzzel/fuzzel.ini" --check-config
        ERRORS=$((ERRORS + 1))
    fi
fi

# 3. Validate Kanata Configuration
if command -v kanata >/dev/null 2>&1; then
    echo -n "Checking Kanata configuration... "
    if kanata_error=$(kanata --check --cfg "$REPO_DIR/kanata/.config/kanata/config.kbd" 2>&1); then
        echo "OK"
    else
        echo "FAILED"
        echo "$kanata_error"
        ERRORS=$((ERRORS + 1))
    fi
fi

# 4. Validate TOML Configurations (including Yazi schema)
if command -v python3 >/dev/null 2>&1; then
    echo -n "Checking TOML configurations (including Yazi rules)... "
    toml_error=$(python3 -c "
import tomllib, glob, sys, os
repo = '$REPO_DIR'
errors = []
for root, _, files in os.walk(repo):
    if '/.git' in root:
        continue
    for f in files:
        if f.endswith('.toml'):
            path = os.path.join(root, f)
            rel = os.path.relpath(path, repo)
            try:
                with open(path, 'rb') as fp:
                    data = tomllib.load(fp)
                if f == 'yazi.toml' and 'open' in data:
                    for sec in ['rules', 'prepend_rules', 'append_rules']:
                        for r in data['open'].get(sec, []):
                            if 'url' not in r and 'mime' not in r:
                                errors.append(f'{rel} [open.{sec}]: rule {r} missing url or mime')
            except Exception as e:
                errors.append(f'{rel}: {e}')
if errors:
    print('\n'.join(errors))
    sys.exit(1)
" 2>&1)
    if [ $? -eq 0 ]; then
        echo "OK"
    else
        echo "FAILED"
        echo "$toml_error"
        ERRORS=$((ERRORS + 1))
    fi
fi

# 5. Check syntax of all executable scripts and shell scripts
echo "Checking script syntax..."
while IFS= read -r script; do
    shebang=$(head -n 1 "$script" 2>/dev/null || true)
    rel_path="${script#$REPO_DIR/}"

    if [[ "$shebang" =~ python ]]; then
        if python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$script" 2>/dev/null; then
            echo "  OK (python): $rel_path"
        else
            echo "  FAILED (python): $rel_path"
            python3 -c 'import ast, sys; ast.parse(open(sys.argv[1]).read())' "$script"
            ERRORS=$((ERRORS + 1))
        fi
    elif [[ "$shebang" =~ sh|bash ]] || [[ "$script" == *.sh ]]; then
        if bash -n "$script" 2>&1; then
            echo "  OK (sh/bash): $rel_path"
        else
            echo "  FAILED (sh/bash): $rel_path"
            ERRORS=$((ERRORS + 1))
        fi
    fi
done < <(find "$REPO_DIR" -type f \( -name "*.sh" -o -path "*/bin/*" \) -not -path "*/.git/*" | sort)

# 6. Check syntax of Lua configurations (Neovim)
if command -v luac >/dev/null 2>&1 && [ -d "$REPO_DIR/nvim" ]; then
    while IFS= read -r lua_file; do
        rel_path="${lua_file#$REPO_DIR/}"
        if luac -p "$lua_file" >/dev/null 2>&1; then
            echo "  OK (lua): $rel_path"
        else
            echo "  FAILED (lua): $rel_path"
            luac -p "$lua_file"
            ERRORS=$((ERRORS + 1))
        fi
    done < <(find "$REPO_DIR/nvim" -type f -name "*.lua" 2>/dev/null | sort)
fi

# 7. Role launchers: dry-run cases, and no launch site names an app the launchers own
echo -n "Checking role launchers... "
role_errors=""
expect() {  # expect "<wanted output>" VAR=value... command args...
    local want="$1"; shift
    local got
    got=$(env PATH="$REPO_DIR/launch/.local/bin:$PATH" DOT_DRY_RUN=1 XDG_RUNTIME_DIR=/nonexistent "$@" 2>&1) || true
    [ "$got" = "$want" ] || role_errors+="  $*: got '$got', want '$want'"$'\n'
}
expect "alacritty"                         TERMINAL=alacritty dot-term
expect "alacritty --class nmtui -e nmtui"  TERMINAL=alacritty dot-term --app-id nmtui -e nmtui
expect "foot --app-id=x --title=T htop"    TERMINAL=foot dot-term --app-id x --title=T htop
expect "kitty -e htop"                     TERMINAL=kitty dot-term --app-id x htop
expect "alacritty -e nvim -p a b"          TERMINAL=alacritty EDITOR="nvim -p" dot-edit a b
expect "firefox https://x"                 BROWSER=firefox dot-browse https://x
if command -v foot >/dev/null 2>&1; then
    expect "foot --app-id=fc yazi /home"   TERMINAL=alacritty dot-files --app-id=fc /home
fi
# shortcut: matches app names as words; exempt lines/files are listed here, extend when a new one is legitimate
hardcoded=$(cd "$REPO_DIR" && git ls-files -co --exclude-standard \
    | grep -vE '^(launch|foot|nvim|tmux|\.agents)/|\.md$|^check\.sh$|/rules\.kdl$' \
    | xargs -d '\n' grep -nwE 'foot|footclient|alacritty|brave-origin' 2>/dev/null \
    | grep -v 'foot --server' || true)
[ -n "$hardcoded" ] && role_errors+="  launch sites must call dot-term/dot-files/dot-edit/dot-browse:"$'\n'"$hardcoded"$'\n'
if [ -z "$role_errors" ]; then
    echo "OK"
else
    echo "FAILED"
    printf '%s' "$role_errors"
    ERRORS=$((ERRORS + 1))
fi

# 8. No user's home path in tracked files: it breaks the config for everyone else
echo -n "Checking for hard-coded home paths... "
if home_paths=$(cd "$REPO_DIR" && git grep -nIE '/home/[A-Za-z0-9_-]+'); then
    echo "FAILED (use \$HOME or ~)"
    echo "$home_paths"
    ERRORS=$((ERRORS + 1))
else
    echo "OK"
fi

if [ "$ERRORS" -gt 0 ]; then
    echo "==> Validation FAILED with $ERRORS error(s)."
    exit 1
fi

echo "==> All validation checks passed successfully."
exit 0
