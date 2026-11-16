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
    # geom_segment(
    #   data = arrows_df,
    #   aes(
    #     x = xstart,
    #     xend = xend,
    #     y = y,
    #     yend = y,
    #     color = col
    #   ),
    #   linewidth = 1.2,
    #   arrow = arrow(length = unit(0.32, "cm")),
    #   show.legend = FALSE
    # ) +
    ggarrow::geom_arrow_segment(
      data = arrows_df
      , aes(
        x = xstart
        , xend = xend
        , y = y
        , color = col
      )
      # , linewidth = 1.2
      , show.legend = FALSE
    ) +
    
    ## Trimming lines
    geom_vline(xintercept = leftTrim, linetype = 2) +
    geom_vline(xintercept = rightTrim, linetype = 2) +
    
    coord_cartesian(
      xlim = c(leftTrim, rightTrim),
      # ylim = c(-max(nrow(ORFs), 1), nrow(selfBlast))
    ) +
    
    theme_classic() +
    ggplot2::theme(
      axis.text.y  = element_blank(),
      axis.ticks.y = element_blank(),
      axis.title.y = element_blank(),
      plot.title   = element_text(hjust = 0.5, face = "bold")
    ) +
    labs(
      x = "TE consensus (bp)",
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
}

#' Add arrow annotations to a Plotly plot from a data frame
#'
#' Iterates over rows of a data frame and adds one Plotly arrow annotation per
#' row using \code{plotly::add_annotations()}. Used internally by
#' \code{teConsStructurePlotly()} to draw BLAST alignment arrows.
#'
#' @param p A \code{plotly} object to which arrows are added.
#' @param df A data frame with columns \code{x0}, \code{x1}, \code{y}, and
#'   \code{col} describing the start/end positions, y-level, and colour of each
#'   arrow segment.
#'
#' @return The modified \code{plotly} object with arrow annotations added.
#'
#' @seealso \code{\link{teConsStructurePlotly}}
add_arrow_df <- function(p, df) {
  for (i in seq_len(nrow(df))) {
    p <- p |>
      plotly::add_annotations(
        x = df$x1[i],
        y = df$y[i],
        ax = df$x0[i],
        ay = df$y[i],
        xref = "x",
        yref = "y",
        axref = "x",
        ayref = "y",
        arrowhead = 3,
        arrowsize = 1,
        arrowwidth = 2,
        arrowcolor = df$col[i],
        showarrow = TRUE,
        text = ""
      )
  }
  p
}


