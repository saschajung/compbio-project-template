test_that("read_params() reads the shipped params.yaml", {
  p <- test_params
  expect_type(p, "list")
  required <- c("seed", "qc_nmads", "n_hvg", "npcs", "ndims", "k_param", "resolution",
                "umap_neighbors", "seed_pca", "seed_cluster", "seed_umap", "module_ctrl",
                "module_seed", "de_group", "de_compare", "de_pseudo_reps", "de_seed",
                "de_min_logfc", "de_max_fdr", "repel_seed", "sweep_seeds",
                "test_tolerance", "test_min_ari")
  expect_true(all(required %in% names(p)), info = paste(setdiff(required, names(p)), collapse = ", "))
  expect_length(p$de_compare, 2)
  expect_type(p$test_tolerance, "double")
  expect_equal(p$test_tolerance, 1e-6)
  expect_true(p$ndims <= p$npcs)
  expect_identical(anyDuplicated(p$sweep_seeds), 0L)
})

test_that("read_markers() reads the shipped markers.csv", {
  m <- test_markers
  expect_named(m, c("cell_type", "gene"))
  expect_gt(nrow(m), 0)
  expect_false(any(grepl("^#", m$cell_type)))
  expect_false(any(m$gene != trimws(m$gene)))
  expect_identical(anyDuplicated(m), 0L)
  expect_true(all(test_params$de_compare %in% m$cell_type))
})

test_that("read_markers() rejects a file without the required columns", {
  f <- withr::local_tempfile(fileext = ".csv")
  writeLines(c("type,symbol", "T,CD3E"), f)
  expect_error(read_markers(f))
})

test_that("set_rng() names the RNG explicitly", {
  withr::local_seed(1)
  expect_identical(set_rng(), c("Mersenne-Twister", "Inversion", "Rejection"))
})
