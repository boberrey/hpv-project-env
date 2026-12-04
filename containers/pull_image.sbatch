#!/bin/bash
#SBATCH --job-name=hpv_pull_image
#SBATCH --partition=satpathy,normal
#SBATCH --cpus-per-task=4
#SBATCH --mem=16G
#SBATCH --time=02:00:00
#
# Pull the pinned images (config.sh) as .sif files into $CONTAINER_DIR: the HPV project image and,
# when CB_IMAGE is set, the CellBender image.
# Usage (from the repo root): sbatch containers/pull_image.sbatch
# An image that is already there is not pulled again. Then each image's package lists are checked
# against the committed copies (containers/hpv/{r_packages.lock.tsv,conda.lock},
# containers/cellbender/pip_freeze.txt; written if missing: commit them) and the md5s for config.sh
# are printed. The HPV image's smoke test runs at the end (CellBender's GPU check: containers/cellbender/gpu_check.sbatch).
set -euo pipefail

REPO=$(cd "${SLURM_SUBMIT_DIR:-.}" && git rev-parse --show-toplevel)
source "$REPO/config.sh"
source "$REPO/env.sh"

export APPTAINER_CACHEDIR="$SCRATCH/.apptainer_cache"
export APPTAINER_TMPDIR="${L_SCRATCH_JOB:-$SCRATCH}/apptainer_tmp"
mkdir -p "$CONTAINER_DIR" "$APPTAINER_TMPDIR"

pull() {  # <image ref> <sif>
    if [[ -f "$2" ]]; then echo "already pulled: $2"; return; fi
    apptainer pull "$2.tmp" "docker://$1"
    mv "$2.tmp" "$2"
}

# HPV project image
pull "$HPV_IMAGE" "$HPV_SIF"
for f in r_packages.lock.tsv conda.lock; do
    committed="$REPO/containers/hpv/$f"
    if [[ -f "$committed" ]]; then
        hpv_exec cat "/opt/hpv-project-env/$f" | cmp -s - "$committed" || { echo "ERROR: image $f differs from $committed" >&2; exit 1; }
    else
        hpv_exec cat "/opt/hpv-project-env/$f" > "$committed"
        echo "wrote $committed: commit it"
    fi
done
md5=$(cat "$REPO/containers/hpv/r_packages.lock.tsv" "$REPO/containers/hpv/conda.lock" | md5sum | cut -d' ' -f1)
echo "HPV_LOCK_MD5=$md5"
[[ "$HPV_LOCK_MD5" == "$md5" ]] || echo "set HPV_LOCK_MD5=\"$md5\" in config.sh (and in analysis repos)"

# CellBender image
if [[ -n "${CB_IMAGE:-}" ]]; then
    pull "$CB_IMAGE" "$CB_SIF"
    committed="$REPO/containers/cellbender/pip_freeze.txt"
    if [[ -f "$committed" ]]; then
        cb_exec pip freeze 2>/dev/null | cmp -s - "$committed" || { echo "ERROR: CellBender image pip freeze differs from $committed" >&2; exit 1; }
    else
        cb_exec pip freeze 2>/dev/null > "$committed"
        echo "wrote $committed: commit it"
    fi
    cb_md5=$(md5sum < "$committed" | cut -d' ' -f1)
    echo "CB_FREEZE_MD5=$cb_md5"
    [[ "${CB_FREEZE_MD5:-}" == "$cb_md5" ]] || echo "set CB_FREEZE_MD5=\"$cb_md5\" in config.sh (and in analysis repos)"
    cb_exec cellbender --version 2>&1 | tail -1
fi

hpv_exec bash /opt/hpv-project-env/smoke_test.sh
echo "Images OK: $HPV_SIF${CB_IMAGE:+, $CB_SIF}"
