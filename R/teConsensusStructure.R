#' Plot TE consensus structure with internal BLAST hits and ORF annotations
#'
#' This function generates a ggplot2-based visualization of a transposable
#' element (TE) consensus sequence, showing internal self-BLAST alignments
#' (as arrows) and predicted ORFs with associated protein hits.
#'
#' The function supports both trimmed and untrimmed consensus sequences.
#' If trimming files are detected, genomic coordinates from BLAST and ORF
#' tables are automatically offset to match the original (untrimmed)
#' consensus coordinates.
#'
#' @param teSeq A named character vector containing the TE consensus sequence.
#'   The name is expected to include the sequence identifier, optionally
#'   followed by additional information separated by `#`.
#'
#' @param blastFiles A character vector of file paths to self-BLASTN output
#'   files (`.fa.self.blastn.out`). If trimming was performed, paths containing
#'   the string `"trimming"` will be detected automatically.
#'
#' @param leftTrim Optional numeric value indicating the left boundary (in bp)
#'   of the region to display. If `NULL`, defaults to 1.
#'
#' @param rightTrim Optional numeric value indicating the right boundary (in bp)
#'   of the region to display. If `NULL`, defaults to the maximum BLAST alignment
#'   length.
#'
#' @details
#' The plot consists of two main components:
#'
#' \itemize{
#'   \item \strong{Self-BLAST structure (top):}
#'   Internal BLASTN alignments of the TE consensus are shown as horizontal
#'   arrows. Only alignments where `sstart > qstart` are plotted, mimicking
#'   the original TE-aid visualization logic.
#'
#'   \item \strong{ORF and protein annotations (bottom):}
#'   ORFs are displayed as horizontal rectangles below the x-axis. ORF
#'   orientation is encoded by border color (black for `+`, red for `-`).
#'   Protein hits within ORFs are shown as filled rectangles, using the color
#'   specified in the ORF table.
#' }
#'
#' If trimming information is detected, the function reads the corresponding
#' `*_trimPositions.tsv` file and applies the appropriate coordinate offset
#' to BLAST and ORF annotations.
#'
#' The function is robust to missing ORF tables: if no ORFs are found or the
#' ORF file cannot be read, only the BLAST structure is plotted.
#'
#' @return
#' A `ggplot` object representing the TE consensus structure and annotations.
#'
#' @inputFormat
#' \describe{
#'   \item{Self-BLAST file}{Tab-delimited BLASTN output with columns:
#'     qseqid, sseqid, pident, length, mismatch, gapopen,
#'     qstart, qend, sstart, send, evalue, bitscore.}
#'   \item{ORF table}{Tab-delimited table with at least 8 columns, including
#'     ORF start/end, protein hit start/end, strand, and a hex color code
#'     (without `#`).}
#' }
#'
#' @seealso
#' \code{\link[ggplot2]{ggplot}},
#' TE-aid annotation outputs
#'
#' @author
#' Adrián
#'
#' @examples
#' \dontrun{
#' p <- teConsStructurePlot(
#'   teSeq = teSeq,
#'   blastFiles = blastFiles,
#'   leftTrim = 1000,
#'   rightTrim = 8000
#' )
#' print(p)
#' }

