#' Plot TE consensus genomic coverage with trimming comparison
#'
#' This function generates an interactive ggplot2/plotly visualization showing
#' the genomic coverage of a transposable element (TE) consensus sequence.
#' When available, the plot displays both trimmed and untrimmed coverage data
#' for comparison, allowing users to visualize how trimming affects the
#' consensus sequence coverage profile.
#'
#' The function reads BLAST output files to calculate coverage by counting
#' the number of genomic sequences aligning to each position of the consensus.
#' If trimming information is available, coordinates are adjusted to display
#' both datasets in the same coordinate space.
#'
#' @param seqName Character string with the TE consensus sequence name/identifier.
#'   This name is used to locate the corresponding trimming position file
#'   (`*_trimPositions.tsv`) when available.
#'
#' @param blastFiles Character vector of file paths to BLAST tabular output
#'   files (format 6). The function expects up to two files: one for untrimmed
#'   alignments and optionally one containing "trimming" in its path for
#'   trimmed alignments.
#'
#' @param leftTrim Numeric value indicating the left trim boundary position
#'   (in bp) to display as a vertical dashed line. Default is 1.
#'
#' @param rightTrim Numeric value indicating the right trim boundary position
#'   (in bp) to display as a vertical dashed line. Default is 1.
#'
#' @param source Character string specifying the plotly event source identifier.
#'   Default is "A". This allows tracking plotly events (such as zoom/relayout)
#'   for interactive features.
#'
#' @details
#' The coverage calculation works as follows:
#'
#' \itemize{
#'   \item For each BLAST alignment, a logical vector is created marking which
#'   consensus positions are covered by that alignment.
#'   \item These vectors are summed across all alignments to get the total
#'   coverage at each position.
#'   \item If trimmed data is available, the trimming offset is applied to
#'   shift coordinates to match the untrimmed reference frame.
#' }
#'
#' The function handles two scenarios:
#' \itemize{
#'   \item \strong{Trimmed and untrimmed data available:} Both coverage profiles
#'   are plotted with different colors (trimmed in black, untrimmed in light grey).
#'   \item \strong{Only untrimmed data available:} A single coverage profile is
#'   displayed.
#' }
#'
#' Vertical dashed lines mark the trim boundaries specified by `leftTrim` and
#' `rightTrim` parameters.
#'
#' @return
#' An interactive \code{plotly} object with zoom and selection capabilities.
#' The plot includes registered plotly relayout events for downstream
#' interactivity (e.g., range selection).
#'
#' @inputFormat
#' \describe{
#'   \item{BLAST file}{Tab-delimited BLASTN output (format 6) with columns:
#'     qseqid, sseqid, pident, length, mismatch, gapopen,
#'     qstart, qend, sstart, send, evalue, bitscore.}
#'   \item{Trimming positions file}{Tab-delimited file named
#'     `<seqName>.fa_trimPositions.tsv` with at least a `leftTrim` column
#'     indicating the trimming offset.}
#' }
#'
#' @seealso
#' \code{\link[ggplot2]{ggplot}},
#' \code{\link[plotly]{ggplotly}},
#' \code{\link{teConsStructurePlot}},
#' \code{\link{teConsSelfPlot}}
#'
#' @author
#' Adrián
#'
#' @examples
#' \dontrun{
#' p <- teConsCoveragePlot(
#'   seqName = "TE_consensus_001",
#'   blastFiles = c("path/to/blast.out", "path/to/trimming/blast.out"),
#'   leftTrim = 100,
#'   rightTrim = 5000,
#'   source = "coverage_plot"
#' )
#' p
#' }

