
teTrim <- function(inputId = "teSeq", seqId = NULL, trimDir = NULL, teLib = NULL, leftTrim = NA, rightTrim = NA, teGenome = NULL, wait = TRUE, session){
  teSeq <- teLib[seqId]
  # trimDir <- paste0(outDir, "/trimming")
  if(dir.exists(trimDir)){
    cat(trimDir, " already existing ----\n")
  } else{cat(trimDir, " created directory ---\n"); dir.create(trimDir)}
  seqName <- names(teSeq) %>% strsplit("#", fixed = TRUE) %>% unlist() %>% head(1)
  seqPath <- paste0(trimDir, "/", seqName, ".fa")
  showModal(modalDialog(
    title = paste("Running MCHelper TE-aid for seq", seqName, " ----\n")
    , tags$div(
      style = "text-align: center;",
      icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
      tags$p("Please wait while MCHelper is running for the trimmed sequence")
    )
    , footer = NULL
    , easyClose = FALSE
  ))
  if((leftTrim>=1) & (rightTrim > leftTrim) & (rightTrim <= Biostrings::width(teSeq))){#if trimming parameters are ok
    req(length(teLib) != 0)
    cat("Trimming sequence-----\n")
    teSeq <- subseq(teSeq, start = leftTrim, end = rightTrim)
    if(file.exists(seqPath)){
      cat(seqPath, " already trimmed ----\n")
      system(paste0("rm -rd ", seqPath, "*"))}
    Biostrings::writeXStringSet(teSeq, filepath = seqPath, append = FALSE)
    cat("Running MCHelper TE-aid for seq", seqPath, " ----\n")
    system2(
      "conda"
      , args = c(
        "run -n MCHelper --no-capture-output python3 mchelper-ats/MCHelper.py"
        ,"-r", "T" #use T module as it only runs TE-Aid that is what we want in this part
        , "--input_type", "fasta",
        "-l", seqPath,
        "-g", teGenome
        , "-o", paste0(seqPath, "_MCH"),
        "-t", 1
      )
      , wait = wait
    )
    write.table(data.frame(leftTrim = leftTrim, rightTrim = rightTrim), row.names = FALSE
                , file = paste0(seqPath, "_trimPositions.tsv"), sep = "\t")
    if(wait){
      # User wants to wait for the trim
      #update the TE seq to analyze
      updateSelectizeInput(inputId = inputId, selected = "__tmp__", choices = c("__tmp__", names(teLib)))
      removeModal()
      updateSelectizeInput(inputId = inputId, choices = c(names(teLib)))
    } else {
      # We send it to last position of the library
      teLib <- moveToLast(teLib = teLib, seqID = seqId)
      removeModal()
      updateSelectizeInput(inputId = inputId, choices = c(names(teLib)))
    }
  } else{
    showModal(modalDialog(
      title = "¡Trimming parameters are not met!",
      "You are trying to trim a sequence larger thant the sequence itself. Please review your trimming parameters and re-trim"
    ))
  }
}
