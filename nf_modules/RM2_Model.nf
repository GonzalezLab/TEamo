process RM2_Model {
    tag "$meta.id"
    label 'process_high'

    conda "${projectDir}/TEammo.yml"

    // Publish    
    publishDir path: { PublishUtils.getPublishDir(params, 'RM2_output', meta) }, 
        pattern: "${meta.id}-families.fa", 
        mode: "copy"
        // enabled: params.publish_by_sample == false
    
    publishDir path: { PublishUtils.getPublishDir(params, 'RM2_output', meta) }, 
        pattern: "${meta.id}-families.stk", 
        mode: "copy"
    
    publishDir path: { PublishUtils.getPublishDir(params, 'RM2_output', meta) }, 
        pattern: "${meta.id}-rmod.log", 
        mode: "copy"
    
    input:
    tuple val(meta), path(clean_genome), path(translation), path(indices)

    output:
    tuple val(meta), path("${meta.id}-families.fa"), emit: families
    tuple val(meta), path("${meta.id}-families.stk"), emit: stockholm
    tuple val(meta), path("${meta.id}-rmod.log"), emit: log
    tuple val(meta), path("RM_*/"), emit: rundirs, optional: true
    path "versions.yml", emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    def threads = task.ext.threads ?: task.cpus
    
    """
    # Model Repeats
    RepeatModeler \\
         -threads ${threads} \\
         -database ${prefix} \\
         ${args}
        
    # Create versions file
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        repeatmodeler: \$(RepeatModeler --version 2>&1 | sed 's/RepeatModeler version //')
    END_VERSIONS
    """

    stub:
    def prefix = task.ext.prefix ?: "${meta.id}"
    def threads = task.ext.threads ?: task.cpus
    
    """
    # Model Repeats
    RepeatModeler \\
         -threads ${threads} \\
         -database ${prefix} \\
         -quick

    # Create versions file
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        repeatmodeler: \$(RepeatModeler --version 2>&1 | sed 's/RepeatModeler version //')
    END_VERSIONS
    """

}