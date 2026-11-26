#!/usr/bin/env bash
# Downloads the raw data into data/raw/ and verifies their checksums.
# Never point code at ~/Downloads or other places outside the project.
#
# Add one entry per file: "<url> <path inside data/raw>".
# First run: writes data/raw/SHA256SUMS (commit it).
# Later runs: verify every file against it and stop on any difference.
set -euo pipefail
cd "$(dirname "$0")/.."

FILES=(
  # "https://<server>/<path>/matrix.mtx.gz   sample1/matrix.mtx.gz"
  # "https://<server>/<path>/features.tsv.gz sample1/features.tsv.gz"
  # "https://<server>/<path>/barcodes.tsv.gz sample1/barcodes.tsv.gz"
)

mkdir -p data/raw
for entry in ${FILES[@]+"${FILES[@]}"}; do
  url="${entry%% *}"
  name="$(echo "${entry#* }" | xargs)"
  mkdir -p "data/raw/$(dirname "$name")"
  if [ ! -f "data/raw/$name" ]; then
    echo "Downloading $name"
    # Download to .part and rename on success, so an interrupted download is
    # retried next time instead of being checksummed as if it were complete.
    curl -fL --retry 3 -o "data/raw/$name.part" "$url"
    mv "data/raw/$name.part" "data/raw/$name"
  fi
done

cd data/raw
if [ -f SHA256SUMS ]; then
  shasum -a 256 -c SHA256SUMS
else
  files="$(find . -type f ! -name SHA256SUMS ! -name .gitkeep ! -name "*.part" | sort)"
  if [ -z "$files" ]; then echo "No files in data/raw yet: add entries to FILES."; exit 0; fi
  # shellcheck disable=SC2086
  shasum -a 256 $files > SHA256SUMS
  echo "Wrote data/raw/SHA256SUMS: commit it."
fi
