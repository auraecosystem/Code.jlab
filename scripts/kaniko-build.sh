#!/usr/bin/env bash
set -euo pipefail

: "${BUILD_CONTEXT:?BUILD_CONTEXT is required}"
: "${DOCKERFILE_PATH:?DOCKERFILE_PATH is required}"
: "${IMAGE_DESTINATION:?IMAGE_DESTINATION is required}"

echo "🏗  Building image:"
echo "  - context:      ${BUILD_CONTEXT}"
echo "  - dockerfile:   ${DOCKERFILE_PATH}"
echo "  - destination:  ${IMAGE_DESTINATION}"

exec /kaniko/executor \
  --context "${BUILD_CONTEXT}" \
  --dockerfile "${DOCKERFILE_PATH}" \
  --destination "${IMAGE_DESTINATION}" \
  --verbosity info
