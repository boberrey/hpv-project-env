# Development notes (handoff)

Planned work for this repo. README.md documents the images; CHANGELOG.md has what was done. On Sherlock,
read `/etc/agents/AGENTS.md` (and the topic files it names) at the start of every session and after resuming
from a summary.

## In progress: image 0.3.0 with MACS3 and BSgenomeForge, for HPV in ArchR (requested 2026-12-07)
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
- **Next:** the user pushes (that starts the GitHub Actions build); put the digest and
  `hpv-project-env_0.3.0.sif` in `config.sh`, delete the two lockfiles, `sbatch containers/pull_image.sbatch`,
  set `HPV_LOCK_MD5`, commit (README "Extending the image"). Then align_10x_HPV pins 0.3.0 and forges the
  BSgenome (its DEV_NOTES, "Phase B"). preprocess_10x_HPV moves to 0.3.0 when it needs MACS3.
- align_10x_HPV's DEV_NOTES ("Phase B") has ArchR 1.0.3's traps for a custom genome (chromSizes, blacklist,
  `genomeSize`, MACS settings).
