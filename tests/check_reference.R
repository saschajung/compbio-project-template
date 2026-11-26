# Reproducibility check: reruns the pipeline functions on the small fixture and
# compares with tests/reference.rds (made on the reference platform by
# ./run.sh reference). Run locally with ./run.sh test; GitHub runs it on every
# push (.github/workflows/check.yml).

suppressPackageStartupMessages(library(Seurat))
for (f in list.files("R", pattern = "[.]R$", full.names = TRUE)) source(f)
set_rng()

p <- read_params("config/params.yaml")
if (!file.exists("tests/reference.rds")) stop("No tests/reference.rds yet: run ./run.sh reference and commit it.")

ref <- readRDS("tests/reference.rds")
new <- run_reference_case(p, read_markers("config/markers.csv"))
compare_to_reference(new, ref, tol = p$test_tolerance, min_ari = p$test_min_ari)
cat("Reproducibility check passed.\n")
