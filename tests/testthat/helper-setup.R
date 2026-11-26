# Loaded once by testthat before the tests (./run.sh unit). testthat runs the
# tests from tests/testthat, so the project root is two levels up.
suppressPackageStartupMessages(library(Seurat))

project_root <- normalizePath(file.path("..", ".."))
for (f in list.files(file.path(project_root, "R"), pattern = "[.]R$", full.names = TRUE)) source(f)
set_rng()

test_params  <- read_params(file.path(project_root, "config", "params.yaml"))
test_markers <- read_markers(file.path(project_root, "config", "markers.csv"))

# The example object after QC and embedding, computed once and reused.
.cache <- new.env()
example_embedded <- function() {
  if (is.null(.cache$embedded)) {
    obj <- suppressMessages(run_qc(load_example_data(), nmads = test_params$qc_nmads))
    .cache$embedded <- suppressWarnings(normalize_and_embed(obj, test_params))
  }
  .cache$embedded
}
example_annotated <- function() {
  if (is.null(.cache$annotated)) {
    .cache$annotated <- suppressMessages(label_by_score(
      example_embedded(), test_markers, ctrl = test_params$module_ctrl, seed = test_params$module_seed))
  }
  .cache$annotated
}
