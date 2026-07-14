#!/usr/bin/env bash
# shellcheck disable=SC1091
# Local build entry point (for a machine with a GUI — not for CI/sandboxes).
# Detects OS/arch, fetches the pin if needed, then runs the full min build.
#
# Fast iteration tip: after one successful prepare, run upstream's dev loop
# instead of a full rebuild:
#   cd vscode && ./scripts/code.sh        # compile + launch from sources

set -e

cd "$( dirname "${BASH_SOURCE[0]}" )/.."

case "$( uname -s )" in
  Darwin) export OS_NAME="osx" ;;
  Linux)  export OS_NAME="linux" ;;
  *)      export OS_NAME="windows" ;;
esac

if [[ -z "${VSCODE_ARCH}" ]]; then
  case "$( uname -m )" in
    arm64|aarch64) export VSCODE_ARCH="arm64" ;;
    *)             export VSCODE_ARCH="x64" ;;
  esac
fi

export SHOULD_BUILD="yes"
export CI_BUILD="no"

if [[ ! -d "vscode/.git" ]]; then
  ./get_repo.sh
else
  . ./get_repo.sh   # re-exports MS_TAG / MS_COMMIT / RELEASE_VERSION
fi

./build.sh

echo
echo "Build output: VSCode-${OS_NAME/osx/darwin}-${VSCODE_ARCH}/"
if [[ "${OS_NAME}" == "osx" ]]; then
  echo "Launch with: open \"VSCode-darwin-${VSCODE_ARCH}/Belay.app\""
fi
