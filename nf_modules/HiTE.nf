process HiTE {
    tag "$meta.id"
    label 'process_high'

    conda "${projectDir}/HiTE/environment.yml"

    storeDir "${params.outdir}/${meta.species}/${meta.strain}/RM2_output"

    input:
    tuple val(meta), path(clean_genome)

    output:
    tuple val(meta), path("HiTE-families.fa"), emit: families

    script:
    def prefix = task.ext.prefix ?: "${meta.id}"
    def threads = task.ext.threads ?: task.cpus
    
    """
    python ${projectDir}/HiTE/configure.py
    # source ~/.bashrc #uncomment if it throws an error 
    # Model Repeats with HiTE. Is the temporal dir really needed?
    mkdir ./HiTE_tmp

    python ${projectDir}/HiTE/main.py \\
    --genome ${clean_genome} \\
    --thread ${threads} \\
    --out_dir HiTE_output

    # we use this file name so TEammo accepts it
    # if has no classification (low confidence models), add one
    cat HiTE_output/all_TE.fa | \\
    sed '/^>/ {/#/! s/\$/#Unknown/g}' | \\
    sed '/^>/ {s@[^A-Za-z0-9#>/_-]@-@g}' > HiTE-families.fa
    """

}