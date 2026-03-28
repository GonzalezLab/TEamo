process Get_BUSCO {
    tag "$meta.id"
    label 'process_low'

    conda "${projectDir}/envs/general.yaml"

    storeDir "${params.storedir}/BUSCO_libs"

    publishDir "${params.outdir}/BUSCO_libs", 
        mode: "symlink"
    
    
    input:
    tuple val(meta), path(fasta)

    output:
    tuple val(meta), path("${meta.busco_db}_ALL.hmm"), emit: busco_hmms

    path "versions.yml", emit: versions

    script:
    
    """
    # Get BUSCOs for MCHelper
    merged_hmm=${meta.busco_db}_ALL.hmm
    busco --download ${meta.busco_db}
    cat busco_downloads/lineages/${meta.busco_db}/hmms/*.hmm > \${merged_hmm}

    # Create versions file
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        BUSCO: \$(busco --version 2>&1 | sed 's/BUSCO version //')
    END_VERSIONS
    """
}