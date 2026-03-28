process Heliano {
    tag "$meta.id"
    label 'process_medium'

    // Publish
    publishDir path: { PublishUtils.getPublishDir(params, 'RM2_output', meta) }, 
        pattern: "heliano/*", 
        mode: "copy"
    
    // Only publish RM2-Heliano copy in sample-first mode
    // Publish with conditional naming
    publishDir path: { PublishUtils.getPublishDir(params, 'RM2_output', meta) }, 
        pattern: "RM2-Heliano-families.fa", 
        mode: "copy",
        saveAs: { filename -> 
            params.publish_by_sample ? "RM2-Heliano-families.fa" : "${meta.id}-families.fa" 
        }

    publishDir path: { PublishUtils.getPublishDir(params, 'MCH_output', meta) }, 
        pattern: "RM2-Heliano-families.fa", 
        mode: "copy",
        saveAs: { filename -> "${meta.id}-clean_families.fa" }
   
    input:
    tuple val(meta), path(clean_genome), path(clean_families), path(busco_hmms)


    output:
    tuple val(meta), path(clean_genome), path("RM2-Heliano-families.fa"), path(busco_hmms), emit: processed
    tuple val(meta), path("heliano/**"), emit: heliano_results
    path "versions.yml", emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    def threads = task.ext.threads ?: task.cpus
    
    """
    # Add local heliano binaries to PATH (priority over conda)
    export PATH="${projectDir}/heliano/bin:\$PATH"
    # Model the helitrons
    heliano \\
    -g ${clean_genome} \\
    -o heliano \\
    -n ${threads} \\
    ${args}

    # Create the consensus
    heliano_cons \\
    -g ${clean_genome} \\
    -r heliano/RC.representative.bed \\
    -o heliano \\
    -n ${threads}

    # Concat cat and Change name convetion to match repeatmodeler2
    # . is problem character for MCHelper

    cat ${clean_families} heliano/RC.representative.cons.fa | \\
    sed 's@\\.@_@g' | \\
    sed '/^>/ s@\$@#CLASSII/HELITRON@' \\
    > RM2-Heliano-families.fa

    # Create versions file
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        heliano: \$(heliano --version 2>&1 | sed 's/heliano version //')
    END_VERSIONS
    """

}