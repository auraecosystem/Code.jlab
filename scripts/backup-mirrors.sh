#!/usr/bin/env bash
set -euo pipefail

: "${REGISTRY:?REGISTRY required}"
: "${CI_PROJECT_NAMESPACE:?namespace required}"
: "${CI_PROJECT_NAME:?project required}"

REPO="${REGISTRY}/${CI_PROJECT_NAMESPACE}/${CI_PROJECT_NAME}"
DATE_TAG=$(date +%Y%m%d)

echo "Backing up existing mirrors under backup/${DATE_TAG}"

skopeo list-tags "docker://${REPO}" | jq -r '.Tags[]' | while read -r tag; do
  [[ "$tag" == backup/* ]] && continue
  SRC="docker://${REPO}/${tag}"
  DEST="docker://${REPO}/backup/${tag}-${DATE_TAG}"
  echo "Backing up ${SRC} → ${DEST}"
  skopeo copy --dest-creds "${CI_REGISTRY_USER}:${CI_REGISTRY_PASSWORD}" "$SRC" "$DEST" || echo "⚠️ Skipped missing $tag"
done

echo "✅ Backup complete."
