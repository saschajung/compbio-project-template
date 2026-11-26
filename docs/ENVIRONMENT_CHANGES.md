# Environment changes

One line per change of `project.env`, `renv.lock`, `uv.lock`,
`docker/apt-packages.txt` or the `Dockerfile`: what changed, why, and which
results were rerun or kept frozen.

| Date | Image tag | Change | Reason | Rerun / kept frozen |
|---|---|---|---|---|
| 2026-11-26 | 2026-11 | Initial environment: `rocker/rstudio:4.6.1@sha256:8d262d11…` (Ubuntu 24.04 noble, OpenBLAS 0.3.26), Bioconductor 3.23, CRAN 2026-11-25 (P3M), 129 R packages incl. Seurat 6.0.0, SeuratObject 5.4.0, edgeR 4.10.7, targets 1.12.1; Python 3.13.18 via uv 0.13.10; `curl` added to `docker/apt-packages.txt` | Template defaults, tested with the worked example | – |
