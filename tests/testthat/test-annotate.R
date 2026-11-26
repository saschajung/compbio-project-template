label <- function(obj, markers = test_markers) {
  suppressMessages(label_by_score(obj, markers, ctrl = test_params$module_ctrl,
                                  seed = test_params$module_seed))
}

test_that("labels do not depend on how clusters are numbered", {
  obj <- example_embedded()
  ref <- label(obj)$cell_type

  cl <- obj$seurat_clusters
  set.seed(99)
  for (i in 1:5) {
    lev <- levels(cl)
    perm <- sample(lev)
    while (identical(perm, lev)) perm <- sample(lev)
    renumbered <- obj
    renumbered$seurat_clusters <- factor(perm[as.integer(cl)], levels = sample(lev))
    expect_false(identical(as.character(renumbered$seurat_clusters), as.character(cl)))
    expect_identical(label(renumbered)$cell_type, ref)
  }

  # Cluster names that are not numbers at all
  renamed <- obj
  renamed$seurat_clusters <- factor(paste0("c", as.character(cl)))
  expect_identical(label(renamed)$cell_type, ref)
})

test_that("every cell of a cluster gets the same label, from the marker sets", {
  obj <- example_annotated()
  per_cluster <- tapply(obj$cell_type, obj$seurat_clusters, function(x) length(unique(x)))
  expect_true(all(per_cluster == 1))
  expect_true(all(obj$cell_type %in% test_markers$cell_type))
  # One score column per usable marker set, named by cell type; the
  # temporary numbered columns from AddModuleScore() are removed.
  score_cols <- grep("^score_", colnames(obj[[]]), value = TRUE)
  expect_true(all(sub("^score_", "", score_cols) %in% test_markers$cell_type))
  expect_true(paste0("score_", unique(obj$cell_type)) %in% score_cols |> all())
  expect_false(any(grepl("^score_[0-9]+$", score_cols)))
})

test_that("marker sets with too few genes in the data are skipped", {
  m <- rbind(test_markers,
             data.frame(cell_type = "Fake", gene = c("NOT_A_GENE_1", "NOT_A_GENE_2", "CD3E")))
  expect_message(
    out <- label_by_score(example_embedded(), m, ctrl = test_params$module_ctrl,
                          seed = test_params$module_seed),
    "skipped: Fake")
  expect_false("Fake" %in% out$cell_type)
  expect_false("score_Fake" %in% colnames(out[[]]))
  expect_identical(out$cell_type, example_annotated()$cell_type)
})

test_that("label_by_score() fails when no marker set is usable", {
  m <- data.frame(cell_type = c("A", "A", "B"), gene = c("NOPE1", "NOPE2", "CD3E"))
  expect_error(suppressMessages(label_by_score(example_embedded(), m, ctrl = 5)),
               "No marker set has at least 2 genes")
})
