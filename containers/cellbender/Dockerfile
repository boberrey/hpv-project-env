# CellBender 0.4.0 for the HPV project (same image definition as rna-flex-preprocess's CellBender image).
# Same Python environment as the official image (us.gcr.io/broad-dsde-methods/cellbender:v0.4.0),
# except that torch is built for CUDA 12.6 instead of 13.0, so it runs on NVIDIA drivers >= 525
# (CUDA 13.0 needs >= 580; Sherlock's GPU nodes have 550).
# requirements.txt = the official image's `pip freeze`, without torch, triton and the CUDA packages.
# Built and pushed by .github/workflows/build-cellbender-image.yml. Bump VERSION for every change.
FROM python:3.12-slim@sha256:5e2bdb1b0d542d5039cffb8181c65930093949194a65c365dfb1b0fe13a4fa5b

COPY requirements.txt VERSION /opt/cellbender/
RUN pip install --no-cache-dir --extra-index-url https://download.pytorch.org/whl/cu126 \
        torch==2.13.0+cu126 -r /opt/cellbender/requirements.txt \
    && pip install --no-cache-dir --no-deps cellbender==0.4.0 \
    && pip check \
    && cellbender --version \
    && python -c "import torch; assert torch.version.cuda.startswith('12.6'), torch.version.cuda"
