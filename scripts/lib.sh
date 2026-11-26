# shellcheck shell=bash
# shellcheck disable=SC2034  # variables are used by the scripts that source this file
# Shared settings for run.sh and scripts/*.sh. Source it from the repository root.

set -a
# shellcheck disable=SC1091
source project.env
set +a

CRAN_URL="https://p3m.dev/cran/__linux__/${UBUNTU_CODENAME}/${CRAN_DATE}"
IMAGE_REPO="ghcr.io/${OWNER}/${PROJECT}"
IMAGE="${IMAGE_REPO}@${IMAGE_DIGEST}"
PLATFORM="linux/amd64"

# Results must belong to a commit: refuse to run with uncommitted changes.
require_clean_git() {
  if ! git rev-parse --verify -q HEAD >/dev/null; then
    echo "No commit yet: commit the project first (git add -A && git commit)." >&2
    exit 1
  fi
  if ! git diff --quiet HEAD --; then
    echo "Uncommitted changes: commit first, so that every result belongs to a commit." >&2
    exit 1
  fi
}

require_image() {
  if [ -z "${IMAGE_DIGEST}" ]; then
    echo "IMAGE_DIGEST is empty in project.env: build the image first (README, step 5)." >&2
    exit 1
  fi
}

git_commit() {
  local c
  c="$(git rev-parse --short=12 HEAD 2>/dev/null || echo none)"
  if ! git diff --quiet HEAD -- 2>/dev/null; then c="${c}-dirty"; fi
  echo "$c"
}

# set_env_var KEY VALUE: rewrite one line of project.env in place.
set_env_var() {
  sed -i.bak "s|^$1=.*|$1=$2|" project.env
  rm -f project.env.bak
}
