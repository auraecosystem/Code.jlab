#!/usr/bin/env bash
set -euo pipefail

: "${REGISTRY:?REGISTRY is required}"
: "${REGISTRY_PATH:=${CI_PROJECT_NAMESPACE}/${CI_PROJECT_NAME}}"
: "${LOCKFILE:=mirror-locks/images.lock}"

if ! command -v skopeo >/dev/null 2>&1; then
  echo "skopeo not found. Please use quay.io/skopeo/stable:latest image or install skopeo."
  exit 1
fi

if [[ ! -f "$LOCKFILE" ]]; then
  echo "Lockfile not found: $LOCKFILE"
  exit 1
fi

echo "Starting digest-verified image mirror using skopeo..."
echo " Registry:   ${REGISTRY}"
echo " Namespace:  ${REGISTRY_PATH}"
echo " Lockfile:   ${LOCKFILE}"

while IFS= read -r line; do
  # skip comments/blank
  [[ -z "$line" || "$line" =~ ^# ]] && continue

  # Parse "source_ref@sha256=dest_tag"
  IFS='=' read -r source_ref dest_tag <<< "$line"
  if [[ -z "${source_ref:-}" || -z "${dest_tag:-}" ]]; then
    echo "Malformed line in lockfile: '$line'"
    exit 1
  fi

  if [[ "$source_ref" != *"@"* ]]; then
    echo "Source ref must include digest: '$source_ref'"
    exit 1
  fi

  digest_expected="${source_ref##*@}"
  src="docker://${source_ref}"
  dest="docker://${REGISTRY}/${REGISTRY_PATH}/${dest_tag}"

  echo "Inspecting ${source_ref}..."
  digest_actual="$(skopeo inspect --format '{{.Digest}}' "$src")" || {
    echo "Failed to inspect source image: ${source_ref}"
    exit 1
  }

  if [[ "$digest_actual" != "$digest_expected" ]]; then
    echo "Digest mismatch for ${source_ref}!"
    echo " Expected: ${digest_expected}"
    echo " Actual:   ${digest_actual}"
    exit 1
  fi

  echo "Digest verified. Mirroring -> ${dest}"
  skopeo copy \
    --dest-creds "${CI_REGISTRY_USER}:${CI_REGISTRY_PASSWORD}" \
    "$src" "$dest"

  echo "Mirrored: ${source_ref} => ${REGISTRY}/${REGISTRY_PATH}/${dest_tag}"
done < "$LOCKFILE"

echo "All images mirrored successfully."
