# Settings shared by all pipelines and scripts.

# Name the random number generator explicitly. These are R's current defaults;
# writing them out protects results against changes of defaults between R
# versions (R 3.6.0 changed how sample() draws, for example).
set_rng <- function() {
  RNGkind(kind = "Mersenne-Twister", normal.kind = "Inversion", sample.kind = "Rejection")
  invisible(RNGkind())
}

read_params <- function(file = "config/params.yaml") {
  yaml::read_yaml(file)
}

read_markers <- function(file = "config/markers.csv") {
  m <- utils::read.csv(file, stringsAsFactors = FALSE, comment.char = "#", strip.white = TRUE)
  stopifnot(all(c("cell_type", "gene") %in% names(m)))
  m
}

# Write a data frame and return the path (for targets with format = "file").
write_table <- function(x, file) {
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  utils::write.csv(x, file, row.names = FALSE)
  file
}