teConsStructurePlot <- function(
    teSeq,
    blastFiles,
    leftTrim = NULL,
    rightTrim = NULL
) {
  seqName <- names(teSeq) %>% sub(pattern = "#.*", replacement = "", .)
  orfFiles <- gsub(pattern = ".fa.self.blastn.out", replacement = ".fa.orftetable"
                   , blastFiles)
  inputs <- if(any(grepl(pattern = "trimming", blastFiles))){
    trimPos <- grep("trimming", blastFiles, value = TRUE) %>%
      strsplit("trimming") %>% lapply("[[", 1) %>% unlist() %>%
      paste0(., "trimming/", seqName, ".fa_trimPositions.tsv") %>%
      read.table(header = TRUE, sep = "\t")
    offset <- trimPos$leftTrim
    
    list(blastFile = grep("trimming", blastFiles, value = TRUE)
         , orfFile = grep("trimming", orfFiles, value = TRUE)
         , offset = offset)
  } else {
    list(blastFile = grep("trimming", blastFiles, value = TRUE, invert = TRUE)
         , orfFile = grep("trimming", orfFiles, value = TRUE, invert = TRUE)
         , offset = 0)
  }
  
  selfBlast <- read.table(file = inputs$blastFile
                          , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore")) %>%
    mutate(
      qstart = qstart + inputs$offset,
      qend   = qend   + inputs$offset,
      sstart = sstart + inputs$offset,
      send   = send   + inputs$offset
    )
  
  selfBlast <- selfBlast %>%
    arrange(qstart) %>% 
    filter(sstart > qstart) %>%
    mutate(
      i = row_number(),
      col = rainbow(n())[i]
    )
  
  arrows_df <- bind_rows(
    selfBlast %>%
      transmute(
        xstart = qstart,
        xend   = qend,
        y      = i,
        col
      ),
    selfBlast %>%
      transmute(
        xstart = sstart,
        xend   = send,
        y      = i, 
        col
      )
  )
  
  # test if there are orf detected; will later store in orf if TRUE
  orf_df <- tryCatch({
    orfs <- read.table(inputs$orfFile, sep = "\t", fill = NA)
    if (orfs$V1[1] == seqName) {
      cat("ORF table generated by MCHelper and not by TE-aid, skipping first line ----\n")
      orfs <- read.table(inputs$orfFile, sep = "\t", skip = 1) %>%
        mutate(
          V1 = V1 + inputs$offset
          , V2 = V2 + inputs$offset
          , V5 = V5 + inputs$offset
          , V6 = V6 + inputs$offset
        )
    } else {
      cat("ORF table generated by TE-aid ----\n")
      orfs <- read.table(inputs$orfFile) %>%
        mutate(
          V1 = V1 + inputs$offset
          , V2 = V2 + inputs$offset
          , V5 = V5 + inputs$offset
          , V6 = V6 + inputs$offset
        )
    }
    
    orfs %>%
      mutate(
        i = row_number(),
        orf_xmin = pmin(V1, V2),
        orf_xmax = pmax(V1, V2),
        hit_xmin = pmin(V5, V6),
        hit_xmax = pmax(V5, V6),
        ybottom  = -i - 0.2,
        ytop     = -i + 0.2,
        strand_color = ifelse(V1 < V2, "black", "red"),
        fill_color   = paste0("#", V8),
        label = paste(V3, V4),
        label_x = (orf_xmin + orf_xmax) / 2,
        label_y = ytop + 0.2
      )
  }, error = function(e) {
    # message("Error: ", e$message)
    data.frame() # Empty dataframe if there is no ORF table
  })
  
  
  if (is.null(leftTrim))  leftTrim  <- 1
  if (is.null(rightTrim)) rightTrim <- max(selfBlast$length)
  #####################################-
  ## Annotation graph (bottom right) ##
  #####################################-
  p <- ggplot() +
    
    ## Flechas (estructura)
    geom_segment(
      data = arrows_df,
      aes(
        x = xstart,
        xend = xend,
        y = y,
        yend = y,
        color = col
      ),
      linewidth = 1.2,
      arrow = arrow(length = unit(0.32, "cm")),
      show.legend = FALSE
    ) +
    
    ## Trimming lines
    geom_vline(xintercept = leftTrim, linetype = 2) +
    geom_vline(xintercept = rightTrim, linetype = 2) +
    
    coord_cartesian(
      xlim = c(leftTrim, rightTrim),
      # ylim = c(-max(nrow(ORFs), 1), nrow(selfBlast))
    ) +
    
    theme_classic() +
    theme(
      axis.text.y  = element_blank(),
      axis.ticks.y = element_blank(),
      axis.title.y = element_blank(),
      plot.title   = element_text(hjust = 0.5)
    ) +
    labs(
      x = paste(selfBlast$qseqid[1], "(bp)"),
      title = "TE consensus structure and protein hits"
    ) +
    
    # Use identity scales to preserve color values as-is
    scale_color_identity() +
    scale_fill_identity()
  
  if(nrow(orf_df) > 0) {
    p <- p +
      ## ORF backbone
      geom_rect(
        data = orf_df,
        aes(
          xmin = orf_xmin,
          xmax = orf_xmax,
          ymin = ybottom,
          ymax = ytop,
          color = strand_color
        ),
        fill = NA,
        linewidth = 0.8
      ) +

      # Protein hits
      geom_rect(
        data = orf_df,
        aes(
          xmin = hit_xmin,
          xmax = hit_xmax,
          ymin = ybottom,
          ymax = ytop,
          fill = fill_color
        ),
        color = "white",
        linewidth = 0.8
      ) +

      # ORF labels
      geom_text(
        data = orf_df,
        aes(
          x = label_x,
          y = label_y,
          label = label
        ),
        size = 5
      )
  } else {
    p <- p +
      geom_label(aes(x = rightTrim/2, y = 0, label = "no ORF > 400 found"), size = 5)
  }
  
  p
  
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
