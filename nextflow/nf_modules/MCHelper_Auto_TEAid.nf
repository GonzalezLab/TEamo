process MCHelper_Auto_TEAid {
    tag "$meta.id"
    label 'process_high'

    conda "${launchDir}/TEamo.yml"

    publishDir path: { "${params.outdir}/${meta.species}/${meta.strain}/MCH_output" },
        mode: 'copy'
    
    input:
    tuple val(meta), path(clean_genome), path(clean_families), path(busco_hmms)

    output:
    tuple val(meta), path("**/*"), emit: mch_output

    path "versions.yml", emit: versions
    
    when:
    !file("${params.outdir}/${meta.species}/${meta.strain}/MCH_output/AutoCurated/curated_sequences_NR.fa").exists()

    script:
    def threads = task.ext.pa_threads ?: task.cpus
    def db_file = file("${launchDir}/data/db/allDatabases.clustered_rename.fa").exists()
        ? "${launchDir}/data/db/allDatabases.clustered_rename.fa"
        : "${launchDir}/MCHelper/db/allDatabases.clustered_rename.fa"
    log.info "Using MCHelper database: ${db_file}"
    
    """
    mkdir -p AutoCurated AutoCurated/MI_MCH KeptModels

    # copy the make_fasta script to workdir
    mkdir -p scripts
    cp ${launchDir}/scripts/make_fasta_from_blast.sh scripts/
    chmod +x scripts/make_fasta_from_blast.sh

    # Run MCHelper auto steps

    python3 ${launchDir}/MCHelper/MCHelper.py \
    -r A  \
    -a F \
    --input_type fasta \
    -l ${clean_families} \
    -g ${clean_genome} \
    -b ${busco_hmms} \
    -o AutoCurated \
    -c 1 \
    -t ${threads} \
    --db_file ${db_file} \
    -s ${params.perc_ssr} \
    -e ${params.ext_nucl} \
    -x ${params.num_ite} \
    -v Y > mchelper_automatic.log

    python3 ${launchDir}/scripts/complete_incomplete.py \
        -i AutoCurated/curated_sequences_NR.fa \
        -o CompleteIncomplete \
        -t ${threads} > complete-incomplete.log

    mkdir -p CompleteIncomplete/CompleteModels/KeptModels CompleteIncomplete/IncompleteModels
    cp CompleteIncomplete/curated_sequences_NR.incomplete.fa CompleteIncomplete/IncompleteModels/incomplete_models.fa
    cp CompleteIncomplete/curated_sequences_NR.complete.fa CompleteIncomplete/CompleteModels/KeptModels
    cp CompleteIncomplete/curated_sequences_NR.complete.fa CompleteIncomplete/CompleteModels/tmp_curated_sequences_NR.complete.fa

    python3 ${launchDir}/MCHelper/MCHelper.py \
    -r T \
    --input_type fasta \
    -l CompleteIncomplete/CompleteModels/tmp_curated_sequences_NR.complete.fa \
    -g ${clean_genome} \
    -o CompleteIncomplete/CompleteModels/MI_MCH \
    -t ${threads} \
    --db_file ${db_file} \
    -s ${params.perc_ssr} \
    -e ${params.ext_nucl} \
    -x ${params.num_ite} \
    -v Y > CompleteIncomplete/CompleteModels/mchelper_manual.log

    # extend consensus
    Rscript -e "source('${launchDir}/R/extend_consensus.R'); \
        extend_consensus(genome='${clean_genome}', \
        fasta_in='CompleteIncomplete/CompleteModels/tmp_curated_sequences_NR.complete.fa', \
        outdir='CompleteIncomplete/CompleteModels/MI_MCH/MSA_extended', cores=${threads}, \
        logFile='CompleteIncomplete/CompleteModels/mchelper_manual.log' \
    )"


    # Create versions file
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        MCHelper: \$(${launchDir}/MCHelper/MCHelper.py --version 2>&1 | sed 's/MCHelper version //')
    END_VERSIONS
    """
}