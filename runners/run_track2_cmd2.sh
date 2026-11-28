#!/usr/bin/env bash
set -euo pipefail

OUT_DIR="${OUT_DIR:-./results/kallisto_quant}"
WORK_DIR="${WORK_DIR:-./work_kallisto}"
SAMPLESHEET="${SAMPLESHEET:-./samplesheets_templates/samplesheet_fastq_template.csv}"
INDEX="${INDEX:-./reference/kallisto_index/transcriptome.idx}"

echo "=== Running Track 2: Kallisto Pseudoalignment Pipeline ==="
nextflow run workflows/step5b_kallisto.nf \
    -c configs/kallisto_nextflow.config \
    --samplesheet "${SAMPLESHEET}" \
    --index "${INDEX}" \
    --outdir "${OUT_DIR}" \
    -work-dir "${WORK_DIR}"

echo "Track 2 Kallisto pseudoalignment finished successfully."
