process Get_BUSCO {
    tag "$meta.busco_db"
    label 'process_low'

    conda '/hddraid5/home/dmckeown/.conda/envs/TEamo'

    storeDir "${params.outdir}/BUSCO_libs"

    input:
    val(meta)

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