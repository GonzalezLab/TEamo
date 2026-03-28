process Genome_Clean {
    tag "$meta.id"
    label 'process_low'

    conda "${projectDir}/envs/general.yaml"

    // Publish
    publishDir path: { PublishUtils.getPublishDir(params, '0_raw', meta) }, 
        pattern: "assembly_for_TEammo.fasta", 
        mode: "copy"

    input:
    tuple val(meta), path(fasta)

    output:
    tuple val(meta), path("assembly_for_TEammo.fasta"), emit: fasta

    when:
    task.ext.when == null || task.ext.when

    script:
    def threads = task.ext.pa_threads ?: task.cpus
    
    """


    # Remove any softmasking
    seqkit seq -j ${threads} -u ${fasta} > ${meta.id}.fa.tmp && mv ${meta.id}.fa.tmp assembly_for_TEammo.fasta
    
    """

    stub:
    def threads = task.ext.pa_threads ?: task.cpus

    """

    # Step 1: Get X longest sequences
    seqkit seq -j ${threads} -u ${fasta} | \
    seqkit sort -l -r > sorted.fa
    seqkit head -n 3 sorted.fa > subset.fa

    # Step 2: Cap at X Mb each
    seqkit subseq -j ${threads} -r 1:1000000 subset.fa > assembly_for_TEammo.fasta

    """


}