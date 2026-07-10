#!/usr/bin/env bash
# Common functions and naming for the Belay build pipeline.
# Adapted from VSCodium's utils.sh (MIT, © VSCodium contributors).

APP_NAME="${APP_NAME:-Belay}"
APP_NAME_LC="$( echo "${APP_NAME}" | awk '{print tolower($0)}' )"
BINARY_NAME="${BINARY_NAME:-belay}"
GH_REPO_PATH="${GH_REPO_PATH:-frontendmentorio/belay}"
ORG_NAME="${ORG_NAME:-frontendmentorio}"

exists() { type -t "$1" &> /dev/null; }

is_gnu_sed() {
  sed --version &> /dev/null
}

replace() {
  if is_gnu_sed; then
    sed -i -E "${1}" "${2}"
  else
    sed -i '' -E "${1}" "${2}"
  fi
}

# apply_patch <file> — substitutes !!PLACEHOLDER!! tokens, then git-applies.
# Patches live in patches/ and may reference the current naming via tokens so
# renames never require re-rolling the series.
apply_patch() {
  echo "applying patch: ${1}"

  cp "${1}"{,.bak}

  replace "s|!!APP_NAME!!|${APP_NAME}|g" "${1}"
  replace "s|!!APP_NAME_LC!!|${APP_NAME_LC}|g" "${1}"
  replace "s|!!BINARY_NAME!!|${BINARY_NAME}|g" "${1}"
  replace "s|!!GH_REPO_PATH!!|${GH_REPO_PATH}|g" "${1}"
  replace "s|!!ORG_NAME!!|${ORG_NAME}|g" "${1}"
  replace "s|!!RELEASE_VERSION!!|${RELEASE_VERSION}|g" "${1}"

  if ! git apply --ignore-whitespace "${1}"; then
    echo "failed to apply patch ${1}" >&2
    exit 1
  fi

  mv -f "${1}"{.bak,}
}
