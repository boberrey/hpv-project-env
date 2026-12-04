# Pinned images of the HPV project. Changing anything here changes the environment version:
# record it in CHANGELOG.md. Analysis repos copy HPV_IMAGE, HPV_SIF and HPV_LOCK_MD5 (and, when they run
# CellBender, CB_IMAGE, CB_SIF and CB_FREEZE_MD5) into their own config.sh (see README.md).

# Where the .sif files live on this HPC (filled by containers/pull_image.sbatch).
# On another HPC, change this line only.
CONTAINER_DIR="$GROUP_HOME/containers/hpv-project"

# Built from containers/hpv by GitHub Actions (image version 0.1.0)
HPV_IMAGE="ghcr.io/boberrey/hpv-project-env@sha256:89b4eb972825554c1a079f828ab8848cdd2b975363308b6ec81da4762859472a"
HPV_SIF="$CONTAINER_DIR/hpv-project-env_0.1.0.sif"
# md5 of the image's r_packages.lock.tsv followed by conda.lock (printed by pull_image.sbatch)
HPV_LOCK_MD5="aece18a38870cf624be36fddad5d922c"

# CellBender 0.4.0 with torch for CUDA 12.6, built from containers/cellbender by GitHub Actions
# (image version 0.4.0-cu126; see containers/cellbender/README.md)
CB_IMAGE="ghcr.io/boberrey/hpv-project-cellbender@sha256:5abb51d56026d62ec31e5469137485e25c2df754eea2e3fbdc608d360babb1d6"
CB_SIF="$CONTAINER_DIR/hpv-project-cellbender_0.4.0-cu126.sif"
# md5 of the image's `pip freeze` (= containers/cellbender/pip_freeze.txt; printed by pull_image.sbatch)
CB_FREEZE_MD5="a5afb808959f764480acb1026d2864c7"
