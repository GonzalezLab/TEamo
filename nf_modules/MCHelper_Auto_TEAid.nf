process MCHelper_Auto_TEAid {
    tag "$meta.id"
    label 'process_high'

    conda "${projectDir}/TEammo.yml"

    publishDir path: { "${params.outdir}/${meta.species}/${meta.strain}/MCH_output" }, 
        pattern: "AutoCurated/**", 
        mode: "copy"
        
    publishDir path: { "${params.outdir}/${meta.species}/${meta.strain}/MCH_output" }, 
        pattern: "mchelper_automatic.log", 
        mode: "copy"
    
    publishDir path: { "${params.outdir}/${meta.species}/${meta.strain}/MCH_output" }, 
        pattern: "CompleteModels/**", 
        mode: "copy"
    
    publishDir path: { "${params.outdir}/${meta.species}/${meta.strain}/MCH_output" }, 
        pattern: "IncompleteModels/**", 
        mode: "copy"
    
    publishDir path: { "${params.outdir}/${meta.species}/${meta.strain}/MCH_output" }, 
        pattern: "StandByModels/**", 
        mode: "copy"
                
    input:
    tuple val(meta), path(clean_genome), path(clean_families), path(busco_hmms)

    output:
    tuple val(meta), path("AutoCurated/curated_sequences_NR.fa"), emit: mch_auto_lib
    tuple val(meta), path("AutoCurated/tmp_curated_sequences_NR.fa"), emit: mch_auto_lib_tmp
    tuple val(meta), path("AutoCurated/MI_MCH/*"), emit: one_mi_mch
    tuple val(meta), path("AutoCurated/*"), emit: autocurated
    tuple val(meta), path("mchelper_automatic.log"), emit: autolog
    tuple val(meta), path("AutoCurated/mchelper_manual.log"), emit: manlog
    tuple val(meta), path("CompleteModels/*"), emit: completemodels
    tuple val(meta), path("IncompleteModels/*"), emit: incompletemodels
    tuple val(meta), path("StandByModels/*"), emit: standbymodels

    path "versions.yml", emit: versions
    
    when:
    !file("${params.outdir}/${meta.species}/${meta.strain}/MCH_output/AutoCurated/curated_sequences_NR.fa").exists()

    script:
    def threads = task.ext.pa_threads ?: task.cpus
    
    """
    mkdir -p AutoCurated AutoCurated/MI_MCH CompleteModels IncompleteModels StandByModels

    # copy the make_fasta scirpt to workdir
    mkdir -p scripts
    cp ${projectDir}/scripts/make_fasta_from_blast.sh scripts/
    chmod +x scripts/make_fasta_from_blast.sh

    # Run MCHelper auto steps

    python3 ${projectDir}/mchelper-ats/MCHelper.py \
    -r A  \
    -a F \
    --input_type fasta \
    -l ${clean_families} \
    -g ${clean_genome} \
    -b ${busco_hmms} \
    -o AutoCurated \
    -c 1 \
    -t ${threads} \
    -v Y > mchelper_automatic.log

    cp AutoCurated/curated_sequences_NR.fa AutoCurated/tmp_curated_sequences_NR.fa


    python3 ${projectDir}/mchelper-ats/MCHelper.py \
    -r T \
    --input_type fasta \
    -l AutoCurated/curated_sequences_NR.fa \
    -g ${clean_genome} \
    -o AutoCurated/MI_MCH \
    -t ${threads} \
    -v Y > AutoCurated/mchelper_manual.log

    # extend consensus
    Rscript -e "source('${projectDir}/R/extend_consensus.R'); \
        extend_consensus(genome='${clean_genome}', \
        fasta_in='AutoCurated/tmp_curated_sequences_NR.fa', \
        outdir='AutoCurated/MI_MCH/MSA_extended', cores=${threads}, \
        logFile='AutoCurated/mchelper_manual.log' \
    )"

    # Is just to publish the empty dirs
    touch CompleteModels/placeholder.txt
    touch IncompleteModels/placeholder.txt
    touch StandByModels/placeholder.txt

    # Create versions file
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        MCHelper: \$(${projectDir}/mchelper-ats/MCHelper.py --version 2>&1 | sed 's/MCHelper version //')
    END_VERSIONS
    """
}