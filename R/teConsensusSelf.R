
teConsSelfPlot <- function(teSeq, blastFiles = NULL, leftTrim = 1, rightTrim = 1){
  seqName <- names(teSeq) %>% strsplit("#", fixed = TRUE) %>% unlist() %>% head(1)
  # teSeq <- input$teManualSeq %>% strsplit("#", fixed = TRUE) %>% lapply("[[", 1) %>% unlist()
  selfBlast <- tryCatch({
    blast = read.table(file = grep("trimming", blastFiles, value = TRUE)
                       , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore"))
    blast$pTitle <- " (trimmed)"
    blast
  }, error = function(e){
    blast = read.table(file = grep("trimming", blastFiles, value = TRUE, invert = TRUE)
                       , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore"))
    blast$pTitle <- ""
    blast
  })
  # selfBlast = read.table(file = blastFiles
  #                        , col.names = c("qseqid", "sseqid", "pident", "length", "mismatch", "gapopen", "qstart", "qend", "sstart", "send", "evalue", "bitscore")) #https://www.metagenomics.wiki/tools/blast/blastn-output-format-6
  ###########################-
  ## dot-plot (bottom left)##
  ###########################-
  
  plot(x = 1, type = "n", xlim = c(0,selfBlast$qend[1]),ylim = c(0,selfBlast$qend[1]), col = "white",
       main = paste0("TE consensus self dotplot\n", unique(selfBlast$pTitle)),
       ylab = paste(as.character(selfBlast$qseqid[1]), "(bp)", sep = " "),
       xlab = paste(as.character(selfBlast$qseqid[1]), "(bp)", sep = " ")
  )
  abline(v = leftTrim, lty = 2)
  abline(v = rightTrim, lty = 2)
  for(i in 1:length(selfBlast$qseqid)){
    if(selfBlast$send[i] > selfBlast$sstart[i]){
      segments(x0 = selfBlast$qstart[i], x1 = selfBlast$qend[i], y0 = selfBlast$sstart[i], y1 = selfBlast$send[i], col = "black", lwd = 1.5)
    } else {
      segments(x0 = selfBlast$qstart[i], x1 = selfBlast$qend[i], y0 = selfBlast$sstart[i], y1 = selfBlast$send[i], col = "#009E73", lwd = 1.5)
    }
    # if orientation
  } # for each segment end
}
