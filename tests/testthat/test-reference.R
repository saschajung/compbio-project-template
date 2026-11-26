fake_ref <- function() {
  set.seed(1)
  cells <- paste0("cell", 1:12)
  pca <- matrix(rnorm(36), 12, 3, dimnames = list(cells, paste0("PC_", 1:3)))
  list(
    cells    = cells,
    pca      = pca,
    clusters = rep(c("0", "1", "2"), each = 4),
    labels   = rep(c("T", "B", "Mono"), each = 4),
    de       = data.frame(gene = c("g1", "g2", "g3"), logFC = c(2, -1.5, 0.1),
                          PValue = c(1e-5, 1e-3, 0.5), FDR = c(3e-5, 1.5e-3, 0.5),
                          significant = c(TRUE, TRUE, FALSE))
  )
}
compare <- function(new, ref) {
  compare_to_reference(new, ref, tol = test_params$test_tolerance, min_ari = test_params$test_min_ari)
}

test_that("an identical result passes and is reported as bit-identical", {
  ref <- fake_ref()
  expect_output(expect_true(compare(ref, ref)), "Bit-identical to the reference: TRUE")
})

test_that("sign-flipped PCA columns pass", {
  ref <- fake_ref(); new <- ref
  new$pca[, c(1, 3)] <- -new$pca[, c(1, 3)]
  expect_output(expect_true(compare(new, ref)), "Bit-identical to the reference: FALSE")
})

test_that("renumbered clusters pass", {
  ref <- fake_ref(); new <- ref
  new$clusters <- c("0" = "7", "1" = "3", "2" = "0")[ref$clusters]
  expect_output(expect_true(compare(new, ref)))
})

test_that("a perturbation within the tolerance passes", {
  ref <- fake_ref(); new <- ref
  new$pca <- new$pca * (1 + 1e-9)
  new$de$logFC <- new$de$logFC * (1 + 1e-9)
  expect_output(expect_true(compare(new, ref)), "Bit-identical to the reference: FALSE")
})

test_that("a perturbation larger than the tolerance fails", {
  ref <- fake_ref()
  new <- ref; new$pca <- new$pca + 1e-3
  expect_output(expect_error(compare(new, ref), "failed: pca"))
  new <- ref; new$de$logFC <- new$de$logFC * 1.01
  expect_output(expect_error(compare(new, ref), "failed: de_logfc"))
  new <- ref; new$de$significant[3] <- TRUE
  expect_output(expect_error(compare(new, ref), "failed: de_genes"))
  new <- ref; new$clusters[1:4] <- "1"
  expect_output(expect_error(compare(new, ref), "clusters"))
})

test_that("different cells fail", {
  ref <- fake_ref(); new <- ref
  new$cells[1] <- "other"
  expect_output(expect_error(compare(new, ref), "Different cells passed QC"))
})
