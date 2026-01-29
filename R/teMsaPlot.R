
teMsaPlot <- function(msa_path) {
  # read alignment (FASTA, already aligned)
  seqs <- Biostrings::readDNAStringSet(msa_path, format = "fasta")
  seq_names <- names(seqs)
  
  # convert to matrix: rows = sequences, cols = alignment positions
  mat <- do.call(rbind, lapply(as.character(seqs), function(s) strsplit(s, "")[[1]]))
  n_seq <- nrow(mat); n_pos <- ncol(mat)
  
  # tidy long table for ggplot
  df <- tibble(
    seq = rep(seq_names, each = n_pos),
    pos = rep(1:n_pos, times = n_seq),
    base = as.vector(t(mat))
  )
  
  # nucleotide color palette (add or change symbols as needed)
  pal <- c(A = "#1f77b4", C = "#ff7f0e", G = "#2ca02c", T = "#d62728",
           "-" = "#f0f0f0", N = "#7f7f7f")
  df$base[is.na(df$base)] <- "-"      # safety
  
  p <- ggplot(df, aes(x = pos, y = factor(seq, levels = rev(seq_names)), fill = base)) +
    geom_tile(width = 1, height = 0.9) +                # height controls vertical thickness
    geom_text(aes(label = base)) +
    scale_fill_manual(values = pal, na.value = "#ffffff") +
    scale_x_continuous(expand = c(0, 0)) +
    scale_y_discrete(expand = c(0, 0)) +
    theme_minimal(base_size = 12) +
    theme(
      axis.title.y = element_blank(),
      axis.ticks = element_blank(),
      panel.grid = element_blank(),
      plot.margin = unit(c(0, 0, 0, 0), "cm")
      , axis.text.y = element_blank() #to hide copies names, seem too long
    ) +
    labs(x = "Position", title = "Multiple Sequence Alignment (MAFFT)")
  
  # Save plot (returns the ggplot object)
  # ggsave(filename = out_png, plot = p, width = 10, height = 6, dpi = 300)
  
  p
}

# msa_path <- "data/C.dev/dev/MCH_output/AutoCurated/MI_MCH/MSA_seeds/rnd-1_family-7_unconfirmed.copies.mafft"   # change to your .mafft file
# teMsaPlot(msa_path)
