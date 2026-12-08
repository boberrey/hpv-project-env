# Development notes (handoff)

Planned work for this repo. README.md documents the images; CHANGELOG.md has what was done. On Sherlock,
read `/etc/agents/AGENTS.md` (and the topic files it names) at the start of every session and after resuming
from a summary.

## Image 0.3.0 (done 2026-12-07): MACS3 and BSgenomeForge, for HPV in ArchR (requested 2026-12-07)
The user wants peak calling on the HPV genome(s), then motif enrichment and footprinting, in ArchR. ArchR loads
the genome sequence through an installed BSgenome package: `createGenomeAnnotation()` keeps only `bsg@pkgname`.
The sequence is read by `addPeakSet()` / `addReproduciblePeakSet()` (peak GC content), `addMotifAnnotations()`
and `getFootprints()`. Gene scores, tiles, coverages and tracks need only chromosome sizes.

- **Decided (user, 2026-12-07, in align_10x_HPV's session):** the BSgenome is forged per reference by
  align_10x_HPV, from `<reference>/fasta/genome.fa`, and installed next to the reference on Oak
  (`<ref>/bsgenome/library`), not in the image. The user gave the go for the image change on 2026-12-07
  (the preprocess_10x_HPV agent had finished).
- **This repo** (commit "Image 0.3.0 ..."): `environment.yml` + `macs3=3.1.0`, `install_packages.R` +
  BSgenomeForge, smoke tests, VERSION 0.3.0, README, CHANGELOG. MACS3, not MACS2: see CHANGELOG.
- **Done (2026-12-07):** pushed, built (digest sha256:823a791a...cae16), pulled to `CONTAINER_DIR`, lockfiles
  and `HPV_LOCK_MD5` committed (CHANGELOG 0.3.0; the first pull's `mksquashfs` segfault on sh02-16n11 is
  noted there). 0.1.0 and 0.2.0 stay in `CONTAINER_DIR` for the repos that pin them.
- **Next:** align_10x_HPV pins 0.3.0 after its v2 cohort run and forges the BSgenome (its DEV_NOTES, "Phase
  B"). preprocess_10x_HPV moves to 0.3.0 when it needs MACS3 or the BSgenome.
- align_10x_HPV's DEV_NOTES ("Phase B") has ArchR 1.0.3's traps for a custom genome (chromSizes, blacklist,
  `genomeSize`, MACS settings).
