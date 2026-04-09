process RM2_Model {
    tag "$meta.id"
    label 'process_high'

    conda "${projectDir}/TEammo.yml"

    storeDir "${params.outdir}/${meta.species}/${meta.strain}/RM2_output"

    input:
    tuple val(meta), path(clean_genome), path(rm2_lib_file)

    output:
    tuple val(meta), path("RM2-families.fa"), emit: families
    tuple val(meta), path("${meta.id}-families.stk"), emit: stockholm
    tuple val(meta), path("${meta.id}-rmod.log"), emit: log
    path "versions.yml", emit: versions

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    def threads = task.ext.threads ?: task.cpus

    // check if a precalc RM2 lib was provided, [] empty list staged as NO_FILE
    def use_precalc = !(rm2_lib_file instanceof List)
    
    if (use_precalc) {
        """
        #!/usr/bin/env bash
        set -euo pipefail
        
        echo "Using pre-calculated RM2 library: ${rm2_lib_file}" > ${meta.id}-rmod.log
        echo "Skipping RepeatModeler run" >> ${meta.id}-rmod.log
        echo "Processing library at \$(date)" >> ${meta.id}-rmod.log
        echo "" >> ${meta.id}-rmod.log
        
        # Filter the pre-calculated library (same filtering as normal run)
        echo "Filtering pre-calculated library..." >> ${meta.id}-rmod.log
        
        awk '/^>/' ${rm2_lib_file} | \\
        awk '!/Satellite|Simple_repeat|tRNA|rRNA|Retroposon|snRNA|scRNA/' | \\
        sed 's/^>//g' > temp_ids.txt
        
        sort -V temp_ids.txt | uniq -d > duplicated_ids.txt
        
        seqkit grep --threads ${threads} -n -f temp_ids.txt ${rm2_lib_file} > RM2-families.fa
        
        seq_count=\$(grep -c "^>" RM2-families.fa || true)
        echo "Filtered sequences: \${seq_count}" >> ${meta.id}-rmod.log
        echo "Pre-calculated library processing completed at \$(date)" >> ${meta.id}-rmod.log

        touch ${meta.id}-families.stk
        
        # Create versions file
        cat <<-END_VERSIONS > versions.yml
        "${task.process}":
            note: "Used pre-calculated RM2 library"
            seqkit: \$(seqkit version | sed 's/seqkit v//')
        END_VERSIONS
        """
    } else {
    """
    #!/usr/bin/env bash
    set -euo pipefail

    BuildDatabase \\
    -name "${prefix}" \\
    "${clean_genome}"

    # Model Repeats
    RepeatModeler \\
         -threads ${threads} \\
         -database ${prefix} \\
         ${args}

    awk '/^>/' ${prefix}-families.fa | \
    awk '!/Satellite|Simple_repeat|tRNA|rRNA|Retroposon|snRNA|scRNA/' | \
    sed 's/^>//g' > temp_ids.txt

    sort -V temp_ids.txt | uniq -d > duplicated_ids.txt

    seqkit grep --threads ${threads} -n -f temp_ids.txt ${prefix}-families.fa > RM2-families.fa
        
    # Create versions file
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        repeatmodeler: \$(RepeatModeler --version 2>&1 | sed 's/RepeatModeler version //')
    END_VERSIONS
    """
    }
}