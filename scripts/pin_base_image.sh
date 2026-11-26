#!/usr/bin/env bash
# Pins BASE_IMAGE in project.env to its current digest (a tag can be rebuilt,
# a digest cannot). Run once when the project starts, then commit project.env.
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib.sh

case "$BASE_IMAGE" in
  *@sha256:*) echo "Already pinned: $BASE_IMAGE"; exit 0 ;;
esac

digest="$(docker buildx imagetools inspect "$BASE_IMAGE" | awk '/^Digest:/ {print $2; exit}')"
case "$digest" in
  sha256:*) ;;
  *) echo "Could not read the digest of $BASE_IMAGE" >&2; exit 1 ;;
esac

set_env_var BASE_IMAGE "${BASE_IMAGE}@${digest}"
echo "BASE_IMAGE=${BASE_IMAGE}@${digest}  (project.env updated; commit it)"
