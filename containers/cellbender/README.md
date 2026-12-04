# CellBender image

CellBender 0.4.0 (same results as 0.3.2; 0.4.0 only updated Python support), built from this folder by
GitHub Actions (`.github/workflows/build-cellbender-image.yml`) as
`ghcr.io/boberrey/hpv-project-cellbender:<VERSION>` and pinned by digest in `config.sh` (`CB_IMAGE`).
The image definition is copied unchanged from rna-flex-preprocess (`containers/cellbender`), so both
projects run the same CellBender environment (`pip_freeze.txt` is identical).

Why not the official image (`us.gcr.io/broad-dsde-methods/cellbender:v0.4.0`)? Its torch is built
for CUDA 13.0, which needs NVIDIA driver >= 580; Sherlock's GPU nodes have driver 550, so torch
cannot see the GPU. This image has the official image's exact Python packages
(`requirements.txt` = its `pip freeze` minus torch, triton and the CUDA packages) with torch
2.13.0 built for CUDA 12.6, which runs on drivers >= 525.

- `pip_freeze.txt`: this image's Python environment. `check_cb_image` (env.sh) compares the image's
  `pip freeze` with it through `CB_FREEZE_MD5`.
- `gpu_check.sbatch`: checks that the image can use a cluster's GPUs (run it first on a new HPC).
- Results are bit-identical only on the same GPU model: pipelines pin one (`--constraint=GPU_SKU:L40S`).
