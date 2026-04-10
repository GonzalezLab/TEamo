process RawLib {
    tag "$meta.id"
    label 'process_low'

    conda "${projectDir}/TEammo.yml"

    storeDir "${params.outdir}/${meta.species}/${meta.strain}/RM2_output"

    input:
    tuple val(meta), path(clean_genome), path(rawLib)

    output:
    tuple val(meta), path("User-rawLib.fa"), emit: families
    tuple val(meta), path("${meta.id}-rmod.log"), emit: log

    script:
    def prefix = meta.id

    """
    #!/usr/bin/env bash
    set -euo pipefail

    echo "User-supplied raw library provided: ${rawLib}" > ${prefix}-rmod.log
    echo "Skipping all repeat finder modules (RM2, Heliano, HiTE)" >> ${prefix}-rmod.log
    echo "Processing at \$(date)" >> ${prefix}-rmod.log
    echo "" >> ${prefix}-rmod.log

    # Copy the raw library as output
    cp ${rawLib} User-rawLib.fa

    seq_count=\$(grep -c "^>" rawLib-families.fa || true)
    echo "Sequences in raw library: \${seq_count}" >> ${prefix}-rmod.log
    echo "Completed at \$(date)" >> ${prefix}-rmod.log
    """
}
