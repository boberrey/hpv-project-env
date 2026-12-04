# Install the image's R packages, check they load, and write the package lockfile.
# CRAN and Bioconductor versions come from the dated snapshots set in the Dockerfile; packages that are
# only on GitHub are pinned to the commits set there (installed from commit tarballs: no GitHub API limits).

snapshot <- Sys.getenv("CRAN_SNAPSHOT")
bioc_snapshot <- Sys.getenv("BIOC_SNAPSHOT")
bioc_version <- Sys.getenv("BIOC_VERSION")
github <- c(BPCells = "bnprks/BPCells", presto = "immunogenomics/presto",
            chromVARmotifs = "GreenleafLab/chromVARmotifs", ArchR = "GreenleafLab/ArchR")
commits <- Sys.getenv(c("BPCELLS_COMMIT", "PRESTO_COMMIT", "CHROMVARMOTIFS_COMMIT", "ARCHR_COMMIT"))
names(commits) <- names(github)
stopifnot(nzchar(snapshot), nzchar(bioc_snapshot), nzchar(bioc_version), all(nzchar(commits)))
options(repos = c(CRAN = snapshot), Ncpus = parallel::detectCores(),
        BioC_mirror = bioc_snapshot, BIOCONDUCTOR_CONFIG_FILE = paste0(bioc_snapshot, "/config.yaml"))

# CRAN
#   0.1.0, plotting and tables (R/plotting.R from rna-flex-preprocess needs ggplot2, ggrastr, patchwork, scales)
#   0.2.0, single-cell: Seurat v5, hdf5r (10x and CellBender h5 files), mclust (mixture models for cell
#   calling), harmony, devtools and nabor (ArchR imports them), remotes (GitHub installs), testthat
cran_pkgs <- c("ggplot2", "ggrastr", "patchwork", "scales", "data.table", "R.utils", "optparse",
               "BiocManager",
               "Seurat", "SeuratObject", "hdf5r", "mclust", "harmony", "devtools", "nabor", "remotes",
               "testthat")
install.packages(cran_pkgs)

# Bioconductor (0.2.0): doublets (scDblFinder, SingleCellExperiment); genomic ranges and files
# (GenomicRanges; rtracklayer reads the GTF; Rsamtools reads tabix files); the hg38 genome for ArchR;
# the rest of ArchR's Bioconductor imports (chromVAR, motifmatchr, ComplexHeatmap, sparseMatrixStats, rhdf5)
bioc_pkgs <- c("scDblFinder", "SingleCellExperiment", "GenomicRanges", "rtracklayer", "Rsamtools",
               "rhdf5", "BSgenome.Hsapiens.UCSC.hg38", "chromVAR", "motifmatchr", "ComplexHeatmap",
               "sparseMatrixStats")
# Pin the Bioconductor version first (installs BiocVersion): P3M does not snapshot Bioconductor's
# config.yaml, so once a newer release is out, BiocManager would treat bioc_version as a downgrade and stop
BiocManager::install(version = bioc_version, update = FALSE, ask = FALSE)
BiocManager::install(bioc_pkgs, version = bioc_version, update = FALSE, ask = FALSE)

# GitHub (0.2.0), pinned commits, in dependency order: BPCells (on-disk matrices and fragments),
# presto (fast Wilcoxon tests), chromVARmotifs and ArchR 1.0.3 (scATAC; imports presto and chromVARmotifs)
for (p in names(github)) {
  remotes::install_url(sprintf("https://github.com/%s/archive/%s.tar.gz", github[[p]], commits[[p]]),
                       subdir = if (p == "BPCells") "r" else NULL, upgrade = "never")
}

# install.packages() only warns when a package fails, so load every one
for (p in c(cran_pkgs, bioc_pkgs, names(github))) library(p, character.only = TRUE)
stopifnot(packageVersion("Seurat") < "6", packageVersion("ArchR") == "1.0.3",
          capabilities("cairo"), BiocManager::version() == bioc_version)

# Lockfile: every non-base package, its version and where it came from
ip <- as.data.frame(installed.packages(fields = "biocViews"), stringsAsFactors = FALSE)
ip <- ip[!duplicated(ip$Package) & (is.na(ip$Priority) | ip$Priority != "base"), ]
src <- ifelse(ip$LibPath == .Library, paste0("R ", getRversion()),
       ifelse(!is.na(ip$biocViews) & nzchar(ip$biocViews), paste0(bioc_snapshot, " (Bioconductor ", bioc_version, ")"),
              snapshot))
gh <- match(ip$Package, names(github))
src[!is.na(gh)] <- paste0("github ", github[gh[!is.na(gh)]], "@", commits[gh[!is.na(gh)]])
lock <- data.frame(package = ip$Package, version = ip$Version, source = src)
write.table(lock[order(tolower(lock$package)), ], "/opt/hpv-project-env/r_packages.lock.tsv",
            sep = "\t", quote = FALSE, row.names = FALSE)
