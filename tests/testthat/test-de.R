de <- function(compare = test_params$de_compare, seed = test_params$de_seed) {
  pseudobulk_de(example_annotated(), group_col = test_params$de_group, compare = compare,
                n_reps = test_params$de_pseudo_reps, seed = seed,
                min_logfc = test_params$de_min_logfc, max_fdr = test_params$de_max_fdr)
}

test_that("the same seed gives identical results", {
  expect_identical(de(seed = 1234), de(seed = 1234))
})

test_that("another seed reassigns the pseudo-replicates", {
  a <- de(seed = 1234)
  b <- de(seed = 7)
  b <- b[match(a$gene, b$gene), ]
  # Group totals are the same, so the replicate split is what moved:
  # dispersions and therefore p-values change.
  expect_false(isTRUE(all.equal(a$PValue, b$PValue)))
})

test_that("groups that are not in the data are rejected", {
  expect_error(de(compare = c("T/NK cell", "Unicorn")), "Not found in cell_type: Unicorn")
  expect_error(de(compare = c("T/NK cell")))
})

test_that("the sign of logFC follows the order of compare", {
  fwd <- de(compare = c("T/NK cell", "B cell"))
  rev <- de(compare = c("B cell", "T/NK cell"))
  rev <- rev[match(fwd$gene, rev$gene), ]
  expect_identical(rev$gene, fwd$gene)
  expect_equal(rev$logFC, -fwd$logFC, tolerance = 1e-6)

  # logFC > 0 means higher in the second group: B-cell markers are positive.
  b_markers <- intersect(c("MS4A1", "CD79A", "CD79B"), fwd$gene)
  expect_gt(length(b_markers), 0)
  expect_true(all(fwd$logFC[fwd$gene %in% b_markers] > 0))
})

test_that("the table is complete and ordered", {
  tab <- de()
  expect_named(tab, c("gene", "logFC", "logCPM", "F", "PValue", "FDR", "significant"))
  expect_false(is.unsorted(tab$PValue))
  expect_identical(tab$significant, abs(tab$logFC) > test_params$de_min_logfc &
                                      tab$FDR <= test_params$de_max_fdr)
})
