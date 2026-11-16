teSeq <-"rnd-5_family-829#CLASSII/TIR/P"
blastFiles <- list.files(path = "~/6_TransposableElements/TEamo/data/dev/toy/MCH_output/CompleteIncomplete/CompleteModels/MI_MCH/te_aid/", pattern = "self.blastn", full.names = TRUE) %>%
  grep(pattern = "829", value = TRUE)
mch_structural_file <- "~/6_TransposableElements/TEamo/data/dev/toy/MCH_output/CompleteIncomplete/CompleteModels/MI_MCH/denovoLibTEs_PC.classif"
p <- teConsStructurePlotly(
  teSeq = teSeq,
  blastFiles = blastFiles,
  leftTrim = 1,
  rightTrim = 8000
)
p

seqName <- teSeq %>% sub(pattern = "#.*", replacement = "", .)
MCH_structural_table <- teTable

add_MCH_ORF <- function(p, MCH_structural_table, seqName) {
  # Load MCH structure table
  prot_strucs <- tryCatch({
    MCH_structural_table %>%
      filter(Seq_name == seqName) %>% pull(struct) %>% # filter by the sequence name and pull the struct column
      strsplit(split = ";  ") %>% lapply("[[", 2) %>% unlist() %>% #get the second field (where ORFs are)
      gsub(pattern = " )", replacement = "", .) %>% #clean the white spaces and parenthesis
      strsplit(split = " ") # separate protein structures
  }
  , error = function(e) message("MCH found no proteins")
  )
  
  
  
  i <- 0
  orfs_df <- lapply(seq_along(prot_strucs), function(i){
    prot_struc <- prot_strucs[[i]]
    fields <- prot_struc %>% strsplit(split = "(", fixed = TRUE) %>% unlist()
    prot_name <- fields[1]
    coords <- fields[2] %>% gsub(pattern = ")", replacement = "") %>% strsplit(split = "-") %>% unlist()
    coord_ini <- coords[1]
    coord_final <- coords[2]
    orf_df <- data.frame(i = i) %>%
      mutate(
        orf_xmin = coord_ini %>% as.numeric()
        , orf_xmax = coord_final %>% as.numeric()
        , y = i - 0.2
        , label      = prot_name
        , label_x    = (orf_xmin + orf_xmax) / 2
      )
  }) %>%
    do.call(rbind, .)
  
  if (nrow(orfs_df) == 0) {
    message("MCHelper could not find any ORF, returning TE+Aid plot...")
    return(p)
  }
  
  rectangles <- lapply(seq_along(nrow(orfs_df)), function(i) {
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
  annotations_list <- orfs_df |>
    # We use bind_rows instead of rowwise() + map() because iterating row-by-row
    # and then trying to map back to a list of lists can be complex and often 
    # unnecessary for this structure. We'll create a list of annotations directly.
    list() |>
    lapply(function(row) {
      list(
        x = row$label_x,
        y = row$y,
        text = row$label, # Use the 'label' column directly
        showarrow = FALSE,
        font = list(color = "black", size = 12) 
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

add_MCH_ORF(p, MCH_structural_table = MCH_structural_table, seqName = seqName)
p

