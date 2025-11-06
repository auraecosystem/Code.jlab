#!/usr/bin/env bash
# --------------------------------------------------------------------
# mirror-images.sh
# Mirrors digest-verified upstream images into the internal registry.
# Uses lockfile index digests as source of truth.
# --------------------------------------------------------------------
set -euo pipefail

# ========== CONFIGURATION / ENV VALIDATION ==================================
: "${REGISTRY:?REGISTRY is required}"
: "${REGISTRY_PATH:=${CI_PROJECT_NAMESPACE:-unknown}/${CI_PROJECT_NAME:-unknown}}"
: "${LOCKS_DIR:=mirror-locks}"
: "${DRY_RUN:=false}"

RED=$'\033[1;31m'; GREEN=$'\033[1;32m'; YELLOW=$'\033[1;33m'; BLUE=$'\033[1;34m'; NC=$'\033[0m'
ts() { date +"%H:%M:%S"; }

need() { command -v "$1" >/dev/null 2>&1 || { echo "${RED}[$(ts)]❌ Missing required tool: $1${NC}"; exit 1; }; }
need skopeo
need git
need sha256sum

[[ -n "${DOCKERHUB_USER:-}" && -n "${DOCKERHUB_PASS:-}" ]] || { echo "${RED}[$(ts)]❌ Missing Docker Hub credentials${NC}"; exit 1; }
[[ -n "${CI_REGISTRY_USER:-}" && -n "${CI_REGISTRY_PASSWORD:-}" ]] || { echo "${RED}[$(ts)]❌ Missing destination registry credentials${NC}"; exit 1; }

repo_root=$(git rev-parse --show-toplevel 2>/dev/null || pwd)
locks_path="${repo_root}/${LOCKS_DIR}"
[[ -d "$locks_path" ]] || { echo "${RED}[$(ts)]❌ Lock directory not found: ${locks_path}${NC}"; exit 1; }

echo "${BLUE}[$(ts)]🚀 Starting digest-verified image mirror${NC}"
echo " Registry:   ${REGISTRY}"
echo " Namespace:  ${REGISTRY_PATH}"
echo " Lockfiles:  ${locks_path}/*.lock"
echo " Dry-run:    ${DRY_RUN}"
echo "--------------------------------------------------"

mirrored_count=0
failed_count=0
last_exit="pre-loop"

# ========== FUNCTION DEFINITIONS ===========================================

# Get the index manifest digest (sha256 of raw manifest list/manifest)
# image_ref is without docker:// prefix, e.g. "docker.io/almalinux/9-base@sha256:..."
get_index_digest() {
  local image_ref="$1"
  local creds="$2"
  local raw

  if ! raw="$(skopeo inspect --raw \
            --creds "$creds" \
            --tls-verify=true \
            "docker://${image_ref}" 2>/dev/null)"; then
    echo ""
    return 1
  fi

  printf '%s' "$raw" | sha256sum | awk '{print $1}'
}

mirror_one_image() {
  local source_ref="$1" dest="$2"
  local rc skopeo_output

  echo "${BLUE}[$(ts)]📤 Mirroring new image → ${dest}${NC}"

  {
    set +e
    skopeo_output="$(skopeo copy --multi-arch=all \
      --src-tls-verify=true \
      --dest-tls-verify=true \
      --src-creds "${DOCKERHUB_USER}:${DOCKERHUB_PASS}" \
      --dest-creds "${CI_REGISTRY_USER}:${CI_REGISTRY_PASSWORD}" \
      "docker://${source_ref}" \
      "$dest" 2>&1)"
    rc=$?
    set -e
  } || true

  if (( rc == 0 )); then
    echo "${GREEN}[$(ts)]🎉 Mirrored successfully${NC}"
  else
    echo "${RED}[$(ts)]❌ skopeo copy failed (rc=$rc)${NC}"
    echo "$skopeo_output"
  fi
  return "$rc"
}

# ========== MAIN LOOP ======================================================

