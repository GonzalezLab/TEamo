#' Load and process Multiple Sequence Alignment (MSA) data
#'
#' This function reads a MAFFT alignment file and converts it into a tidy data
#' frame suitable for plotting with ggplot2/plotly. This separation of data
#' loading from plotting improves performance in interactive applications
#' where the same alignment data is displayed with different zoom levels or
#' trim boundaries.
#'
#' @param msa_path Character string specifying the path to the MAFFT alignment file
#'   (FASTA format with aligned sequences).
#' @param max_seqs Integer or NULL. When set, the output is limited to the consensus
#'   (always the first sequence in the file) plus at most this many additional copies
#'   selected by their per-sequence conservation score (fraction of non-gap positions
#'   matching the column plurality base). Pass NULL (the default) to keep all sequences.
#'
#' @return A list containing:
#' \itemize{
#'   \item \code{data}: A tibble with columns \code{seq}, \code{pos}, and \code{base}
#'         in long format suitable for ggplot2, or NULL if loading failed.
#'   \item \code{n_seq}: Number of sequences in the alignment.
#'   \item \code{n_pos}: Number of positions in the alignment.
#'   \item \code{seq_names}: Character vector of sequence names.
#'   \item \code{error_plot}: A ggplot object with error message if loading failed,
#'         NULL otherwise.
#' }
#'
#' @seealso \code{\link{teMsaPlot}}
#'
#' @examples
#' \dontrun{
#' msa_data <- loadMsaData("path/to/alignment.mafft")
#' if (!is.null(msa_data$data)) {
#'   p <- teMsaPlot(msa_data)
#' }
#' }
loadMsaData <- function(msa_path, max_seqs = NULL) {
  # Check if file exists
  if (!file.exists(msa_path)) {
    return(list(
      data = NULL,
      n_seq = 0,
      n_pos = 0,
      seq_names = character(0),
      error_plot = ggplot2::ggplot() +
        ggplot2::annotate("text", x = 0.5, y = 0.5, 
                        label = "No MSA file available\n\nPossible reasons:\n- Only one full-length sequence available\n- Multiple alignment not yet generated\n- No matching sequences found",
                        hjust = 0.5, vjust = 0.5, size = 5, color = "darkgray") +
        ggplot2::theme_void() +
        ggplot2::labs(title = "Multiple Sequence Alignment (MAFFT)",
                     subtitle = "MSA data unavailable")
    ))
  }
  
  # Read alignment with error handling
  seqs <- tryCatch({
    Biostrings::readDNAStringSet(msa_path, format = "fasta")
  }, error = function(e) {
    warning(paste("Error reading MSA file:", e$message))
    return(NULL)
  })
  
  # Handle file reading errors
  if (is.null(seqs)) {
    return(list(
      data = NULL,
      n_seq = 0,
      n_pos = 0,
      seq_names = character(0),
      error_plot = ggplot2::ggplot() +
        ggplot2::annotate("text", x = 0.5, y = 0.5, 
                        label = paste0("Error loading MSA file:\n", basename(msa_path), 
                                     "\n\nPlease verify:\n- File is in FASTA format\n- File contains valid sequence data\n- File is not corrupted"),
                        hjust = 0.5, vjust = 0.5, size = 5, color = "darkred") +
        ggplot2::theme_void() +
        ggplot2::labs(title = "Multiple Sequence Alignment (MAFFT)",
                     subtitle = "Error loading MSA data")
    ))
  }
  
  seq_names <- names(seqs)
  seq_char <- as.character(seqs)
  seq_widths <- nchar(seq_char)
  
  # Validate sequences
  if (length(seq_widths) == 0L || any(is.na(seq_widths)) || any(seq_widths == 0L)) {
    return(list(
      data = NULL,
      n_seq = 0,
      n_pos = 0,
      seq_names = character(0),
      error_plot = ggplot2::ggplot() +
        ggplot2::annotate("text", x = 0.5, y = 0.5,
                        label = "MSA file contains no valid alignment columns\n\nPlease verify:\n- File is a multiple sequence alignment\n- Sequences contain valid characters\n- File is not empty or corrupted",
                        hjust = 0.5, vjust = 0.5, size = 5, color = "darkred") +
        ggplot2::theme_void() +
        ggplot2::labs(title = "Multiple Sequence Alignment (MAFFT)",
                     subtitle = "Invalid MSA data")
    ))
  }
  
  # Check for malformed alignments
  if (length(unique(seq_widths)) > 1L) {
    return(list(
      data = NULL,
      n_seq = 0,
      n_pos = 0,
      seq_names = character(0),
      error_plot = ggplot2::ggplot() +
        ggplot2::annotate("text", x = 0.5, y = 0.5,
                        label = "Malformed MSA: sequences have different alignment lengths\n\nPlease verify:\n- All sequences are aligned to the same length\n- The file is a complete MAFFT alignment output\n- No sequences were partially trimmed or corrupted",
                        hjust = 0.5, vjust = 0.5, size = 5, color = "darkred") +
        ggplot2::theme_void() +
        ggplot2::labs(title = "Multiple Sequence Alignment (MAFFT)",
                     subtitle = "Malformed MSA (unequal sequence lengths)")
    ))
  }
  
  # Convert to matrix
  mat <- tryCatch({
    do.call(rbind, lapply(seq_char, function(s) strsplit(s, "")[[1]]))
  }, error = function(e) {
    warning(paste("Error converting MSA to alignment matrix:", e$message))
    return(NULL)
  })
  
  if (is.null(mat)) {
    return(list(
      data = NULL,
      n_seq = 0,
      n_pos = 0,
      seq_names = character(0),
      error_plot = ggplot2::ggplot() +
        ggplot2::annotate("text", x = 0.5, y = 0.5,
                        label = "Error processing MSA alignment matrix\n\nPlease verify the MSA file format and contents",
                        hjust = 0.5, vjust = 0.5, size = 5, color = "darkred") +
        ggplot2::theme_void() +
        ggplot2::labs(title = "Multiple Sequence Alignment (MAFFT)",
                     subtitle = "Error converting MSA data")
    ))
  }
  
  n_seq <- nrow(mat)
  n_pos <- ncol(mat)
  
  if (n_seq == 0 || n_pos == 0) {
    return(list(
      data = NULL,
      n_seq = 0,
      n_pos = 0,
      seq_names = character(0),
      error_plot = ggplot2::ggplot() +
        ggplot2::annotate("text", x = 0.5, y = 0.5, 
                        label = "MSA file contains no valid sequences",
                        hjust = 0.5, vjust = 0.5, size = 5, color = "darkred") +
        ggplot2::theme_void() +
        ggplot2::labs(title = "Multiple Sequence Alignment (MAFFT)",
                     subtitle = "Invalid MSA data")
    ))
  }
  
  # Subsample to the most conserved sequences when max_seqs is specified.
  # The consensus is always the first sequence in the alignment file, so it is
  # always kept; up to max_seqs additional copies are selected by conservation score.
  if (!is.null(max_seqs) && n_seq > (max_seqs + 1L)) {
    # Separate consensus (row 1) from the rest
    mat_copies       <- mat[-1L, , drop = FALSE]
    seq_names_copies <- seq_names[-1L]
    n_copies         <- nrow(mat_copies)

    # Vectorized conservation score on copies only:
    # fraction of non-gap positions matching the column plurality base.
    # Column plurality is computed from the full matrix (including consensus)
    # so scores reflect conservation relative to the entire alignment.
    all_bases <- unique(as.vector(mat))
    all_bases <- all_bases[all_bases != "-"]
    if (length(all_bases) > 0L) {
      count_mat    <- vapply(all_bases, function(b) colSums(mat == b), numeric(n_pos))
      col_plurality <- all_bases[apply(count_mat, 1L, which.max)]
    } else {
      col_plurality <- rep("-", n_pos)
    }
    non_gap_mat <- mat_copies != "-"
    match_mat   <- sweep(mat_copies, 2L, col_plurality, "==") & non_gap_mat
    scores      <- rowSums(match_mat) / pmax(rowSums(non_gap_mat), 1L)

    top_idx      <- order(scores, decreasing = TRUE)[seq_len(min(max_seqs, n_copies))]
    mat          <- rbind(mat[1L, , drop = FALSE], mat_copies[top_idx, , drop = FALSE])
    seq_names    <- c(seq_names[1L], seq_names_copies[top_idx])
    n_seq        <- nrow(mat)
  }
  
  # Create tidy long table for ggplot
  df <- tibble::tibble(
    seq = rep(seq_names, each = n_pos),
    pos = rep(1:n_pos, times = n_seq),
    base = as.vector(t(mat))
  )
  
  df$base[is.na(df$base)] <- "-"  # safety
  
  return(list(
    data = df,
    n_seq = n_seq,
    n_pos = n_pos,
    seq_names = seq_names,
    error_plot = NULL
  ))
}

