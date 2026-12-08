# Pinned images of the HPV project. Changing anything here changes the environment version:
# record it in CHANGELOG.md. Analysis repos copy HPV_IMAGE, HPV_SIF and HPV_LOCK_MD5 (and, when they run
# CellBender, CB_IMAGE, CB_SIF and CB_FREEZE_MD5) into their own config.sh (see README.md).

# Where the .sif files live on this HPC (filled by containers/pull_image.sbatch).
# On another HPC, change this line only.
CONTAINER_DIR="$GROUP_HOME/containers/hpv-project"

# Built from containers/hpv by GitHub Actions (image version 0.3.0; 0.2.0 was
# sha256:01c5aa7dcdedf8b94cdcb400f63a14b47c508bc8f690f3bc2c7a94fa6ec2c44d, 0.1.0
# sha256:89b4eb972825554c1a079f828ab8848cdd2b975363308b6ec81da4762859472a, see CHANGELOG.md)
HPV_IMAGE="ghcr.io/boberrey/hpv-project-env@sha256:823a791aee8ff85fc927cf3ea72ba1e124c86c9e8ca604e860e245ba103cae16"
HPV_SIF="$CONTAINER_DIR/hpv-project-env_0.3.0.sif"
# md5 of the image's r_packages.lock.tsv followed by conda.lock (printed by pull_image.sbatch)
HPV_LOCK_MD5="5c43fa0e8c069c8fff2a983e536d52ab"

# CellBender 0.4.0 with torch for CUDA 12.6, built from containers/cellbender by GitHub Actions
# (image version 0.4.0-cu126; see containers/cellbender/README.md)
CB_IMAGE="ghcr.io/boberrey/hpv-project-cellbender@sha256:5abb51d56026d62ec31e5469137485e25c2df754eea2e3fbdc608d360babb1d6"
CB_SIF="$CONTAINER_DIR/hpv-project-cellbender_0.4.0-cu126.sif"
# md5 of the image's `pip freeze` (= containers/cellbender/pip_freeze.txt; printed by pull_image.sbatch)
CB_FREEZE_MD5="a5afb808959f764480acb1026d2864c7"
