
teConsDivergencePlot <- function(teSeq, blastFiles = NULL, leftTrim = 1, rightTrim = 1){
  seqName <- names(teSeq) %>% strsplit("#", fixed = TRUE) %>% unlist() %>% head(1)
  # teSeqId <- teSeq %>% strsplit("#", fixed = TRUE) %>% lapply("[[", 1) %>% unlist()
  blast <- tryCatch({
    blast = read.table(file = grep("trimming", x = blastFiles, value = TRUE, invert = TRUE)
                       , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore"))
    blast$cons_len <- max(blast$qend)
    blast$is_full_length <- blast$length >= FL_thresh*unique(blast$cons_len)
    nFlcNoTrim <- sum(blast$is_full_length)
    blast = read.table(file = grep("trimming", x = blastFiles, value = TRUE)
                       , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore"))
    blast$pTitle <- paste(seqName, "(trimmed)")
    blast$nFlcNoTrim <- nFlcNoTrim
    blast$cons_len <- max(blast$qend)
    trimPos <- grep("trimming", blastFiles, value = TRUE) %>%
      strsplit("trimming") %>% lapply("[[", 1) %>% unlist() %>%
      paste0(., "trimming/", seqName, ".fa_trimPositions.tsv") %>%
      read.table(header = TRUE, sep = "\t")
    blast$qstart <- blast$qstart + trimPos$leftTrim
    blast$qend <- blast$qend + trimPos$leftTrim
    blast
  }, error = function(e){
    blast = read.table(file = grep("trimming", x = blastFiles, value = TRUE, invert = TRUE)
                       , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore"))
    blast$pTitle <- seqName
    blast$cons_len <- max(blast$qend)
    blast
  })
  
  blast$is_full_length <- blast$length >= FL_thresh*unique(blast$cons_len)
  blast$full_length <- ifelse(blast$is_full_length, yes = "FLF", "No FLF")
  #subset blast noFLF to prevent slow app loading
  if(nrow(blast) > 2000) {
    tmpBlast <- blast %>% subset(full_length == "No FLF")
    subBlast <- tmpBlast[sample(1:nrow(tmpBlast), size = min(nrow(tmpBlast), 1000)),]
    tmpBlast <- blast %>% subset(full_length == "FLF")
    tmpBlast <- tmpBlast[sample(1:nrow(tmpBlast), size = min(nrow(tmpBlast), 1500)),]
    subBlast <- rbind(tmpBlast, subBlast)
  } else {
    subBlast <- blast
  }
  p1 <- subBlast %>% arrange(desc(full_length)) %>%
    ggplot() + theme_classic() +
    geom_segment(aes(x = qstart, xend = qend, y = 100 - pident, colour = full_length)) +
    geom_vline(xintercept = leftTrim, lty = 2) +
    geom_vline(xintercept = rightTrim, lty = 2) +
    labs(x = "TE consensus (bp)", y = "divergence to consensus (%)"
         , title = paste0("TE: ", unique(blast$pTitle))
         , subtitle = paste0("consensus size:", unique(blast$cons_len)
                             , "bp; fragments: ", nrow(blast)
                             , "; full length: ", sum(blast$is_full_length), "(>=", FL_thresh*unique(blast$cons_len), "bp)"
                             , "\n", paste0("FLC no trim: ", unique(nFlcNoTrim)))) +
    theme(legend.position = "bottom", plot.title = element_text(hjust = 0.5), plot.subtitle = element_text(hjust = 0.5)) +
    scale_color_manual(values = c("FLF" = "red", "No FLF" = "grey"), name = "Full length")
  p1
}
