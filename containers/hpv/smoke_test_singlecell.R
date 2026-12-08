# Smoke test of the single-cell R stack (run by smoke_test.sh, in a temporary folder):
# BPCells -> Seurat (with ArchR-style "sample#barcode" cell names), scDblFinder (RNA, and AMULET on a
# fragment file), mclust, hdf5r, and ArchR on a synthetic fragment file: Arrow file with a custom gene
# annotation on the hg38 genome (incl. ArchR's QC plots), project, TileMatrix; BPCells reads the same fragments;
# BSgenomeForge (0.3.0): a toy BSgenome forged from a 2bit file, installed into a library outside the image, read
# back, and accepted by ArchR's createGenomeAnnotation(); ArchR accepts macs3 as its MACS2 path.
suppressPackageStartupMessages({
  library(Matrix); library(BPCells); library(Seurat); library(scDblFinder); library(mclust)
  library(GenomicRanges); library(ArchR); library(hdf5r)
})
set.seed(1)

# BPCells on-disk matrix -> Seurat v5 object; cell names with '#' survive
m <- Matrix::rsparsematrix(200, 50, 0.1, rand.x = function(n) as.numeric(rpois(n, 5) + 1))
dimnames(m) <- list(paste0("g", 1:200), paste0("S1#", sprintf("BC%02d-1", 1:50)))
BPCells::write_matrix_dir(m, "bp")
obj <- Seurat::CreateSeuratObject(BPCells::open_matrix_dir("bp"))
stopifnot(ncol(obj) == 50, sum(obj$nCount_RNA) == sum(m), identical(colnames(obj), colnames(m)),
          identical(colnames(subset(obj, cells = colnames(m)[1:5])), colnames(m)[1:5]))

# hdf5r round trip
h <- hdf5r::H5File$new("t.h5", mode = "w"); h[["x"]] <- 1:10; h$close_all()
h <- hdf5r::H5File$new("t.h5", mode = "r"); stopifnot(identical(h[["x"]][], 1:10)); h$close_all()

# scDblFinder (RNA) on simulated data with doublets; mclust on two populations
sce <- scDblFinder::scDblFinder(scDblFinder::mockDoubletSCE(), BPPARAM = BiocParallel::SerialParam())
stopifnot(all(c("scDblFinder.score", "scDblFinder.class") %in% names(SummarizedExperiment::colData(sce))))
x <- rbind(matrix(rnorm(400, 0), ncol = 2), matrix(rnorm(400, 5), ncol = 2))
stopifnot(mclust::Mclust(x, G = 2, modelNames = "VVV", verbose = FALSE)$G == 2)

# Synthetic fragments: 60 cells on chr1/chr2, 40% of fragments at the TSS of 20 toy genes
tss <- data.frame(chr = rep(c("chr1", "chr2"), each = 10), pos = rep(1e6 + (1:10) * 5e4, 2))
frag <- do.call(rbind, lapply(1:60, function(i) {
  n <- 3000; at_tss <- runif(n) < 0.4; g <- sample(nrow(tss), n, replace = TRUE)
  chr <- ifelse(at_tss, tss$chr[g], sample(c("chr1", "chr2"), n, replace = TRUE))
  start <- ifelse(at_tss, tss$pos[g] + round(rnorm(n, 0, 40)), round(runif(n, 1e6, 2e6)))
  data.frame(chr, start, end = start + sample(60:400, n, replace = TRUE), bc = sprintf("BC%02d-1", i), n = 1)
}))
frag <- unique(frag[order(frag$chr, frag$start, frag$end, frag$bc), ])
write.table(frag, "frags.tsv", sep = "\t", quote = FALSE, row.names = FALSE, col.names = FALSE)
Rsamtools::bgzip("frags.tsv", "frags.tsv.gz")
Rsamtools::indexTabix("frags.tsv.gz", format = "bed")

# AMULET on the fragment file
am <- scDblFinder::amulet("frags.tsv.gz")
stopifnot(nrow(am) == 60, "p.value" %in% colnames(am))

# ArchR: gene annotation from GRanges (as the pipeline builds it from a GTF), hg38 genome annotation. ArchR
# 1.0.3 under Bioconductor 3.23 needs a gene and TSS on every chromosome of the Arrow file (all of the genome's,
# with or without fragments): it splits the annotation by chromosome with base R's split(), which keeps only
# chromosomes in use, and indexes the result by the Arrow file's chromosomes ("Chromosome NA not in ArrowFile").
# So the 20 toy genes near the fragments, plus one gene on each other chromosome, as in a real annotation.
addArchRThreads(1)
addArchRGenome("hg38")
genomeAnno <- getArchRGenome(genomeAnnotation = TRUE)
chroms <- setdiff(as.character(seqnames(genomeAnno$chromSizes)), "chrM")
others <- setdiff(chroms, unique(tss$chr))
genes <- GRanges(c(tss$chr, others), IRanges(c(tss$pos, rep(1e6, length(others))), width = 2e4), strand = "+",
                 seqinfo = Seqinfo(chroms))
