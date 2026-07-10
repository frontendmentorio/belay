#!/usr/bin/env bash
# shellcheck disable=SC1091,SC2016
# Rewrite any remaining *.data.microsoft.com telemetry endpoints (in sources
# and installed dependencies) to 0.0.0.0. Belt-and-braces on top of shipping
# no telemetry keys in product.json.
# Adapted from VSCodium's undo_telemetry.sh (MIT, © VSCodium contributors).
# Runs with cwd = vscode/ (called as ../undo_telemetry.sh from prepare).

set -e

SEARCH="\.data\.microsoft\.com"
REPLACEMENT="s|//[^/]+\.data\.microsoft\.com|//0\.0\.0\.0|g"

. ../utils.sh

if is_gnu_sed; then
  replace_with_debug () {
    echo "found: ${2}"
    sed -i -E "${1}" "${2}"
  }
else
  replace_with_debug () {
    echo "found: ${2}"
    sed -i '' -E "${1}" "${2}"
  }
fi
export -f replace_with_debug

RG="./node_modules/@vscode/ripgrep/bin/rg"

if [[ "${OS_NAME}" == "windows" && -x "${RG}.exe" ]]; then
  "${RG}" --no-ignore --path-separator=// -l "${SEARCH}" . | xargs -I {} bash -c 'replace_with_debug "${1}" "{}"' _ "${REPLACEMENT}" || true
elif [[ -x "${RG}" ]]; then
  "${RG}" --no-ignore -l "${SEARCH}" . | xargs -I {} bash -c 'replace_with_debug "${1}" "{}"' _ "${REPLACEMENT}" || true
else
  grep -rl --exclude-dir=.git -E "${SEARCH}" . | xargs -I {} bash -c 'replace_with_debug "${1}" "{}"' _ "${REPLACEMENT}" || true
fi

echo "undo_telemetry: done"
