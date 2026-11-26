#!/usr/bin/env bash
# Writes the project image to a .tar.gz for archiving (e.g. on Zenodo at
# submission), so the environment survives even if the registry does not.
# Restore later with: docker load < <file>.tar.gz
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib.sh
require_image

out="${PROJECT}-image-${IMAGE_TAG}.tar.gz"
docker pull --platform "$PLATFORM" "$IMAGE"
docker tag "$IMAGE" "${IMAGE_REPO}:${IMAGE_TAG}"
docker save "${IMAGE_REPO}:${IMAGE_TAG}" | gzip > "$out"
shasum -a 256 "$out" > "${out}.sha256"
echo "Wrote $out and ${out}.sha256 (image ${IMAGE})"
