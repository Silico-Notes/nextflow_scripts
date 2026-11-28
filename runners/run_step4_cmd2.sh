#!/usr/bin/env bash
set -euo pipefail

OUT_DIR="${OUT_DIR:-./results/stringtie_quant}"
WORK_DIR="${WORK_DIR:-./work_stringtie}"
SAMPLESHEET="${SAMPLESHEET:-./samplesheets_templates/samplesheet_bam_template.csv}"
GTF="${GTF:-./reference/annotation.gtf}"

echo "=== Running Track 1: StringTie Quantification ==="
nextflow run workflows/step4_stringtie.nf \
    -c configs/stringtie_nextflow.config \
    --samplesheet "${SAMPLESHEET}" \
    --gtf "${GTF}" \
    --outdir "${OUT_DIR}" \
    -work-dir "${WORK_DIR}"

echo "StringTie quantification finished successfully."
