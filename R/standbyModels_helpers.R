
restart_standby_models <- function(fileNames, teLibs) {
  c(
    fileNames$teStandBlast
    , fileNames$teStandBlastLog
    , paste0(fileNames$te70InputDb, "*")
    , fileNames$te70Lib
    , fileNames$te70FilterLog
    , fileNames$te70FiltLib
    , fileNames$teStandBlastLog
  ) %>%
    unlink(recursive = TRUE)
  
  restart_incomplete_models(fileNames, teLibs)
  message("Standby models restarted")
}

run_standby_pipeline <- function(
    fileNames,
    nCores
    , modal = FALSE
) {
  
  message("=== Running standby pipeline ===")
  
  ## 1 Grow database
  
  grow_database(
    libFile = fileNames$te80RecovLib
    , dbFile = fileNames$teMchDb
    , newDbFile = fileNames$te70InputDb
    , modal = modal
  )
  if (!file.exists(fileNames$teStandbyLib)) {
    if(modal) {
      showModal(modalDialog(
        title = paste("There are no standby sequences!")
        , tags$div(
          style = "text-align: center;",
          icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
          tags$p("Database has been extended with high confidence models and you can review the Incomplete library")
        )
        , footer = modalButton("Close")
        , easyClose = TRUE
      ))
    }
    # Create a "fake" log to force pipeline continuity
    writeLines("There are no standby sequences, skipping!", con = fileNames$teStandBlastLog)
    return(invisible(TRUE))
  }
  
  run_blast_707070(
    query = fileNames$teStandbyLib
    , dbFile = fileNames$te70InputDb
    , cores = nCores
    , blastFile = fileNames$teStandBlast
    , blastLog = fileNames$teStandBlastLog
    , recovLib = fileNames$te70Lib
    , modal = modal
  )
  
  filter_70(
    recovFile = fileNames$te70Lib
    , filteredLib = fileNames$te70FiltLib
    , filterLog = fileNames$te70FilterLog
    , modal = modal
  )
  
  message("=== Standby pipeline completed ===")
  
  invisible(TRUE)
}

grow_database <- function(libFile, dbFile, newDbFile, modal = FALSE) {
  if(file.exists(newDbFile)) {
    warning("Database has been grown, skipping")
    return(invisible(TRUE))
  }
  
  message("Growing BLAST database")
  if(modal) {
    showModal(modalDialog(
      title = paste("Adding high confidence model to database")
      , tags$div(
        style = "text-align: center;",
        icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
        tags$p("Creating and indexing the growed database")
      )
      , footer = NULL
      , easyClose = FALSE
    ))
  }
  # 1. Grow database
  system(paste("cat", libFile, dbFile, ">", newDbFile))
  
  # 2. Indexar base de datos
  system2(
    "conda"
    , args = c(
      "run -n MCHelper makeblastdb -in"
      , newDbFile
      , "-dbtype nucl"
    )
  )
  if(modal) removeModal()
  invisible(TRUE)
}

run_blast_707070 <- function(
    query,
    dbFile,
    blastFile,
    blastLog,
    cores
    , recovLib
    , modal = FALSE
) {
  if (file.exists(blastLog)) {
    warning("Blast already executed, skipping")
    return(invisible(FALSE))
  }
  
  message("Running BLAST 70-70-70")
  if(modal) {
    showModal(modalDialog(
      title = paste("Running blast on StandBy models")
      , tags$div(
        style = "text-align: center;",
        icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
        tags$p("Running blast with 707070 rule")
      )
      , footer = NULL
      , easyClose = FALSE
    ))
  }
  
  system2(
    "conda",
    args = c(
      "run"
      , "-n", "MCHelper"
      , "--no-capture-output"
      , "blastn"
      ,"-query", query
      ,"-db", dbFile
      , "-num_threads", cores
      , "-outfmt 6 -qcov_hsp_perc 70 -perc_identity 70 -max_hsps 1"
      , "-out", blastFile
    )
    , stdout = blastLog
    , stderr = blastLog
    , wait = TRUE
  )
  
  # Write 707070 library
  
  hits70 <- read.table(
    blastFile, sep = "\t", comment.char = ""
    , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore")
  )$qseqid %>% unique()
  
  teLib <- Biostrings::readDNAStringSet(query)
  
  teLib[hits70] %>%
    Biostrings::writeXStringSet(filepath = recovLib)
  
  if(modal) removeModal()
  invisible(TRUE)
}



filter_70 <- function(
    recovFile
    , filteredLib
    , filterLog
    , modal = FALSE
) {
  
  if (file.exists(filterLog)) {
    warning("Filtering already executed, skipping")
    return(invisible(FALSE))
  }
  
  if(modal) {
    showModal(modalDialog(
      title = paste("Running filtering on 707070 models")
      , tags$div(
        style = "text-align: center;",
        icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
        tags$p("Running cross match with MCHelper module")
      )
      , footer = NULL
      , easyClose = FALSE
    ))
  }
  
  system2(
    "conda"
    , args = c(
      "run -n MCHelper"
      , "python3 mchelper-ats/tools/Curation_toolkit/curation_toolkit.py 707070_filtering "
      , recovFile #input lib path
      , filteredLib #output lib path
    )
    , stdout = filterLog
    , stderr = filterLog
    , wait = TRUE
  )
  if(modal) removeModal()
}

