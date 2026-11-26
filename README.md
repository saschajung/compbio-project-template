# compbio-project-template

Starting point for reproducible analyses in the Computational Biology Group
(CIC bioGUNE). A new project made from this template pins everything that can
change a result: the R version, the system libraries, the packages, the
processor platform, the locale, the threads and the seeds. It freezes the
outputs of steps that involve randomness and checks the results automatically
on every push.

The template contains a small worked example: SeuratObject's bundled
`pbmc_small` (80 cells) goes through QC, clustering, labelling by marker
scores, freezing, pseudobulk DE, a UMAP figure and a seed sweep. Replace it
with your own data (see [Your own data](#your-own-data)).

## What is pinned where

| Layer | Pinned by | File |
|---|---|---|
| R version, Ubuntu, BLAS, compilers | base image by digest | `project.env` (`BASE_IMAGE`) |
| System libraries | baked into the image | `docker/apt-packages.txt` |
| R and Bioconductor packages | CRAN snapshot date + lockfile | `project.env` (`CRAN_DATE`, `BIOC_VERSION`), `renv.lock` |
| Python packages | lockfile | `pyproject.toml`, `uv.lock` |
| Processor platform | always `linux/amd64` | `scripts/lib.sh` |
| Locale, time zone, threads | image environment | `Dockerfile` |
| Seeds and parameters | one file | `config/params.yaml` |
| Cell-type rules | data, not code | `config/markers.csv` |
| Outputs of random steps | frozen files + checksums | `data/frozen/`, `MD5SUMS` |
| The whole environment | image digest | `project.env` (`IMAGE_DIGEST`) |

## Requirements

- Docker: Docker Desktop on a Mac or Windows, Docker Engine on Linux. On Apple
  silicon Macs, turn on *Settings › General › Use Rosetta for x86_64/amd64
  emulation on Apple Silicon*. Everything runs as `linux/amd64`, on every machine.
  Give Docker at least 8 GB of memory. If `docker` is not found in a terminal,
  add `~/.docker/bin` to your `PATH`.
- git and a GitHub account.
- On the cluster: Apptainer (see [On the HPC](#on-the-hpc)).

R, RStudio and Python do not need to be installed on your computer: they are in the image.

## Start a new project (once)

1. **Create the repository.** On GitHub: *Use this template › Create a new
   repository* (lower-case name, e.g. `liver-aging-scrnaseq`). Clone it.

2. **Set the environment** in `project.env`:
   `PROJECT` (= the repository name), `CRAN_DATE` (usually today),
   and, if needed, the R version in `BASE_IMAGE` and the matching `BIOC_VERSION`.
   Also set the `name` in `pyproject.toml`.

3. **Pin the base image** to its digest:

   ```sh
   scripts/pin_base_image.sh
   ```

4. **Choose packages and lock them.** List R packages in
   `config/packages-cran.txt`, `config/packages-bioc.txt` and
   `config/packages-github.txt` (GitHub packages pinned to a commit). List Python
   packages under `dependencies` in `pyproject.toml`. Then:

   ```sh
   scripts/bootstrap.sh       # writes renv.lock and uv.lock
   git add -A && git commit -m "Lock packages (CRAN 2026-11-25, Bioconductor 3.23)"
   ```

   If a package fails because of a missing system library, add the Ubuntu
   package to `docker/apt-packages.txt` and run `scripts/bootstrap.sh` again.
   The template ships with a working `renv.lock` and `uv.lock` for the packages
   listed; rerun `scripts/bootstrap.sh` only after changing a list or `CRAN_DATE`.

5. **Build the image and record its digest.** Optionally, first build and
   check it locally (see [Testing without pushing](#testing-without-pushing)):

   ```sh
   scripts/build_image.sh --local
   IMAGE_OVERRIDE=local/<PROJECT>:<IMAGE_TAG> tests/inspect_image.sh
   ```

   Then either:

   - on GitHub (recommended, fast): push, then *Actions › Build image › Run
     workflow*. Copy the `IMAGE_DIGEST=…` line from the run summary into
     `project.env`; or
   - on your machine (slow under emulation on a Mac):

     ```sh
     # token: GitHub personal access token with the write:packages scope
     echo "$GITHUB_TOKEN" | docker login ghcr.io -u saschajung --password-stdin
     scripts/build_image.sh     # pushes and writes IMAGE_DIGEST into project.env
     ```

   Commit `project.env`. The image is private by default. To let colleagues or
   the cluster pull it, grant access in the package settings on GitHub. If you
   pushed it from your laptop, also give this repository access there
   (*Manage Actions access*) so the automatic check can use it.

6. **Run the stage with random steps once, and freeze its output:**

   ```sh
   ./run.sh process           # writes data/frozen/ and data/frozen/MD5SUMS
   git add data/frozen/MD5SUMS && git commit -m "Freeze processed data"
   ```

7. **Run the analyses:**

   ```sh
   ./run.sh                   # writes results/, incl. results/PROVENANCE.txt
   ```

8. **Create the reference for the automatic check**, then push:

   ```sh
   ./run.sh reference         # writes tests/reference.rds
   git add tests && git commit -m "Reference for the reproducibility check"
   ./run.sh test              # prints "Bit-identical to the reference: TRUE"
   ./run.sh unit              # unit tests of the functions in R/
   git push
   ```

   From now on, *Actions › Reproducibility check* reruns the test on every push.

## Testing without pushing

To try the environment before anything goes to a registry (for example after
changing packages), build the image into your local Docker only and point
`run.sh` at it:

```sh
scripts/build_image.sh --local                       # tags local/<PROJECT>:<IMAGE_TAG>, no push
IMAGE_OVERRIDE=local/<PROJECT>:<IMAGE_TAG> ./run.sh test
```

`--local` does not touch `project.env`. `IMAGE_OVERRIDE` (an environment
variable, never put into `project.env`) replaces the image for `run.sh`,
`tests/inspect_image.sh` and `scripts/save_image.sh`. Results made this way
name the local image in `PROVENANCE.txt`, not a digest: use them for testing only.

`tests/inspect_image.sh` checks an image against `project.env` and the
lockfiles (versions, every locked package, OpenBLAS, locale, time zone,
threads, Python, running as a non-root user) and exits non-zero on any failure.

Times measured on an Apple-silicon Mac (15 cores, 8 GB for Docker), under
amd64 emulation, for the example packages (most come as binaries from Posit
Package Manager; Bioconductor packages are compiled):

| Step | Time |
|---|---|
| Pull the base image (once) | ~1.5 min |
| `scripts/bootstrap.sh` | 2-3 min |
| `scripts/build_image.sh --local`, from the pulled base image | ~3 min (base stage ~35 s, `renv::restore` ~2 min) |
| the same, with the base stage cached by `scripts/bootstrap.sh` | ~2 min |
| `./run.sh process`, `./run.sh`, `./run.sh test`, `./run.sh unit` | 5 s each |
| `scripts/save_image.sh` (1.5 GB archive) | ~25 s |

## Daily use

| Command | What it does |
|---|---|
| `./run.sh` | Analysis pipeline on the frozen data (`pipelines/analysis.R`). Runs only what changed. |
| `./run.sh process` | Stage with random steps (`pipelines/process.R`); rewrites `data/frozen/`. Run on purpose only. |
| `./run.sh test` | Compares a fresh run of the fixture with `tests/reference.rds`. |
| `./run.sh unit` | Unit tests of the functions in `R/` (`tests/testthat/`). Also run by the automatic check. |
| `./run.sh rstudio` | RStudio at http://localhost:8787 inside the image (prints the password). |
| `./run.sh bash` / `./run.sh R` | A shell or R session inside the image. Scripts: `./run.sh Rscript file.R` (stdin is not passed without a terminal). |
| `scripts/env.sh` | Shows the current environment settings. |

`./run.sh`, `./run.sh process` and `./run.sh reference` refuse to run with
uncommitted changes, so every result belongs to a commit.

How to work:

- Explore in RStudio (`./run.sh rstudio`). Code that works moves into a function
  in `R/` and a target in `pipelines/*.R`.
- Results for papers only come from `./run.sh`. They come with
  `results/PROVENANCE.txt` (commit, image digest, frozen-file checksums,
  `sessionInfo()`).
- Every seed and parameter lives in `config/params.yaml`. Never rely on a
  function's default seed.
- Label cells by content (`config/markers.csv`, `R/annotate.R`), never with a
  map keyed by cluster number.
- Anything fetched from the internet at run time (gene IDs, gene sets, public
  data) is downloaded once into `data/raw/` (`scripts/download.sh`, with
  checksums) or `data/resources/` (dated, with md5), and read from there.

## Your own data

1. Add the download URLs to `scripts/download.sh` and run it (it writes and
   later checks `data/raw/SHA256SUMS`).
2. In `pipelines/process.R`, replace `load_example_data()` by
   `load_10x("data/raw/<sample>")` (or your own loader in `R/data.R`).
3. Adapt `config/params.yaml` (e.g. `n_hvg: 2000`, `module_ctrl: 100`) and
   `config/markers.csv`.
4. Keep the automatic check fast: save a small subsample of your data (a few
   hundred cells) as `tests/fixture.rds`, commit it, and load it in
   `run_reference_case()` (`R/reference.R`) instead of `load_example_data()`.
5. Remove the example targets you no longer need.

## Changing the environment, deliberately

1. Edit `config/packages-*.txt` or `pyproject.toml` (and `CRAN_DATE`, if
   newer versions are needed).
2. `scripts/bootstrap.sh`, then rebuild the image (step 5) with a new
   `IMAGE_TAG`, e.g. `2026-12`.
3. Commit `renv.lock`, `uv.lock` and `project.env` together, with the reason, and
   add a line to `docs/ENVIRONMENT_CHANGES.md`.
4. `./run.sh test` and the automatic check show whether an earlier result moved.

Upgrade between stages, never in the middle of one. If an earlier stage stays
frozen from an older image, its digest is in that run's `PROVENANCE.txt`.

## On the HPC

Apptainer runs the same image as a normal user, without root:

```sh
apptainer registry login --username saschajung docker://ghcr.io     # private images
apptainer build project.sif docker://ghcr.io/saschajung/<project>@sha256:<digest>

# inside a SLURM job, from the repository folder:
apptainer exec --cleanenv --bind "$PWD":/project --pwd /project \
  --env GIT_COMMIT="$(git rev-parse --short=12 HEAD)" \
  --env IMAGE_DIGEST="ghcr.io/saschajung/<project>@sha256:<digest>" \
  project.sif Rscript -e "targets::tar_make(script = 'pipelines/analysis.R', store = '_targets/analysis')"
```

## At submission

- [ ] GitHub release of the submitted version, archived on Zenodo (DOI)
- [ ] Frozen files (`data/frozen/`) on Zenodo, with `MD5SUMS`
- [ ] Image archived: `scripts/save_image.sh`, upload the `.tar.gz` to Zenodo
- [ ] Raw data accessions (GEO, ENA, …) in this README
- [ ] `docs/REPRODUCIBILITY.md` filled in: what is identical, what is within
      tolerance, seed-sweep results
- [ ] The three commands to rerun everything at the top of this README

## What this guarantees, and what it does not

- **Level 1, bit-identical:** same image on the same platform. `./run.sh test`
  prints whether the fixture matches the reference bit for bit.
- **Level 2, numerically equivalent:** another machine, same image. The
  automatic check accepts differences up to `test_tolerance` (PCA up to sign)
  and clusterings with ARI ≥ `test_min_ari`. Thread counts other than 1 are
  allowed only on purpose (`docker run -e OPENBLAS_NUM_THREADS=4 …`); the
  value used is recorded in `PROVENANCE.txt`. For the example fixture, 4 and
  8 threads gave bit-identical results; larger data may differ in the last digits.
- **Level 3, scientifically robust:** `results/robustness.txt` reports how
  clusters and DE genes hold up across seeds. In the example, only part of the
  DE genes found with one seed are found with all ten: report such numbers
  rather than one lucky seed.

Not covered: different CPU generations can still differ in the last digits
(maths libraries pick CPU-specific code paths), GPU computations are often not
deterministic, and `apt-get` installs that day's Ubuntu packages, so keep the
built image (its digest, and `scripts/save_image.sh` at submission) rather than
relying on rebuilding the Dockerfile years later. Saved Seurat objects contain
time stamps, so their md5 differs between runs even when the data are
identical: compare content, as `tests/check_reference.R` does.

## Files

```
project.env              environment settings (single source of truth)
Dockerfile               the image: base + system libraries + packages + settings
docker/apt-packages.txt  Ubuntu system libraries
renv.lock, uv.lock       exact R/Bioconductor and Python packages
run.sh                   the only way to run things
config/                  params.yaml, markers.csv, package lists
R/                       functions (one topic per file)
pipelines/               process.R (random steps, frozen), analysis.R (on frozen data)
data/raw/                downloaded inputs (not in git), SHA256SUMS
data/resources/          versioned snapshots of external resources
data/frozen/             frozen outputs of random steps (not in git), MD5SUMS
results/                 regenerated outputs (not in git)
tests/                   reproducibility check and its reference, unit tests
                         (testthat/), image inspection (inspect_image.sh)
scripts/                 bootstrap, image build/pin/save, downloads, helpers
docs/                    reproducibility statement, environment change log
.github/workflows/       image build and automatic check
```
