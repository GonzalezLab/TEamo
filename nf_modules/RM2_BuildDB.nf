process RM2_BuildDB {
    tag "$meta.id"
    label 'process_low'

    conda "${projectDir}/TEammo.yml"
   
    publishDir path: { PublishUtils.getPublishDir(params, 'RM2_output', meta) }, 
        pattern: "*.translation", 
        mode: "copy"
    
    publishDir path: { PublishUtils.getPublishDir(params, '0_raw', meta) }, 
        pattern: "*.n*", 
        mode: "copy"
    
    input:
    tuple val(meta), path(fasta)

    output:
    tuple val(meta), path("*.translation"), emit: translation
    tuple val(meta), path("*.n{hr,in,nd,js,ni,og,sq}"),         emit: indices
    tuple val(meta), path("assembly_for_TEammo.fasta"),         emit: genome_clean
    path "versions.yml",                   emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    
    """
    # Build RepeatModeler database
   
    BuildDatabase \\
      -name "${meta.id}" \\
      "${fasta}" \\
      ${args}

    # Create versions file
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        repeatmodeler: \$(RepeatModeler --version 2>&1 | sed 's/RepeatModeler version //')
    END_VERSIONS
    """
}