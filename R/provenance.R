# Where did a result come from? Written next to the results by the last target.
# GIT_COMMIT and IMAGE_DIGEST are passed in by run.sh.

write_provenance <- function(..., file = "results/PROVENANCE.txt", frozen_dir = "data/frozen") {
  frozen <- setdiff(list.files(frozen_dir, full.names = TRUE), file.path(frozen_dir, ".gitkeep"))
  md5 <- if (length(frozen)) tools::md5sum(frozen) else character()
  outputs <- unlist(list(...), use.names = FALSE)
  env <- Sys.getenv(c("OMP_NUM_THREADS", "OPENBLAS_NUM_THREADS", "LANG", "TZ"))
  lines <- c(
    paste("date:     ", format(Sys.time(), tz = "UTC", usetz = TRUE)),
    paste("git:      ", Sys.getenv("GIT_COMMIT", "unknown")),
    paste("image:    ", Sys.getenv("IMAGE_DIGEST", "unknown")),
    paste("platform: ", R.version$platform),
    paste("env:      ", paste(names(env), env, sep = "=", collapse = " ")),
    paste("RNG:      ", paste(RNGkind(), collapse = ", ")),
    if (length(md5)) paste("frozen:   ", unname(md5), basename(names(md5))),
    if (length(outputs)) paste("output:   ", outputs),
    "",
    utils::capture.output(utils::sessionInfo())
  )
  dir.create(dirname(file), recursive = TRUE, showWarnings = FALSE)
  writeLines(lines, file)
  file
}
