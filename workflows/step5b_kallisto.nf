nextflow.enable.dsl = 2

params.samplesheet = './samplesheets_templates/samplesheet_fastq_template.csv'
params.index = './reference/kallisto_index/transcriptome.idx'
params.outdir = './results/kallisto_quant'

process KALLISTO_QUANT {
    tag "${sample_id} [${cohort} | ${strandedness}]"
    container "${params.container ?: 'rnaseq/kallisto:latest'}"
    publishDir path: { "${params.outdir}/quant/${sample_id}" }, mode: 'copy', pattern: "{abundance.tsv,abundance.h5,run_info.json}"
    publishDir "${params.outdir}/logs",                         mode: 'copy', pattern: "*_kallisto.log"
    cpus 8
    memory '6 GB'

    input:
    tuple val(sample_id), val(cohort), val(strandedness), path(r1), path(r2)
    path(idx)

    output:
    tuple val(sample_id), path("abundance.tsv"), path("abundance.h5"), path("run_info.json"), emit: quant_out
    path("${sample_id}_kallisto.log"),                                                         emit: log_out

    script:
    def strand_flag = ""
    if (strandedness == "RF") {
        strand_flag = "--rf-stranded"
    } else if (strandedness == "FR") {
        strand_flag = "--fr-stranded"
    } else if (strandedness == "unstranded") {
        strand_flag = ""
    } else {
        error "Invalid strandedness '${strandedness}' for ${sample_id}."
    }
    """
    #!/usr/bin/env bash
    set -euo pipefail

    kallisto quant \
        -i ${idx} \
        -o . \
        -t 8 \
        ${strand_flag} \
        ${r1} \
        ${r2} \
        2> ${sample_id}_kallisto.log
    """
}

workflow {
    idx_ch = Channel.value(file(params.index, checkIfExists: true))

    reads_ch = Channel
        .fromPath(params.samplesheet)
        .splitCsv(header: true)
        .map { row ->
            tuple(
                row.sample_id.trim(),
                row.cohort.trim(),
                row.strandedness.trim(),
                file(row.fastq_1.trim(), checkIfExists: true),
                file(row.fastq_2.trim(), checkIfExists: true)
            )
        }

    KALLISTO_QUANT(reads_ch, idx_ch)
}
