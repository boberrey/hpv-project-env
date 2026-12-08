#!/bin/bash
# Smoke test of the image: every tool runs, Python packages import, R writes a PDF in Arial,
# bowtie2/samtools/pysam work together on a tiny genome, and the single-cell R stack works
# (smoke_test_singlecell.R: BPCells, Seurat, scDblFinder, mclust, ArchR on a synthetic fragment file, a BSgenome
# forged and installed outside the image), and MACS3 calls a toy peak. Run at build time; can be re-run with
#   apptainer exec <sif> bash /opt/hpv-project-env/smoke_test.sh
set -euo pipefail
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
cd "$tmp"

for tool in bowtie2 bowtie2-build minimap2 samtools bgzip tabix pigz mash blastn dustmasker makeblastdb fasterq-dump macs3; do
    command -v "$tool" > /dev/null || { echo "missing: $tool" >&2; exit 1; }
done
python -c "import numpy, pandas, scipy, pysam, Bio; print('python', __import__('sys').version.split()[0], 'pysam', pysam.__version__)"

# A random 5 kb genome, reads drawn from it, aligned and read back with pysam
python - <<'EOF'
import random
random.seed(1)
g = "".join(random.choice("ACGT") for _ in range(5000))
open("g.fa", "w").write(">g\n" + g + "\n")
with open("r.fq", "w") as f:
    for i in range(100):
        s = random.randrange(0, 4950)
        f.write(f"@r{i}\n{g[s:s+50]}\n+\n{'I'*50}\n")
EOF
bowtie2-build -q g.fa g
bowtie2 --no-unal -x g -U r.fq 2> /dev/null | samtools sort -o r.bam -
samtools index r.bam
python -c "import pysam; n = pysam.AlignmentFile('r.bam').mapped; assert n == 100, n"
minimap2 -ax sr g.fa r.fq 2> /dev/null | samtools view -c -F 4 - | grep -qx 100
mash sketch -o g g.fa > /dev/null 2>&1
dustmasker -in g.fa -outfmt acclist > /dev/null

# MACS3 with the arguments ArchR's addReproduciblePeakSet() passes: one peak at 50 kb over a background
python - <<'EOF'
import random
random.seed(1)
with open("t.bed", "w") as f:
    for i in range(3000):
        s = random.randrange(0, 99800); f.write(f"chrA\t{s}\t{s + 1}\tr{i}\t0\t+\n")
    for i in range(300):
        s = 50000 + int(random.gauss(0, 50)); f.write(f"chrA\t{s}\t{s + 1}\tp{i}\t0\t+\n")
EOF
macs3 callpeak -g 1e5 --name t --treatment t.bed --outdir . --format BED --call-summits --keep-dup all \
    --nomodel --nolambda --shift -75 --extsize 150 -q 0.1 > macs3.log 2>&1
awk '$2 > 49800 && $2 < 50200' t_summits.bed | grep -q . || { cat macs3.log >&2; echo "macs3: no summit at the peak" >&2; exit 1; }

# R: plotting packages and an Arial PDF
Rscript -e 'suppressPackageStartupMessages({library(ggplot2); library(patchwork); library(ggrastr); library(data.table)});
  p <- ggplot(data.frame(x = 1:3, y = 1:3), aes(x, y)) + geom_point() + theme_classic(base_family = "Arial");
  ggsave("t.pdf", p, width = 2, height = 2, device = grDevices::cairo_pdf); stopifnot(file.size("t.pdf") > 0)'
# R: single-cell stack
Rscript "$(dirname "$(readlink -f "$0")")/smoke_test_singlecell.R"
echo "smoke test OK"
