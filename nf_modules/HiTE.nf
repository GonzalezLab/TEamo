process HiTE {
    tag "$meta.id"
    label 'process_high'

    container 'kanghu/hite:3.3.3'

    storeDir "${params.outdir}/${meta.species}/${meta.strain}/RM2_output"

    input:
    tuple val(meta), path(clean_genome), path(rm2_lib_file)

    output:
    tuple val(meta), path("HiTE-families.fa"), emit: families

    script:
    def prefix = task.ext.prefix ?: "${meta.id}"
    def threads = task.ext.threads ?: task.cpus
    
    """
    # Model Repeats with HiTE
    mkdir ./HiTE_tmp

    python /HiTE/main.py \\
    --genome ${clean_genome} \\
    --thread ${threads} \\
    --out_dir HiTE_output

    # we use this file name so TEammo accepts it
    # if has no classification (low confidence models), add one
    sed '/>/ {/#/! s/\$/#Unknown/g}' HiTE_output/all_TE.fa > HiTE-families.fa

    """

}