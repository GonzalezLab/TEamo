
# JBrowseR is optional (only installed with the TE annotation module).
# It is attached in TEamo_app.R when available; see R/teamoModules.R.

#' JBrowse2 UI Module
#'
#' Renders the \code{JBrowseROutput} widget that displays the interactive
#' JBrowse2 genome browser.
#'
#' @param id Character. Shiny module namespace ID.
#'
#' @return A \code{JBrowseROutput} element sized at 600 px height.
jbrowseUi <- function(id){
  ns <- NS(id)
  # tagList(
    # titlePanel("Genome browser of selected assembly")
    
    JBrowseROutput(ns("jbrowse"), height = "600px")
  # )
}


#' JBrowse2 Server Module
#'
#' Renders an interactive JBrowse2 genome browser showing the genome assembly
#' together with the TE annotation GFF produced by OneCodeToFindThemAll.
#' Automatically creates FASTA index (\code{.fai}), bgzip, and tabix files if
#' they are missing.
#'
#' @param id Character. Shiny module namespace ID.
#' @param fileNames A \code{reactiveValues} (or plain list) containing at
#'   least \code{teGenome} (genome FASTA path) and \code{octftaDir}
#'   (OneCodeToFindThemAll output directory).
#'
#' @return None. Called for side-effects.
jbrowseServer <- function(
    id
    , fileNames
) {
  moduleServer(id, function(input, output, session) {
    
    ns <- session$ns
    
    # Crear el viewer
    output$jbrowse <- renderJBrowseR({
      
      # Check that required files exist before rendering
      req(fileNames$teGenome)
      req(fileNames$octftaDir)

      genome_file <- fileNames$teGenome
      te_file <- file.path(fileNames$octftaDir, "element_sorted.gff")

      # Verify files exist
      req(file.exists(genome_file))
      req(file.exists(te_file))

      fn <- reactiveValuesToList(fileNames) %>%
        lapply(., function(x)gsub(pattern = "./data", replacement = "/jbrowse_data", x))

      # Check for indexed FASTA (required for JBrowse2)
      fai_file <- paste0(genome_file, ".fai")
      if (!file.exists(fai_file)) {
        warning("FASTA index file (.fai) not found. Attempting to create index...")

        # Check if Rsamtools is available
        if (!requireNamespace("Rsamtools", quietly = TRUE)) {
          stop("Rsamtools package not available. Please install it using:\n",
               "  BiocManager::install('Rsamtools')\n",
               "Or manually index the FASTA file using:\n",
               "  samtools faidx ", genome_file)
        }

        # Try to create index
        tryCatch({
          Rsamtools::indexFa(genome_file)

          # Verify index was created
          if (!file.exists(fai_file)) {
            stop("Index file was not created at expected location: ", fai_file)
          }

          message("Successfully created FASTA index: ", fai_file)

        }, error = function(e) {
          stop("Failed to create FASTA index. Error: ", e$message,
               "\nPlease manually index the FASTA file using:\n",
               "  samtools faidx ", genome_file)
        })
      }

      # 1. Define reference
      assembly <- assembly(
        assembly_data = fn$teGenome, bgzip = FALSE
      )

      te_gzip <- paste0(te_file, ".gz")
      if (!file.exists(te_gzip)) {
        warning("Bgzipped file not found")
        Rsamtools::bgzip(te_file, te_gzip, overwrite = TRUE)
      }

      tabix_file <- paste0(te_gzip, ".tbi")
      if (!file.exists(tabix_file)) {
        warning("Tabix file not found. Attempting to create it...")
        # Try to create index
        tryCatch({
          Rsamtools::indexTabix(te_gzip, format = "gff")

          # Verify index was created
          if (!file.exists(tabix_file)) {
            stop("Index file was not created at expected location: ", tabix_file)
          }

          message("Successfully created TAB index: ", tabix_file)

        }, error = function(e) {
          stop("Failed to create TAB index. Error: ", e$message,
               "\nPlease manually index the TAB file using:\n",
               "  tabix ", te_gzip)
        })
      }

      annotations_track <- track_feature(
        te_gzip %>% gsub(pattern = "./data", replacement = "/jbrowse_data", .)
        , assembly
      )

      tracks <- tracks(
        annotations_track
      )

      # Define a default session
      default_session <- default_session(
        assembly,
        c(annotations_track)
      )
      # JBrowseR("ViewHg19")
      JBrowseR(
        "View"
        , assembly = assembly
        , tracks = tracks
        , defaultSession = default_session
      )
    })
  })
}