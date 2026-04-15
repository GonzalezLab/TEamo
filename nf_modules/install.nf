nextflow.enable.dsl=2

process INSTALL_HiTE {

    conda "HiTE/environment.yml"

    tag "HiTE"

    output:
    val true

    script:
    """
    echo "Installing HiTE environment"
    """
}

process INSTALL_TEAMMO {

    conda "TEammo.yml"

    tag "TEammo"

    input:
    val hite_done

    script:
    """
    echo "Installing TEammo environment"
    """
}


workflow {

    take:

    main:
    hite_done = INSTALL_HiTE()
    INSTALL_TEAMMO(hite_done)

}