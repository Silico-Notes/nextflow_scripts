#!/usr/bin/env bash
set -euo pipefail

REF_DIR="${REF_DIR:-./reference/kallisto_index}"
DOCKER_IMAGE="${DOCKER_IMAGE:-rnaseq/kallisto:latest}"

mkdir -p "${REF_DIR}"

echo "=== Building Kallisto container if needed ==="
docker build -t "${DOCKER_IMAGE}" ../docker/kallisto/

echo "=== Generating Kallisto index from transcriptome FASTA ==="
# User supplies transcripts FASTA at ${REF_DIR}/transcripts.fa.gz
if [ -f "${REF_DIR}/transcripts.fa.gz" ]; then
    docker run --rm -v "${REF_DIR}:/ref:rw" "${DOCKER_IMAGE}" \
        kallisto index -i /ref/transcriptome.idx /ref/transcripts.fa.gz
fi
