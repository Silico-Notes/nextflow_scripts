nextflow.enable.dsl = 2

params.samplesheet = './samplesheets_templates/samplesheet_fastq_template.csv'
params.outdir      = './results'
params.dry_run     = false

process FASTQC_RAW {
    tag "${sample_id}"
    container 'quay.io/biocontainers/fastqc:0.12.1--hdfd78af_0'
    publishDir "${params.outdir}/01_fastqc_raw", mode: 'copy'
    cpus 4
    memory '4 GB'

    input:
    tuple val(sample_id), path(fastq_1), path(fastq_2)

    output:
    path("*.{html,zip}"), emit: qc_files

    script:
    """
    fastqc -t ${task.cpus} ${fastq_1} ${fastq_2}
    """
}

process MULTIQC_RAW {
    container 'quay.io/biocontainers/multiqc:1.23--pyhdfd78af_0'
    publishDir "${params.outdir}/01_multiqc_raw", mode: 'copy'
    cpus 2
    memory '2 GB'

    input:
    path(qc_files)

    output:
    path("multiqc_raw_report.html")
    path("multiqc_raw_report_data")

    script:
    """
    export HOME=/tmp
    multiqc . -n multiqc_raw_report.html
    """
}

workflow {
    reads_ch = Channel
        .fromPath(params.samplesheet)
        .splitCsv(header: true)
        .map { row -> tuple(row.sample_id, file(row.fastq_1), file(row.fastq_2)) }

    if (params.dry_run.toString().toBoolean()) {
        reads_ch = reads_ch.take(2)
    }

    FASTQC_RAW(reads_ch)
    MULTIQC_RAW(FASTQC_RAW.out.qc_files.collect())
}
