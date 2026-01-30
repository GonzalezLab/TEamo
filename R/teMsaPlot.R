#' Plot Multiple Sequence Alignment (MSA) with trimming boundaries and coordinate zoom
#'
#' This function generates a ggplot2 visualization of a multiple sequence alignment
#' from a MAFFT file. The plot displays nucleotides as colored tiles with letters
#' and can show vertical lines indicating trimming boundaries. Coordinate zooming
#' via \code{coord_cartesian()} allows efficient view updates after the alignment
#' data has been prepared, but the function reads and reshapes the alignment file
#' each time it is called.
#'
#' @param msa_path Character string specifying the path to the MAFFT alignment file
#'   (FASTA format with aligned sequences).
#' @param leftTrim Numeric value indicating the left trim boundary position
#'   (in bp) to display as a vertical dashed line. Default is NULL (no line).
#' @param rightTrim Numeric value indicating the right trim boundary position
#'   (in bp) to display as a vertical dashed line. Default is NULL (no line).
#' @param show_text Logical indicating whether to show nucleotide letters on tiles.
#'   Default is TRUE. Set to FALSE for large alignments to improve performance.
#' @param xlim Numeric vector of length 2 specifying the x-axis limits for 
#'   coordinate zooming. Default is NULL (shows full alignment). When specified,
#'   only the region between xlim[1] and xlim[2] is displayed.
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
#'   \item Coordinate zooming can be applied via the \code{xlim} parameter to focus
#'         on specific regions of the alignment
#' }
#'
#' The plot uses ggplot2's \code{coord_cartesian()} for coordinate zooming.
#' Note that \code{teMsaPlot()} currently rebuilds the alignment data each time
#' it is called (e.g., in response to Shiny trim/xlim changes), so callers who
#' need highly dynamic view updates should cache and reuse prepared alignment
#' data outside this function.
#' 
#' \strong{Performance considerations:}
#' \itemize{
#'   \item Text labels are only shown when \code{show_text = TRUE} and the alignment
#'         has <= 1000 positions and <= 100 sequences
#'   \item Large alignments (>100 sequences or >10,000 positions) may require
#'         significant memory due to the long-format data transformation
#'   \item For very large alignments, consider using the plot without text labels
#'   \item Use \code{xlim} to focus on specific regions for better rendering performance
#' }
#'
#' @return A \code{ggplot} object displaying the MSA. If the file is not found,
#'   cannot be read, or contains invalid data, returns an informative ggplot
#'   message explaining the issue. The plot can be rendered directly in Shiny
#'   or saved to a file.
#'
#' @seealso
#' \code{\link[ggplot2]{ggplot}},
#' \code{\link[ggplot2]{coord_cartesian}},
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
#' # MSA plot with coordinate zoom (shows only positions 100-500)
#' p <- teMsaPlot("path/to/alignment.mafft", xlim = c(100, 500))
#'
#' # MSA plot with both trim boundaries and coordinate zoom
#' p <- teMsaPlot("path/to/alignment.mafft", leftTrim = 100, rightTrim = 500, 
#'                xlim = c(100, 500))
#' }

