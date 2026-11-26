# Level 3: conclusions must not depend on the seed.

# Pairwise adjusted Rand index between clusterings with different seeds
# (on the frozen kNN graph).
seed_sweep_clusters <- function(obj, seeds, resolution) {
  cl <- lapply(seeds, function(s) {
    Seurat::FindClusters(obj, resolution = resolution, random.seed = s,
                         verbose = FALSE)$seurat_clusters
  })
  pairs <- utils::combn(seq_along(seeds), 2)
  apply(pairs, 2, function(p) mclust::adjustedRandIndex(cl[[p[1]]], cl[[p[2]]]))
}

# Redraw the random pseudo-replicates with each seed; report which genes are
# significant with every seed and how often each gene is significant.
seed_sweep_de <- function(obj, seeds, ...) {
  sig <- lapply(seeds, function(s) {
    tab <- pseudobulk_de(obj, seed = s, ...)
    tab$gene[tab$significant]
  })
  all_genes <- sort(unique(unlist(sig)))
  freq <- vapply(all_genes, function(g) sum(vapply(sig, function(x) g %in% x, logical(1))), numeric(1))
  list(stable = Reduce(intersect, sig), frequency = freq, n_seeds = length(seeds))
}

write_robustness <- function(ari, de, file) {
  lines <- c(
    sprintf("Clusters: pairwise ARI across seeds, median %.3f (range %.3f-%.3f, %d pairs)",
            stats::median(ari), min(ari), max(ari), length(ari)),
    sprintf("DE: %d genes significant with all %d seeds: %s",
            length(de$stable), de$n_seeds, paste(de$stable, collapse = ", ")),
    sprintf("DE: %d genes significant with at least one seed", length(de$frequency))
  )
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  writeLines(lines, file)
  file
}
