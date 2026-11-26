# Cell-type labels by content (marker scores), never by cluster number.
# Re-clustering renumbers clusters; a map keyed by cluster number then assigns
# wrong labels without any error. Marker sets live in config/markers.csv.

label_by_score <- function(obj, markers, cluster_col = "seurat_clusters",
                           ctrl = 100, seed = 1, min_genes = 2, label_col = "cell_type") {
  sets <- split(markers$gene, markers$cell_type)
  sets <- lapply(sets, intersect, rownames(obj))
  dropped <- names(sets)[lengths(sets) < min_genes]
  if (length(dropped)) message("Too few marker genes in the data, skipped: ", paste(dropped, collapse = ", "))
  sets <- sets[lengths(sets) >= min_genes]
  if (!length(sets)) stop("No marker set has at least ", min_genes, " genes in the data.")

  obj <- Seurat::AddModuleScore(obj, features = sets, name = "score_", ctrl = ctrl, seed = seed)
  score_cols <- paste0("score_", seq_along(sets))
  scores <- as.matrix(obj[[score_cols]])
  colnames(scores) <- names(sets)

  cl <- droplevels(as.factor(obj[[cluster_col, drop = TRUE]]))
  means <- do.call(rbind, lapply(split(seq_len(nrow(scores)), cl),
                                 function(i) colMeans(scores[i, , drop = FALSE])))
  best <- colnames(means)[max.col(means, ties.method = "first")]
  names(best) <- rownames(means)

  obj[[label_col]] <- unname(best[as.character(cl)])
  for (j in seq_along(sets)) obj[[paste0("score_", names(sets)[j])]] <- scores[, j]
  for (s in score_cols) obj[[s]] <- NULL
  message("Cluster labels: ", paste(names(best), best, sep = "=", collapse = ", "))
  obj
}
