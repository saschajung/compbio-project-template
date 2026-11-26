# Creates tests/reference.rds on the reference platform (inside the project
# image): ./run.sh reference. Redo it only after a deliberate change of code,
# parameters or environment, and say so in the commit message.

suppressPackageStartupMessages(library(Seurat))
for (f in list.files("R", pattern = "[.]R$", full.names = TRUE)) source(f)
set_rng()

p <- read_params("config/params.yaml")
ref <- run_reference_case(p, read_markers("config/markers.csv"))
saveRDS(ref, "tests/reference.rds")

writeLines(c(
  paste("created:  ", format(Sys.time(), tz = "UTC", usetz = TRUE)),
  paste("git:      ", Sys.getenv("GIT_COMMIT", "unknown")),
  paste("image:    ", Sys.getenv("IMAGE_DIGEST", "unknown")),
  paste("platform: ", R.version$platform),
  paste("R:        ", R.version.string)
), "tests/reference_platform.txt")

cat("Wrote tests/reference.rds (", length(ref$cells), " cells, ",
    sum(ref$de$significant), " significant DE genes).\n", sep = "")
