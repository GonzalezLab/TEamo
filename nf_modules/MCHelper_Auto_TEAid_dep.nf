process MCHelper_Auto_TEAid_dep {
    tag "$meta.id"
    label 'process_high'

    conda "${params.teammo_dir}/mchelper-ats/MCHelper.yml"
                
    publishDir path: { PublishUtils.getPublishDir(params, 'MCH_output', meta) }, 
        pattern: "1_MI_MCH/*", 
        mode: "copy"
    
    publishDir path: { PublishUtils.getPublishDir(params, 'MCH_output', meta) }, 
        pattern: "classifiedModule/*", 
        mode: "copy"
    
    publishDir path: { PublishUtils.getPublishDir(params, 'MCH_output', meta) }, 
        pattern: "unclassifiedModule/*", 
        mode: "copy"
    
    publishDir path: { PublishUtils.getPublishDir(params, 'MCH_output', meta) }, 
        pattern: "*.{fa,clstr,log}", 
        mode: "copy"


    input:
    tuple val(meta), path(clean_genome), path(clean_families), path(busco_hmms)

    output:
    tuple val(meta), path("curated_sequences_NR.fa"), emit: mch_auto_lib
    tuple val(meta), path("curated_sequences_R.fa"), emit: mch_auto_lib_R
    tuple val(meta), path("1_MI_MCH/*"), emit: one_mi_mch
    tuple val(meta), path("classifiedModule/*"), emit: classified,  optional: true
    tuple val(meta), path("unclassifiedModule/*"), emit: unclassified,  optional: true
    tuple val(meta), path("non_redundant_lib.fa.clstr"), emit: nr_clstr,  optional: true
    tuple val(meta), path("mchelper_automatic.log"), emit: auto_log,  optional: true
    tuple val(meta), path("mchelper_manual.log"), emit: man_log,  optional: true

    path "versions.yml", emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def threads = task.ext.pa_threads ?: task.cpus
    
    """
    # Run MCHelper auto steps
    python3 ${params.teammo_dir}/mchelper-ats/MCHelper.py \
    -r A  \
    -a F \
    --input_type fasta \
    -l ${clean_families} \
    -g ${clean_genome} \
    -b ${busco_hmms} \
    -o . \
    -c 1 \
    -t ${threads} \
    -v Y > mchelper_automatic.log

    mkdir -p 1_MI_MCH
    cd 1_MI_MCH

    python3 ${params.teammo_dir}/mchelper-ats/MCHelper.py \
    -r T \
    --input_type fasta \
    -l ../curated_sequences_NR.fa \
    -g ../${clean_genome} \
    -o . \
    -t ${threads} \
    -v Y > ../mchelper_manual.log

    cd ..

    # Create versions file
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        MCHelper: \$(${params.teammo_dir}/mchelper-ats/MCHelper.py --version 2>&1 | sed 's/MCHelper version //')
    END_VERSIONS
    """
}