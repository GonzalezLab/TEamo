#!/usr/bin/env nextflow
nextflow.enable.dsl = 2

/*
========================================================================================
                    T E A M M O  A P P  L A U N C H E R
========================================================================================
    Nextflow wrapper to launch the TEammo Shiny application locally.

    Usage:
        nextflow run teammo.nf
        nextflow run teammo.nf --credentials /path/to/credentials.tsv

    The pipeline runs the run_app.sh script from the project directory, which starts
    the TEammo R/Shiny app and a Node.js proxy. The app will be available at
    http://localhost:3001/ once fully started.
========================================================================================
*/

params.credentials = null
params.help        = false

/*
······································································································
    PROCESS: Launch the TEammo Shiny/Node app via run_app.sh
······································································································
*/

process RunApp {

    executor 'local'

    conda "${projectDir}/TEammo.yml"

    script:
    def creds_arg = params.credentials ? "--credentials '${params.credentials}'" : ""

    """
    cd "${projectDir}"
    bash run_app.sh ${creds_arg}
    """
}

/*
······································································································
    WORKFLOW
······································································································
*/

workflow {

    if (params.help) {

        log.info """
        ============================================================
        TEammo App Launcher
        ============================================================
        Usage:
            nextflow run teammo.nf [options]

        Optional arguments:
            --credentials    Path to credentials TSV file to enable demo/login mode.
            --help           Show this help message and exit.

        Examples:
            # Launch without login:
            nextflow run teammo.nf

            # Launch with credentials (demo mode):
            nextflow run teammo.nf --credentials credentials.tsv

        Once started, the app is available at:
            http://localhost:3001/
        """
        exit 0

    }

    if (params.credentials && !file(params.credentials).exists()) {
        error "Credentials file not found: ${params.credentials}"
    }

    RunApp()

}