#' Plot TE consensus structure with internal BLAST hits and ORF annotations (native Plotly)
#'
#' This function generates a native Plotly visualization of a transposable
#' element (TE) consensus sequence, showing internal self-BLAST alignments
#' (as arrows) and predicted ORFs with associated protein hits.
#'
#' Unlike \code{teConsStructurePlot()}, this function creates a native Plotly
#' visualization without ggplot2, providing better performance and interactivity.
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
#'   segments with arrows. Each alignment is colored uniquely using a rainbow
#'   color scheme.
#'
#'   \item \strong{ORF and protein annotations (bottom):}
#'   ORFs are displayed as horizontal rectangles below the x-axis. ORF
#'   orientation is encoded by border color (black for `+`, red for `-`).
#'   Protein hits within ORFs are shown as filled rectangles, using the color
#'   specified in the ORF table. ORF names are displayed as text labels.
#' }
#'
#' If trimming information is detected, the function reads the corresponding
#' `*_trimPositions.tsv` file and applies the appropriate coordinate offset
#' to BLAST and ORF annotations.
#'
#' The function is robust to missing ORF tables: if no ORFs are found or the
#' ORF file cannot be read, only the BLAST structure is plotted with a message.
#'
#' @return
#' A \code{plotly} object with interactive zoom capabilities. The plot has
#' \code{source="A"} for trim region interaction, y-axis zoom is locked,
#' and x-axis zoom is enabled.
#'
#' @seealso
#' \code{\link{teConsStructurePlot}},
#' \code{\link[plotly]{plot_ly}}
#'
#' @examples
#' \dontrun{
#' p <- teConsStructurePlotly(
#'   teSeq = teSeq,
#'   blastFiles = blastFiles,
#'   leftTrim = 1000,
#'   rightTrim = 8000
#' )
#' p
#' }
teConsStructurePlotly <- function(
    teSeq,
    blastFiles,
    leftTrim = NULL,
    rightTrim = NULL
    , MCH_structural_table
) {
  
  seqName <- names(teSeq) %>% sub("#.*", "", .)
  orfFiles <- gsub(".fa.self.blastn.out", ".fa.orftetable", blastFiles)
  
  inputs <- if (any(grepl("trimming", blastFiles))) {
    trimPos <- grep("trimming", blastFiles, value = TRUE) |>
      strsplit("trimming") |> lapply(`[[`, 1) |> unlist() |>
      paste0("trimming/", seqName, ".fa_trimPositions.tsv") |>
      read.table(header = TRUE, sep = "\t")
    
    list(
      blastFile = grep("trimming", blastFiles, value = TRUE),
      orfFile   = grep("trimming", orfFiles,  value = TRUE),
      offset    = trimPos$leftTrim
    )
  } else {
    list(
      blastFile = grep("trimming", blastFiles, invert = TRUE, value = TRUE),
      orfFile   = grep("trimming", orfFiles,  invert = TRUE, value = TRUE),
      offset    = 0
    )
  }
  
  ## -----------------------------
  ## Read BLAST
  ## -----------------------------
  selfBlast <- read.table(
    inputs$blastFile,
    col.names = c(
      "qseqid","sseqid","pident","length","mismatch","gapopen",
      "qstart","qend","sstart","send","evalue","bitscore"
    )
  ) |>
    mutate(
      qstart = qstart + inputs$offset,
      qend   = qend   + inputs$offset,
      sstart = sstart + inputs$offset,
      send   = send   + inputs$offset
    ) |>
    filter(sstart > qstart) |>
    arrange(qstart) |>
    mutate(
      i = row_number(),
      col = rainbow(n())
    )
  
  # Create arrows data frame for add_arrow_df function
  # Need to create TWO arrows per BLAST hit: one for query region, one for subject region
  arrows_df <- bind_rows(
    selfBlast |>
      transmute(
        x0 = qstart,
        x1 = qend,
        y = i,
        col
      ),
    selfBlast |>
      transmute(
        x0 = sstart,
        x1 = send,
        y = i,
        col
      )
  )
  
  ## -----------------------------
  ## Read ORFs
  ## -----------------------------
  orf_df <- tryCatch({
    orfs <- read.table(inputs$orfFile, sep = "\t", fill = TRUE)
    if (nrow(orfs) > 0 && orfs$V1[1] == seqName) {
      orfs <- read.table(inputs$orfFile, sep = "\t", skip = 1)
    }
    
    orfs |>
      mutate(
        V1 = V1 + inputs$offset,
        V2 = V2 + inputs$offset,
        V5 = V5 + inputs$offset,
        V6 = V6 + inputs$offset,
        i = row_number(),
        orf_xmin = pmin(V1, V2),
        orf_xmax = pmax(V1, V2),
        hit_xmin = pmin(V5, V6),
        hit_xmax = pmax(V5, V6),
        y0 = -i - 0.2,
        y1 = -i + 0.2,
        strand_col = ifelse(V1 < V2, "black", "red"),
        fill_col   = paste0("#", V8),
        label      = paste(V3, V4),
        label_x    = (orf_xmin + orf_xmax) / 2,
        label_y    = y1 + 0.25
      )
  }, error = function(e) data.frame())
  
  if (is.null(leftTrim))  leftTrim  <- 1
  if (is.null(rightTrim)) rightTrim <- max(selfBlast$send, selfBlast$qend)
  
  ## -----------------------------
  ## Base plot
  ## -----------------------------
  p <- plot_ly(source = "A", type = "scatter", mode = "lines")
  
  # Add trimming lines only if we have arrows to plot
  if (nrow(arrows_df) > 0) {
    p <- p |>
      add_segments(
        x = c(leftTrim, rightTrim),
        xend = c(leftTrim, rightTrim),
        y = -max(arrows_df$y) - 1,
        yend = max(arrows_df$y) + 1,
        line = list(dash = "dot", color = "black"),
        showlegend = FALSE,
        hoverinfo = "skip"
      )
  }
  
  p <- p |>
    layout(
      title = list(
        text = "<b>TE consensus structure and protein hits</b>",
        font = list(size = 14, color = "black"),
        x = 0.5,
        xanchor = "center"
      ),
      xaxis = list(
        title = "TE consensus (bp)",
        range = c(leftTrim, rightTrim),
        showgrid = FALSE
      ),
      yaxis = list(
        showticklabels = FALSE,
        showgrid = FALSE,
        title = "",
        fixedrange = TRUE
      ),
      dragmode = "zoom",
      hovermode = "closest"
    )
  
  # Add arrows using function
  p <- add_arrow_df(p, arrows_df)
  
  ## -----------------------------
  ## TE+Aid ORFs
  ## -----------------------------
  if (nrow(orf_df) > 0) {
    
    ## Add ORF rectangles and protein hits using segments for better visibility
    for (i in seq_len(nrow(orf_df))) {
      # ORF backbone - draw 4 edges as segments
      p <- p |>
        # Bottom edge
        add_segments(
          x = orf_df$orf_xmin[i],
          xend = orf_df$orf_xmax[i],
          y = orf_df$y0[i],
          yend = orf_df$y0[i],
          line = list(color = orf_df$strand_col[i], width = 2),
          showlegend = FALSE,
          hoverinfo = "skip"
        ) |>
        # Top edge
        add_segments(
          x = orf_df$orf_xmin[i],
          xend = orf_df$orf_xmax[i],
          y = orf_df$y1[i],
          yend = orf_df$y1[i],
          line = list(color = orf_df$strand_col[i], width = 2),
          showlegend = FALSE,
          hoverinfo = "skip"
        ) |>
        # Left edge
        add_segments(
          x = orf_df$orf_xmin[i],
          xend = orf_df$orf_xmin[i],
          y = orf_df$y0[i],
          yend = orf_df$y1[i],
          line = list(color = orf_df$strand_col[i], width = 2),
          showlegend = FALSE,
          hoverinfo = "skip"
        ) |>
        # Right edge
        add_segments(
          x = orf_df$orf_xmax[i],
          xend = orf_df$orf_xmax[i],
          y = orf_df$y0[i],
          yend = orf_df$y1[i],
          line = list(color = orf_df$strand_col[i], width = 2),
          showlegend = FALSE,
          hoverinfo = "skip"
        )
      
      # Protein hit - filled rectangle using polygon
      if (!is.na(orf_df$hit_xmin[i]) && !is.na(orf_df$hit_xmax[i])) {
        p <- p |>
          add_trace(
            type = "scatter",
            mode = "lines",
            x = c(orf_df$hit_xmin[i], orf_df$hit_xmax[i], orf_df$hit_xmax[i], orf_df$hit_xmin[i], orf_df$hit_xmin[i]),
            y = c(orf_df$y0[i], orf_df$y0[i], orf_df$y1[i], orf_df$y1[i], orf_df$y0[i]),
            fill = "toself",
            fillcolor = orf_df$fill_col[i],
            line = list(color = "white", width = 1),
            showlegend = FALSE,
            hoverinfo = "skip"
          )
      }
      
      # ORF label
      p <- p |>
        add_annotations(
          x = orf_df$label_x[i],
          y = orf_df$label_y[i],
          text = orf_df$label[i],
          showarrow = FALSE,
          font = list(size = 12, color = "black"),
          xref = "x",
          yref = "y"
        )
    }
    
  } else {
    
    p <- p |>
      add_annotations(
        x = (leftTrim + rightTrim) / 2,
        y = 0,
        text = "no ORF > 400 found",
        showarrow = FALSE,
        font = list(size = 14, color = "gray"),
        xref = "x",
        yref = "y"
      )
  }
  
  ## Add MCH ORFs
  
  p <- add_MCH_ORF(p, MCH_structural_table = MCH_structural_table, seqName = seqName, offset = inputs$offset)
  
  # Register relayout event
  plotly::event_register(p, "plotly_relayout")
  
  p
}

