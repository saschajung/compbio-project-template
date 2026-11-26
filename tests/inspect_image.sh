#!/usr/bin/env bash
# Checks that the project image is what project.env, renv.lock and uv.lock say.
#   tests/inspect_image.sh                         the image in project.env
#   IMAGE_OVERRIDE=local/<p>:<tag> tests/inspect_image.sh   a local test build
# Exits non-zero if any check fails.
# shellcheck disable=SC2016  # R code is single-quoted on purpose
set -euo pipefail
cd "$(dirname "$0")/.."
source scripts/lib.sh
require_image

fails=0
pass() { echo "PASS  $1"; }
fail() { echo "FAIL  $1" >&2; fails=$((fails + 1)); }
# check NAME EXPECTED ACTUAL
check() {
  if [ "$2" = "$3" ]; then pass "$1: $3"; else fail "$1: expected '$2', got '$3'"; fi
}
in_image() {
  docker run --rm --platform "$PLATFORM" -v "$PWD":/project:ro -w /project "$IMAGE" "$@"
}
rscript() { in_image Rscript --no-init-file -e "$1" 2>&1 | tail -n 1; }

echo "Image: $IMAGE"

# R, Bioconductor, CRAN snapshot ------------------------------------------
r_expected="${BASE_IMAGE%%@*}"; r_expected="${r_expected##*:}"
check "R version" "$r_expected" "$(rscript 'cat(as.character(getRversion()))')"
check "Bioconductor" "$BIOC_VERSION" "$(rscript 'cat(as.character(BiocManager::version()))')"
check "CRAN repository" "$CRAN_URL" "$(rscript 'cat(getOption("repos")[["CRAN"]])')"

# Every package of renv.lock installed at the locked version ---------------
out="$(rscript '
lock <- renv::lockfile_read("renv.lock")$Packages
ip <- installed.packages()
ip <- ip[!duplicated(ip[, "Package"]), , drop = FALSE]   # the copy that loads first
have <- setNames(ip[, "Version"], ip[, "Package"])
want <- vapply(lock, function(p) p$Version, "")
bad <- names(want)[is.na(have[names(want)]) | have[names(want)] != want]
cat(if (length(bad)) paste("mismatch:", paste0(bad, " ", want[bad], "!=", have[bad], collapse = "; "))
    else sprintf("all %d packages at the locked version", length(want)))')"
case "$out" in all*) pass "renv.lock: $out" ;; *) fail "renv.lock: $out" ;; esac

# BLAS --------------------------------------------------------------------
blas="$(rscript 'cat(sessionInfo()$BLAS)')"
case "$blas" in *openblas*) pass "BLAS: $blas" ;; *) fail "BLAS is not OpenBLAS: $blas" ;; esac

# Locale, time zone, threads: Docker ENV and Renviron.site (RStudio) -------
expected_env="LANG=en_US.UTF-8 LC_ALL=en_US.UTF-8 TZ=UTC OMP_NUM_THREADS=1 OPENBLAS_NUM_THREADS=1"
show_env='v <- Sys.getenv(c("LANG","LC_ALL","TZ","OMP_NUM_THREADS","OPENBLAS_NUM_THREADS")); cat(paste(names(v), v, sep = "=", collapse = " "))'
check "environment (docker run)" "$expected_env" "$(rscript "$show_env")"
# With an empty environment, R gets these values only from Renviron.site.
check "environment (Renviron.site only)" "$expected_env" \
  "$(in_image env -i PATH=/usr/local/bin:/usr/bin:/bin Rscript --no-init-file -e "$show_env" 2>&1 | tail -n 1)"
# A deliberate override of the threads must reach R (OpenBLAS uses it anyway).
check "thread override visible to R" "4 4" \
  "$(docker run --rm --platform "$PLATFORM" -e OMP_NUM_THREADS=4 -e OPENBLAS_NUM_THREADS=4 "$IMAGE" \
     Rscript --no-init-file -e 'cat(Sys.getenv(c("OMP_NUM_THREADS","OPENBLAS_NUM_THREADS")))' 2>&1 | tail -n 1)"
check "collation" '"a" "A" "b" "B"' "$(rscript 'cat(dQuote(sort(c("b","A","a","B")), FALSE))')"

# Python --------------------------------------------------------------------
py_expected="$(tr -d '[:space:]' < .python-version)"
py="$(in_image python --version 2>&1)"
case "$py" in "Python ${py_expected}."*) pass "python: $py" ;; *) fail "python: expected ${py_expected}.x, got '$py'" ;; esac
check "python location" "/opt/py/.venv/bin/python" "$(in_image sh -c 'command -v python')"

# As an unprivileged user without a home (like Apptainer) -------------------
asuser="$(docker run --rm --platform "$PLATFORM" --user 12345:12345 -e HOME=/tmp "$IMAGE" \
  sh -c 'Rscript -e "suppressPackageStartupMessages({library(Seurat); library(edgeR)}); cat(\"R ok\n\")" && python -c "import sys; print(\"python ok\", sys.prefix)"' 2>&1 | tail -n 2 | tr '\n' ' ')"
case "$asuser" in *"R ok"*"python ok /opt/py/.venv"*) pass "non-root user: $asuser" ;; *) fail "non-root user: $asuser" ;; esac

# Build context (.dockerignore) ---------------------------------------------
ctx="$(printf 'FROM alpine\nCOPY . /ctx\nRUN du -sk /ctx | cut -f1 && cd /ctx && find . -type f | sort | tr "\\n" " "\n' \
  | docker build --platform "$PLATFORM" --no-cache --progress=plain -f - . 2>&1 \
  | sed -n 's/^#[0-9]* [0-9.]* //p' | grep -v -e '^\[' -e DONE -e '^RUN' | tail -n 2 | tr '\n' ' ')"
kb="${ctx%% *}"
if [ -n "$kb" ] && [ "$kb" -lt 1024 ] 2>/dev/null; then pass "build context: ${ctx}(KB, files)"; else fail "build context too large or unreadable: $ctx"; fi

# Size ----------------------------------------------------------------------
size="$(docker image inspect --format '{{.Size}}' "$IMAGE")"
echo "INFO  image size: $((size / 1000000)) MB"

echo
if [ "$fails" -gt 0 ]; then echo "$fails check(s) failed." >&2; exit 1; fi
echo "All checks passed."
