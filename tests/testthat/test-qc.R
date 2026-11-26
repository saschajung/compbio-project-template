test_that("is_outlier() returns no outliers when the MAD is zero", {
  x <- c(5, 5, 5, 5, 5, 100)
  expect_identical(is_outlier(x, 3), rep(FALSE, 6))
  expect_identical(is_outlier(x, 3, "higher"), rep(FALSE, 6))
})

test_that("is_outlier() respects the three types", {
  # median 10, MAD = 1.4826 * 1; threshold 3 MADs = 4.45
  x <- c(10, 11, 9, 10, 12, 8, 10, 50, -30)
  expect_identical(which(is_outlier(x, 3, "both")), c(8L, 9L))
  expect_identical(which(is_outlier(x, 3, "lower")), 9L)
  expect_identical(which(is_outlier(x, 3, "higher")), 8L)
  expect_identical(is_outlier(x, 3), is_outlier(x, 3, "both"))
  expect_error(is_outlier(x, 3, "sideways"))
})

test_that("is_outlier() uses the threshold strictly", {
  x <- c(10, 11, 9, 10, 12, 8, 10, 50, -30)
  expect_false(any(is_outlier(x, 100)))
  expect_true(sum(is_outlier(x, 1)) > 2)
})
