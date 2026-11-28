nextflow.enable.dsl = 2

params.samplesheet = './samplesheets_templates/samplesheet_fastq_template.csv'
params.outdir      = './results'
params.dry_run     = false

process TRIM_GALORE {
    tag "${sample_id}"
    container 'quay.io/biocontainers/trim-galore:0.6.10--hdfd78af_0'
    publishDir "${params.outdir}/02_trimmed_reads",    mode: 'copy', pattern: "*_val_{1,2}.fq.gz"
    publishDir "${params.outdir}/02_trimming_reports", mode: 'copy', pattern: "*_trimming_report.txt"
    publishDir "${params.outdir}/02_fastqc_trimmed",   mode: 'copy', pattern: "*_fastqc.{html,zip}"
    cpus 8
    memory '6 GB'

    input:
    tuple val(sample_id), path(fastq_1), path(fastq_2)

    output:
    tuple val(sample_id), path("*_val_1.fq.gz"), path("*_val_2.fq.gz"), emit: trimmed_reads
    path("*_trimming_report.txt"), emit: trim_reports
    path("*_fastqc.{html,zip}"),   emit: fastqc_files

    script:
    """
    trim_galore \
        --paired \
        --quality 20 \
        --stringency 3 \
        --length 25 \
        --cores 3 \
        --gzip \
        --fastqc \
        ${fastq_1} ${fastq_2}
    """
}

process MULTIQC_TRIMMED {
    container 'quay.io/biocontainers/multiqc:1.23--pyhdfd78af_0'
    publishDir "${params.outdir}/02_multiqc_trimmed", mode: 'copy'
    cpus 2
    memory '2 GB'

    input:
    path(qc_files)

    output:
    path("multiqc_trimmed_report.html")
    path("multiqc_trimmed_report_data")

    script:
    """
    export HOME=/tmp
    multiqc . -n multiqc_trimmed_report.html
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

    TRIM_GALORE(reads_ch)
    MULTIQC_TRIMMED(
        TRIM_GALORE.out.trim_reports
            .mix(TRIM_GALORE.out.fastqc_files)
            .collect()
    )
}
