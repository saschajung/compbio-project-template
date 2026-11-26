#!/usr/bin/env bash
# Builds the project image for linux/amd64, pushes it to ghcr.io and writes its
# digest into project.env. Needs: docker login ghcr.io (see README).
# On a Mac this runs under emulation and is slow; the "Build image" GitHub
# workflow does the same on GitHub's x86_64 machines.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib.sh
require_clean_git

for f in renv.lock uv.lock; do
  [ -f "$f" ] || { echo "$f is missing: run scripts/bootstrap.sh first." >&2; exit 1; }
done

docker buildx build --platform "$PLATFORM" \
  --build-arg BASE_IMAGE="$BASE_IMAGE" \
  --build-arg CRAN_URL="$CRAN_URL" \
  --build-arg R_BIOC_VERSION="$BIOC_VERSION" \
  --build-arg UV_VERSION="$UV_VERSION" \
  --tag "${IMAGE_REPO}:${IMAGE_TAG}" \
  --metadata-file .build-meta.json \
  --push .

digest="$(sed -n 's/.*"containerimage.digest": *"\(sha256:[0-9a-f]*\)".*/\1/p' .build-meta.json | head -n 1)"
[ -n "$digest" ] || { echo "No digest in .build-meta.json" >&2; exit 1; }
rm -f .build-meta.json

set_env_var IMAGE_DIGEST "$digest"
echo
echo "Pushed ${IMAGE_REPO}:${IMAGE_TAG}"
echo "IMAGE_DIGEST=${digest}  (project.env updated)"
echo "Commit project.env and note the change in docs/ENVIRONMENT_CHANGES.md."