for lockfile in "${locks_path}"/*.lock; do
  [[ ! -f "$lockfile" ]] && continue
  echo "${BLUE}[$(ts)]📘 Processing lockfile: ${lockfile}${NC}"

  while IFS= read -r line || [[ -n "$line" ]]; do
    [[ -z "$line" || "$line" =~ ^# ]] && continue

    if [[ "$line" != docker.io/*@sha256:* ]]; then
      echo "${YELLOW}[$(ts)]⚠️  Skipping malformed entry: $line${NC}"
      continue
    fi

    source_ref="${line}"
    lock_digest="${source_ref##*@}"
    source_index_ref="${source_ref/:*@/@}"

    echo "${BLUE}[$(ts)]🔍 Using lockfile index digest for ${source_index_ref}${NC}"
    echo "   Lock digest: ${lock_digest}"

    # Build destination tag name
    repo_tag="${source_ref#docker.io/}"    # e.g. almalinux/9-base:9.6-20250909@sha256:...
    dest_tag="${repo_tag//\//-}"           # replace / with -
    dest_tag="${dest_tag%@*}"              # drop @sha256:...
    # Our destination image reference (for skopeo copy)
    dest="docker://${REGISTRY}/${REGISTRY_PATH}/${dest_tag}"
    # Same reference but without docker:// for get_index_digest
    dest_index_ref="${REGISTRY}/${REGISTRY_PATH}/${dest_tag}"

    echo "${BLUE}[$(ts)]🔍 Checking destination index digest for ${dest}${NC}"
    dest_digest="$(get_index_digest "${dest_index_ref}" "${CI_REGISTRY_USER}:${CI_REGISTRY_PASSWORD}" || true)"

    if [[ -n "${dest_digest}" ]]; then
      echo "   Destination digest: ${dest_digest}"
    else
      echo "   Destination image not present (or unreadable), will treat as missing."
    fi

    # If destination already matches the lockfile index digest, do nothing
    if [[ -n "${dest_digest}" && "${dest_digest}" == "${lock_digest#sha256:}" ]]; then
      echo "${GREEN}[$(ts)]✅ Destination already matches lockfile index digest, skipping${NC}"
      continue
    fi

    # If destination exists and differs, warn
    if [[ -n "${dest_digest}" && "${dest_digest}" != "${lock_digest#sha256:}" ]]; then
      echo "${YELLOW}[$(ts)]⚠️  Destination index digest mismatch!${NC}"
      echo "   Lockfile:   ${lock_digest}"
      echo "   Destination sha256:${dest_digest}"
      echo "   (Proceeding may overwrite; run with DRY_RUN=true first if you want a preview.)"
    else
      echo "${BLUE}[$(ts)]📦 Destination missing or empty, will mirror fresh image${NC}"
    fi

    if [[ "$DRY_RUN" == "true" ]]; then
      echo "${YELLOW}[$(ts)]🧪 [Dry-run] Would mirror → ${dest}${NC}"
      continue
    fi

    if mirror_one_image "$source_index_ref" "$dest"; then
      ((mirrored_count++))
      echo "${GREEN}[$(ts)]🎉 Mirrored successfully${NC}"
    else
      ((failed_count++))
      echo "${RED}[$(ts)]❌ Mirror failed but continuing...${NC}"
    fi

    last_exit="after-loop-body"
  done < "$lockfile" || true
done

# ========== SUMMARY / EXIT =================================================
echo "--------------------------------------------------"
echo "${BLUE}[$(ts)]✅ Completed mirror process${NC}"
echo "   Successful: ${mirrored_count}"
echo "   Failed:     ${failed_count}"
echo "   Dry-run:    ${DRY_RUN}"
echo "   Last marker: ${last_exit}"
echo "--------------------------------------------------"

if (( failed_count > 0 )); then
  echo "${YELLOW}[$(ts)]❗ Some mirrors failed. See logs above.${NC}"
  exit 1
fi

echo "${GREEN}[$(ts)]🏁 All images mirrored successfully.${NC}"
