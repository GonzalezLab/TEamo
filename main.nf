#!/usr/bin/env nextflow
nextflow.enable.dsl = 2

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
include { RM2_BuildDB }             from './nf_modules/RM2_BuildDB.nf'
include { RM2_Model }               from './nf_modules/RM2_Model.nf'
include { RM2_Clean }               from './nf_modules/RM2_Clean.nf'
include { Get_BUSCO }               from './nf_modules/Get_BUSCO.nf'
include { Heliano }                 from './nf_modules/Heliano.nf'
include { MCHelper_Auto_TEAid }     from './nf_modules/MCHelper_Auto_TEAid.nf'
include { MCHelper_Auto_TEAid_dep }     from './nf_modules/MCHelper_Auto_TEAid_dep.nf'
include { HiTE }               from './nf_modules/HiTE.nf'

// _dep is depreciated - it publishes the outputs for older version of TEammo (process/species/strain)

/*
······································································································
     HELPER FUNCTIONS
······································································································
*/

// Helper function for dynamic publish paths
def getPublishDir(stage, meta) {
    if (params.publish_by_sample) {
        // Sample-first: results/species/strain/stage
        return "${params.outdir}/${meta.species}/${meta.strain}/${stage}"
    } else {
        // Process-first: results/stage/species/strain (default)
        return "${params.outdir}/${stage}/${meta.species}/${meta.strain}"
    }
}

/*
······································································································
    WORKFLOW: main
······································································································
*/