#' Plot Multiple Sequence Alignment (MSA) with trimming boundaries
#'
#' This function generates a ggplot2 visualization of a multiple sequence alignment
#' from pre-processed MSA data. The plot displays nucleotides as colored tiles with
#' letters and can show vertical lines indicating trimming boundaries. For interactive
#' applications, this function can accept pre-loaded data to avoid re-reading and
#' re-processing the alignment on every render, significantly improving performance
#' when used with plotly.
#'
#' @param msa_data Either a character string specifying the path to a MAFFT alignment
#'   file (for backward compatibility), or a list returned by \code{loadMsaData()}
#'   containing pre-processed alignment data.
#' @param leftTrim Numeric value indicating the left trim boundary position
#'   (in bp) to display as a vertical dashed line. Default is NULL (no line).
#' @param rightTrim Numeric value indicating the right trim boundary position
#'   (in bp) to display as a vertical dashed line. Default is NULL (no line).
#' @param show_text Logical indicating whether to show nucleotide letters on tiles.
#'   Default is TRUE. Set to FALSE for large alignments to improve performance.
#'
#' @details
#' The function creates a heatmap-style visualization where:
#' \itemize{
#'   \item Each row represents one sequence in the alignment
#'   \item Each column represents one position in the alignment
#'   \item Nucleotides are colored: A (blue), C (orange), G (green), T (red),
#'         gaps (light grey), N (dark grey)
#'   \item IUPAC ambiguity codes are supported (R, Y, W, S, M, K, B, D, H, V)
#'   \item Vertical dashed lines mark trimming boundaries when specified
#' }
#'
#' For optimal performance in interactive Shiny applications:
#' \enumerate{
#'   \item Use \code{loadMsaData()} once per sequence in a reactive expression
#'   \item Pass the result to \code{teMsaPlot()} which can be called multiple times
#'         with different trim boundaries without re-loading the data
#'   \item Convert to plotly in the server with \code{ggplotly()}
#' }
#' 
#' \strong{Performance considerations:}
#' \itemize{
#'   \item Text labels are only shown when \code{show_text = TRUE} and the alignment
#'         has <= 1000 positions and <= 100 sequences
#'   \item For plotly conversion, pre-loading data with \code{loadMsaData()} is
#'         essential for good performance
#'   \item Use coordinate zoom via plotly's interactive tools rather than filtering data
#' }
#'
#' @return A \code{ggplot} object displaying the MSA. If the data is invalid or
#'   an error plot was generated during loading, returns an informative ggplot
#'   message explaining the issue.
#'
#' @seealso
#' \code{\link{loadMsaData}},
#' \code{\link[ggplot2]{ggplot}},
#' \code{\link[plotly]{ggplotly}}
#'
#' @examples
#' \dontrun{
#' # Direct usage (backward compatible)
#' p <- teMsaPlot("path/to/alignment.mafft", leftTrim = 100, rightTrim = 500)
#'
#' # Optimized usage for interactive applications
#' msa_data <- loadMsaData("path/to/alignment.mafft")
#' p <- teMsaPlot(msa_data, leftTrim = 100, rightTrim = 500)
#' plotly::ggplotly(p)
#' }

