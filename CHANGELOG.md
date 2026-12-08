# Changelog

## 0.3.0 (2026-12-07)
- HPV image 0.3.0: digest sha256:823a791aee8ff85fc927cf3ea72ba1e124c86c9e8ca604e860e245ba103cae16 (commit f401664);
  lockfiles: `r_packages.lock.tsv` 311 R packages (310 of 0.2.0, unchanged, + BSgenomeForge 1.12.0), `conda.lock`
  168 packages (0.2.0's 123, none removed, + MACS3 3.1.0 and its 44 dependencies: anndata, scikit-learn,
  hmmlearn, zarr, h5py/hdf5, ...; new builds of scipy 1.18.1, libnghttp2 1.71.0 and libunistring 0.9.10 at the
  same versions); HPV_LOCK_MD5 5c43fa0e8c069c8fff2a983e536d52ab. Smoke tests passed on Sherlock (sh03-06n37):
  MACS3 toy peak, toy BSgenome forged/installed/read by ArchR, Seurat 5.6.0, BPCells 0.3.1, ArchR 1.0.3.
- The first `pull_image.sbatch` (job 55117604, node sh02-16n11) failed while building the SIF: `mksquashfs`
  crashed (exit status 139, segfault) after the download; memory peaked at 9.2 of 16 GB, not an out-of-memory
  kill. The same script then ran cleanly in an interactive allocation on sh03-06n37 (3 TB free local scratch).
  If it recurs, note the node and tell Sherlock support (user's call).
- HPV image 0.3.0 adds MACS3 3.1.0 (bioconda) and BSgenomeForge (Bioconductor 3.23 snapshot: 1.12.0), for peak
  calling, motif enrichment and footprinting on the HPV genomes in ArchR (requested by the user via
  align_10x_HPV). ArchR needs MACS2 for `addReproduciblePeakSet()` with any genome and image 0.2.0 had none;
  BSgenome 1.80's `forgeBSgenomeDataPkg()` delegates to BSgenomeForge.
- MACS3 instead of MACS2: bioconda's macs2 2.2.9.1 has no Python 3.12 build and depends on `r-base` (a conda R
  first on PATH would hide rocker's R and its packages). MACS3 3.1.0 has neither problem; ArchR 1.0.3 accepts
  it as `pathToMacs2 = "macs3"` (its `.checkMacs2Options()` passes). Dry-run solve before the build: the
  pinned versions are unchanged; MACS3 adds anndata, hmmlearn, scikit-learn and their dependencies, and no R
  package.
- Smoke test: MACS3 calls a toy peak with ArchR's `callpeak` arguments; a toy BSgenome is forged from a 2bit
  file, installed from its folder into a library outside the image (no tar), read back, and accepted by
  ArchR's `createGenomeAnnotation()`. Both parts were run on Sherlock before the push (image 0.2.0 + a
  throwaway MACS3 environment and BSgenomeForge 1.12.0 in job-local scratch).

## 0.2.0 and CellBender 0.4.0-cu126 (2026-12-04)
- HPV image 0.2.0: digest sha256:01c5aa7dcdedf8b94cdcb400f63a14b47c508bc8f690f3bc2c7a94fa6ec2c44d (fourth build,
  commit 3bfdea1); lockfiles `containers/hpv/r_packages.lock.tsv` (310 R packages) and `containers/hpv/conda.lock`
  (HPV_LOCK_MD5 f8df8b105cb76c943aca0e1aa63bff22). Pulled and smoke-tested on Sherlock (sh03-06n37): Seurat 5.6.0,
  BPCells 0.3.1, ArchR 1.0.3, scDblFinder 1.26.9, ggplot2 4.0.3.
- conda.lock differs from 0.1.0's although `environment.yml` did not change: the environment is solved anew at
  each build, and 17 dependencies moved (e.g. icu 78.3 -> 79.1, krb5 1.22.2 -> 1.22.3, liblzma 5.8.3 -> 5.8.5,
  pip, packaging; new builds of pandas, biopython, zlib). The pinned tools (bowtie2, minimap2, samtools/htslib,
  pysam, numpy, pandas, BLAST+, ...) kept their versions. 0.1.0 users (align_10x_HPV, determine_HPV_type) are
  unaffected: they pin 0.1.0's digest.