workflow {

    if (params.help) {

    log.info """
    ============================================================
    TEammo_nf  ~  version ${params.version}
    ============================================================
    Usage:
    The typical command for running the pipeline is as follows:
    nextflow run main.nf --input <path to input data samplesheet > --outdir <path to output directory>

    Mandatory arguments:
    --input                   Path to input data samplesheet (must be a csv with 6 columns)
                              Columns: fasta,accession,species,strain,busco_db,rm2_library
                                Each line in the samplesheet is a distinct genome/sample to be independently prepared for manual TE library curation.
                                fasta: A path to genome fasta file. You only need to enter a fasta or accession. fasta will be used if both are provided.
                                accession: An NCBI accession code. Used to download using NCBI datasets if provided. Use --storedir (see below) to avoid downloading the same genome multiple times.
                                species: Sample name by which to identify it. All outputs will use this name, so keep it to letters,numbers,underscore,dash. Multiple strains for same species can be used.
                                strain: Secondary identifier for sample. All outputs will use this name, so keep it to letters,numbers,underscore,dash. Multiple strains for same species can be used, BUT strains must be unique across all samples.
                                busco_db: BUSCO lineage to use for MCHelper. Select one here appropriate for your genome as listed here: https://busco.ezlab.org/list_of_lineages.html. Provide only the first part before the . e.g. diptera_odb10
                                rm2_library: Optional, if you already have a RepeatModeler2 library, you can provide a path to the families fasta file output, and the pipeline will skip running RM2.
    --outdir                  Path to directory in which to output all final outputs

    Optional arguments:
    --storedir                Path to directory in which to store persistent outputs. Useful for eliminating redownloading the same genome or hmm database mutliple times (default: ./data).
    --workdir                 Path to directory in which to store intermediate outputs (default: ./work).
    --threads                 Number of threads to use (default: 4).
    --mem_per_cpu             Amount of memory assigned per thread (default: 2.GB)
    --heliano                 If true, heliano will be run and the final RM2_output lib for TEammo inspection will include heliano sequences, renamed to match the RM2 convention (default: true).


    """
    exit 0

    }

    // Create channel from sample sheet
    if (params.input == null) {
        error "Please provide a samplesheet CSV file with --samplesheet (csv)"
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
            def has_rm2_library = row.rm2_library != null && row.rm2_library != '' && row.rm2_library != 'NA'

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

            // Handle optional RM2 library
            def rm2_lib = null
            if (has_rm2_library) {
                rm2_lib = file(row.rm2_library, checkIfExists: true)
                meta.has_rm2_lib = true
            } else {
                meta.has_rm2_lib = false
            }

            return tuple(meta, genome_input, input_type, rm2_lib)
        }.dump(tag: 'inital input')
    
    // Split channel whether has fasta or accession
    ch_input
        .branch {
            fasta: it[2] == 'fasta'
                return tuple(it[0], it[1], it[3])
            accession: it[2] == 'accession'
                return tuple(it[0], it[1], it[3])
        }
        .set { ch_branched }


    // Do get genome on the accession branch of input channel
    Get_NCBI_Genome(ch_branched.accession.map { meta, accession, rm2_lib -> tuple(meta, accession) })

    ch_branched.accession.dump(tag: 'Genomes provided by accessions')
    ch_branched.fasta.dump(tag: 'Genomes provided locally')

    // Combine branches back together after downloading
    // Need to re-attach the rm2_lib information
    ch_genomes_with_rm2 = ch_branched.fasta
        .mix(
            Get_NCBI_Genome.out.fasta
                .join(
                    ch_branched.accession.map { meta, acc, rm2_lib -> tuple(meta, rm2_lib) }
                )
        )
        .dump(tag: 'genomes with precalculated repeatmodeler libraries')
    
    Genome_Clean(ch_genomes_with_rm2.map { meta, fasta, rm2_lib -> tuple(meta, fasta) })

    ch_input_branched_clean = Genome_Clean.out.fasta
        .join(
            ch_genomes_with_rm2.map { meta, fasta, rm2_lib -> tuple(meta, rm2_lib) }
        )
        .dump(tag: 'ch_input_branched_clean')
    
    // Branch based on whether RM2 library is provided
    ch_input_branched_clean
        .branch {
            has_rm2: it[0].has_rm2_lib == true
                return tuple(it[0], it[1], it[2])  // meta, fasta, rm2_lib
            needs_rm2: it[0].has_rm2_lib == false
                return tuple(it[0], it[1])  // meta, fasta
        }
        .set { ch_rm2_branched }

    ch_rm2_branched.has_rm2.dump(tag: 'samples with precalculated RM2')
    ch_rm2_branched.needs_rm2.dump(tag: 'samples needing RM2 calculation')

    // Check if RM2 families file already exists in data/ to skip RM2_BuildDB + RM2_Model
    ch_rm2_branched.needs_rm2
        .branch {
            has_existing: file("${params.outdir}/${it[0].species}/${it[0].strain}/RM2_output/${it[0].id}-families.fa").exists()
                return tuple(it[0], file("${params.outdir}/${it[0].species}/${it[0].strain}/RM2_output/${it[0].id}-families.fa"))
            needs_run: true
                return tuple(it[0], it[1])
        }
        .set { ch_rm2_file_check }

    // Run RM2 for samples that need it
    RM2_BuildDB(ch_rm2_file_check.needs_run)

    ch_rm2db = ch_rm2_file_check.needs_run
        .join(RM2_BuildDB.out.translation)
        .join(RM2_BuildDB.out.indices)
        .dump(tag: 'ch_rm2db')

    // if hite run HiTE instead of RM2
    if (params.hite) {
        HiTE(ch_rm2db)
        ch_rm2_model_families = HiTE.out.families
        ch_rm2_model_log = HiTE.out.log
    } else {
        RM2_Model(ch_rm2db)
        ch_rm2_model_families = RM2_Model.out.families
        ch_rm2_model_log = RM2_Model.out.log
    }

    // Combine RM2 outputs: calculated + precalculated
    // Option 1: Use mix and ensure uniqueness by meta.id
    // Combine RM2 outputs: calculated + precalculated
    ch_rm2_families_all = ch_rm2_model_families
        .join(ch_rm2_model_log)  // These have real logs
        .map { meta, families, log -> tuple(meta, families, log) }
        .mix(
            ch_rm2_branched.has_rm2.map { meta, fasta, rm2_lib -> 
                // Precalculated - no log file, use empty file
                tuple(meta, rm2_lib, file("NO_FILE")) 
            }
        )
        .mix(
            ch_rm2_file_check.has_existing.map { meta, rm2_families ->
                // Already computed in data/ - no log file, use empty file
                tuple(meta, rm2_families, file("NO_FILE"))
            }
        )
        .unique { it[0].id }
        .dump(tag: 'all RM2 families (calculated + precalculated) - deduplicated')

    // Clean the RM2 library
    ch_rm2lib = Genome_Clean.out.fasta
        .join(ch_rm2_families_all)
        .dump(tag: 'ch_rm2lib')

    RM2_Clean(ch_rm2lib)

    // Explicitly collect all RM2_Clean outputs
    RM2_Clean.out.clean_families
        .dump(tag: 'RM2_Clean.out.clean_families - check all outputs here')

    // Get BUSCO libs

    // Extract unique BUSCO databases
    // Nematoda is here because app always wants it
    unique_busco_dbs = Genome_Clean.out.fasta
        .map { meta, fasta -> meta.busco_db }
        .unique()
        .concat(channel.of('nematoda_odb10'))
        .unique()
        .map { busco_db ->
            // Create minimal meta with just busco_db
            [[busco_db: busco_db], []]
        }

    // Run Get_BUSCO once per unique database
    Get_BUSCO(unique_busco_dbs)

    // Prepare BUSCO outputs for joining - key by busco_db
    busco_by_db = Get_BUSCO.out.busco_hmms
        .map { meta, hmm ->
            [meta.busco_db, hmm]  // Extract busco_db as key, keep hmm file
        }

    // Join everything together
    ch_rm2clean = Genome_Clean.out.fasta
        .join(RM2_Clean.out.clean_families)
        .map { meta, fasta, families ->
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
        

    // if heliano true, use heliano and its output, if false just use ch_rm2clean
    // Determine input channel
    def mch_input
    if (params.heliano) {
        // Check if heliano consensus already exists in data/ to skip Heliano
        ch_rm2clean
            .branch {
                has_existing: file("${params.outdir}/${it[0].species}/${it[0].strain}/RM2_output/heliano/heliano_cons/RC.representative.cons.fa").exists()
                needs_run: true
            }
            .set { ch_heliano_check }

        Heliano(ch_heliano_check.needs_run)
        mch_input = Heliano.out.processed.mix(
            ch_heliano_check.has_existing.map { meta, fasta, families, hmm ->
                tuple(meta, fasta, file("${params.outdir}/${meta.species}/${meta.strain}/RM2_output/RM2-Heliano-families.fa"), hmm)
            }
        )
    } else {
        mch_input = ch_rm2clean
    }

    // Check if MCHelper_Auto_TEAid has already been executed
    mch_input
        .branch {
            is_done: file("${params.outdir}/${it[0].species}/${it[0].strain}/MCH_output/mchelper_automatic.log").exists() &&
                     file("${params.outdir}/${it[0].species}/${it[0].strain}/MCH_output/AutoCurated/mchelper_manual.log").exists()
            needs_run: true
        }
        .set { ch_mch_check }

    // Run appropriate MCHelper variant
    if (params.publish_by_sample) {
        MCHelper_Auto_TEAid(ch_mch_check.needs_run)
    } else {
        MCHelper_Auto_TEAid_dep(ch_mch_check.needs_run)
    }
    
    //if (params.heliano) {
    //    Heliano(ch_rm2clean)
    //    if (params.publish_by_sample) {
    //        MCHelper_Auto_TEAid(Heliano.out.processed)
    //    } else {
    //        MCHelper_Auto_TEAid_dep(Heliano.out.processed)
     //   }
    //} else {
    //    if (params.publish_by_sample) {
    //        MCHelper_Auto_TEAid(ch_rm2clean)
    //    } else {
     //       MCHelper_Auto_TEAid_dep(ch_rm2clean)
     //   }
    //}

    
} 