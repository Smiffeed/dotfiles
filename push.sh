#!/bin/bash
cd "$(dirname "$0")" || exit 1

if [ -z "$1" ]; then
  echo "Error: Please provide a commit message using Conventional Commits."
  echo "Usage: ./push.sh \"feat(scope): description\""
  exit 1
fi

if git diff --cached --quiet; then
  echo "Error: Nothing staged. Stage the files for this commit first: git add <paths>"
  git status --short
  exit 1
fi

./check.sh || {
  echo "Validation checks failed. Commit aborted."
  exit 1
}

git commit -m "$1" || exit 1
git push origin main
