nextflow.enable.dsl = 2

params.samplesheet = './samplesheets_templates/samplesheet_bam_template.csv'
params.gtf = './reference/annotation.gtf'
params.outdir = './results/stringtie_quant'

process STRINGTIE_QUANT {
    tag "${sample_id} [${cohort} | ${strandedness}]"
    container "${params.container ?: 'rnaseq/stringtie:latest'}"
    publishDir path: { "${params.outdir}/ballgown/${sample_id}" }, mode: 'copy', pattern: "*.{gtf,ctab}"
    publishDir "${params.outdir}/gene_abund",            mode: 'copy', pattern: "*_gene_abund.tsv"
    cpus 8
    memory '6 GB'

    input:
    tuple val(sample_id), val(cohort), val(strandedness), path(bam), path(bai)
    path(gtf)

    output:
    tuple val(sample_id), path("${sample_id}.gtf"), emit: gtf_files
    path("*.ctab"),                                 emit: ctab_files
    path("${sample_id}_gene_abund.tsv"),            emit: gene_abund_files

    script:
    def strand_flag = ""
    if (strandedness == "RF") {
        strand_flag = "--rf"
    } else if (strandedness == "FR") {
        strand_flag = "--fr"
    } else if (strandedness == "unstranded") {
        strand_flag = ""
    } else {
        error "Invalid strandedness '${strandedness}' for ${sample_id}."
    }
    """
    #!/usr/bin/env bash
    set -euo pipefail

    stringtie \
        -p 8 \
        -e \
        -B \
        ${strand_flag} \
        -G ${gtf} \
        -A ${sample_id}_gene_abund.tsv \
        -o ${sample_id}.gtf \
        ${bam}
    """
}

workflow {
    gtf_ch = Channel.value(file(params.gtf, checkIfExists: true))

    bams_ch = Channel
        .fromPath(params.samplesheet)
        .splitCsv(header: true)
        .map { row ->
            tuple(
                row.sample_id.trim(),
                row.cohort.trim(),
                row.strandedness.trim(),
                file(row.bam.trim(), checkIfExists: true),
                file(row.bai.trim(), checkIfExists: true)
            )
        }

    STRINGTIE_QUANT(bams_ch, gtf_ch)
}
