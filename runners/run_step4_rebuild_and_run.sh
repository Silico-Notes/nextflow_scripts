#!/usr/bin/env bash
set -euo pipefail

echo "=== Building StringTie Docker container ==="
docker build -t rnaseq/stringtie:latest ../docker/stringtie/

echo "=== Launching StringTie quantification pipeline ==="
bash runners/run_step4_cmd2.sh
