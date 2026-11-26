# Normalisation, dimensionality reduction and clustering.
# Every random step gets its seed from config/params.yaml, written out
# explicitly: Seurat functions set their own seed and ignore set.seed().

normalize_and_embed <- function(obj, p) {
  options(Seurat.warn.umap.uwot = FALSE)  # we choose uwot explicitly below
  obj <- Seurat::NormalizeData(obj, verbose = FALSE)
  obj <- Seurat::FindVariableFeatures(obj, nfeatures = p$n_hvg, verbose = FALSE)
  obj <- Seurat::ScaleData(obj, verbose = FALSE)
  obj <- Seurat::RunPCA(obj, npcs = p$npcs, seed.use = p$seed_pca, verbose = FALSE)
  dims <- seq_len(p$ndims)
  # Cluster on the kNN graph of the PCA, never on 2-D UMAP coordinates:
  # UMAP amplifies last-digit differences between machines.
  obj <- Seurat::FindNeighbors(obj, dims = dims, k.param = p$k_param, verbose = FALSE)
  obj <- Seurat::FindClusters(obj, resolution = p$resolution,
                              random.seed = p$seed_cluster, verbose = FALSE)
  # UMAP is for display only. uwot repeats a UMAP from a seed only with a
  # single-threaded optimiser (its default): never set fast_sgd / n_sgd_threads.
  obj <- Seurat::RunUMAP(obj, dims = dims, n.neighbors = p$umap_neighbors,
                         umap.method = "uwot", metric = "cosine",
                         seed.use = p$seed_umap, verbose = FALSE)
  obj
}
