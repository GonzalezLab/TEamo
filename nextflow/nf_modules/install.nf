nextflow.enable.dsl=2

// Pre-builds the HiTE conda environment in the Nextflow conda cache.
// Only used by `configure.sh --nextflow`; the TEamo environment is created
// directly from TEamo.yml by configure.sh.

process INSTALL_HiTE {

    conda "${launchDir}/HiTE/environment.yml"

    tag "HiTE"

    output:
    val true

    script:
    """
    echo "Installing HiTE environment"
    """
}


workflow {

    main:
    INSTALL_HiTE()

}
