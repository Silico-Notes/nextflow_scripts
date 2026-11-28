nextflow.enable.dsl = 2

params.samplesheet = './samplesheets_templates/samplesheet_fastq_template.csv'
params.hisat2_index = './reference/hisat2_index/genome_tran'
params.pilot_logs = './results/hisat2_pilot/logs'
params.outdir = './results/hisat2_prod'

process HISAT2_ALIGN {
    tag "${sample_id} [${cohort} | ${strandedness}]"
    container "${params.container ?: 'rnaseq/hisat2:latest'}"
    publishDir "${params.outdir}/bam",  mode: 'copy', pattern: "*.sorted.bam*"
    publishDir "${params.outdir}/logs", mode: 'copy', pattern: "*_{hisat2_summary,flagstat,samtools_stats,quickcheck}.txt"
    cpus 6
    memory '8 GB'

    input:
    tuple val(sample_id), val(cohort), val(strandedness), path(read1), path(read2)
    path(index_files)

    output:
    tuple val(sample_id), val(cohort), val(strandedness), path("${sample_id}.sorted.bam"), path("${sample_id}.sorted.bam.bai"), emit: bam_files
    path("${sample_id}_hisat2_summary.txt"), emit: hisat2_logs
    path("${sample_id}_flagstat.txt"),       emit: flagstat_logs
    path("${sample_id}_samtools_stats.txt"), emit: stats_logs
    path("${sample_id}_quickcheck.txt"),     emit: quickcheck_logs

    script:
    def idx_base = file(params.hisat2_index).name
    def strand_arg = ""
    if (strandedness == "RF") {
        strand_arg = "--rna-strandness RF"
    } else if (strandedness == "FR") {
        strand_arg = "--rna-strandness FR"
    } else if (strandedness == "unstranded") {
        strand_arg = ""
    } else {
        error "Invalid strandedness '${strandedness}' for ${sample_id}."
    }
    """
    #!/usr/bin/env bash
    set -euo pipefail

    set +e
    hisat2 \\
        -p 4 \\
        --dta \\
        ${strand_arg} \\
        --new-summary \\
        --summary-file ${sample_id}_hisat2_summary.txt \\
        -x ${idx_base} \\
        -1 ${read1} \\
        -2 ${read2} \\
        | samtools sort -@ 1 -m 1G -o ${sample_id}.sorted.bam -
    pipe_status=("\${PIPESTATUS[@]}")
    set -e

    if [ "\${pipe_status[0]}" -ne 0 ] || [ "\${pipe_status[1]}" -ne 0 ]; then
        echo "ERROR: Pipeline failed for ${sample_id} (hisat2_exit=\${pipe_status[0]}, samtools_sort_exit=\${pipe_status[1]})" >&2
        exit 1
    fi

    samtools index -@ 4 ${sample_id}.sorted.bam
    samtools quickcheck -v ${sample_id}.sorted.bam
    echo "QUICKCHECK_PASS: ${sample_id}.sorted.bam" > ${sample_id}_quickcheck.txt
    samtools flagstat -@ 4 ${sample_id}.sorted.bam > ${sample_id}_flagstat.txt
    samtools stats -@ 4 ${sample_id}.sorted.bam > ${sample_id}_samtools_stats.txt
    """
}

process MULTIQC_HISAT2 {
    container 'quay.io/biocontainers/multiqc:1.23--pyhdfd78af_0'
    publishDir "${params.outdir}/multiqc", mode: 'copy'
    cpus 2
    memory '2 GB'

    input:
    path(qc_files)

    output:
    path("multiqc_hisat2_report.html")
    path("multiqc_hisat2_report_data")

    script:
    """
    export HOME=/tmp
    multiqc . -n multiqc_hisat2_report.html
    """
}

workflow {
    index_ch = Channel
        .fromPath("${params.hisat2_index}.[1-8].ht2")
        .collect()
        .map { files ->
            if (files.size() != 8) {
                error "Expected exactly 8 .ht2 index files, found ${files.size()}."
            }
            files
        }

    samples_ch = Channel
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

    pilot_logs_ch = file(params.pilot_logs).exists() ? Channel.fromPath("${params.pilot_logs}/*_{hisat2_summary,flagstat,samtools_stats}.txt") : Channel.empty()

    HISAT2_ALIGN(samples_ch, index_ch)
    MULTIQC_HISAT2(
        HISAT2_ALIGN.out.hisat2_logs
            .mix(HISAT2_ALIGN.out.flagstat_logs)
            .mix(HISAT2_ALIGN.out.stats_logs)
            .mix(pilot_logs_ch)
            .collect()
    )
}
