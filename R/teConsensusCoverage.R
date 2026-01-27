teConsCoveragePlot <- function(seqName, blastFiles = NULL, leftTrim = 1, rightTrim = 1, source = "A"){
  # teSeq <- input$teManualSeq %>% strsplit("#", fixed = TRUE) %>% lapply("[[", 1) %>% unlist()
  coverage <- tryCatch({
    blastTrim <- read.table(file = grep("trimming", blastFiles, value = TRUE)
                            , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore"))
    trimPos <- grep("trimming", blastFiles, value = TRUE) %>%
      strsplit("trimming") %>% lapply("[[", 1) %>% unlist() %>%
      paste0(., "trimming/", seqName, ".fa_trimPositions.tsv") %>%
      read.table(header = TRUE, sep = "\t")
    # blastTrim$qstart <- blastTrim$qstart+trimPos$leftTrim-1
    # blastTrim$qend <- blastTrim$qend+trimPos$rightTrim-1
    blastTrim$cons_len <- max(blastTrim$qend)
    coverageTrim <- lapply(seq_along(blastTrim$qseqid), function(i){
      seqCoverage <- c(
        rep(FALSE, blastTrim$qstart[i]-1) #inicio de la secuencia sin cubrir (parte izquierda)
        , rep(TRUE,abs(blastTrim$qend[i]-blastTrim$qstart[i])+1) #secuencia cubierta
        , rep(FALSE, blastTrim$cons_len[i]-blastTrim$qend[i]) #secuencia final sin cubrir (parte derecha)
      )#location of each sequence in consensus sequence
    }) %>% do.call(rbind, .) %>% colSums() %>%
      data.frame(seqPosition = 1:length(.), Coverage = ., Trim = "Trimmed") # coverage of the consensus
    coverageTrim$seqPosition <- coverageTrim$seqPosition+trimPos$leftTrim-1
    # leftTrim <- leftTrim + trimPos$leftTrim-1
    # rightTrim <- rightTrim + trimPos$leftTrim-1
    
    blast = read.table(file = grep("trimming", blastFiles, value = TRUE, invert = TRUE)
                       , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore")) #https://www.metagenomics.wiki/tools/blast/blastn-output-format-6
    blast$cons_len <- max(blast$qend)
    coverage <- lapply(seq_along(blast$qseqid), function(i){
      seqCoverage <- c(
        rep(FALSE, blast$qstart[i]-1) #inicio de la secuencia sin cubrir (parte izquierda)
        , rep(TRUE,abs(blast$qend[i]-blast$qstart[i])+1) #secuencia cubierta
        , rep(FALSE, blast$cons_len[i]-blast$qend[i]) #secuencia final sin cubrir (parte derecha)
      )#location of each sequence in consensus sequence
    }) %>% do.call(rbind, .) %>% colSums() %>%
      data.frame(seqPosition = 1:length(.), Coverage = ., Trim = "Not trimmed") # coverage of the consensus
    rbind(coverage, coverageTrim) %>% cbind(pTitle = "\nNot trimmed and Trimmed")
  }, error = function(e){
    blast = read.table(file = grep("trimming", blastFiles, value = TRUE, invert = TRUE)
                       , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore")) #https://www.metagenomics.wiki/tools/blast/blastn-output-format-6
    blast$cons_len <- max(blast$qend)
    coverage <- lapply(seq_along(blast$qseqid), function(i){
      seqCoverage <- c(
        rep(FALSE, blast$qstart[i]-1) #inicio de la secuencia sin cubrir (parte izquierda)
        , rep(TRUE,abs(blast$qend[i]-blast$qstart[i])+1) #secuencia cubierta
        , rep(FALSE, blast$cons_len[i]-blast$qend[i]) #secuencia final sin cubrir (parte derecha)
      )#location of each sequence in consensus sequence
    }) %>% do.call(rbind, .) %>% colSums() %>%
      data.frame(seqPosition = 1:length(.), Coverage = ., Trim = "Not trimmed", pTitle = "") # coverage of the consensus
  })
  
  # blast$is_full_length <- blast$length >= FL_thresh*unique(blast$cons_len)
  # blast$full_length <- ifelse(blast$is_full_length, yes = "FLF", "No FLF")
  # coverage <- lapply(seq_along(blast$qseqid), function(i){
  #   seqCoverage <- c(
  #     rep(FALSE, blast$qstart[i]-1) #inicio de la secuencia sin cubrir (parte izquierda)
  #     , rep(TRUE,abs(blast$qend[i]-blast$qstart[i])+1) #secuencia cubierta
  #     , rep(FALSE, blast$cons_len[i]-blast$qend[i]) #secuencia final sin cubrir (parte derecha)
  #   )#location of each sequence in consensus sequence
  # }) %>% do.call(rbind, .) %>% colSums() %>%
  #   data.frame(seqPosition = 1:length(.), Coverage = .) # coverage of the consensus
  (covPlot <- coverage %>%
      ggplot(aes(x = seqPosition, y = Coverage)) + theme_classic() +
      geom_line(aes(colour = Trim)) +
      geom_vline(xintercept = leftTrim, lty = 2) +
      geom_vline(xintercept = rightTrim, lty = 2) +
      labs(x = "TE consensus (bp)", y = "Coverage (bp)", title = paste0("TE consensus genomic coverage", unique(coverage$pTitle)), subtitle = seqName) +
      scale_color_manual(name = "Seq type", values = c("Trimmed" = "black", "Not trimmed" = "lightgrey"))
  )
  p <- plotly::ggplotly(covPlot, source = source) %>%
    layout(legend = list(
      orientation = "h",    # Horizontal
      x = 0.5,              # Centrado horizontalmente
      y = -0.2,             # Debajo del gráfico
      xanchor = "center",   # Anclado al centro
      yanchor = "top"       # Anclado arriba
    ))
  #   # Registrar el evento para este grafico
  event_register(p, "plotly_relayout")
  p
}
