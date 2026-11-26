make_frozen_dir <- function() {
  dir <- withr::local_tempdir(.local_envir = parent.frame())
  file.create(file.path(dir, ".gitkeep"))
  writeLines(c("cell,cluster", "a,1"), file.path(dir, "labels.csv"))
  freeze(list(x = 1:3, y = "a"), "obj.rds", dir = dir)
  dir
}

test_that("freeze() round-trips and MD5SUMS covers every frozen file", {
  dir <- make_frozen_dir()
  sums <- read.table(file.path(dir, "MD5SUMS"), col.names = c("md5", "file"), colClasses = "character")
  expect_setequal(sums$file, c("labels.csv", "obj.rds"))
  expect_setequal(sums$file, setdiff(list.files(dir), "MD5SUMS"))  # list.files skips .gitkeep
  expect_identical(unname(tools::md5sum(file.path(dir, sums$file))), sums$md5)

  paths <- check_frozen(dir)
  expect_setequal(basename(paths), c("labels.csv", "obj.rds"))
  expect_identical(read_frozen(paths, "obj.rds"), list(x = 1:3, y = "a"))
})

test_that("update_md5sums() picks up files added later", {
  dir <- make_frozen_dir()
  writeLines("new", file.path(dir, "extra.txt"))
  expect_error(check_frozen(dir), NA)  # not yet listed, so not checked
  update_md5sums(dir)
  expect_setequal(basename(check_frozen(dir)), c("extra.txt", "labels.csv", "obj.rds"))
})

test_that("check_frozen() stops on a tampered file", {
  dir <- make_frozen_dir()
  cat("b,2\n", file = file.path(dir, "labels.csv"), append = TRUE)
  expect_error(check_frozen(dir), "changed since they were frozen: labels.csv")
})

test_that("check_frozen() stops on a missing file", {
  dir <- make_frozen_dir()
  file.remove(file.path(dir, "obj.rds"))
  expect_error(check_frozen(dir), "missing: obj.rds")
})

test_that("check_frozen() stops without MD5SUMS", {
  dir <- withr::local_tempdir()
  expect_error(check_frozen(dir), "run ./run.sh process first")
})
