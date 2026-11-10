teSeq <-"rnd-5_family-829#CLASSII/TIR/P"
blastFiles <- list.files(path = "6_TransposableElements/TEamo/data/dev/toy/MCH_output/CompleteIncomplete/CompleteModels/MI_MCH/te_aid/", pattern = "self.blastn", full.names = TRUE) %>%
  grep(pattern = "829", value = TRUE)
mch_structural_file <- "6_TransposableElements/TEamo/data/dev/toy/MCH_output/CompleteIncomplete/CompleteModels/MI_MCH/denovoLibTEs_PC.classif"
p <- teConsStructurePlotly(
  teSeq = teSeq,
  blastFiles = blastFiles,
  leftTrim = 1000,
  rightTrim = 8000
)
p

seqName <- teSeq %>% sub(pattern = "#.*", replacement = "", .)
mch_struc <- read.table(mch_structural_file, sep = "\t", header = TRUE) %>%
  filter(Seq_name == seqName) %>% pull(struct) %>%
  strsplit(split = ";  ") %>% lapply("[[", 2) %>% unlist() %>% #get the second field
  gsub(pattern = " )", replacement = "", .) #clean the white spaces and parenthesis


prot_strucs <- mch_struc %>% strsplit(split = " ")

i <- 0
for (prot_struc in prot_strucs) {
  i <- i + 1
  fields <- prot_struc %>% strsplit(split = "(", fixed = TRUE) %>% unlist()
  prot_name <- fields[1]
  coords <- fields[2] %>% gsub(pattern = ")", replacement = "") %>% strsplit(split = "-") %>% unlist()
  coord_ini <- coords[1]
  coord_final <- coords[2]
  orf_df <- data.frame(i = i) %>%
    mutate(
      # V1 = V1 + inputs$offset,
      # V2 = V2 + inputs$offset,
      # V5 = V5 + inputs$offset,
      # V6 = V6 + inputs$offset,
      orf_xmin = coord_ini %>% as.numeric(),
      orf_xmax = coord_final %>% as.numeric(),
      # # no hits 
      # hit_xmin = pmin(V5, V6),
      # hit_xmax = pmax(V5, V6),
      y0 = i - 0.2,
      y1 = i + 0.2,
      # strand_col = ifelse(V1 < V2, "black", "red"),
      fill_col   = "black",
      label      = prot_name,
      label_x    = (orf_xmin + orf_xmax) / 2,
      label_y    = y1 + 0.25
  )
}
