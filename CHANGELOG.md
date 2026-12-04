# Changelog

## Unreleased (0.2.0 and CellBender 0.4.0-cu126; digests pinned after the first build)
- 2026-12-04: HPV image 0.2.0 adds the single-cell stack for `preprocess_10x_HPV` (same CRAN snapshot
  2026-11-06 / Bioconductor 3.23): Seurat 5, BPCells, ArchR 1.0.3 (GreenleafLab/ArchR@eda96f5, tag v1.0.3),
  chromVARmotifs (@38bed55), presto, scDblFinder, mclust, harmony, hdf5r, rhdf5, rtracklayer, Rsamtools,
  BSgenome.Hsapiens.UCSC.hg38, chromVAR, motifmatchr, ComplexHeatmap, devtools, testthat. BPCells and presto
  use the same commits as rna-flex-preprocess. New system libraries: HDF5, GLPK/GMP, GSL (DirichletMultinomial,
  via chromVARmotifs) and libgit2 (gert, via devtools, which ArchR imports). R packages are installed with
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
