# Pseudobulk differential expression (edgeR quasi-likelihood F-test) between
# two groups of cells, e.g. two cell types or one cell type in two conditions.
# Cells of each group are assigned at random to pseudo-replicates; the seed is
# an argument, so the robustness check can redraw them (R/robustness.R).

pseudobulk_de <- function(obj, group_col, compare, n_reps = 3, seed = 1234,
                          min_logfc = 0.5, max_fdr = 0.05) {
  stopifnot(length(compare) == 2)
  grp_all <- as.character(obj[[group_col, drop = TRUE]])
  keep <- grp_all %in% compare
  if (any(!compare %in% grp_all)) stop("Not found in ", group_col, ": ", paste(setdiff(compare, grp_all), collapse = ", "))
  counts <- SeuratObject::LayerData(obj, assay = "RNA", layer = "counts")[, keep, drop = FALSE]
  grp <- grp_all[keep]

  set.seed(seed)
  rep_id <- stats::ave(seq_along(grp), grp,
                       FUN = function(i) sample(rep_len(seq_len(n_reps), length(i))))
  sample_id <- paste(grp, rep_id, sep = "_")
  pb <- t(rowsum(t(as.matrix(counts)), sample_id))

  # logFC > 0: higher in compare[2] than in compare[1]
  group <- factor(sub("_[0-9]+$", "", colnames(pb)), levels = compare)
  y <- edgeR::DGEList(pb, group = group)
  y <- y[edgeR::filterByExpr(y, group = group), , keep.lib.sizes = FALSE]
  y <- edgeR::normLibSizes(y)   # TMM; called calcNormFactors before edgeR 4
  design <- stats::model.matrix(~ group)
  y <- edgeR::estimateDisp(y, design)
  fit <- edgeR::glmQLFit(y, design)
  res <- edgeR::glmQLFTest(fit, coef = 2)

  tab <- edgeR::topTags(res, n = Inf, sort.by = "none")$table
  tab <- data.frame(gene = rownames(tab), tab, row.names = NULL)
  tab$significant <- abs(tab$logFC) > min_logfc & tab$FDR <= max_fdr
  tab[order(tab$PValue, tab$gene), ]
}
