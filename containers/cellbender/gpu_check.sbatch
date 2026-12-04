#!/bin/bash
#SBATCH --job-name=hpv_gpu_check
#SBATCH --partition=gpu,owners
#SBATCH --gpus=1
#SBATCH --constraint=GPU_SKU:L40S
#SBATCH --cpus-per-task=2
#SBATCH --mem=8G
#SBATCH --time=00:15:00
#
# Check that the CellBender image can use this cluster's GPUs: driver version, the image's
# torch/CUDA build and GPU architectures, and a small computation on the GPU.
# Usage (from the repo root): sbatch containers/cellbender/gpu_check.sbatch
# The image's torch is built for CUDA 12.6 (NVIDIA driver >= 525) and GPU architectures sm_50-sm_90.
# Requests an L40S, the GPU model the pipelines pin CellBender to.
set -euo pipefail

REPO=$(cd "${SLURM_SUBMIT_DIR:-.}" && git rev-parse --show-toplevel)
source "$REPO/config.sh"
source "$REPO/env.sh"
check_cb_image

echo "host: $(hostname)  job: ${SLURM_JOB_ID:-none}"
nvidia-smi --query-gpu=name,driver_version,compute_cap,memory.total --format=csv
cb_exec cellbender --version 2>&1 | tail -1
cb_exec python - <<'PY'
import torch
print("torch", torch.__version__, "built for CUDA", torch.version.cuda, "archs", torch.cuda.get_arch_list())
assert torch.cuda.is_available(), "torch cannot use the GPU (driver too old for this CUDA build?)"
x = torch.randn(2000, 2000, device="cuda")
print("GPU:", torch.cuda.get_device_name(0), "| matmul OK:", float((x @ x).sum()) == float((x @ x).sum()))
PY
echo "GPU check passed"
