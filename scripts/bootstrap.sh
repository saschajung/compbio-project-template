#!/usr/bin/env bash
# Creates renv.lock (R + Bioconductor) and uv.lock (Python) from the package
# lists in config/, inside the base image and from the CRAN date in project.env.
# Run it once when a project starts, and again only to change packages on purpose.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib.sh

sysdeps="local/${PROJECT}-sysdeps:${CRAN_DATE}"

echo ">> Building the base stage (R, system libraries, CRAN ${CRAN_DATE}) ..."
docker buildx build --platform "$PLATFORM" --target sysdeps --load \
  --build-arg BASE_IMAGE="$BASE_IMAGE" \
  --build-arg CRAN_URL="$CRAN_URL" \
  --build-arg R_BIOC_VERSION="$BIOC_VERSION" \
  --tag "$sysdeps" .

echo ">> Installing the packages from config/packages-*.txt and writing renv.lock ..."
docker run --rm --platform "$PLATFORM" -v "$PWD":/project -w /project \
  "$sysdeps" Rscript scripts/bootstrap.R

echo ">> Writing uv.lock from pyproject.toml ..."
docker run --rm --platform "$PLATFORM" -v "$PWD":/project -w /project \
  -e UV_PYTHON_INSTALL_DIR=/tmp/uv-python \
  "ghcr.io/astral-sh/uv:${UV_VERSION}-bookworm-slim" uv lock

echo
echo "Done. Review and commit renv.lock and uv.lock, then build the image:"
echo "  scripts/build_image.sh   (or run the 'Build image' workflow on GitHub)"
