#!/usr/bin/env bash
set -euo pipefail

: "${REGISTRY:?REGISTRY is required}"
: "${CI_PROJECT_NAMESPACE:?CI_PROJECT_NAMESPACE is required}"
: "${CI_PROJECT_NAME:?CI_PROJECT_NAME is required}"

REPO="${REGISTRY}/${CI_PROJECT_NAMESPACE}/${CI_PROJECT_NAME}/jlab-base"

need() {
  command -v "$1" >/dev/null 2>&1 || { echo "Missing dependency: $1"; exit 1; }
}

need skopeo
need jq
need grep
need sort
need tail

echo "Determining newest AlmaLinux tag in registry: ${REPO}"
LATEST_TAG="$(
  skopeo list-tags "docker://${REPO}" \
    | jq -r '.Tags[]' \
    | grep '^alma' \
    | sort -V \
    | tail -1 || true
)"

if [[ -z "${LATEST_TAG}" ]]; then
  echo "No alma* tags found in ${REPO}"
  exit 1
fi

echo "Newest tag detected: ${LATEST_TAG}"

echo "Fetching digests..."
OLD_DIGEST="$(skopeo inspect "docker://${REPO}:${LATEST_TAG}" | jq -r '.Digest')"

# If :latest doesn’t exist yet, NEW_DIGEST may fail; handle gracefully.
if skopeo inspect "docker://${REPO}:latest" >/dev/null 2>&1; then
  NEW_DIGEST="$(skopeo inspect "docker://${REPO}:latest" | jq -r '.Digest')"
else
  NEW_DIGEST=""
fi

echo "   ${LATEST_TAG} digest: ${OLD_DIGEST}"
echo "   latest digest:       ${NEW_DIGEST:-<none>}"

if [[ -n "$NEW_DIGEST" && "$OLD_DIGEST" == "$NEW_DIGEST" ]]; then
  echo "Digest unchanged; skipping retag."
  exit 0
fi

echo "Tagging '${LATEST_TAG}' as 'latest'..."
skopeo copy \
  --dest-creds "${CI_REGISTRY_USER}:${CI_REGISTRY_PASSWORD}" \
  "docker://${REPO}:${LATEST_TAG}" \
  "docker://${REPO}:latest"

echo "Verifying digest parity after tag..."
CHECK_OLD="$(skopeo inspect "docker://${REPO}:${LATEST_TAG}" | jq -r '.Digest')"
CHECK_NEW="$(skopeo inspect "docker://${REPO}:latest" | jq -r '.Digest')"

echo "   ${LATEST_TAG} digest: ${CHECK_OLD}"
echo "   latest digest:       ${CHECK_NEW}"

if [[ "$CHECK_OLD" != "$CHECK_NEW" ]]; then
  echo "ERROR: Digest mismatch between latest and ${LATEST_TAG} after copy!"
  exit 1
fi

echo "'latest' now points to ${LATEST_TAG} (${CHECK_OLD})."
