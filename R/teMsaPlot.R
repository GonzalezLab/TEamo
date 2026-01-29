#' Plot Multiple Sequence Alignment (MSA) with trimming boundaries
#'
#' This function generates a ggplot2 visualization of a multiple sequence alignment
#' from a MAFFT file. The plot displays nucleotides as colored tiles and can show
#' vertical lines indicating trimming boundaries. The plot is designed to be
#' interactive when converted to plotly, allowing users to zoom and inspect
#' specific regions of the alignment.
#'
#' @param msa_path Character string specifying the path to the MAFFT alignment file
#'   (FASTA format with aligned sequences).
#' @param leftTrim Numeric value indicating the left trim boundary position
#'   (in bp) to display as a vertical dashed line. Default is NULL (no line).
#' @param rightTrim Numeric value indicating the right trim boundary position
#'   (in bp) to display as a vertical dashed line. Default is NULL (no line).
#' @param show_text Logical indicating whether to show nucleotide letters on tiles.
#'   Default is TRUE. Set to FALSE for large alignments to improve performance.
#'
#' @details
#' The function reads aligned sequences from a MAFFT file and creates a heatmap-style
#' visualization where:
#' \itemize{
#'   \item Each row represents one sequence in the alignment
#'   \item Each column represents one position in the alignment
#'   \item Nucleotides are colored: A (blue), C (orange), G (green), T (red),
#'         gaps (light grey), N (dark grey)
#'   \item IUPAC ambiguity codes are supported (R, Y, W, S, M, K, B, D, H, V)
#'   \item Vertical dashed lines mark trimming boundaries when specified
#' }
#'
#' The plot can be converted to an interactive plotly object for zoom functionality.
#' 
#' \strong{Performance considerations:}
#' \itemize{
#'   \item Text labels are only shown when \code{show_text = TRUE} and the alignment
#'         has <= 1000 positions and <= 100 sequences
#'   \item Large alignments (>100 sequences or >10,000 positions) may require
#'         significant memory due to the long-format data transformation
#'   \item For very large alignments, consider using the plot without text labels
#' }
#'
#' @return A \code{ggplot} object displaying the MSA, or NULL if the file cannot 
#'   be read, is not found, or contains invalid data. Can be converted to plotly
#'   for interactive zoom and pan capabilities. Callers should check for NULL
#'   before using the returned value.
#'
#' @seealso
#' \code{\link[ggplot2]{ggplot}},
#' \code{\link[plotly]{ggplotly}},
#' \code{\link[Biostrings]{readDNAStringSet}}
#'
#' @examples
#' \dontrun{
#' # Basic MSA plot
#' p <- teMsaPlot("path/to/alignment.mafft")
#'
#' # MSA plot with trimming boundaries
#' p <- teMsaPlot("path/to/alignment.mafft", leftTrim = 100, rightTrim = 500)
#'
#' # Convert to interactive plotly
#' library(plotly)
#' ggplotly(p)
#' }

teMsaPlot <- function(msa_path, leftTrim = NULL, rightTrim = NULL, show_text = TRUE) {
  # Check if file exists
  if (!file.exists(msa_path)) {
    warning(paste("MSA file not found:", msa_path))
    return(NULL)
  }
  
  # Read alignment with error handling
  seqs <- tryCatch({
    Biostrings::readDNAStringSet(msa_path, format = "fasta")
  }, error = function(e) {
    warning(paste("Error reading MSA file:", e$message))
    return(NULL)
  })
  
  if (is.null(seqs)) {
    return(NULL)
  }
  
  seq_names <- names(seqs)
  
  # convert to matrix: rows = sequences, cols = alignment positions
  mat <- do.call(rbind, lapply(as.character(seqs), function(s) strsplit(s, "")[[1]]))
  n_seq <- nrow(mat); n_pos <- ncol(mat)
  
  # Validate alignment dimensions
  if (n_seq == 0 || n_pos == 0) {
    warning("MSA file contains empty sequences or no sequences")
    return(NULL)
  }
  
  # tidy long table for ggplot
  df <- tibble::tibble(
    seq = rep(seq_names, each = n_pos),
    pos = rep(1:n_pos, times = n_seq),
    base = as.vector(t(mat))
  )
  
  # nucleotide color palette (includes common IUPAC codes)
  pal <- c(A = "#1f77b4", C = "#ff7f0e", G = "#2ca02c", T = "#d62728",
           "-" = "#f0f0f0", N = "#7f7f7f",
           # IUPAC ambiguity codes
           R = "#9467bd", Y = "#8c564b", W = "#e377c2", S = "#bcbd22",
           M = "#17becf", K = "#aec7e8", B = "#ffbb78", D = "#98df8a",
           H = "#ff9896", V = "#c5b0d5")
  df$base[is.na(df$base)] <- "-"      # safety
  
  # Create base plot
  p <- ggplot2::ggplot(df, ggplot2::aes(x = pos, y = factor(seq, levels = rev(seq_names)), fill = base)) +
    ggplot2::geom_tile(width = 1, height = 0.9) +
    ggplot2::scale_fill_manual(values = pal, na.value = "#ffffff") +
    ggplot2::scale_x_continuous(expand = c(0, 0)) +
    ggplot2::scale_y_discrete(expand = c(0, 0)) +
    ggplot2::theme_minimal(base_size = 12) +
    ggplot2::theme(
      axis.title.y = ggplot2::element_blank(),
      axis.ticks = ggplot2::element_blank(),
      panel.grid = ggplot2::element_blank(),
      plot.margin = ggplot2::unit(c(0.5, 0.5, 0.5, 0.5), "cm"),
      axis.text.y = ggplot2::element_blank()  # hide sequence names (often too long)
    ) +
    ggplot2::labs(x = "Alignment Position (bp)", 
                  y = "Sequences",
                  title = "Multiple Sequence Alignment (MAFFT)",
                  subtitle = paste0(n_seq, " sequences, ", n_pos, " positions"))
  
  # Add text labels if requested and alignment is not too large
  # Consider both dimensions to prevent performance issues
  if (show_text && n_pos <= 1000 && n_seq <= 100) {
    p <- p + ggplot2::geom_text(ggplot2::aes(label = base), size = 3)
  }
  
  # Add vertical lines for trim boundaries
  if (!is.null(leftTrim)) {
    p <- p + ggplot2::geom_vline(xintercept = leftTrim, linetype = "dashed", 
                                 color = "red", linewidth = 0.8)
  }
  
  if (!is.null(rightTrim)) {
    p <- p + ggplot2::geom_vline(xintercept = rightTrim, linetype = "dashed", 
                                 color = "red", linewidth = 0.8)
  }
  
  return(p)
}

# Example usage (commented out):
# msa_path <- "data/C.dev/dev/MCH_output/AutoCurated/MI_MCH/MSA_seeds/rnd-1_family-7_unconfirmed.copies.mafft"
# p <- teMsaPlot(msa_path, leftTrim = 100, rightTrim = 500)
# library(plotly)
# ggplotly(p)
