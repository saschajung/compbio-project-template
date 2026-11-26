# Quality control with data-driven (MAD-based) thresholds.

is_outlier <- function(x, nmads, type = c("both", "lower", "higher")) {
  type <- match.arg(type)
  med <- stats::median(x)
  dev <- stats::mad(x)
  if (dev == 0) return(rep(FALSE, length(x)))
  switch(type,
         both   = abs(x - med) > nmads * dev,
         lower  = x < med - nmads * dev,
         higher = x > med + nmads * dev)
}

run_qc <- function(obj, nmads = 3, mito_pattern = "^MT-") {
  obj[["percent.mt"]] <- Seurat::PercentageFeatureSet(obj, pattern = mito_pattern)
  md <- obj[[]]
  drop <- is_outlier(log10(md$nFeature_RNA), nmads, "both") |
          is_outlier(log10(md$nCount_RNA), nmads, "higher") |
          is_outlier(md$percent.mt, nmads, "higher")
  message(sprintf("QC: keeping %d of %d cells", sum(!drop), length(drop)))
  subset(obj, cells = colnames(obj)[!drop])
}
