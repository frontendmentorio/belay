#!/usr/bin/env bash
# shellcheck disable=SC1091
# Create or update a patch in the series (interactive; run locally).
# Simplified from VSCodium's dev/patch.sh (MIT, © VSCodium contributors).
#
# Usage: dev/patch.sh <NN-scope-description[.patch]>
#   1. resets vscode/ to the pinned upstream commit
#   2. applies every patch that sorts BEFORE the target, commits as a helper
#   3. applies the target patch itself if it exists (rejects tolerated)
#   4. waits while you edit vscode/ ...
#   5. regenerates the patch from the staged diff and resets
#
# NOTE: if the regenerated patch should keep !!PLACEHOLDER!! tokens (see
# patches/README.md), re-tokenize by hand afterwards — regeneration writes
# the substituted values.

set -e

cd "$( dirname "${BASH_SOURCE[0]}" )/.."

if [[ -z "${1}" ]]; then
  echo "Usage: dev/patch.sh <NN-scope-description[.patch]>" >&2
  exit 1
fi

TARGET="${1%.patch}.patch"
TARGET_PATH="../patches/${TARGET}"

. ./utils.sh

cd vscode || { echo "'vscode' dir not found — run ./get_repo.sh first"; exit 1; }

git add .
git reset -q --hard FETCH_HEAD

# apply everything that sorts before the target so the new patch stacks
# correctly on the series
shopt -s nullglob
for file in ../patches/*.patch; do
  if [[ "$( basename "${file}" )" < "${TARGET}" ]]; then
    apply_patch "${file}"
  fi
done
shopt -u nullglob

git add .
git commit --no-verify -q -m "BELAY HELPER" --allow-empty

if [[ -f "${TARGET_PATH}" ]]; then
  git apply --reject --ignore-whitespace "${TARGET_PATH}" || true
fi

echo
echo "Edit files under vscode/ now."
read -rp "Press enter when done (resolve any *.rej first)..." -n1 -s

while [[ -n "$( find . -name '*.rej' -print )" ]]; do
  echo
  find . -name '*.rej' -print
  read -rp "*.rej files remain — press enter when resolved..." -n1 -s
done

git add .
git diff --staged -U1 > "${TARGET_PATH}"

git reset -q --hard HEAD~

echo
echo "Wrote ${TARGET_PATH#../}"
