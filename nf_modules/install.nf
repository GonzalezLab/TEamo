nextflow.enable.dsl=2

process INSTALL_TEAMMO {

    conda "TEammo.yml"

    tag "TEammo"

    script:
    """
    echo "Installing TEammo environment"
    """
}

process INSTALL_HiTE {

    conda "HiTE/environment.yml"

    tag "HiTE"

    script:
    """
    echo "Installing HiTE environment"
    """
}


workflow {

    take:

    main:
    INSTALL_TEAMMO()
    INSTALL_HiTE()

}