- 2026-12-04: the second and third 0.2.0 builds installed every package but failed in the smoke test, in
  ArchR's TSS counting ("Chromosome NA not in ArrowFile"). ArchR 1.0.3 splits the gene annotation by chromosome
  with base R's `split()` (it does not import S4Vectors'), which under Bioconductor 3.23 keeps only the
  chromosomes in use, then indexes it by the Arrow file's chromosomes: all of the genome's, with or without
  fragments. So ArchR needs a gene and TSS on every chromosome, as any real annotation has. The toy annotation
  had genes on chr1 and chr2 only; declaring the other chromosomes (third build) was not enough. It now has
  one gene on each other chromosome.
- 2026-12-04: the first 0.2.0 build failed: `fs` (via devtools -> usethis) is a P3M binary linking
  `libuv.so.1`, which the image lacked. Adds `libuv1-dev`, and `libwebp-dev` (ragg) from P3M's system
  requirements for Ubuntu 26.04. `install_packages.R` now checks every installed shared object for missing
  system libraries (`ldd`) and tries to load every package before failing, so one build reports all problems.
- 2026-12-04: CellBender image 0.4.0-cu126 pinned (sha256:5abb51d5...; `CB_FREEZE_MD5` matches
  `containers/cellbender/pip_freeze.txt`). `gpu_check.sbatch` passed on an L40S (sh04-11n11, driver 550.163.01,
  torch 2.13.0+cu126).
- 2026-12-04: HPV image 0.2.0 adds the single-cell stack for `preprocess_10x_HPV` (same CRAN snapshot
  2026-11-06 / Bioconductor 3.23): Seurat 5, BPCells, ArchR 1.0.3 (GreenleafLab/ArchR@eda96f5, tag v1.0.3),
  chromVARmotifs (@38bed55), presto, scDblFinder, mclust, harmony, hdf5r, rhdf5, rtracklayer, Rsamtools,
  BSgenome.Hsapiens.UCSC.hg38, chromVAR, motifmatchr, ComplexHeatmap, devtools, testthat. BPCells and presto
  use the same commits as rna-flex-preprocess. New system libraries: HDF5, GLPK/GMP, GSL (DirichletMultinomial,
  via chromVARmotifs) and libgit2 (gert, via devtools, which ArchR imports), libuv (fs) and libwebp (ragg). R packages are installed with
  the conda environment off PATH (so source builds link system libraries). New `smoke_test_singlecell.R`
  (BPCells -> Seurat with `sample#barcode` cell names, scDblFinder incl. AMULET, mclust, ArchR Arrow file
  with a custom gene annotation on hg38).
- 2026-12-04: second image, CellBender 0.4.0 with torch for CUDA 12.6 (`containers/cellbender`, copied
  unchanged from rna-flex-preprocess; `ghcr.io/boberrey/hpv-project-cellbender`), with `cb_exec`,
  `check_cb_image` (`CB_FREEZE_MD5`) and `gpu_check.sbatch`; `pull_image.sbatch` pulls and checks both images.
- 2026-12-04: `hpv_exec` sets `R_PROFILE_USER`, `R_ENVIRON_USER` and `R_LIBS_USER` to `/dev/null`: `$HOME` is
  mounted in the container, and R there read `~/.Rprofile` (CRAN repository) and `~/.Renviron` (host library
  paths). No effect on earlier results (those library paths did not exist for R 4.6).

## 0.1.0 (2026-11-23)
- First image: rocker/r-ver 4.6.2 + R plotting packages (CRAN snapshot 2026-11-06), Python 3.12 (numpy, pandas,
  scipy, pysam, biopython) and bowtie2, minimap2, samtools/htslib, pigz, mash, BLAST+ and sra-tools from
  conda-forge/bioconda via micromamba 2.10.0. For HPV typing (`determine_HPV_type`).
- Digest sha256:89b4eb972825554c1a079f828ab8848cdd2b975363308b6ec81da4762859472a; lockfiles
  `containers/hpv/r_packages.lock.tsv` and `containers/hpv/conda.lock` (HPV_LOCK_MD5 aece18a38870cf624be36fddad5d922c).