teConsCoveragePlot <- function(seqName, blastFiles = NULL, leftTrim = 1, rightTrim = 1, source = "A"){
  # teSeq <- input$teManualSeq %>% strsplit("#", fixed = TRUE) %>% lapply("[[", 1) %>% unlist()
  coverage <- tryCatch({
    blastTrim <- read.table(file = grep("trimming", blastFiles, value = TRUE)
                            , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore"))
    trimPos <- grep("trimming", blastFiles, value = TRUE) %>%
      strsplit("trimming") %>% lapply("[[", 1) %>% unlist() %>%
      paste0(., "trimming/", seqName, ".fa_trimPositions.tsv") %>%
      read.table(header = TRUE, sep = "\t")
    # blastTrim$qstart <- blastTrim$qstart+trimPos$leftTrim-1
    # blastTrim$qend <- blastTrim$qend+trimPos$rightTrim-1
    blastTrim$cons_len <- max(blastTrim$qend)
    coverageTrim <- lapply(seq_along(blastTrim$qseqid), function(i){
      seqCoverage <- c(
        rep(FALSE, blastTrim$qstart[i]-1) #inicio de la secuencia sin cubrir (parte izquierda)
        , rep(TRUE,abs(blastTrim$qend[i]-blastTrim$qstart[i])+1) #secuencia cubierta
        , rep(FALSE, blastTrim$cons_len[i]-blastTrim$qend[i]) #secuencia final sin cubrir (parte derecha)
      )#location of each sequence in consensus sequence
    }) %>% do.call(rbind, .) %>% colSums() %>%
      data.frame(seqPosition = 1:length(.), Coverage = ., Trim = "Trimmed") # coverage of the consensus
    coverageTrim$seqPosition <- coverageTrim$seqPosition+trimPos$leftTrim-1
    # leftTrim <- leftTrim + trimPos$leftTrim-1
    # rightTrim <- rightTrim + trimPos$leftTrim-1
    
    blast = read.table(file = grep("trimming", blastFiles, value = TRUE, invert = TRUE)
                       , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore")) #https://www.metagenomics.wiki/tools/blast/blastn-output-format-6
    blast$cons_len <- max(blast$qend)
    coverage <- lapply(seq_along(blast$qseqid), function(i){
      seqCoverage <- c(
        rep(FALSE, blast$qstart[i]-1) #inicio de la secuencia sin cubrir (parte izquierda)
        , rep(TRUE,abs(blast$qend[i]-blast$qstart[i])+1) #secuencia cubierta
        , rep(FALSE, blast$cons_len[i]-blast$qend[i]) #secuencia final sin cubrir (parte derecha)
      )#location of each sequence in consensus sequence
    }) %>% do.call(rbind, .) %>% colSums() %>%
      data.frame(seqPosition = 1:length(.), Coverage = ., Trim = "Not trimmed") # coverage of the consensus
    rbind(coverage, coverageTrim) %>% cbind(pTitle = "\nNot trimmed and Trimmed")
  }, error = function(e){
    blast = read.table(file = grep("trimming", blastFiles, value = TRUE, invert = TRUE)
                       , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore")) #https://www.metagenomics.wiki/tools/blast/blastn-output-format-6
    blast$cons_len <- max(blast$qend)
    coverage <- lapply(seq_along(blast$qseqid), function(i){
      seqCoverage <- c(
        rep(FALSE, blast$qstart[i]-1) #inicio de la secuencia sin cubrir (parte izquierda)
        , rep(TRUE,abs(blast$qend[i]-blast$qstart[i])+1) #secuencia cubierta
        , rep(FALSE, blast$cons_len[i]-blast$qend[i]) #secuencia final sin cubrir (parte derecha)
      )#location of each sequence in consensus sequence
    }) %>% do.call(rbind, .) %>% colSums() %>%
      data.frame(seqPosition = 1:length(.), Coverage = ., Trim = "Not trimmed", pTitle = "") # coverage of the consensus
  })
  
  # blast$is_full_length <- blast$length >= FL_thresh*unique(blast$cons_len)
  # blast$full_length <- ifelse(blast$is_full_length, yes = "FLF", "No FLF")
  # coverage <- lapply(seq_along(blast$qseqid), function(i){
  #   seqCoverage <- c(
  #     rep(FALSE, blast$qstart[i]-1) #inicio de la secuencia sin cubrir (parte izquierda)
  #     , rep(TRUE,abs(blast$qend[i]-blast$qstart[i])+1) #secuencia cubierta
  #     , rep(FALSE, blast$cons_len[i]-blast$qend[i]) #secuencia final sin cubrir (parte derecha)
  #   )#location of each sequence in consensus sequence
  # }) %>% do.call(rbind, .) %>% colSums() %>%
  #   data.frame(seqPosition = 1:length(.), Coverage = .) # coverage of the consensus
  (covPlot <- coverage %>%
      ggplot(aes(x = seqPosition, y = Coverage)) + theme_classic() +
      geom_line(aes(colour = Trim)) +
      geom_vline(xintercept = leftTrim, lty = 2) +
      geom_vline(xintercept = rightTrim, lty = 2) +
      labs(x = "TE consensus (bp)", y = "Coverage (bp)", title = paste0("TE consensus genomic coverage", unique(coverage$pTitle)), subtitle = seqName) +
      scale_color_manual(name = "Seq type", values = c("Trimmed" = "black", "Not trimmed" = "lightgrey"))
  )
  p <- plotly::ggplotly(covPlot, source = source) %>%
    layout(legend = list(
      orientation = "h",    # Horizontal
      x = 0.5,              # Centrado horizontalmente
      y = -0.2,             # Debajo del gráfico
      xanchor = "center",   # Anclado al centro
      yanchor = "top"       # Anclado arriba
    ))
  #   # Registrar el evento para este grafico
  event_register(p, "plotly_relayout")
  p
}
