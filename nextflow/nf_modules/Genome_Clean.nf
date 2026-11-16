process Genome_Clean {
    tag "$meta.id"
    label 'process_low'

    conda '/hddraid5/home/dmckeown/.conda/envs/TEamo'

    storeDir "${params.outdir}/${meta.species}/${meta.strain}/0_raw"

    input:
    tuple val(meta), path(fasta), val(rawLib)

    output:
    tuple val(meta), path("assembly_for_TEamo.fasta"), val(rawLib), emit: fasta

    script:
    def threads = task.ext.pa_threads ?: task.cpus
    
    """

    # Remove any softmasking
    # Truncate seq names to max 20 characters
    seqkit seq -j ${threads} -u ${fasta} | \
    seqkit replace -p '^(.{20}).*' -r '\$1' > genome_clean_tmp.fa
    mv genome_clean_tmp.fa assembly_for_TEamo.fasta
    
    """
    stub:
    def threads = task.ext.pa_threads ?: task.cpus

    """

    # Step 1: Get 7 longest sequences
    seqkit seq -j ${threads} -u ${fasta} | \
    seqkit sort -l -r > sorted.fa
    seqkit head -n 7 sorted.fa > subset.fa

    # Step 2: Cap at 150 kb each
    seqkit subseq -j ${threads} -r 1:150000 subset.fa > assembly_for_TEamo.fasta

    """

}