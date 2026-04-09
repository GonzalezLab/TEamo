process Genome_Clean {
    tag "$meta.id"
    label 'process_low'

    conda "${projectDir}/TEammo.yml"

    publishDir path: "${params.outdir}/${meta.species}/${meta.strain}/0_raw"

    input:
    tuple val(meta), path(fasta), path(rm2_lib_file)

    output:
    tuple val(meta), path("assembly_for_TEammo.fasta"), path(rm2_lib_file), emit: fasta

    when:
    task.ext.when == null || task.ext.when

    script:
    def threads = task.ext.pa_threads ?: task.cpus
    
    """

    # Remove any softmasking
    # Truncate seq names to max 20 characters
    seqkit seq -j ${threads} -u ${fasta} | \
    seqkit replace -p '^(.{20}).*' -r '\$1' > genome_clean_tmp.fa
    mv genome_clean_tmp.fa assembly_for_TEammo.fasta
    
    """
    stub:
    def threads = task.ext.pa_threads ?: task.cpus

    """

    # Step 1: Get 7 longest sequences
    seqkit seq -j ${threads} -u ${fasta} | \
    seqkit sort -l -r > sorted.fa
    seqkit head -n 7 sorted.fa > subset.fa

    # Step 2: Cap at 150 kb each
    seqkit subseq -j ${threads} -r 1:150000 subset.fa > assembly_for_TEammo.fasta

    """

}