teMsaPlot <- function(msa_data, leftTrim = NULL, rightTrim = NULL, show_text = TRUE) {
  # Handle backward compatibility: if msa_data is a character string (path), load it
  if (is.character(msa_data)) {
    cat("Creating MSA data within the teMsaPlot function, this might take time...\n")
    msa_data <- loadMsaData(msa_data)
  }
  
  # If there's an error plot, return it
  if (!is.null(msa_data$error_plot)) {
    return(msa_data$error_plot)
  }
  
  # If no data, return error
  if (is.null(msa_data$data)) {
    return(
      ggplot2::ggplot() +
        ggplot2::annotate("text", x = 0.5, y = 0.5, 
                        label = "No MSA data available",
                        hjust = 0.5, vjust = 0.5, size = 5, color = "darkred") +
        ggplot2::theme_void() +
        ggplot2::labs(title = "Multiple Sequence Alignment (MAFFT)",
                     subtitle = "Invalid MSA data")
    )
  }
  
  df <- msa_data$data
  n_seq <- msa_data$n_seq
  n_pos <- msa_data$n_pos
  seq_names <- msa_data$seq_names
  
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

#' Plot Multiple Sequence Alignment (MSA) with native Plotly heatmap
#'
#' This function generates a native Plotly heatmap visualization of a multiple
#' sequence alignment from pre-processed MSA data. Unlike \code{teMsaPlot()} which
#' uses ggplot2 converted to plotly, this function creates a Plotly heatmap directly,
#' providing better performance and avoiding the slowdown from geom_tile conversion.
#'
#' @param msa_data A list returned by \code{loadMsaData()} containing pre-processed
#'   alignment data.
#' @param leftTrim Numeric value indicating the left trim boundary position
#'   (in bp) to display as a vertical dashed line. Default is NULL (no line).
#' @param rightTrim Numeric value indicating the right trim boundary position
#'   (in bp) to display as a vertical dashed line. Default is NULL (no line).
#'
#' @details
#' The function creates an interactive heatmap where:
#' \itemize{
#'   \item Each row represents one sequence in the alignment
#'   \item Each column represents one position in the alignment
#'   \item Nucleotides are colored using the same palette as \code{teMsaPlot()}:
#'         A (blue), C (orange), G (green), T (red), gaps (light grey), N (dark grey),
#'         and IUPAC ambiguity codes
#'   \item Hover displays: Copy name, Position, and Base
#'   \item Y-axis labels are hidden to reduce clutter
#'   \item Vertical dashed lines mark trimming boundaries when specified
#'   \item X-axis zoom is enabled, Y-axis zoom is disabled
#' }
#'
#' This function is significantly faster than converting ggplot2 to plotly because
#' it uses Plotly's native heatmap rendering instead of converting thousands of
#' geom_tile objects.
#'
#' @return A \code{plotly} object displaying the interactive MSA heatmap. If the
#'   data contains an error plot, returns that plot instead.
#'
#' @seealso
#' \code{\link{loadMsaData}},
#' \code{\link{teMsaPlot}},
#' \code{\link[plotly]{plot_ly}}
#'
#' @examples
#' \dontrun{
#' # Load MSA data once
#' msa_data <- loadMsaData("path/to/alignment.mafft")
#' 
#' # Create native Plotly heatmap with trim boundaries
#' p <- teMsaPlotly(msa_data, leftTrim = 100, rightTrim = 500)
#' p
#' }
teMsaPlotly <- function(msa_data, leftTrim = NULL, rightTrim = NULL, source = "teMSA") {
  
  if (!is.null(msa_data$error_plot)) {
    # Convert ggplot error plot to plotly for consistency
    return(plotly::ggplotly(msa_data$error_plot))
  }
  
  df <- msa_data$data
  n_seq <- msa_data$n_seq
  n_pos <- msa_data$n_pos
  
  # ---- reshape to matrix ----
  df <- df[order(df$seq, df$pos), ]
  
  mat_char <- tidyr::pivot_wider(
    df,
    names_from = pos,
    values_from = base
  )
  
  seq_names <- mat_char$seq
  mat_char <- as.matrix(mat_char[, -1])
  
  # ---- base to numeric ----
  base_levels <- c(
    "-" = 0,
    "A" = 1, "C" = 2, "G" = 3, "T" = 4,
    "N" = 5,
    "R" = 6, "Y" = 7, "W" = 8, "S" = 9,
    "M" = 10, "K" = 11,
    "B" = 12, "D" = 13, "H" = 14, "V" = 15
  )
  
  mat_num <- matrix(
    base_levels[mat_char],
    nrow = nrow(mat_char),
    ncol = ncol(mat_char)
  )
  
  # ---- prepare custom hover text ----
  # Create hover text matrix showing copy name and base (vectorized approach)
  # Expand grid to get all combinations of sequence indices and positions
  hover_grid <- expand.grid(
    seq_idx = seq_len(nrow(mat_char)),
    pos_idx = seq_len(ncol(mat_char))
  )
  
  # Create hover text vector
  hover_text <- paste0(
    "Copy: ", seq_names[hover_grid$seq_idx], "<br>",
    "Position: ", hover_grid$pos_idx, "<br>",
    "Base: ", mat_char[cbind(hover_grid$seq_idx, hover_grid$pos_idx)]
  )
  
  # Reshape to matrix
  mat_hover <- matrix(hover_text, nrow = nrow(mat_char), ncol = ncol(mat_char), byrow = FALSE)
  
  # ---- colors ----
  # Discrete color mapping for each base (matches ggplot version exactly)
  colors <- c(
    "#f0f0f0",  # 0: "-" (gap) - light grey
    "#1f77b4",  # 1: A - blue
    "#ff7f0e",  # 2: C - orange
    "#2ca02c",  # 3: G - green
    "#d62728",  # 4: T - red
    "#7f7f7f",  # 5: N - dark grey
    "#9467bd",  # 6: R - purple
    "#8c564b",  # 7: Y - brown
    "#e377c2",  # 8: W - pink
    "#bcbd22",  # 9: S - yellow-green
    "#17becf",  # 10: M - cyan
    "#aec7e8",  # 11: K - light blue
    "#ffbb78",  # 12: B - light orange
    "#98df8a",  # 13: D - light green
    "#ff9896",  # 14: H - light red
    "#c5b0d5"   # 15: V - light purple
  )
  
  # Create discrete colorscale (stepped, not interpolated)
  # Each value maps to exactly one color with sharp boundaries
  colorscale <- list()
  n_colors <- length(colors)
  for (i in seq_along(colors)) {
    # Add the start of this color's range
    if (i == 1) {
      colorscale[[length(colorscale) + 1]] <- list(0, colors[i])
    } else {
      # Tiny step before to end previous color
      prev_end <- (i - 1.001) / (n_colors - 1)
      colorscale[[length(colorscale) + 1]] <- list(max(0, prev_end), colors[i-1])
      # Start this color
      curr_start <- (i - 1) / (n_colors - 1)
      colorscale[[length(colorscale) + 1]] <- list(curr_start, colors[i])
    }
  }
  # Ensure last color extends to 1.0
  colorscale[[length(colorscale) + 1]] <- list(1.0, colors[n_colors])
  
  # ---- plotly heatmap ----
  # Create basic heatmap without text annotations for performance
  # zmin/zmax are pinned to 0/15 so the stepped colorscale always maps each
  # base_level to the correct color regardless of which bases appear in the data.
  p <- plotly::plot_ly(
    z = mat_num,
    x = seq_len(n_pos),
    y = seq_names,
    text = mat_hover,
    type = "heatmap",
    colorscale = colorscale,
    zmin = 0,
    zmax = 15,
    showscale = FALSE,
    hovertemplate = "%{text}<extra></extra>",  # Custom hover using text matrix
    source = source
  )
  
  # Add empty text trace initially - data will be populated dynamically on zoom
  # This avoids loading all text upfront which causes performance issues
  p <- p %>%
    plotly::add_trace(
      inherit = FALSE,
      type = "scatter",
      mode = "text",
      x = numeric(0),  # Start empty
      y = character(0),  # Start empty
      text = character(0),  # Start empty
      hovertext = character(0),  # Custom hover text
      hoverinfo = "text",  # Use custom hover text only
      textfont = list(size = 10, color = "black"),
      showlegend = FALSE,
      visible = FALSE,
      name = "bases_text"
    )

    # Prepare shapes for trim lines (shapes render on top)
  shapes_list <- list()
  
  if (!is.null(leftTrim)) {
    shapes_list[[length(shapes_list) + 1]] <- list(
      type = "line",
      x0 = leftTrim,
      x1 = leftTrim,
      y0 = 0,
      y1 = 1,
      xref = "x",
      yref = "paper",
      line = list(
        color = "black",
        width = 3,
        dash = "dash"
      ),
      layer = "above"
    )
  }
  
  if (!is.null(rightTrim)) {
    shapes_list[[length(shapes_list) + 1]] <- list(
      type = "line",
      x0 = rightTrim,
      x1 = rightTrim,
      y0 = 0,
      y1 = 1,
      xref = "x",
      yref = "paper",
      line = list(
        color = "black",
        width = 3,
        dash = "dash"
      ),
      layer = "above"
    )
  }
  
  p <- p %>%
    plotly::layout(
      title = list(
        text = paste0("Multiple Sequence Alignment (MAFFT)\n"
                     ,paste0(n_seq, if (n_seq == 1) " sequence, " else " sequences, ", n_pos, " positions"))
        , font = list(size = 14)
      ),
      shapes = shapes_list,
      xaxis = list(
        title = "Alignment Position (bp)",
        showgrid = FALSE
      ),
      yaxis = list(
        title = "",  # Remove y-axis title as requested
        showticklabels = FALSE,  # Hide y-axis labels (copy names)
        showgrid = FALSE,
        fixedrange = TRUE  # Disable y-axis zoom
      ),
      dragmode = "zoom"
      , margin = list(
        t = 50
      )
    )
  
  p %>%
    plotly::config(
      modeBarButtonsToRemove = list(
        "select"
        , "hoverClosestCartesian", "hoverCompareCartesian"
      )
      , displaylogo = FALSE
    )
}
