# Development notes (handoff)

Planned work for this repo. README.md documents the images; CHANGELOG.md has what was done. On Sherlock,
read `/etc/agents/AGENTS.md` (and the topic files it names) at the start of every session and after resuming
from a summary.

## Planned: a BSgenome with the HPV contigs, for ArchR (requested 2026-12-07, from preprocess_10x_HPV)
Not started. The user wants peak calling on the HPV genome(s), then motif enrichment and footprinting, in
ArchR. ArchR loads the genome sequence through an installed BSgenome package: `createGenomeAnnotation()` keeps
only `bsg@pkgname`. The sequence is read by `addPeakSet()` / `addReproduciblePeakSet()` (peak GC content),
`addMotifAnnotations()` and `getFootprints()`. Gene scores, tiles, coverages and tracks need only chromosome
sizes.

- **Order.**
  1. align_10x_HPV first: rotating the HPV contigs, so that the URR is not cut at position 1 (see its
     DEV_NOTES.md, "Planned"), then re-aligning.
  2. This repo: the BSgenome, built from that reference's FASTA (`<reference>/fasta/genome.fa`: GRCh38-2024-A
     plus the HPV contigs). The sequence must match the reference that the fragments were aligned to.
  3. preprocess_10x_HPV: HPV read into the Arrow files once; QC and the first clustering stay human-only
     (`excludeChr`); the HPV ORFs from the reference's `hpv_build/viral_orfs.gtf` go into the gene annotation.
- **Tools.** Image 0.2.0 has BSgenome 1.80.0, whose `forgeBSgenomeDataPkg()` now calls BSgenomeForge, which is
  not installed. Add BSgenomeForge to `bioc_pkgs` (README, "Extending the image"). The forged package is about
  800 MB (hg38 as 2bit).
- **Open design question (the user's).** Where a reference-specific data package should live:
  - in the image, which means one image version per reference;
  - or built once per reference, outside the image (e.g. next to the reference on Oak), with `hpv_exec`
    adding it to R's library path. The rule so far is that every R package comes from the images.
- ArchR's genome annotation also needs chromosome sizes (hg38 primary plus the HPV contigs) and a blacklist
  (ENCODE hg38; none for HPV).
