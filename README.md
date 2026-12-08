# HPV project — software environment

The Apptainer images for the analyses of the HPV multiome project, at pinned versions. They are built the
same way as the rna-flex-preprocess images (GitHub Actions → GitHub Container Registry, pulled by digest,
package lists checked before use).

**HPV project image (`hpv-project-env`), version 0.3.0** (definition in `containers/hpv/`; `config.sh` pins
0.2.0 until 0.3.0 is built and pulled): R, Python and command-line genomics tools. 0.1.0 had what HPV typing
(`determine_HPV_type`) needs; 0.2.0 adds the single-cell stack for `preprocess_10x_HPV` (Seurat, BPCells,
ArchR, scDblFinder); 0.3.0 adds MACS3 and BSgenomeForge, for peak calling, motifs and footprints on the HPV
genomes in ArchR (align_10x_HPV forges a BSgenome of each reference, hg38 + its HPV contigs, and installs it
next to the reference).

| Layer | Contents |
| --- | --- |
| Base | `rocker/r-ver:4.6.2` (Ubuntu), pinned by digest; Liberation fonts (substituted for Arial) |
| R, plotting and tables | ggplot2, ggrastr, patchwork, scales, data.table, R.utils, optparse |
| R, single-cell (0.2.0) | Seurat 5, SeuratObject, BPCells, ArchR 1.0.3, scDblFinder, SingleCellExperiment, mclust, harmony, presto, hdf5r, rhdf5, GenomicRanges, rtracklayer, Rsamtools, BSgenome.Hsapiens.UCSC.hg38, chromVAR, motifmatchr, testthat |
| R, genomes (0.3.0) | BSgenomeForge (BSgenome data packages from a FASTA/2bit) |
| Python 3.12 | numpy, pandas, scipy, pysam, biopython |
| Tools | bowtie2, minimap2, samtools, htslib (bgzip, tabix), pigz, mash, BLAST+ (blastn, dustmasker), sra-tools; MACS3 3.1.0 (0.3.0) |

R packages come from one dated snapshot (CRAN and Bioconductor 3.23, 2026-11-06); BPCells, presto,
chromVARmotifs and ArchR from pinned GitHub commits (`Dockerfile`). Exact versions:
`containers/hpv/environment.yml` (Python and tools; builds in `containers/hpv/conda.lock`) and
`containers/hpv/r_packages.lock.tsv` (R).

**CellBender image (`hpv-project-cellbender`), version 0.4.0-cu126**: CellBender 0.4.0 with torch for
CUDA 12.6, for GPU nodes (`containers/cellbender/`, same definition as rna-flex-preprocess's CellBender
image; see its README). Exact versions: `containers/cellbender/pip_freeze.txt`.

## Layout
- `containers/hpv/`: `Dockerfile`, `environment.yml`, `install_packages.R`, `smoke_test.sh`,
  `smoke_test_singlecell.R`, `VERSION`, and the package lockfiles written from the built image.
- `containers/cellbender/`: `Dockerfile`, `requirements.txt`, `VERSION`, `pip_freeze.txt` (the built
  image's packages) and `gpu_check.sbatch`.
- `config.sh`: the pinned image digests, where the `.sif` files live, and the md5s of the package lists.
- `env.sh`: `hpv_exec` / `cb_exec` (run a command in an image) and `check_hpv_image` / `check_cb_image`
  (the image matches its package lists).
- `containers/pull_image.sbatch`: pulls the pinned images and checks them.
- `.github/workflows/build-image.yml` and `build-cellbender-image.yml`: build and push an image when its
  folder changes on main.

## Setup (once per HPC)
1. Clone the repo; in `config.sh`, set `CONTAINER_DIR` (where the `.sif` files go).
2. `sbatch containers/pull_image.sbatch` (from the repo root). It pulls the images by digest, compares
   their package lists with the committed lockfiles, prints `HPV_LOCK_MD5` and `CB_FREEZE_MD5` and runs
   the smoke test.
3. `sbatch containers/cellbender/gpu_check.sbatch`: the CellBender image can use the GPUs.

## Using the image in an analysis repo
Copy `HPV_IMAGE`, `HPV_SIF` and `HPV_LOCK_MD5` (and `CB_IMAGE`, `CB_SIF`, `CB_FREEZE_MD5` for CellBender)
into the analysis repo's `config.sh`, and the functions of `env.sh` into its shared shell file. Run every
step through `hpv_exec` (or `cb_exec` on a GPU node), after `check_hpv_image` (`check_cb_image`):
```bash
source config.sh; source env.sh
check_hpv_image
hpv_exec python my_script.py
hpv_exec Rscript my_plots.R
```
`--cleanenv` keeps host settings (`R_LIBS`, `PYTHONPATH`, loaded modules) out of the image. `$HOME` is
still mounted, so `hpv_exec` also sets `R_PROFILE_USER`, `R_ENVIRON_USER` and `R_LIBS_USER` to
`/dev/null`: R in the image ignores `~/.Rprofile` and `~/.Renviron` (which can change repositories or add
host library paths).

The images' Ubuntu `tar` cannot extract archives on Sherlock's kernel (3.10: "Function not implemented"),
so do not install packages into the image at run time; extract on the host if needed. (A package installed
from a folder, e.g. a forged BSgenome into a library outside the image, needs no tar.)

**Peak calling in ArchR (0.3.0)**: the image has MACS3, not MACS2. ArchR looks for `macs2`, so pass
`addReproduciblePeakSet(..., pathToMacs2 = "macs3")`; `callpeak` takes the same arguments (checked in the
smoke test). bioconda's macs2 2.2.9.1 has no Python 3.12 build and depends on `r-base`, which would put a
second R first on PATH.

## Extending the image
1. Add the package:
   - Python or command-line tool: `containers/hpv/environment.yml`, with an exact version
     (conda-forge or bioconda).
   - R from CRAN: `cran_pkgs` in `containers/hpv/install_packages.R` (the version comes from the dated
     snapshot in the `Dockerfile`; move `CRAN_SNAPSHOT`/`BIOC_SNAPSHOT` together for newer versions).
   - R from Bioconductor: `bioc_pkgs`.
   - R from GitHub: a pinned commit in the `Dockerfile` (`*_COMMIT`) and an entry in `github` in
     `install_packages.R`.
   - System libraries for R packages: the `apt-get install` line of the `Dockerfile`.
   - Add a check to `smoke_test.sh` when the package has a command or a non-trivial setup.
2. Bump `containers/hpv/VERSION` (minor for additions, major for version changes of existing packages) and
   push to main. GitHub Actions builds and pushes the image; the run summary shows the digest.
3. Put the digest and the new `.sif` name in `config.sh`, delete the two lockfiles, and run
   `sbatch containers/pull_image.sbatch`. It writes the new lockfiles and prints the new `HPV_LOCK_MD5`.
4. Set `HPV_LOCK_MD5` in `config.sh`; commit `config.sh`, the lockfiles and a CHANGELOG entry.
5. Analysis repos move to the new version by updating their three pinned values; old `.sif` files stay
   in `CONTAINER_DIR`, so finished analyses keep running on their version.

The CellBender image follows the same steps with `containers/cellbender/` (`requirements.txt`,
`VERSION`), `CB_IMAGE`/`CB_SIF` and `CB_FREEZE_MD5` (delete `pip_freeze.txt` before pulling a new version).
A later, larger environment can also be its own image built on this one:
`FROM ghcr.io/boberrey/hpv-project-env:<version>`.
