nextflow.enable.dsl=2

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

process INSTALL_TEAMO {

    conda "${launchDir}/TEamo.yml"

    tag "TEamo"

    input:
    val hite_done

    script:
    """
    echo "Installing TEamo environment"
    """
}


workflow {

    take:

    main:
    hite_done = INSTALL_HiTE()
    INSTALL_TEAMO(hite_done)

}