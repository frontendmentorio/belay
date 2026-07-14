#!/usr/bin/env bash
# shellcheck disable=SC1091
# Transform the pinned Code - OSS checkout into Belay sources:
#   1. product.json: strip third-party service wiring, merge our overlay
#   2. apply the ordered patch series from patches/
#   3. install dependencies
#   4. stamp version + naming, scrub telemetry endpoints
# Adapted from VSCodium's prepare_vscode.sh (MIT, © VSCodium contributors).
#
# Endpoint policy (enforced here + by the overlay in ../product.json):
#   - no extensionsGallery  → no marketplace; the build then also fetches
#     builtInExtensions from their GitHub repos instead of any gallery
#     (see upstream build/lib/builtInExtensions.ts)
#   - no updateUrl          → no update checks
#   - no telemetry keys     → plus undo_telemetry.sh endpoint scrub
#   - no defaultChatAgent   → the in-tree AI UX stays, its GitHub/Copilot
#     service wiring goes; our provider arrives via the platform gateway

set -e

cd vscode || { echo "'vscode' dir not found"; exit 1; }

# include common functions and naming
. ../utils.sh

# {{{ product.json
cp product.json{,.bak}

setpath() {
  local jsonTmp
  jsonTmp=$( jq --arg 'value' "${3}" "setpath(path(.${2}); \$value)" "${1}.json" )
  echo "${jsonTmp}" > "${1}.json"
}

# strip Microsoft/GitHub service configuration that has no place in our build
jsonTmp=$( jq 'del(.defaultChatAgent, .agentsTelemetryAppName, .voiceWsUrl)' product.json )
echo "${jsonTmp}" > product.json

# merge the Belay overlay (repo root product.json) — overlay keys win
jsonTmp=$( jq -s '.[0] * .[1]' product.json ../product.json )
echo "${jsonTmp}" > product.json && unset jsonTmp

echo "----- product.json after transform -----"
cat product.json
echo "-----------------------------------------"

# hard fail if anything still points at Microsoft's marketplace/update/telemetry
# (badge-provider allowlists are display-trust lists, not service endpoints)
if jq -r 'paths(scalars) as $p | "\($p | join(".")): \(getpath($p))"' product.json \
  | grep -v '^extensionAllowedBadgeProviders' \
  | grep -iE "marketplace\.visualstudio\.com|update\.code\.visualstudio\.com|vsassets|vortex\.data|mobile\.events\.data\.microsoft\.com|az764295\.vo\.msecnd\.net" ; then
  echo "Error: product.json still references a Microsoft service endpoint" >&2
  exit 1
fi
# }}}

# {{{ apply patches (ordered series; empty today, machinery stays wired)
echo "APP_NAME=\"${APP_NAME}\""
echo "BINARY_NAME=\"${BINARY_NAME}\""

for file in ../patches/*.patch; do
  if [[ -f "${file}" ]]; then
    apply_patch "${file}"
  fi
done

if [[ -d "../patches/${OS_NAME}/" ]]; then
  for file in "../patches/${OS_NAME}/"*.patch; do
    if [[ -f "${file}" ]]; then
      apply_patch "${file}"
    fi
  done
fi
# }}}

# {{{ install dependencies
export ELECTRON_SKIP_BINARY_DOWNLOAD=1
export PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD=1

if [[ "${OS_NAME}" == "linux" ]]; then
  export VSCODE_SKIP_NODE_VERSION_CHECK=1
fi

mv .npmrc .npmrc.bak
cp ../npmrc .npmrc

for i in {1..5}; do # try 5 times
  if [[ "${CI_BUILD}" != "no" && "${OS_NAME}" == "osx" ]]; then
    CXX=clang++ npm ci && break
  else
    npm ci && break
  fi

  if [[ $i == 5 ]]; then
    echo "npm install failed too many times" >&2
    exit 1
  fi
  echo "npm install failed $i, trying again..."

  sleep $(( 15 * (i + 1)))
done

mv .npmrc.bak .npmrc
# }}}

# {{{ version stamp + naming
cp package.json{,.bak}

setpath "package" "version" "${RELEASE_VERSION}"

replace 's|Microsoft Corporation|Belay contributors|' package.json

cp resources/server/manifest.json{,.bak}

setpath "resources/server/manifest" "name" "Belay"
setpath "resources/server/manifest" "short_name" "Belay"

replace 's|Microsoft Corporation|Belay contributors|' build/lib/electron.ts
replace 's|([0-9]) Microsoft|\1 Belay contributors|' build/lib/electron.ts
# }}}

# scrub telemetry endpoints from sources and dependencies
../undo_telemetry.sh

# {{{ platform packaging metadata (used by installer/package tasks later;
# kept correct from day one)
if [[ "${OS_NAME}" == "linux" ]]; then
  # the deb postinst adds Microsoft's apt repo unless the app name matches;
  # renaming the comparison target keeps that block disabled for belay
  sed -i "s/code-oss/belay/" resources/linux/debian/postinst.template

  sed -i 's|Visual Studio Code|Belay|g' resources/linux/code.appdata.xml
  sed -i 's|https://code.visualstudio.com/docs/setup/linux|https://github.com/frontendmentorio/belay#readme|' resources/linux/code.appdata.xml
  sed -i 's|https://code.visualstudio.com/home/home-screenshot-linux-lg.png||' resources/linux/code.appdata.xml
  sed -i 's|https://code.visualstudio.com|https://github.com/frontendmentorio/belay|' resources/linux/code.appdata.xml

  sed -i 's|Microsoft Corporation <vscode-linux@microsoft.com>|Belay contributors https://github.com/frontendmentorio/belay/graphs/contributors|' resources/linux/debian/control.template
  sed -i 's|Visual Studio Code|Belay|g' resources/linux/debian/control.template
  sed -i 's|https://code.visualstudio.com/docs/setup/linux|https://github.com/frontendmentorio/belay#readme|' resources/linux/debian/control.template
  sed -i 's|https://code.visualstudio.com|https://github.com/frontendmentorio/belay|' resources/linux/debian/control.template

  sed -i 's|Microsoft Corporation|Belay contributors|' resources/linux/rpm/code.spec.template
  sed -i 's|Visual Studio Code Team <vscode-linux@microsoft.com>|Belay contributors https://github.com/frontendmentorio/belay/graphs/contributors|' resources/linux/rpm/code.spec.template
  sed -i 's|Visual Studio Code|Belay|' resources/linux/rpm/code.spec.template
  sed -i 's|https://code.visualstudio.com/docs/setup/linux|https://github.com/frontendmentorio/belay#readme|' resources/linux/rpm/code.spec.template
  sed -i 's|https://code.visualstudio.com|https://github.com/frontendmentorio/belay|' resources/linux/rpm/code.spec.template
elif [[ "${OS_NAME}" == "windows" ]]; then
  sed -i 's|https://code.visualstudio.com|https://github.com/frontendmentorio/belay|' build/win32/code.iss
  sed -i 's|Microsoft Corporation|Belay contributors|' build/win32/code.iss
fi
# }}}

cd ..