add_MCH_ORF <- function(p, MCH_structural_table, seqName, offset = 0) {
  # MCH_structural_table <- teTable # debug
  # Load MCH structure table
  prot_strucs <- tryCatch({
    prot_struc <- MCH_structural_table %>%
      filter(Seq_name == seqName) %>% pull(struct) %>% # filter by the sequence name and pull the struct column
      strsplit(split = ";") %>% lapply(tail, 1) %>% unlist() %>% #get the second field (where ORFs are)
      gsub(pattern = " )", replacement = "", .) %>% trimws() #clean the white spaces and parenthesis
    if(prot_struc == "") {stop("MCH found no ORFs")}
    prot_struc   %>% strsplit(split = " ") %>% unlist()# separate protein structures
  }
  , error = function(e) {message("MCH found no proteins")}
  )
  if(is.null(prot_strucs)) {return(p)}
  
  # i <- 1
  message("Constructing MCH ORFs...")
  orfs_df <- lapply(seq_along(prot_strucs), function(i){
    prot_struc <- prot_strucs[[i]]
    fields <- prot_struc %>% strsplit(split = "(", fixed = TRUE) %>% unlist()
    prot_name <- fields[1]
    coords <- fields[2] %>% gsub(pattern = ")", replacement = "") %>% strsplit(split = "-") %>% unlist()
    coord_ini <- coords[1]
    coord_final <- coords[2]
    orf_df <- data.frame(i = i) %>%
      mutate(
        orf_xmin = coord_ini %>% as.numeric() + offset
        , orf_xmax = coord_final %>% as.numeric() + offset
        , y = i - 0.2
        , label      = prot_name
        , label_x    = (orf_xmin + orf_xmax) / 2
      )
  }) %>%
    do.call(rbind, .)
  message("MCH ORFs constructed")
  if (nrow(orfs_df) == 0) {
    message("MCHelper could not find any ORF, returning TE+Aid plot...")
    return(p)
  }
  
  rectangles <- lapply(seq_len(nrow(orfs_df)), function(i) {
    list(
      type = "rect",
      x0 = orfs_df$orf_xmin[i],
      x1 = orfs_df$orf_xmax[i],
      y0 = orfs_df$y[i] - 0.1,
      y1 = orfs_df$y[i] + 0.1,
      line = list(color = "black"),
      fillcolor = "transparent"
    )
  })
  
  
  # Create a list of plotly annotations from the orf_df
  annotations_list <- lapply(seq_len(nrow(orfs_df)), function(i){
      list(
        x = orfs_df$label_x[i]
        , y = orfs_df$y[i]
        , text = orfs_df$label[i]
        , showarrow = FALSE
        , font = list(color = "black", size = 12)
      )
    })
  # Update the plot to include both shapes and annotations
  p <- p %>%
    plotly::layout(
      shapes = rectangles,
      annotations = annotations_list # Add the generated annotations here
    )
  return(p)
}

