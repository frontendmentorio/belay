#!/usr/bin/env bash
# Fetch the pinned Code - OSS sources into vscode/.
# Adapted from VSCodium's get_repo.sh (MIT, © VSCodium contributors), with one
# deliberate difference: there is NO fallback to any update/version API. The
# pin in upstream/stable.json is the single source of truth; if it's missing,
# the build fails.

set -e

MS_TAG=$( jq -r '.tag // empty' "./upstream/stable.json" )
MS_COMMIT=$( jq -r '.commit // empty' "./upstream/stable.json" )

if [[ -z "${MS_TAG}" || -z "${MS_COMMIT}" ]]; then
  echo "Error: upstream/stable.json must define both 'tag' and 'commit'" >&2
  exit 1
fi

RELEASE_VERSION="${RELEASE_VERSION:-${MS_TAG}}"

echo "MS_TAG=\"${MS_TAG}\""
echo "MS_COMMIT=\"${MS_COMMIT}\""
echo "RELEASE_VERSION=\"${RELEASE_VERSION}\""

mkdir -p vscode
cd vscode || { echo "'vscode' dir not found"; exit 1; }

if [[ ! -d ".git" ]]; then
  git init -q
  git remote add origin https://github.com/microsoft/vscode.git
fi

git fetch --depth 1 origin "${MS_COMMIT}"
git checkout -q FETCH_HEAD

cd ..

# for GH actions
if [[ "${GITHUB_ENV}" ]]; then
  {
    echo "MS_TAG=${MS_TAG}"
    echo "MS_COMMIT=${MS_COMMIT}"
    echo "RELEASE_VERSION=${RELEASE_VERSION}"
  } >> "${GITHUB_ENV}"
fi

export MS_TAG
export MS_COMMIT
export RELEASE_VERSION
