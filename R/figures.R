# Figures. Each function writes one file and returns its path, so targets can
# track it with format = "file". Label positions are random too: seed them.

plot_umap <- function(obj, file, label_col = "cell_type", seed = 1) {
  emb <- Seurat::Embeddings(obj, "umap")[, 1:2]
  df <- data.frame(UMAP_1 = emb[, 1], UMAP_2 = emb[, 2],
                   label = obj[[label_col, drop = TRUE]])
  centers <- stats::aggregate(cbind(UMAP_1, UMAP_2) ~ label, data = df, FUN = stats::median)

  p <- ggplot2::ggplot(df, ggplot2::aes(UMAP_1, UMAP_2, colour = label)) +
    ggplot2::geom_point(size = 1.5) +
    ggrepel::geom_text_repel(data = centers, ggplot2::aes(label = label),
                             colour = "black", seed = seed) +
    ggplot2::theme_classic() +
    ggplot2::theme(legend.position = "none")

  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  ggplot2::ggsave(file, p, width = 5, height = 4, dpi = 300)
  file
}
