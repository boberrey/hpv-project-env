# Shell helpers for running commands in the HPV project images. Source after config.sh:
#   source config.sh; source env.sh
# Analysis repos keep a copy of these functions in their own shared shell file.

# Run a command inside the image. --cleanenv keeps host settings (R_LIBS, PYTHONPATH, ...) out.
# $HOME is mounted in the container, so R would still read ~/.Rprofile and ~/.Renviron (repositories,
# host library paths): R_PROFILE_USER, R_ENVIRON_USER and R_LIBS_USER switch them off.
# Temporary files go to the job's node-local scratch when there is one.
HPV_TMP="${L_SCRATCH_JOB:-${TMPDIR:-/tmp}}"
hpv_exec() {
    apptainer exec --cleanenv --bind "$HPV_TMP" \
        --env TMPDIR="$HPV_TMP",R_PROFILE_USER=/dev/null,R_ENVIRON_USER=/dev/null,R_LIBS_USER=/dev/null \
        "$HPV_SIF" "$@"
}
# CellBender image, with the host's NVIDIA driver (--nv): run it on a GPU node
cb_exec() { apptainer exec --cleanenv --nv --bind "$HPV_TMP" --env TMPDIR="$HPV_TMP",PYTHONNOUSERSITE=1 "$CB_SIF" "$@"; }

# The images must still match the pinned package lists
check_hpv_image() {
    [[ -f "$HPV_SIF" ]] || { echo "ERROR: missing $HPV_SIF; run containers/pull_image.sbatch in hpv-project-env" >&2; return 1; }
    local md5
    md5=$(hpv_exec cat /opt/hpv-project-env/r_packages.lock.tsv /opt/hpv-project-env/conda.lock | md5sum | cut -d' ' -f1)
    [[ "$md5" == "$HPV_LOCK_MD5" ]] || { echo "ERROR: $HPV_SIF packages (md5 $md5) differ from HPV_LOCK_MD5=$HPV_LOCK_MD5" >&2; return 1; }
}
check_cb_image() {
    [[ -f "$CB_SIF" ]] || { echo "ERROR: missing $CB_SIF; run containers/pull_image.sbatch in hpv-project-env" >&2; return 1; }
    local md5
    md5=$(cb_exec pip freeze 2>/dev/null | md5sum | cut -d' ' -f1)
    [[ "$md5" == "$CB_FREEZE_MD5" ]] || { echo "ERROR: $CB_SIF packages (md5 $md5) differ from CB_FREEZE_MD5=$CB_FREEZE_MD5" >&2; return 1; }
}
