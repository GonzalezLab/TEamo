process Merge_Raw_Libs {
    tag "${meta.id}"
    label 'process_low'

    publishDir path: "${params.outdir}/${meta.species}/${meta.strain}/RM2_output", mode: "copy"

    input:
    tuple val(meta), path(fasta), path(libraries)
    
    output:
    tuple val(meta), path("${lib_name}"), emit: clean_families

    when:
    !file("${params.outdir}/${meta.species}/${meta.strain}/MCH_output/AutoCurated/curated_sequences_NR.fa").exists()
    
    script:
    // Determine tool names from the actual library filenames provided
    def libs_list = (libraries instanceof List ? libraries : [libraries]).findAll { it != null }
    def detected_tools = libs_list
        .collect { f -> f.name.split('-')[0] }
        .unique()
    
    // Keep library naming consistent with the app convention:
    // RM2 first, then Heliano, then HiTE. Preserve any other tools afterward.
    def preferred_tool_order = ['RM2', 'Heliano', 'HiTE']
    def tools_used = preferred_tool_order.findAll { it in detected_tools } +
        detected_tools.findAll { !(it in preferred_tool_order) }
    
    // Create dynamic output name
    lib_name = tools_used.join('-') + '-rawLib.fa'
    
"""
    #!/usr/bin/env bash
    set -euo pipefail
    
    # Log the merge operation
    echo "Merging raw libraries at \$(date)" > ${meta.id}_merge.log
    echo "Sample: ${meta.id}" >> ${meta.id}_merge.log
    echo "Tools included: ${tools_used.join(', ')}" >> ${meta.id}_merge.log
    echo "Output file: ${lib_name}" >> ${meta.id}_merge.log
    echo "" >> ${meta.id}_merge.log
    
    # Initialize output file
    > ${lib_name}
    
    # Merge all library files
    total_sequences=0
    for lib in ${libraries}; do
        if [[ -f "\$lib" && -s "\$lib" ]]; then
            lib_name=\$(basename "\$lib")
            echo "Adding library: \$lib_name" >> ${meta.id}_merge.log
            cat "\$lib" >> ${lib_name}
            seq_count=\$(grep -c "^>" "\$lib" || true)
            echo "  Sequences: \${seq_count}" >> ${meta.id}_merge.log
            total_sequences=\$((total_sequences + seq_count))
        else
            echo "WARNING: Library file \$lib not found or empty" >> ${meta.id}_merge.log
        fi
    done
    
    # Summary
    echo "" >> ${meta.id}_merge.log
    echo "Total sequences in merged library: \${total_sequences}" >> ${meta.id}_merge.log
    echo "Merge completed at \$(date)" >> ${meta.id}_merge.log
    
    # Verify output is not empty
    if [[ ! -s ${lib_name} ]]; then
        echo "ERROR: Merged library is empty!" >> ${meta.id}_merge.log
        exit 1
    fi
    """
}