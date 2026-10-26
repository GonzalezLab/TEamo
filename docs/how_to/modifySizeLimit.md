
The upload file size limit might be adjusted by modifying the global variable
`fileSizeLimit` present in the `TEamo_app.R` file. However, when working with
very large genomes, it is advisable to work in a huge computer (HPC) and execute
the time consuming steps using the nextflow pipeline.

One can always manually add the genome assembly file in the path 
`data/<species>/<strain>/0_raw/assembly_for_TEamo.fasta`. The IDs in the genome
assembly file should not be longer than 20 characters (`RepeatMasker` limitation).