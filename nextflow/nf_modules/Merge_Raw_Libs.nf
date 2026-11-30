process Merge_Raw_Libs {
    tag "$meta.id"
    label 'process_low'
    label 'teamo_env'

    publishDir path: { "${params.outdir}/${meta.species}/${meta.strain}/RM2_output" }, mode: "copy"

    input:
    tuple val(meta), path(fasta), path(libraries), val(lib_name)  // lib_name is made in the input channel instead of here

    output:
    tuple val(meta), path("${lib_name}"), emit: clean_families

    script:
    def curated_path = "${params.outdir}/${meta.species}/${meta.strain}/MCH_output/AutoCurated/curated_sequences_NR.fa"
    """
    #!/usr/bin/env bash
    set -euo pipefail

    if [[ -f "${curated_path}" ]]; then
        echo "Curated output already exists, skipping" > ${meta.id}_merge.log
        touch ${lib_name}
        exit 0
    fi

    echo "Merging raw libraries at \$(date)" > ${meta.id}_merge.log
    echo "Sample: ${meta.id}" >> ${meta.id}_merge.log
    echo "Output file: ${lib_name}" >> ${meta.id}_merge.log

    > ${lib_name}

    total_sequences=0
    for lib in ${libraries}; do
        if [[ -f "\$lib" && -s "\$lib" ]]; then
            echo "Adding library: \$(basename \$lib)" >> ${meta.id}_merge.log
            cat "\$lib" >> ${lib_name}
            seq_count=\$(grep -c "^>" "\$lib" || true)
            echo "  Sequences: \${seq_count}" >> ${meta.id}_merge.log
            total_sequences=\$((total_sequences + seq_count))
        else
            echo "WARNING: \$lib not found or empty" >> ${meta.id}_merge.log
        fi
    done

    echo "Total sequences: \${total_sequences}" >> ${meta.id}_merge.log
    echo "Merge completed at \$(date)" >> ${meta.id}_merge.log

    if [[ ! -s ${lib_name} ]]; then
        echo "ERROR: Merged library is empty!" >> ${meta.id}_merge.log
        exit 1
    fi
    """
}