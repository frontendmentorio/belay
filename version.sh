#!/usr/bin/env bash
# Derive a deterministic BUILD_SOURCEVERSION from the release version so all
# OS builds of the same version report the same source identity.
# Adapted from VSCodium's version.sh (MIT, © VSCodium contributors).

if [[ -z "${BUILD_SOURCEVERSION}" ]]; then
  if type -t "sha1sum" &> /dev/null; then
    BUILD_SOURCEVERSION=$( echo "${RELEASE_VERSION/-*/}" | sha1sum | cut -d' ' -f1 )
  else
    BUILD_SOURCEVERSION=$( echo "${RELEASE_VERSION/-*/}" | shasum -a 1 | cut -d' ' -f1 )
  fi

  echo "BUILD_SOURCEVERSION=\"${BUILD_SOURCEVERSION}\""

  if [[ "${GITHUB_ENV}" ]]; then
    echo "BUILD_SOURCEVERSION=${BUILD_SOURCEVERSION}" >> "${GITHUB_ENV}"
  fi
fi

export BUILD_SOURCEVERSION
