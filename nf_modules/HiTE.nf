process HiTE {
    tag "$meta.id"
    label 'process_high'

    // HiTE, version 3.3.3
    container 'kanghu/hite:3.3.3'

    // Publish    
    publishDir path: { PublishUtils.getPublishDir(params, 'RM2_output', meta) }, 
        pattern: "RM2-Heliano-families.fa", 
        mode: "copy"
    
    publishDir path: { PublishUtils.getPublishDir(params, 'RM2_output', meta) }, 
        pattern: "${meta.id}-rmod.log", 
        mode: "copy"
    
    input:
    tuple val(meta), path(clean_genome), path(translation), path(indices)

    output:
    tuple val(meta), path("RM2-Heliano-families.fa"), emit: families
    tuple val(meta), path("${meta.id}-rmod.log"), emit: log

    when:
    task.ext.when == null || task.ext.when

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
    sed '/>/ {/#/! s/\$/#Unknown/g}' HiTE_output/all_TE.fa > RM2-Heliano-families.fa
    cat <<-LOG_PLACEHOLDER > ${prefix}-rmod.log
        
    
    """

}