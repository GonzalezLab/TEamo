process Get_NCBI_Genome {
    tag "${meta.id}"
    label 'process_low'

    storeDir "${params.outdir}/${meta.species}/${meta.strain}/0_raw"

    conda '/hddraid5/home/dmckeown/.conda/envs/TEamo'
 
    input:
    tuple val(meta), val(accession), val(rawLib)
    
    output:
    tuple val(meta), path("${meta.id}.fa"), val(rawLib), emit: fasta
    
    script:
    def threads = task.ext.pa_threads ?: task.cpus

    """

    # Download genome from NCBI using datasets tool
    datasets download genome accession ${accession} \
        --include 'genome' \
        --dehydrated \
        --filename ${meta.id}.zip
    
    # Extract the genome info and rehydrate
    unzip -q -n ${meta.id}.zip -d ${meta.id}
    datasets rehydrate --directory ${meta.id}

    
    # Find and rename the fasta file
    find ${meta.id}/ncbi_dataset/data/${accession}/ -name "*.fna" -exec cat {} \\; > ${meta.id}.fa

    # Verify the file is not empty
    if [ ! -s ${meta.id}.fa ]; then
        echo "Error: Downloaded FASTA file is empty for accession ${accession}"
        exit 1
    fi

    """
}