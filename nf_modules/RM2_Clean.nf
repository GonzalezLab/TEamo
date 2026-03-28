process RM2_Clean {
    tag "$meta.id"
    label 'process_low'

    conda "${projectDir}/envs/general.yaml"

    // Publish
    publishDir path: { PublishUtils.getPublishDir(params, 'MCH_output', meta) }, 
        pattern: "${meta.id}-clean_families.fa", 
        mode: "copy"
    
    // Publish RM2 log
    publishDir path: { PublishUtils.getPublishDir(params, 'RM2_output', meta) }, 
        pattern: "${meta.id}-rmod.log", 
        mode: "copy"
    
    // Publish original families with conditional naming
    publishDir path: { PublishUtils.getPublishDir(params, 'RM2_output', meta) }, 
        pattern: { params.publish_by_sample ? "RM2-Heliano-families.fa" : "${meta.id}-families.fa" },
        mode: "copy",
        saveAs: { params.publish_by_sample ? "RM2-Heliano-families.fa" : "${meta.id}-families.fa" }

    input:
    tuple val(meta), path(clean_genome), path(families), path(rmod_log, stageAs: 'input.log')

    output:
    tuple val(meta), path("${meta.id}-clean_families.fa"), emit: clean_families
    tuple val(meta), path("${meta.id}-rmod.log"), emit: log
    path "versions.yml", emit: versions

    when:
    task.ext.when == null || task.ext.when

    script:
    def threads = task.ext.pa_threads ?: task.cpus
    def families_output = params.publish_by_sample ? "RM2-Heliano-families.fa" : "${meta.id}-families.fa"
    
    """
    clean_lib="${meta.id}-clean_families.fa"

    # Extract headers, filter them, remove '>', then use to grep sequences
    awk '/^>/' ${families} | \
    awk '!/Satellite|Simple_repeat|tRNA|rRNA|Retroposon|snRNA|scRNA/' | \
    sed 's/^>//g' > temp_ids.txt

    sort -V temp_ids.txt | uniq -d > duplicated_ids.txt

    seqkit grep --threads ${threads} -n -f temp_ids.txt ${families} > \$clean_lib

    # Copy and rename families file based on publish_by_sample parameter
    cp ${families} ${families_output}

    # Handle rmod log - copy if exists, create placeholder if not
    if [ -f "input.log" ]; then
        cp input.log ${meta.id}-rmod.log
    else
        cat <<-LOG_PLACEHOLDER > ${meta.id}-rmod.log
	# RepeatModeler log placeholder
	# This sample used a precalculated RM2 library
	# Sample: ${meta.id}
	# Library: ${families}
	# No RepeatModeler run was performed
	LOG_PLACEHOLDER
    fi

        
    # Create versions file
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        seqkit: \$(seqkit --version 2>&1 | sed 's/Seqkit version //')
    END_VERSIONS
    """
}