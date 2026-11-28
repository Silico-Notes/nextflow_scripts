#!/usr/bin/env bash
set -euo pipefail

PROJECT_DIR="${PROJECT_DIR:-./data}"
WORK_DIR="${WORK_DIR:-./work_prod_fast}"
OUT_DIR="${OUT_DIR:-./results/hisat2_prod}"
SAMPLESHEET="${SAMPLESHEET:-./samplesheets_templates/samplesheet_fastq_template.csv}"
REF_INDEX="${REF_INDEX:-./reference/hisat2_index/genome_tran}"

mkdir -p "${WORK_DIR}" "${OUT_DIR}/bam" "${OUT_DIR}/logs" "${OUT_DIR}/multiqc"

echo "=== Running Fast HISAT2 Alignment Pipeline ==="
nextflow run workflows/step3_hisat2_prod_fast.nf \
    -c configs/prod_fast_nextflow.config \
    --samplesheet "${SAMPLESHEET}" \
    --hisat2_index "${REF_INDEX}" \
    --outdir "${OUT_DIR}" \
    -work-dir "${WORK_DIR}"

echo "Fast HISAT2 pipeline finished successfully."
