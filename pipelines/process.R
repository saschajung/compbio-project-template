# Stage 1: processing with random steps (QC, normalisation, PCA, clustering,
# UMAP, labels). Run it once on the reference platform: ./run.sh process
# Its output is frozen in data/frozen/ (with MD5SUMS) and archived on Zenodo.
# Every later analysis starts from the frozen file (pipelines/analysis.R).

library(targets)
tar_source("R")
set_rng()
tar_option_set(seed = read_params()$seed, packages = c("Seurat", "SeuratObject"))

list(
  tar_target(params_file, "config/params.yaml", format = "file"),
  tar_target(markers_file, "config/markers.csv", format = "file"),
  tar_target(params, read_params(params_file)),
  tar_target(markers, read_markers(markers_file)),

  # Replace by load_10x("data/raw/<sample>") for real data.
  tar_target(raw, load_example_data()),

  tar_target(filtered, run_qc(raw, nmads = params$qc_nmads)),
  tar_target(embedded, normalize_and_embed(filtered, params)),
  tar_target(annotated, label_by_score(embedded, markers, ctrl = params$module_ctrl,
                                       seed = params$module_seed)),
  tar_target(cluster_labels, write_table(
    data.frame(cell = colnames(annotated), cluster = annotated$seurat_clusters,
               cell_type = annotated$cell_type),
    "data/frozen/labels.csv"), format = "file"),
  # Written after labels.csv, so that MD5SUMS covers both files.
  tar_target(frozen, c(cluster_labels, freeze(annotated, "example_annotated.rds")), format = "file")
)