teMsaPlot <- function(msa_path, leftTrim = NULL, rightTrim = NULL, show_text = TRUE, xlim = NULL) {
  # Check if file exists - return informative plot if not
  if (!file.exists(msa_path)) {
    warning(paste("MSA file not found:", msa_path))
    return(
      ggplot2::ggplot() +
        ggplot2::annotate("text", x = 0.5, y = 0.5, 
                        label = "No MSA file available\n\nPossible reasons:\n- Only one full-length sequence available\n- Multiple alignment not yet generated\n- No matching sequences found",
                        hjust = 0.5, vjust = 0.5, size = 5, color = "darkgray") +
        ggplot2::theme_void() +
        ggplot2::labs(title = "Multiple Sequence Alignment (MAFFT)",
                     subtitle = "MSA data unavailable")
    )
  }
  
  # Read alignment with error handling
  seqs <- tryCatch({
    Biostrings::readDNAStringSet(msa_path, format = "fasta")
  }, error = function(e) {
    warning(paste("Error reading MSA file:", e$message))
    return(NULL)
  })
  
  # Return informative plot if file reading failed
  if (is.null(seqs)) {
    return(
      ggplot2::ggplot() +
        ggplot2::annotate("text", x = 0.5, y = 0.5, 
                        label = paste0("Error loading MSA file:\n", basename(msa_path), 
                                     "\n\nPlease verify:\n- File is in FASTA format\n- File contains valid sequence data\n- File is not corrupted"),
                        hjust = 0.5, vjust = 0.5, size = 5, color = "darkred") +
        ggplot2::theme_void() +
        ggplot2::labs(title = "Multiple Sequence Alignment (MAFFT)",
                     subtitle = "Error loading MSA data")
    )
  }
  
  seq_names <- names(seqs)
  
  # convert sequences to character and validate that all have equal width
  seq_char <- as.character(seqs)
  seq_widths <- nchar(seq_char)
  
  # Handle missing, undefined, or zero-width sequences
  if (length(seq_widths) == 0L || any(is.na(seq_widths)) || any(seq_widths == 0L)) {
    warning("MSA file contains sequences with missing, undefined, or zero widths")
    return(
      ggplot2::ggplot() +
        ggplot2::annotate(
          "text",
          x = 0.5, y = 0.5,
          label = paste0(
            "MSA file contains no valid alignment columns\n\n",
            "Please verify:\n",
            "- File is a multiple sequence alignment\n",
            "- Sequences contain valid characters\n",
            "- File is not empty or corrupted"
          ),
          hjust = 0.5, vjust = 0.5, size = 5, color = "darkred"
        ) +
        ggplot2::theme_void() +
        ggplot2::labs(
          title = "Multiple Sequence Alignment (MAFFT)",
          subtitle = "Invalid MSA data"
        )
    )
  }
  
  # Detect malformed alignments with unequal sequence lengths
  if (length(unique(seq_widths)) > 1L) {
    warning("MSA file contains sequences with unequal lengths (malformed alignment)")
    return(
      ggplot2::ggplot() +
        ggplot2::annotate(
          "text",
          x = 0.5, y = 0.5,
          label = paste0(
            "Malformed MSA: sequences have different alignment lengths\n\n",
            "Please verify:\n",
            "- All sequences are aligned to the same length\n",
            "- The file is a complete MAFFT alignment output\n",
            "- No sequences were partially trimmed or corrupted"
          ),
          hjust = 0.5, vjust = 0.5, size = 5, color = "darkred"
        ) +
        ggplot2::theme_void() +
        ggplot2::labs(
          title = "Multiple Sequence Alignment (MAFFT)",
          subtitle = "Malformed MSA (unequal sequence lengths)"
        )
    )
  }
  
  # convert to matrix: rows = sequences, cols = alignment positions
  mat <- tryCatch({
    do.call(rbind, lapply(seq_char, function(s) strsplit(s, "")[[1]]))
  }, error = function(e) {
    warning(paste("Error converting MSA to alignment matrix:", e$message))
    return(NULL)
  })
  
  # Return informative plot if matrix conversion failed
  if (is.null(mat)) {
    return(
      ggplot2::ggplot() +
        ggplot2::annotate(
          "text",
          x = 0.5, y = 0.5,
          label = paste0(
            "Error processing MSA alignment matrix\n\n",
            "Please verify the MSA file format and contents"
          ),
          hjust = 0.5, vjust = 0.5, size = 5, color = "darkred"
        ) +
        ggplot2::theme_void() +
        ggplot2::labs(
          title = "Multiple Sequence Alignment (MAFFT)",
          subtitle = "Error converting MSA data"
        )
    )
  }
  
  n_seq <- nrow(mat); n_pos <- ncol(mat)
  
  # Validate alignment dimensions
  if (n_seq == 0 || n_pos == 0) {
    warning("MSA file contains empty sequences or no sequences")
    return(
      ggplot2::ggplot() +
        ggplot2::annotate("text", x = 0.5, y = 0.5, 
                        label = "MSA file contains no valid sequences",
                        hjust = 0.5, vjust = 0.5, size = 5, color = "darkred") +
        ggplot2::theme_void() +
        ggplot2::labs(title = "Multiple Sequence Alignment (MAFFT)",
                     subtitle = "Invalid MSA data")
    )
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
      plot.margin = grid::unit(c(0.5, 0.5, 0.5, 0.5), "cm"),
      axis.text.y = ggplot2::element_blank()  # hide sequence names (often too long)
    ) +
    ggplot2::labs(x = "Alignment Position (bp)", 
                  y = "Sequences",
                  title = "Multiple Sequence Alignment (MAFFT)",
                  subtitle = paste0(n_seq, if (n_seq == 1) " sequence" else " sequences", ", ", n_pos, " positions"))
  
  # Apply coordinate zoom if xlim is specified
  if (!is.null(xlim) && length(xlim) == 2) {
    p <- p + ggplot2::coord_cartesian(xlim = xlim)
  }
  
  # Add text labels if requested and alignment is not too large
  # Consider both dimensions to prevent performance issues
  if (show_text && n_pos <= 1000 && n_seq <= 100) {
    p <- p + ggplot2::geom_text(ggplot2::aes(label = base), size = 3)
  }
  
  # Add vertical lines for trim boundaries
  if (!is.null(leftTrim)) {
    p <- p + ggplot2::geom_vline(xintercept = leftTrim, linetype = "dashed", 
                                 color = "black", linewidth = 1.2)
  }
  
  if (!is.null(rightTrim)) {
    p <- p + ggplot2::geom_vline(xintercept = rightTrim, linetype = "dashed", 
                                 color = "black", linewidth = 1.2)
  }
  
  return(p)
}

# Example usage (commented out):
# msa_path <- "data/C.dev/dev/MCH_output/AutoCurated/MI_MCH/MSA_seeds/rnd-1_family-7_unconfirmed.copies.mafft"
# p <- teMsaPlot(msa_path, leftTrim = 100, rightTrim = 500)
# library(plotly)
# ggplotly(p)
