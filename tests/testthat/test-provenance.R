test_that("write_provenance() records commit, image, RNG, frozen checksums and sessionInfo()", {
  dir <- withr::local_tempdir()
  frozen <- file.path(dir, "frozen")
  dir.create(frozen)
  file.create(file.path(frozen, ".gitkeep"))
  writeLines("x", file.path(frozen, "labels.csv"))
  md5 <- unname(tools::md5sum(file.path(frozen, "labels.csv")))
  withr::local_envvar(GIT_COMMIT = "0123456789ab", IMAGE_DIGEST = "ghcr.io/x/y@sha256:abc")

  out <- write_provenance("results/a.csv", "results/b.png",
                          file = file.path(dir, "PROVENANCE.txt"), frozen_dir = frozen)
  expect_identical(out, file.path(dir, "PROVENANCE.txt"))
  txt <- readLines(out)

  expect_true(any(grepl("^git: +0123456789ab$", txt)))
  expect_true(any(grepl("^image: +ghcr.io/x/y@sha256:abc$", txt)))
  expect_true(any(grepl(paste0("^RNG: +", paste(RNGkind(), collapse = ", "), "$"), txt)))
  expect_true(any(grepl(paste0("^frozen: +", md5, " labels.csv$"), txt)))
  expect_false(any(grepl(".gitkeep", txt, fixed = TRUE)))
  expect_true(any(grepl("^output: +results/a.csv$", txt)))
  expect_true(any(grepl("OMP_NUM_THREADS=", txt, fixed = TRUE)))
  expect_true(any(grepl("^R version ", txt)))          # sessionInfo()
  expect_true(any(grepl("attached base packages", txt, fixed = TRUE)))
})

test_that("write_provenance() says 'unknown' outside run.sh", {
  dir <- withr::local_tempdir()
  withr::local_envvar(GIT_COMMIT = NA, IMAGE_DIGEST = NA)
  txt <- readLines(write_provenance(file = file.path(dir, "P.txt"), frozen_dir = file.path(dir, "none")))
  expect_true(any(grepl("^git: +unknown$", txt)))
  expect_true(any(grepl("^image: +unknown$", txt)))
  expect_false(any(grepl("^frozen:", txt)))
})
