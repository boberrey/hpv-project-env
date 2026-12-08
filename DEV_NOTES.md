# Development notes (handoff)

Planned work for this repo. README.md documents the images; CHANGELOG.md has what was done. On Sherlock,
read `/etc/agents/AGENTS.md` (and the topic files it names) at the start of every session and after resuming
from a summary.

## Planned: image 0.3.0 with BSgenomeForge and MACS2, for HPV in ArchR (requested 2026-12-07)
Not started here. The user wants peak calling on the HPV genome(s), then motif enrichment and footprinting, in
ArchR. ArchR loads the genome sequence through an installed BSgenome package: `createGenomeAnnotation()` keeps
only `bsg@pkgname`. The sequence is read by `addPeakSet()` / `addReproduciblePeakSet()` (peak GC content),
`addMotifAnnotations()` and `getFootprints()`. Gene scores, tiles, coverages and tracks need only chromosome
sizes.

- **Decided (user, 2026-12-07, in align_10x_HPV's session):** the BSgenome is forged per reference by
  align_10x_HPV, from `<reference>/fasta/genome.fa`, and installed next to the reference on Oak
  (`<ref>/bsgenome/library`), not in the image. This answers the earlier open question (image vs Oak).
- **What this repo provides** (align_10x_HPV's "Phase B"): image 0.3.0 with
  - BSgenomeForge (Bioconductor; add it to `bioc_pkgs`, README "Extending the image"). Image 0.2.0 has BSgenome
    1.80.0, whose `forgeBSgenomeDataPkg()` now calls BSgenomeForge, which is not installed;
  - MACS2 (bioconda): ArchR's `addReproduciblePeakSet()` needs it for any genome, and image 0.2.0 has none.
- **Order:**
  1. align_10x_HPV v0.2.0 (in progress): HPV contigs rotated to start at L2, so that the URR is not cut at
     PaVE position 1; reference `GRCh38-2024-A_HPV2_v2`; the cohort re-aligned.
  2. This repo: image 0.3.0. Then align_10x_HPV pins it, forges the BSgenome and smoke-tests ArchR.
  3. preprocess_10x_HPV: HPV read into the Arrow files once; QC and the first clustering stay human-only
     (`excludeChr`); the reference's `hpv_build/viral_orfs.gtf` for the HPV gene annotation.
- align_10x_HPV's DEV_NOTES ("Phase B") has the details, including ArchR 1.0.3's traps for a custom genome
  (chromSizes, blacklist, `genomeSize`, MACS2 settings).
