#!/usr/bin/env bash
# --------------------------------------------------------------------
# run-smoke-test.sh
# Generic smoke test runner for container self-tests.
# Usage: ./scripts/run-smoke-test.sh <tag> <safe_tag>
# --------------------------------------------------------------------
set -euo pipefail

TAG=${1:?tag required}
SAFE_TAG=${2:?safe_tag required}
RESULTS="results-${SAFE_TAG}.xml"

echo "✅ Running smoke test inside container tag ${TAG}"

# --- Basic checks ---
echo "Image: ${REGISTRY}/${REGISTRY_PATH}/${REPO_NAME}:${TAG}"
cat /etc/os-release || true
uname -m
echo "Smoke test complete."

# --- Generate minimal JUnit XML ---
{
  echo '<?xml version="1.0" encoding="UTF-8"?>'
  echo '<testsuite name="smoke" tests="1" failures="0">'
  echo "  <testcase classname=\"container\" name=\"${TAG}\"/>"
  echo '</testsuite>'
} > "${RESULTS}"

echo "🧾 Created report: ${RESULTS}"
