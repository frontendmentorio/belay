#!/usr/bin/env bash
# shellcheck disable=SC1091
# Re-roll the whole patch series after an upstream bump (interactive; local).
# Simplified from VSCodium's dev/update_patches.sh (MIT, © VSCodium
# contributors). For each patch in order: try to apply; on conflict, drop to
# rejects and wait for a manual fix, then regenerate the patch.

set -e

cd "$( dirname "${BASH_SOURCE[0]}" )/.."

. ./utils.sh

cd vscode || { echo "'vscode' dir not found — run ./get_repo.sh first"; exit 1; }

git add .
git reset -q --hard FETCH_HEAD

shopt -s nullglob
for FILE in ../patches/*.patch; do
  echo "re-rolling: ${FILE}"

  if git apply --ignore-whitespace "${FILE}"; then
    git add .
    git commit --no-verify -q -m "BELAY HELPER: $( basename "${FILE}" )"
    continue
  fi

  git apply --reject --ignore-whitespace "${FILE}" || true

  while [[ -n "$( find . -name '*.rej' -print )" ]]; do
    echo
    find . -name '*.rej' -print
    read -rp "Resolve rejects for ${FILE}, then press enter..." -n1 -s
  done

  git add .
  git diff --staged -U1 > "${FILE}"
  git commit --no-verify -q -m "BELAY HELPER: $( basename "${FILE}" )"

  echo "regenerated ${FILE} — re-tokenize placeholders if it had any"
done
shopt -u nullglob

# leave the tree clean at the pin
git reset -q --hard FETCH_HEAD

echo "Series re-rolled. Review 'git -C .. diff patches/' before committing."
