process RM2_Model {
    tag "$meta.id"
    label 'process_high'

    conda '/hddraid5/home/dmckeown/.conda/envs/TEamo'

    storeDir "${params.outdir}/${meta.species}/${meta.strain}/RM2_output"

    input:
    tuple val(meta), path(clean_genome)

    output:
    tuple val(meta), path("RM2-families.fa"), emit: families
    tuple val(meta), path("${meta.id}-families.stk"), emit: stockholm
    tuple val(meta), path("${meta.id}-rmod.log"), emit: log
    path "versions.yml", emit: versions

    script:
    def args = task.ext.args ?: ''
    def prefix = task.ext.prefix ?: "${meta.id}"
    def threads = task.ext.threads ?: task.cpus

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

    # Create log and stockholm placeholder
    echo "RepeatModeler2 run completed at \$(date)" > ${meta.id}-rmod.log
    touch ${meta.id}-families.stk

    # Create versions file
    cat <<-END_VERSIONS > versions.yml
    "${task.process}":
        repeatmodeler: \$(RepeatModeler --version 2>&1 | sed 's/RepeatModeler version //')
    END_VERSIONS
    """
}
