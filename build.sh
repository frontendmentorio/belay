#!/usr/bin/env bash
# shellcheck disable=SC1091
# Build Belay for the current OS/arch using the stock upstream gulp tasks.
# Requires get_repo.sh to have run first. Inputs (env):
#   OS_NAME      linux | osx | windows
#   VSCODE_ARCH  x64 | arm64
#   SHOULD_BUILD yes to actually build
# Adapted from VSCodium's build.sh (MIT, © VSCodium contributors); we use the
# stock `vscode-<platform>-<arch>-min` tasks rather than VSCodium's patched
# prepack/packing split, so no build patches are required.

set -ex

# upstream's in-tree copilot extension build (extensions/copilot/.esbuild.mts)
# requires this in CI to stamp versioning/pre-release status
export VSCODE_QUALITY="${VSCODE_QUALITY:-stable}"

. ./version.sh

if [[ "${SHOULD_BUILD}" == "yes" ]]; then
  echo "MS_COMMIT=\"${MS_COMMIT}\""

  . ./prepare_vscode.sh

  cd vscode || { echo "'vscode' dir not found"; exit 1; }

  export NODE_OPTIONS="--max-old-space-size=8192"

  if [[ "${OS_NAME}" == "osx" ]]; then
    npm run gulp "vscode-darwin-${VSCODE_ARCH}-min"

    find "../VSCode-darwin-${VSCODE_ARCH}" -print0 | xargs -0 touch -c
  elif [[ "${OS_NAME}" == "windows" ]]; then
    npm run gulp "vscode-win32-${VSCODE_ARCH}-min"
  else # linux
    npm run gulp "vscode-linux-${VSCODE_ARCH}-min"

    find "../VSCode-linux-${VSCODE_ARCH}" -print0 | xargs -0 touch -c
  fi

  cd ..
fi
