#!/usr/bin/env bash
set -euo pipefail

OUT_DIR="${OUT_DIR:-./results/stringtie_quant}"
mkdir -p "${OUT_DIR}/ballgown" "${OUT_DIR}/gene_abund"

echo "StringTie output directories prepared at: ${OUT_DIR}"
