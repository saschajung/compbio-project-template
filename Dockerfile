# The computing environment of this project. Do not edit versions here:
# they come from project.env via scripts/build_image.sh, scripts/bootstrap.sh
# and .github/workflows/build-image.yml.
#
# Stage "sysdeps": R + Ubuntu + system libraries + CRAN frozen at one date.
# Stage "final":   sysdeps + exact R/Bioconductor packages (renv.lock)
#                  + exact Python packages (uv.lock) + fixed locale and threads.

ARG BASE_IMAGE=rocker/rstudio:4.6.1
ARG UV_VERSION=0.13.10

FROM ghcr.io/astral-sh/uv:${UV_VERSION} AS uv

# --------------------------------------------------------------- sysdeps ---
FROM ${BASE_IMAGE} AS sysdeps
ARG CRAN_URL
ARG R_BIOC_VERSION
ENV R_BIOC_VERSION=${R_BIOC_VERSION}

# 1. Every later install comes from the same CRAN date.
RUN test -n "${CRAN_URL}" \
 && echo "options(repos = c(CRAN = '${CRAN_URL}'))" >> "${R_HOME}/etc/Rprofile.site"

# 2. System libraries the R packages need (edit docker/apt-packages.txt).
COPY docker/apt-packages.txt /tmp/apt-packages.txt
RUN apt-get update \
 && grep -v -e '^#' -e '^[[:space:]]*$' /tmp/apt-packages.txt \
    | xargs apt-get install -y --no-install-recommends \
 && rm -rf /var/lib/apt/lists/*

# 3. Tools to install and record packages, from the same CRAN date.
RUN Rscript -e "install.packages(c('renv', 'BiocManager', 'remotes'))" \
 && Rscript -e "stopifnot(requireNamespace('renv'), requireNamespace('BiocManager'), requireNamespace('remotes'))"

# ----------------------------------------------------------------- final ---
FROM sysdeps AS final

# 4. R + Bioconductor packages, exactly as recorded in renv.lock.
COPY renv.lock /tmp/renv.lock
RUN Rscript -e "renv::restore(lockfile = '/tmp/renv.lock', library = .libPaths()[1], prompt = FALSE)"

# 5. Python, exactly as recorded in uv.lock. Installed under /opt (not /root),
#    so it is readable when Apptainer runs the image as a normal user.
COPY --from=uv /uv /uvx /usr/local/bin/
ENV UV_PYTHON_INSTALL_DIR=/opt/uv-python \
    UV_PROJECT_ENVIRONMENT=/opt/py/.venv \
    UV_LINK_MODE=copy
COPY pyproject.toml uv.lock .python-version /opt/py/
RUN cd /opt/py && uv sync --frozen \
 && chmod -R a+rX /opt/uv-python /opt/py
ENV PATH="/opt/py/.venv/bin:${PATH}"

# 6. The same locale, time zone and thread count everywhere. Written to
#    Renviron.site too, because RStudio sessions do not inherit Docker ENV.
#    Renviron.site overrides the environment, except for the thread counts:
#    OpenBLAS reads OPENBLAS_NUM_THREADS when R starts, before Renviron.site,
#    so a deliberate "docker run -e OPENBLAS_NUM_THREADS=4" must stay visible
#    to R (and in PROVENANCE.txt) instead of being reported as 1.
ENV LANG=en_US.UTF-8 \
    LC_ALL=en_US.UTF-8 \
    TZ=UTC \
    OMP_NUM_THREADS=1 \
    OPENBLAS_NUM_THREADS=1 \
    RENV_CONFIG_AUTOLOADER_ENABLED=FALSE
RUN printf '%s\n' "LANG=en_US.UTF-8" "LC_ALL=en_US.UTF-8" "TZ=UTC" \
      'OMP_NUM_THREADS=${OMP_NUM_THREADS-1}' 'OPENBLAS_NUM_THREADS=${OPENBLAS_NUM_THREADS-1}' \
      "R_BIOC_VERSION=${R_BIOC_VERSION}" \
      "RENV_CONFIG_AUTOLOADER_ENABLED=FALSE" >> "${R_HOME}/etc/Renviron.site"
