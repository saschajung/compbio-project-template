# Frozen intermediates: outputs of the stages with random steps (embeddings,
# clusters, labels) are written once to data/frozen with checksums. Downstream
# analyses read them and never recompute them silently.

freeze <- function(obj, file, dir = "data/frozen") {
  dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  path <- file.path(dir, file)
  saveRDS(obj, path)
  update_md5sums(dir)
  path
}

update_md5sums <- function(dir = "data/frozen") {
  files <- sort(setdiff(list.files(dir), c("MD5SUMS", ".gitkeep")))
  md5 <- tools::md5sum(file.path(dir, files))
  writeLines(paste(unname(md5), files, sep = "  "), file.path(dir, "MD5SUMS"))
  invisible(file.path(dir, "MD5SUMS"))
}

# Stops if any frozen file differs from data/frozen/MD5SUMS; returns the paths.
check_frozen <- function(dir = "data/frozen") {
  sums <- file.path(dir, "MD5SUMS")
  if (!file.exists(sums)) stop("No ", sums, ": run ./run.sh process first (or download the frozen files).")
  ref <- utils::read.table(sums, col.names = c("md5", "file"), colClasses = "character")
  paths <- file.path(dir, ref$file)
  missing <- ref$file[!file.exists(paths)]
  if (length(missing)) stop("Frozen files missing: ", paste(missing, collapse = ", "))
  changed <- ref$file[unname(tools::md5sum(paths)) != ref$md5]
  if (length(changed)) stop("Frozen files changed since they were frozen: ", paste(changed, collapse = ", "))
  paths
}

read_frozen <- function(paths, file) {
  readRDS(paths[basename(paths) == file])
}
