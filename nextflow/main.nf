#!/usr/bin/env nextflow

/*
========================================================================================
                        T E A M M O N F  P I P E L I N E
========================================================================================
            
            A Nextflow pipeline for auto-curating transposable element libraries in preparation for manual inspection

----------------------------------------------------------------------------------------
*/

/*
    IMPORT MODULES
*/

include { Genome_Clean }            from './nf_modules/Genome_Clean.nf'
include { Get_NCBI_Genome }         from './nf_modules/Get_NCBI_Genome.nf'
include { RM2_Model }               from './nf_modules/RM2_Model.nf'
include { Merge_Raw_Libs }          from './nf_modules/Merge_Raw_Libs.nf'
include { Get_BUSCO }               from './nf_modules/Get_BUSCO.nf'
include { Heliano }                 from './nf_modules/Heliano.nf'
include { MCHelper_Auto_TEAid }     from './nf_modules/MCHelper_Auto_TEAid.nf'
include { HiTE }                    from './nf_modules/HiTE.nf'
include { RawLib }                  from './nf_modules/RawLib.nf'

/*
······································································································
     HELPER FUNCTIONS
······································································································
*/



/*
······································································································
    WORKFLOW: main
······································································································
*/




workflow {

    if (params.help) {

    log.info """
    ============================================================
    TEamo_nf  ~  version ${workflow.manifest.version}
    ============================================================
    Usage:
    The typical command for running the pipeline is as follows:
    nextflow run nextflow/main.nf --input <path to input data samplesheet > --outdir <path to output directory>

    Mandatory arguments:
    --input                   Path to input data samplesheet (must be a tsv with at least 6 columns)
                              Columns: fasta,accession,species,strain,busco_db,rawLib
                                Each line in the samplesheet is a distinct genome/sample to be independently prepared for manual TE library curation.
                                fasta: A path to genome fasta file. You only need to enter a fasta or accession. fasta will be used if both are provided.
                                accession: An NCBI accession code. Used to download using NCBI datasets if provided.
                                species: Sample name by which to identify it. All outputs will use this name, so keep it to letters,numbers,underscore,dash. Multiple strains for same species can be used.
                                strain: Secondary identifier for sample. All outputs will use this name, so keep it to letters,numbers,underscore,dash. Multiple strains for same species can be used, BUT strains must be unique across all samples.
                                busco_db: BUSCO lineage to use for MCHelper. Select one here appropriate for your genome as listed here: https://busco.ezlab.org/list_of_lineages.html. Provide only the first part before the . e.g. diptera_odb10
                                rawLib: Optional. If you already have a raw TE library, provide a path to the FASTA file. When supplied, all TE discovery modules (RM2, Heliano, HiTE) are skipped and this library is used directly.
    --outdir                  Path to directory in which to output all final outputs

    Optional arguments:
    --workdir                 Path to directory in which to store intermediate outputs (default: ./work).
    --threads                 Number of threads to use (default: 4).
    --mem_per_cpu             Amount of memory assigned per thread (default: 2.GB)
    --teamo_env               Path to the existing TEamo conda environment (default: active env if it is TEamo, otherwise <conda base>/envs/TEamo).
    --heliano                 If true, heliano will be run and the raw TE for TEamo inspection will include heliano sequences, renamed to match the RM2 convention (default: true).
    --hite                    If true, HiTE will be run and the final raw TE library for TEamo inspection will include these sequences, renamed to match the RM2 convention (default: true)


    """
    exit 0

    }

    log.info "heliano=${params.heliano}"
    log.info "heliano class: ${params.heliano.getClass().name}"
    log.info "hite=${params.hite}"


    // Create channel from sample sheet
    if (params.input == null) {
        error "Please provide an input TSV file with --input"
    }

    ch_input = channel
        .fromPath(params.input)
        .splitCsv(header: true, sep: '\t')
        .map { row ->
            // Load the variables
            def meta = [
                id: "${row.species}_${row.strain}",
                species: row.species,
                strain: row.strain,
                busco_db: row.busco_db
            ]
            // Check if FASTA or accession given
            def has_fasta = row.fasta != null && row.fasta != '' && row.fasta != 'NA'
            def has_accession = row.accession != null && row.accession != '' && row.accession != 'NA'

            // check if a user-supplied raw library is provided
            def has_rawLib = row.rawLib != null && row.rawLib != '' && row.rawLib != 'NA'
            def rawLib = has_rawLib ? file(row.rawLib, checkIfExists: true) : null

            if (!has_fasta && !has_accession) {
                error "Sample ${meta.id}: Provide either a fasta or accession for genome"
            }

            // Handle input of the genome

            def genome_input
            def input_type

            if (has_fasta) {
                // Check if FASTA file exists
                genome_input = file(row.fasta, checkIfExists: true)
                input_type = 'fasta'
            } else {
                genome_input = row.accession
                input_type = 'accession'
            }

            return tuple(meta, genome_input, input_type, rawLib)
        }.dump(tag: 'ch_input')
    
    // Split channel whether has fasta or accession
    ch_input
        .branch { meta, genome_input, input_type, rawLib ->
            fasta: input_type == 'fasta'
            accession: input_type == 'accession'
        }
        .set { ch_branched }


    // Do get genome on the accession branch of input channel
    ch_accession = ch_branched.accession
        .map { meta, genome_input, input_type, rawLib -> tuple(meta, genome_input, rawLib) }
    Get_NCBI_Genome(ch_accession)

    ch_all_genomes = ch_branched.fasta
        .map { meta, genome_input, input_type, rawLib -> tuple(meta, genome_input, rawLib) }
        .mix(Get_NCBI_Genome.out.fasta)

    Genome_Clean(ch_all_genomes)

    // bring fasta and accession branches back together
    ch_clean_genome = Genome_Clean.out.fasta
        .dump(tag: 'ch_clean_genome')

    // Branch based on whether a user-supplied rawLib was provided
    ch_clean_genome
        .branch { meta, fasta, rawLib ->
            has_rawLib: rawLib != null
            no_rawLib: rawLib == null
        }
        .set { ch_by_rawlib }

    // Samples WITHOUT rawLib: run TE discovery tools
    RM2_Model(ch_by_rawlib.no_rawLib.map { meta, fasta, rawLib -> tuple(meta, fasta) })


    if (params.heliano.toString() == 'true') { Heliano(ch_by_rawlib.no_rawLib.map { meta, fasta, rawLib -> tuple(meta, fasta) }) }
    if (params.hite.toString() == 'true')    { HiTE(ch_by_rawlib.no_rawLib.map { meta, fasta, rawLib -> tuple(meta, fasta) }) }

    // Samples WITH rawLib: skip all TE discovery tools, create dummy log
    RawLib(ch_by_rawlib.has_rawLib.map { meta, fasta, rawLib -> tuple(meta, rawLib) })

    // Make channel for all tools run to merge (only for no_rawLib samples)
    // Collect all libraries using mix + groupTuple
    ch_all_libs = RM2_Model.out.families
        .map { meta, fam -> tuple(meta.id, meta, fam, 'rm2') }
    
    if (params.heliano.toString() == 'true') {
        ch_all_libs = ch_all_libs.mix(
            Heliano.out.families.map { meta, fam -> tuple(meta.id, meta, fam, 'heliano') }
        )
    }
    
    if (params.hite.toString() == 'true') {
        ch_all_libs = ch_all_libs.mix(
            HiTE.out.families.map { meta, fam -> tuple(meta.id, meta, fam, 'hite') }
        )
    }
    
    // Group by sample ID and collect all libraries (no_rawLib samples only)
    ch_grouped = ch_all_libs
        .groupTuple(by: 0)
        .map { id, metas, fams, tools ->
            tuple(metas[0], fams.unique { f -> f.name })  // meta is same for all, collect all fams, unique and it.name to avoid duplicates staged due to storedir
        }
    
    // Join with genome for no_rawLib samples
    ch_for_merge = Genome_Clean.out.fasta
        .map { meta, fasta, rawLib -> tuple(meta.id, meta, fasta) }
        .join(
            ch_grouped.map { meta, fams -> tuple(meta.id, fams) },
            by: 0
        )
        .map { id, meta, fasta, libraries ->
            // Compute lib_name here, where Groovy logic is fully available
            def libs_list = (libraries instanceof List ? libraries : [libraries])
                .findAll { f -> f != null }
            def detected_tools = libs_list
                .collect { f -> f.name.split('-')[0] }
                .unique()
            def preferred = ['RM2', 'Heliano', 'HiTE']
            def tools_used = preferred.findAll { t -> t in detected_tools } +
                detected_tools.findAll { t -> !(t in preferred) }
            def lib_name = tools_used.join('-') + '-rawLib.fa'

            tuple(meta, fasta, libraries, lib_name)  // ← pass lib_name as val
        }

    Merge_Raw_Libs(ch_for_merge)

    // Merge families from both paths (TE discovery tools or user rawLib)
    ch_all_families = Merge_Raw_Libs.out.clean_families
        .mix(RawLib.out.families)

    // Explicitly collect all RM2_Clean outputs
    Merge_Raw_Libs.out.clean_families
        .dump(tag: 'Merge_Raw_Libs.out.clean_families - check all outputs here')

    // Get BUSCO libs

    // Extract unique BUSCO databases
    // Nematoda is here because app always wants it
    unique_busco_dbs = Genome_Clean.out.fasta
        .map { meta, fasta, rawLib -> meta.busco_db }
        .unique()
        .concat(channel.of('nematoda_odb10'))
        .unique()
        .map { busco_db ->
            // Create minimal meta with just busco_db
            [busco_db: busco_db]
        }

    // Run Get_BUSCO once per unique database
    Get_BUSCO(unique_busco_dbs)

    // Prepare BUSCO outputs for joining - key by busco_db
    busco_by_db = Get_BUSCO.out.busco_hmms
        .map { meta, hmm ->
            [meta.busco_db, hmm]  // Extract busco_db as key, keep hmm file
        }

    // Join everything together
    mch_input = Genome_Clean.out.fasta
        .join(ch_all_families)
        .map { meta, fasta, rawLib, families ->
            tuple(meta.busco_db, meta, fasta, families)  // Key by busco_db
        }
        .combine(
            busco_by_db,
            by: 0  // Combine by first element (busco_db)
        )
        .map { busco_db, meta, fasta, families, hmm ->
            tuple(meta, fasta, families, hmm)  // Reorder to match process input
        }
        .dump(tag: 'ch_rm2clean - final')
        
   
    // Run appropriate MCHelper variant
    MCHelper_Auto_TEAid(mch_input)
  
}
