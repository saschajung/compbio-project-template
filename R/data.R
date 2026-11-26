# Loading data. Keep every input inside the project: data/raw (downloaded by
# scripts/download.sh) or data/resources (versioned snapshots).

# The worked example: SeuratObject's bundled pbmc_small (80 cells, 230 genes),
# rebuilt from its raw counts so that no earlier processing is carried over.
load_example_data <- function() {
  env <- new.env()
  utils::data("pbmc_small", package = "SeuratObject", envir = env)
  ex <- env$pbmc_small
  counts <- SeuratObject::LayerData(ex, assay = "RNA", layer = "counts")
  SeuratObject::CreateSeuratObject(counts = counts, meta.data = ex[[c("groups")]],
                                   project = "example")
}

# A 10x Cell Ranger output folder (barcodes.tsv.gz, features.tsv.gz,
# matrix.mtx.gz) inside data/raw.
load_10x <- function(dir, project = basename(dir), min_cells = 3) {
  counts <- Seurat::Read10X(dir)
  SeuratObject::CreateSeuratObject(counts = counts, project = project, min.cells = min_cells)
}
