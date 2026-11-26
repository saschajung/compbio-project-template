# Installs the packages listed in config/packages-*.txt into a fresh library
# and records them in renv.lock. Runs inside the "sysdeps" image stage
# (see scripts/bootstrap.sh), where CRAN is already frozen at CRAN_DATE.

read_list <- function(file) {
  if (!file.exists(file)) return(character())
  x <- trimws(sub("#.*$", "", readLines(file, warn = FALSE)))
  x[nzchar(x)]
}

bioc_version <- Sys.getenv("R_BIOC_VERSION")
stopifnot(nzchar(bioc_version))
options(BiocManager.check_repositories = FALSE)

# CRAN (dated snapshot, from Rprofile.site) + Bioconductor repositories
repos <- BiocManager::repositories(version = bioc_version)
options(repos = repos)
cat("Repositories:\n"); print(repos)

cran_bioc <- c(read_list("config/packages-cran.txt"), read_list("config/packages-bioc.txt"))
github <- read_list("config/packages-github.txt")
if (length(github) && any(!grepl("@[0-9a-f]{7,40}$", github))) {
  stop("Pin every GitHub package to a commit, e.g. user/repo@1a2b3c4 (config/packages-github.txt)")
}

lib <- file.path(tempdir(), "library")
dir.create(lib)
.libPaths(c(lib, .libPaths()))

install.packages(cran_bioc, lib = lib, dependencies = c("Depends", "Imports", "LinkingTo"))
for (spec in github) {
  remotes::install_github(spec, lib = lib, upgrade = "never",
                          dependencies = c("Depends", "Imports", "LinkingTo"))
}

wanted <- c(cran_bioc, basename(sub("@.*$", "", github)))
missing <- setdiff(wanted, rownames(installed.packages(lib.loc = c(lib, .Library))))
if (length(missing)) {
  stop("Not installed: ", paste(missing, collapse = ", "),
       "\nUsually a missing system library: add it to docker/apt-packages.txt and rerun.")
}

renv::snapshot(project = getwd(), library = c(lib, .Library), lockfile = "renv.lock",
               type = "all", prompt = FALSE)

# A quick load test catches missing system libraries before the image build.
for (p in wanted) {
  ok <- suppressPackageStartupMessages(requireNamespace(p, lib.loc = c(lib, .libPaths()), quietly = TRUE))
  if (!ok) stop("Package ", p, " is installed but does not load.")
}
n_pkgs <- length(renv::lockfile_read("renv.lock")$Packages)
cat(sprintf("\nrenv.lock written: %d packages, R %s, Bioconductor %s, CRAN %s.\n",
            n_pkgs, getRversion(), bioc_version, getOption("repos")[["CRAN"]]))
