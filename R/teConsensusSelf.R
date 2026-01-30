#' Self-alignment dotplot of a TE consensus sequence
#'
#' This function generates a self dotplot of a transposable element (TE)
#' consensus sequence based on BLAST alignments against itself. Alignments
#' are displayed as line segments, with forward matches shown in black and
#' reverse matches in green.
#'
#' If a trimmed version of the BLAST output is available, alignment coordinates
#' are automatically shifted according to the trimming offset so that they are
#' displayed in the original (untrimmed) coordinate space. In this case, the
#' plot title indicates that the sequence has been trimmed.
#'
#' Vertical dashed lines indicate the left and right trimming positions provided
#' by the user.
#'
#' @param teSeq A named \code{XStringSet} (or single-element subset) containing
#'   the TE consensus sequence. The sequence name is expected to follow the
#'   format \code{<seqName>#<annotation>}.
#' @param blastFiles A character vector with paths to BLAST tabular output files
#'   (format 6) corresponding to self-alignments of the TE consensus. If both
#'   trimmed and untrimmed files are present, the trimmed version is used.
#' @param leftTrim Integer. Left trimming position (1-based) to be shown as a
#'   vertical dashed line in the plot.
#' @param rightTrim Integer. Right trimming position (1-based) to be shown as a
#'   vertical dashed line in the plot.
#'
#' @return A \code{ggplot} object representing the TE self-alignment dotplot.
#'
#' @details
#' The plot uses equal scaling for the x and y axes so that diagonal alignments
#' correspond to true 45-degree lines in sequence space. Axis labels and plot
#' titles are automatically derived from the TE consensus name.
#'
#' @examples
#' \dontrun{
#' p <- teConsSelfPlot(
#'   teSeq = teSeq,
#'   blastFiles = teBlastSelf,
#'   leftTrim = 100,
#'   rightTrim = 2500
#' )
#' print(p)
#' }

teConsSelfPlot <- function(teSeq, blastFiles = NULL, leftTrim = 1, rightTrim = 1){
  
  seqName <- names(teSeq) %>% strsplit("#", fixed = TRUE) %>% unlist() %>% head(1)
  
  # Cargar blast (trimmed o no)
  selfBlast <- tryCatch({
    trimPos <- grep("trimming", blastFiles, value = TRUE) %>%
      strsplit("trimming") %>% lapply("[[", 1) %>% unlist() %>%
      paste0(., "trimming/", seqName, ".fa_trimPositions.tsv") %>%
      read.table(header = TRUE, sep = "\t")
    offset <- trimPos$leftTrim
    blast <- read.table(
      file = grep("trimming", blastFiles, value = TRUE),
      col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", 
                    "qstart", "qend", "sstart", "send", "evalue", "bitscore")
    ) %>%
      mutate(
        qstart = qstart + offset,
        qend   = qend   + offset,
        sstart = sstart + offset,
        send   = send   + offset
      )
    blast$pTitle <- " (trimmed)"
    cat("Trimmed blast loaded")
    blast
  }, error = function(e){
    blast <- read.table(
      file = grep("trimming", blastFiles, value = TRUE, invert = TRUE),
      col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", 
                    "qstart", "qend", "sstart", "send", "evalue", "bitscore")
    )
    blast$pTitle <- ""
    blast
  })
  
  # Prepare DF for ggplot
  df <- selfBlast %>%
    mutate(
      color = ifelse(send > sstart, "forward", "reverse"),
      color = factor(color, levels = c("forward", "reverse"))
    )
  
  # Definir rango máximo (para ejes)
  max_pos <- max(c(df$qend, df$send, leftTrim, rightTrim))
  
  ###########################-
  ## dot-plot (bottom left)##
  ###########################-
  p <- ggplot(df) +
    geom_segment(aes(x = qstart, xend = qend, y = sstart, yend = send, color = color), linewidth = 1.5, show.legend = FALSE) +
    geom_vline(xintercept = leftTrim, linetype = 2) +
    geom_vline(xintercept = rightTrim, linetype = 2) +
    scale_color_manual(values = c("forward" = "black", "reverse" = "#009E73")) +
    # coord_fixed(xlim = c(0, max_pos), ylim = c(0, max_pos)) +  # this fixes x-y axis, resulting in a squared plot, ugly with the app
    labs(
      x = paste(seqName, "(bp)"),
      y = paste(seqName, "(bp)"),
      color = "Orientation",
      title = paste0("TE consensus self dotplot", unique(df$pTitle))
    ) +
    theme_classic() +
    theme(plot.title = element_text(hjust = 0.5), plot.subtitle = element_text(hjust = 0.5))
  
  # Convert to plotly with source="A" for trim region interaction
  p_plotly <- plotly::ggplotly(p, source = "A") %>%
    plotly::layout(
      dragmode = "zoom",
      yaxis = list(fixedrange = TRUE)  # Lock y-axis zoom
    )
  
  # Register relayout event for interactive zoom
  plotly::event_register(p_plotly, "plotly_relayout")
  
  p_plotly
}
