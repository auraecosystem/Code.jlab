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

echo "stages: [smoke]" > "$OUTFILE"
echo "🔍 Discovering tags from ${REGISTRY}/${REGISTRY_PATH}/${REPO_NAME}"

# Fetch all tags, sorted semantically
tags=$(skopeo list-tags --creds "${CI_REGISTRY_USER}:${CI_REGISTRY_PASSWORD}" \
  "docker://${REGISTRY}/${REGISTRY_PATH}/${REPO_NAME}" \
  | jq -r '.Tags[]' | sort -V)

for tag in $tags; do
  safe_tag="${tag//./-}"  # GitLab job names cannot include '.'
  echo "  ↳ Found tag: ${tag}"
  cat >> "$OUTFILE" <<EOF
${safe_tag}:
  stage: smoke
  image: ${REGISTRY}/${REGISTRY_PATH}/${REPO_NAME}:${tag}
  script:
    - echo "✅ Running smoke test inside container tag ${tag}"
    - echo "Image: ${REGISTRY}/${REGISTRY_PATH}/${REPO_NAME}:${tag}"
    - cat /etc/os-release || true
    - uname -m
    - echo "Smoke test complete."
  artifacts:
    when: always
    paths:
      - results-${safe_tag}.xml
    reports:
      junit: results-${safe_tag}.xml
EOF
done

echo "✅ Generated ${OUTFILE}"
