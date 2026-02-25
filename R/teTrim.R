
#' Trim a TE consensus sequence and rerun MCHelper TE-Aid analysis
#'
#' Extracts a sub-sequence from the selected consensus using the provided left
#' and right trim positions, writes it to the trimming directory, and launches
#' MCHelper in TE-Aid mode (\code{-r T}) followed by \code{extend_consensus()}
#' to regenerate all TE-Aid plots and the extended MSA for the trimmed version.
#'
#' When \code{wait = TRUE} the Shiny session is blocked until the analysis
#' finishes and the plots are refreshed in place. When \code{wait = FALSE} the
#' job runs in the background and the trimmed sequence is moved to the end of
#' the dropdown list so the curator can continue inspecting other sequences.
#'
#' @param inputId Character string. The \code{selectizeInput} ID used to
#'   select the sequence being inspected (default: \code{"teSeq"}).
#' @param seqId Character string. Full sequence identifier (including the
#'   \code{#classification} suffix) of the sequence to trim.
#' @param trimDir Character string. Directory where trimmed sequences and their
#'   MCHelper outputs are stored.
#' @param teLib A \code{DNAStringSet} of the current library under inspection.
#' @param leftTrim Integer. 1-based left boundary of the region to keep.
#' @param rightTrim Integer. 1-based right boundary of the region to keep.
#' @param teGenome Character string. Path to the genome assembly FASTA.
#' @param wait Logical. Whether to block the session until trimming finishes.
#'   Default is \code{TRUE}.
#' @param session Shiny session object used to update the sequence selector.
#'
#' @return The (potentially reordered) \code{DNAStringSet} library. If
#'   \code{wait = FALSE} the trimmed sequence is moved to the last position;
#'   otherwise the library order is unchanged.
#'
#' @seealso \code{\link{moveToLast}}, \code{\link{run_MCH_MI}}
# Module server function for TE trimming
# This is a helper function that performs the trimming operation
# and returns the updated library with proper sequence ordering
teTrimModule <- function(inputId = "teSeq", seqId = NULL, trimDir = NULL, teLib = NULL, leftTrim = NA, rightTrim = NA, teGenome = NULL, wait = TRUE, session = getDefaultReactiveDomain()){
  teSeq <- teLib[seqId]
  # trimDir <- paste0(outDir, "/trimming")
  if(dir.exists(trimDir)){
    cat(trimDir, " already existing ----\n")
  } else{cat(trimDir, " created directory ---\n"); dir.create(trimDir)}
  seqName <- names(teSeq) %>% strsplit("#", fixed = TRUE) %>% unlist() %>% head(1)
  seqPath <- paste0(trimDir, "/", seqName, ".fa")
  modalSpinner(
    title = paste("Running MCHelper TE-aid for seq", seqName, " ----\n")
    , text = "Please wait while MCHelper is running for the trimmed sequence"
    , close = FALSE
  )
  if((leftTrim>=1) & (rightTrim > leftTrim) & (rightTrim <= Biostrings::width(teSeq))){#if trimming parameters are ok
    req(length(teLib) != 0)
    cat("Trimming sequence-----\n")
    teSeq <- subseq(teSeq, start = leftTrim, end = rightTrim)
    if(file.exists(seqPath)){
      cat(seqPath, " already trimmed ----\n")
      unlink(seqPath, recursive = TRUE, force = TRUE)
    }
    Biostrings::writeXStringSet(teSeq, filepath = seqPath, append = FALSE)
    cat("Running MCHelper TE-aid for seq", seqPath, " ----\n")
    miDir <- paste0(seqPath, "_MCH")
    extDir <- file.path(miDir, "MSA_extended")
    system2(
      "conda"
      , args = c(
        "run -n TEammo --no-capture-output python3 mchelper-ats/MCHelper.py"
        ,"-r", "T" #use T module as it only runs TE-Aid that is what we want in this part
        , "--input_type", "fasta",
        "-l", seqPath,
        "-g", teGenome
        , "-o", miDir,
        "-t", 1
        # Call extend consensus
        , "&&", "Rscript", "-e"
        , shQuote(paste0(
          "source('R/extend_consensus.R');extend_consensus("
          , "genome='", teGenome, "',"
          , "fasta_in='", seqPath, "',"
          , "outdir='", extDir, "',"
          , "cores=", 1#, ","
          # , "logFile='", logFile, "'"
          , ")"
        ))
      )
      , wait = wait
    )
    write.table(data.frame(leftTrim = leftTrim, rightTrim = rightTrim), row.names = FALSE
                , file = paste0(seqPath, "_trimPositions.tsv"), sep = "\t")
    if(wait){
      # User wants to wait for the trim - keep current sequence selected
      removeModal()
      # Force plot refresh by temporarily changing selection, then changing back
      # This triggers the observeEvent(input$teSeq) to reload the trimmed TE-Aid plots
      allNames <- names(teLib)
      if(length(allNames) > 1) {
        # Find a temporary selection that's different from current
        tempSelection <- allNames[allNames != seqId][1]
        updateSelectizeInput(session = session, inputId = inputId, choices = allNames, selected = tempSelection)
        # Then immediately update back to the original selection
        # Shiny processes these sequentially, so both updates will fire
        updateSelectizeInput(session = session, inputId = inputId, choices = allNames, selected = seqId)
      } else {
        # Only one sequence - update twice with same selection to force reactive
        updateSelectizeInput(session = session, inputId = inputId, choices = allNames, selected = NULL)
        updateSelectizeInput(session = session, inputId = inputId, choices = allNames, selected = seqId)
      }
      return(teLib) # Return library unchanged in order
    } else {
      # We send it to last position of the library
      teLib <- moveToLast(teLib = teLib, seqID = seqId)
      removeModal()
      # Update choices with reordered library, sequence is now at the end
      updateSelectizeInput(session = session, inputId = inputId, choices = names(teLib), selected = seqId)
      return(teLib) # Return reordered library
    }
  } else{
    showModal(modalDialog(
      title = "¡Trimming parameters are not met!",
      "You are trying to trim a sequence larger than the sequence itself. Please review your trimming parameters and re-trim"
    ))
    return(teLib) # Return library unchanged on error
  }
}

# Legacy wrapper for backwards compatibility
teTrim <- teTrimModule
