#!/usr/bin/env Rscript

if (suppressPackageStartupMessages(!require("data.table", quietly = TRUE))) {
  install.packages("data.table")
}
if (suppressPackageStartupMessages(!require("stringi", quietly = TRUE))) {
  install.packages("stringi")
}

ffasta <- function(f) {
  check <- file.size(f)
  if (check == 0 | is.na(check)) {
    return(data.table(name = as.character(), seq = as.character()))
  } else {
    fa_raw <- fread(f,
                    header = F,
                    fill = T,
                    sep = "\n")
    fa_raw[, h := grepl(">", V1)]
    fa_oneline <- fa_raw[, .(paste0(V1, collapse = "")), by = rleid(h)]
    return(data.table(name = fa_oneline[rep(c(TRUE, FALSE), length = .N)]$V1, seq =
                        fa_oneline[rep(c(FALSE, TRUE), length = .N)]$V1))
  }
}

wfasta <- function(fasta_data, f) {
  fileconn <- file(f)
  writeLines(t(fasta_data), fileconn)
  close(fileconn)
}


args = commandArgs(trailingOnly=TRUE)

if (length(args)!=2) {
  print("usage: selectgoodTEs lib_stats fasta_file")
  quit()
}

tedata <- fread(args[1])
tedata <- tedata[order(-TE_len)]
tedata$ok <- F
tedata[is.na(maxTR),maxTR:=0]
tedata[grepl("#DNA",name) & struct_type=="TIR" & left_gap+right_gap<8, ok :=T]
tedata[grepl("#LTR",name) & struct_type=="LTR" & struct_len < TE_len*0.3 & orf1 > 1800 & struct_len >= (maxTR /2) & struct_len>150 & left_gap+right_gap<8, ok :=T]
tedata[grepl("#SINE",name) & TE_len > 150 & TE_len < 500 & maxTR < 10, ok :=T]
tedata[grepl("#LINE",name) & TE_len > 3000 & TE_len < 14000 & orf1 > 1200, ok :=T]
tedata[grepl("#RC",name) & TE_len > 4000 & orf1 > 5000, ok :=T]
tedata[grepl("#DIRS",name) & TE_len > 4000 & TE_len < 12000  & orf1 > 2000 & struct_len >= maxTR & struct_type =="TIR", ok :=T]
tedata[grepl("#DNA/Maverick",name) & (TE_len < 12000 | orf1 < 1200), ok :=F]
tedata[grepl("#.*Crypton",name), ok :=T]
tedata[maxTR > (TE_len/3), ok:=F]
tedata[grepl("#Unknown",name), ok :=F]

table(tedata$ok)
tes <- ffasta(args[2])
tes[,len:=nchar(seq)]
tes <- tes[order(-len)]
#tes$Ns <- nchar(tes$seq) - nchar(gsub("N", "", tes$seq))
#tes[Ns > (nchar(seq) * 0.001), pass:=F]
#tedata$ok <- tedata$ok & tes$pass
wfasta(tes[gsub(">","",tes$name) %in% tedata[tedata$ok==T]$name,1:2], paste0(args[1],".complete"))
wfasta(tes[gsub(">","",tes$name) %in% tedata[tedata$ok==F]$name,1:2], paste0(args[1],".incomplete"))
