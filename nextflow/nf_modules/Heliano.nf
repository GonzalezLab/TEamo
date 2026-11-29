process Heliano {
    tag "$meta.id"
    label 'process_medium'
    label 'teamo_env'

    storeDir "${params.outdir}/${meta.species}/${meta.strain}/RM2_output"

    input:
    tuple val(meta), path(clean_genome)

    output:
    tuple val(meta), path("Heliano-families.fa"), emit: families
    tuple val(meta), path("heliano_cons/{RC.representative.bed,RC.representative.cons.fa}"), emit: heliano_results
    path "versions.yml", emit: versions

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    def threads = task.ext.threads ?: task.cpus
    
    """
    # Add local heliano binaries to PATH (priority over conda)
    export PATH="${launchDir}/heliano/bin:\$PATH"
    # Model the helitrons
    heliano \\
    -g ${clean_genome} \\
    -o heliano_cons \\
    -n ${threads} \\
    ${args}

    # Create the consensus
    heliano_cons \\
    -g ${clean_genome} \\
    -r heliano_cons/RC.representative.bed \\
    -o heliano_cons \\
    -n ${threads}

    # Concat cat and Change name convetion to match repeatmodeler2
    # . is problem character for MCHelper

    cat heliano_cons/RC.representative.cons.fa | \\
    sed 's@\\.@_@g' | \\
    sed '/^>/ s@\$@#CLASSII/HELITRON@' \\
    > Heliano-families.fa

    # Create versions file
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        heliano: \$(heliano --version 2>&1 | sed 's/heliano version //')
    END_VERSIONS
    """

}