genes$gene_id <- paste0("G", seq_along(genes)); genes$symbol <- paste0("Gene", seq_along(genes))
geneAnno <- createGeneAnnotation(genes = genes, exons = genes, TSS = resize(genes, 1, "start"))
arrow <- createArrowFiles(inputFiles = c(S1 = "frags.tsv.gz"), sampleNames = "S1", outputNames = "S1",
                          geneAnnotation = geneAnno, genomeAnnotation = genomeAnno,
                          minTSS = 0, minFrags = 100, maxFrags = 1e7, excludeChr = "chrM",
                          addTileMat = FALSE, addGeneScoreMat = FALSE, threads = 1, force = TRUE,
                          QCDir = "QualityControl", logFile = "archr.log")
stopifnot(file.exists("S1.arrow"), length(list.files("QualityControl", recursive = TRUE, pattern = "pdf$")) > 0)
proj <- ArchRProject(ArrowFiles = arrow, outputDirectory = "proj", copyArrows = FALSE,
                     geneAnnotation = geneAnno, genomeAnnotation = genomeAnno, showLogo = FALSE)
cd <- getCellColData(proj)
stopifnot(nrow(cd) == 60, all(startsWith(rownames(cd), "S1#BC")), median(cd$TSSEnrichment) > 5)
proj <- addTileMatrix(proj, tileSize = 500, force = TRUE)
tm <- getMatrixFromProject(proj, "TileMatrix", binarize = TRUE)
stopifnot(ncol(tm) == 60)

# BPCells reads the fragment file (every fragment, per chromosome)
bf <- BPCells::open_fragments_10x("frags.tsv.gz")
stopifnot(sum(BPCells::nucleosome_counts(bf)$nFrags) == nrow(frag),
          sum(BPCells::nucleosome_counts(BPCells::select_chromosomes(bf, "chr2"))$nFrags) == sum(frag$chr == "chr2"))

# BSgenomeForge (0.3.0): a 2bit file -> BSgenome data package, installed from its folder into a library outside
# the image (as align_10x_HPV does next to each reference; a folder needs no tar, which the image's Ubuntu tar
# cannot extract on Sherlock's 3.10 kernel). ArchR reads the genome through the package name.
dna <- Biostrings::DNAStringSet(c(chrA = paste(sample(c("A", "C", "G", "T"), 5e4, TRUE), collapse = ""),
                                 virusX = paste(sample(c("A", "C", "G", "T"), 8000, TRUE), collapse = "")))
rtracklayer::export.2bit(dna, "toy.2bit")
pkgdir <- suppressMessages(BSgenomeForge::forgeBSgenomeDataPkgFromTwobitFile(
  "toy.2bit", organism = "Homo sapiens", provider = "smoketest", genome = "toy1",
  pkg_maintainer = "smoke test <noreply@example.org>", circ_seqs = character(0), destdir = "."))
dir.create("bsg_lib")
stopifnot(system2(file.path(R.home("bin"), "R"), c("CMD", "INSTALL", "--library=bsg_lib", pkgdir),
                  stdout = FALSE, stderr = FALSE) == 0)
.libPaths(c(normalizePath("bsg_lib"), .libPaths()))
pkg <- "BSgenome.Hsapiens.smoketest.toy1"
bsg <- getExportedValue(pkg, pkg)
stopifnot(identical(as.integer(GenomeInfoDb::seqlengths(bsg)), c(50000L, 8000L)),
          identical(as.character(Biostrings::getSeq(bsg, "virusX")), as.character(dna[["virusX"]])))
ga <- createGenomeAnnotation(genome = pkg, chromSizes = GRanges(c("chrA", "virusX"), IRanges(1, c(5e4, 8000))),
                             blacklist = GRanges())
stopifnot(ga$genome == pkg, length(ga$chromSizes) == 2)
ArchR:::.checkMacs2Options("macs3")  # stops unless `macs3 callpeak` has --shift

cat("single-cell smoke test OK: Seurat", as.character(packageVersion("Seurat")), "BPCells",
    as.character(packageVersion("BPCells")), "ArchR", as.character(packageVersion("ArchR")), "\n")
