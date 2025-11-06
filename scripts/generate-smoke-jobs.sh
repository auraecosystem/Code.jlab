#!/usr/bin/env bash
# --------------------------------------------------------------------
# generate-smoke-jobs.sh
# Generates a dynamic GitLab CI YAML file with one job per tag
# for self-reflective smoke testing.
# --------------------------------------------------------------------
set -euo pipefail

: "${REGISTRY:?REGISTRY is required}"
: "${REGISTRY_PATH:?REGISTRY_PATH is required}"
: "${REPO_NAME:?REPO_NAME is required}"

OUTDIR=".generated"
OUTFILE="${OUTDIR}/gitlab-ci-generated.yml"

mkdir -p "$OUTDIR"

echo "🔍 Discovering tags from ${REGISTRY}/${REGISTRY_PATH}/${REPO_NAME}"

# Pull all tags, sorted
tags=$(skopeo list-tags --creds "${CI_REGISTRY_USER}:${CI_REGISTRY_PASSWORD}" \
  "docker://${REGISTRY}/${REGISTRY_PATH}/${REPO_NAME}" \
  | jq -r '.Tags[]' | sort -V)

# Start a new YAML document
yq eval -n '.stages = ["smoke"]' > "$OUTFILE"

for tag in $tags; do
  safe_tag="${tag//./-}"  # GitLab job name cannot contain dots
  echo "  ↳ Adding job for tag: ${tag}"

  yq eval -i "
    .\"${safe_tag}\".stage = \"smoke\" |
    .\"${safe_tag}\".image = \"${REGISTRY}/${REGISTRY_PATH}/${REPO_NAME}:${tag}\" |
    .\"${safe_tag}\".script = [
      \"echo ✅ Running smoke test inside container tag ${tag}\",
      \"echo Image: ${REGISTRY}/${REGISTRY_PATH}/${REPO_NAME}:${tag}\",
      \"cat /etc/os-release || true\",
      \"uname -m\",
      \"echo Smoke test complete.\"
    ] |
    .\"${safe_tag}\".artifacts.when = \"always\" |
    .\"${safe_tag}\".artifacts.paths = [\"results-${safe_tag}.xml\"] |
    .\"${safe_tag}\".artifacts.reports.junit = \"results-${safe_tag}.xml\"
  " "$OUTFILE"
done

echo "✅ Generated ${OUTFILE}"
