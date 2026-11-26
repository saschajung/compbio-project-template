# The reference case for the automatic check (tests/check_reference.R): the
# same functions as the pipelines, run end to end on a small fixture.
# Replace load_example_data() by a small, committed subsample of your own data.

run_reference_case <- function(p, markers) {
  obj <- load_example_data()
  obj <- run_qc(obj, nmads = p$qc_nmads)
  obj <- normalize_and_embed(obj, p)
  obj <- label_by_score(obj, markers, ctrl = p$module_ctrl, seed = p$module_seed)
  de <- pseudobulk_de(obj, group_col = p$de_group, compare = p$de_compare,
                      n_reps = p$de_pseudo_reps, seed = p$de_seed,
                      min_logfc = p$de_min_logfc, max_fdr = p$de_max_fdr)
  list(
    cells    = colnames(obj),
    pca      = Seurat::Embeddings(obj, "pca"),
    clusters = as.character(obj$seurat_clusters),
    labels   = as.character(obj$cell_type),
    de       = de[, c("gene", "logFC", "PValue", "FDR", "significant")]
  )
}

# Level 1: bit-identical. Level 2: equal within tolerance (PCA up to sign,
# clusters up to renumbering). Fails with a list of what moved.
compare_to_reference <- function(new, ref, tol = 1e-6, min_ari = 0.95) {
  cat("Bit-identical to the reference:", identical(new, ref), "\n")
  if (!identical(new$cells, ref$cells)) stop("Different cells passed QC: results are not comparable.")

  de_new <- new$de[match(ref$de$gene, new$de$gene), ]
  checks <- c(
    pca       = isTRUE(all.equal(abs(unname(new$pca)), abs(unname(ref$pca)), tolerance = tol)),
    clusters  = mclust::adjustedRandIndex(new$clusters, ref$clusters) >= min_ari,
    labels    = mean(new$labels == ref$labels) >= min_ari,
    de_genes  = setequal(new$de$gene[new$de$significant], ref$de$gene[ref$de$significant]),
    de_logfc  = !anyNA(de_new$gene) && isTRUE(all.equal(de_new$logFC, ref$de$logFC, tolerance = tol))
  )
  print(checks)
  if (!all(checks)) stop("Reproducibility check failed: ", paste(names(checks)[!checks], collapse = ", "))
  invisible(TRUE)
}
