# Software environment for the HPV project: R (plotting, single-cell RNA/ATAC analysis with Seurat,
# BPCells, ArchR and scDblFinder), Python and command-line genomics tools. CellBender (GPU) is a
# separate image: containers/cellbender. Later analyses either add packages here (bump VERSION) or build on it:
#   FROM ghcr.io/boberrey/hpv-project-env:<version>
# Built and pushed by .github/workflows/build-image.yml. Bump VERSION for every change.
FROM rocker/r-ver:4.6.2@sha256:4383092318935c298533466f753354a7dfdc75a6e12edfb93a0f13c8a97135f9

# R: one dated snapshot (Posit Package Manager binaries for this Ubuntu release) fixes every CRAN and
# Bioconductor package version. Python and command-line tools: a micromamba environment with exact
# versions (environment.yml); the solved package list (with builds) is written to conda.lock.
# R packages not on CRAN/Bioconductor are pinned to GitHub commits (installed from commit tarballs).
ENV CRAN_SNAPSHOT=https://p3m.dev/cran/__linux__/resolute/2026-11-06 \
    BIOC_SNAPSHOT=https://p3m.dev/bioconductor/__linux__/resolute/2026-11-06 \
    BIOC_VERSION=3.23 \
    BPCELLS_COMMIT=5f2a5d21a21f6e75cf3650dee8b65f6220f50a41 \
    PRESTO_COMMIT=b5df6ee6097eb62522f2e557aa93ac21bab2d05f \
    CHROMVARMOTIFS_COMMIT=38bed559c1f4770b6c91c80bf3f8ea965da26076 \
    ARCHR_COMMIT=eda96f593dc5b57c9f23fcc00419e6f74cf66e55 \
    MICROMAMBA_VERSION=2.10.0 \
    MICROMAMBA_SHA256=9a97976244929bbae28fb1fae504e74a3e7e6d1932870e3a03321f01b7fbd07b \
    MAMBA_ROOT_PREFIX=/opt/micromamba \
    CONDA_ENV=/opt/conda-env

# System libraries for the R packages (Cairo, fonts, images, compression; HDF5 for BPCells/hdf5r/rhdf5;
# GLPK/GMP for igraph; GSL for DirichletMultinomial (chromVARmotifs -> TFBSTools); libgit2 for gert and
# libuv for fs (both via devtools, which ArchR imports and attaches); libwebp for ragg) and Liberation fonts,
# which fontconfig substitutes for Arial/Helvetica. P3M binaries link these: its list for a package is
# https://p3m.dev/__api__/repos/cran/sysreqs?distribution=ubuntu&release=26.04&pkgname=<package>
RUN apt-get update && apt-get install -y --no-install-recommends \
        pkg-config libcairo2-dev libxt-dev libfontconfig1-dev libfreetype-dev \
        libharfbuzz-dev libfribidi-dev libpng-dev libjpeg-dev libtiff-dev \
        libxml2-dev libcurl4-openssl-dev libssl-dev zlib1g-dev libbz2-dev liblzma-dev \
        libhdf5-dev libglpk-dev libgmp-dev libgsl-dev libgit2-dev libuv1-dev libwebp-dev \
        fontconfig fonts-liberation bzip2 ca-certificates curl \
    && rm -rf /var/lib/apt/lists/* \
    && fc-match Arial | grep -q Liberation

# Python and command-line tools
COPY environment.yml /opt/hpv-project-env/
RUN curl -fsSL "https://micro.mamba.pm/api/micromamba/linux-64/${MICROMAMBA_VERSION}" -o /tmp/micromamba.tar.bz2 \
    && echo "${MICROMAMBA_SHA256}  /tmp/micromamba.tar.bz2" | sha256sum -c - \
    && tar -xjf /tmp/micromamba.tar.bz2 -C /usr/local bin/micromamba \
    && rm /tmp/micromamba.tar.bz2 \
    && micromamba create -y -p "${CONDA_ENV}" -f /opt/hpv-project-env/environment.yml --channel-priority strict \
    && micromamba env export -p "${CONDA_ENV}" --explicit --md5 | grep -v '^#' > /opt/hpv-project-env/conda.lock \
    && micromamba clean -a -y
# The environment comes first in PATH; it has no R, so R stays rocker's
ENV PATH="${CONDA_ENV}/bin:${PATH}" \
    PYTHONNOUSERSITE=1 \
    PYTHONDONTWRITEBYTECODE=1

# R packages and the R package lockfile. The conda environment is taken off PATH for this step, so
# packages compiled from source link the system libraries (not conda's gsl, curl, zlib, ...).
COPY install_packages.R VERSION /opt/hpv-project-env/
RUN PATH="${PATH#${CONDA_ENV}/bin:}" Rscript /opt/hpv-project-env/install_packages.R \
    && echo "options(repos = c(CRAN = '${CRAN_SNAPSHOT}'), BioC_mirror = '${BIOC_SNAPSHOT}', \
BIOCONDUCTOR_CONFIG_FILE = '${BIOC_SNAPSHOT}/config.yaml')" >> "${R_HOME}/etc/Rprofile.site"

# Every tool and package works
COPY smoke_test.sh smoke_test_singlecell.R /opt/hpv-project-env/
RUN bash /opt/hpv-project-env/smoke_test.sh
