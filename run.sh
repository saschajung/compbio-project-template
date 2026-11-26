#!/usr/bin/env bash
# Runs everything inside the project image, the same way on every machine.
#
#   ./run.sh               analysis pipeline (reads data/frozen)
#   ./run.sh process       processing stage with random steps (writes data/frozen)
#   ./run.sh test          reproducibility check against tests/reference.rds
#   ./run.sh unit          unit tests of the functions in R/ (tests/testthat)
#   ./run.sh reference     (re)create tests/reference.rds on the reference platform
#   ./run.sh rstudio       RStudio in the browser, inside the image
#   ./run.sh <command>     any command in the image, e.g. ./run.sh bash, ./run.sh R
set -euo pipefail
cd "$(dirname "$0")"
source scripts/lib.sh
require_image

# A terminal only when there is one (not in CI, cron or pipes). Without one,
# commands still get stdin, e.g. ./run.sh R --no-echo < script.R
TTY=""
STDIN="-i"
if [ -t 0 ] && [ -t 1 ]; then TTY="-it"; STDIN=""; fi

docker_run() {
  local user=""
  # On Linux hosts, write files as you rather than as root.
  if [ "$(uname -s)" = "Linux" ]; then user="--user $(id -u):$(id -g) -e HOME=/tmp"; fi
  # shellcheck disable=SC2086
  docker run --rm $TTY $STDIN $user --platform "$PLATFORM" \
    -v "$PWD":/project -w /project \
    -e IMAGE_DIGEST="$IMAGE" -e GIT_COMMIT="$(git_commit)" \
    "$IMAGE" "$@"
}

tar_make() {
  docker_run Rscript -e "targets::tar_make(script = 'pipelines/$1.R', store = '_targets/$1')"
}

case "${1:-analysis}" in
  analysis)
    require_clean_git
    tar_make analysis
    ;;
  process)
    require_clean_git
    tar_make process
    echo "Frozen outputs written to data/frozen/. Commit data/frozen/MD5SUMS."
    ;;
  test)
    docker_run Rscript tests/check_reference.R
    ;;
  unit)
    docker_run Rscript -e "testthat::test_dir('tests/testthat', stop_on_failure = TRUE)"
    ;;
  reference)
    require_clean_git
    docker_run Rscript scripts/make_reference.R
    echo "Commit tests/reference.rds and tests/reference_platform.txt."
    ;;
  rstudio)
    pw="$(LC_ALL=C tr -dc 'a-z0-9' </dev/urandom | head -c 16 || true)"
    ids=""
    if [ "$(uname -s)" = "Linux" ]; then ids="-e USERID=$(id -u) -e GROUPID=$(id -g)"; fi
    echo "RStudio: http://localhost:8787   user: rstudio   password: $pw   (Ctrl-C stops it)"
    echo "The project is in ~/project inside RStudio."
    # shellcheck disable=SC2086
    docker run --rm $TTY --platform "$PLATFORM" -p 127.0.0.1:8787:8787 \
      -e PASSWORD="$pw" $ids -e IMAGE_DIGEST="$IMAGE" \
      -v "$PWD":/home/rstudio/project "$IMAGE"
    ;;
  *)
    docker_run "$@"
    ;;
esac
