#!/usr/bin/env bash
# Prints the settings derived from project.env.
#   scripts/env.sh          human-readable
#   scripts/env.sh github   key=value lines for $GITHUB_OUTPUT (used by workflows)
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib.sh

ready=false
if [ -n "$IMAGE_DIGEST" ] && [ -f tests/reference.rds ]; then ready=true; fi

if [ "${1:-}" = "github" ]; then
  echo "image=${IMAGE}"
  echo "image_repo=${IMAGE_REPO}"
  echo "image_tag=${IMAGE_TAG}"
  echo "base_image=${BASE_IMAGE}"
  echo "cran_url=${CRAN_URL}"
  echo "bioc_version=${BIOC_VERSION}"
  echo "uv_version=${UV_VERSION}"
  echo "ready=${ready}"
else
  cat <<EOF
Project        ${PROJECT}
Base image     ${BASE_IMAGE}
CRAN           ${CRAN_URL}
Bioconductor   ${BIOC_VERSION}
uv             ${UV_VERSION}
Image          ${IMAGE_REPO}:${IMAGE_TAG}
Digest         ${IMAGE_DIGEST:-<not built yet>}
Platform       ${PLATFORM}
CI ready       ${ready}  (needs IMAGE_DIGEST and tests/reference.rds)
EOF
fi
