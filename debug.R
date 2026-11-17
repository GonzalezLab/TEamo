

#####-
# Debug----
# #####-
rm(list = ls())
dev_mode <- TRUE
setwd("~/6_TransposableElements/TEamo")
source("TEamo_functions.R")
# use_condaenv("TEamo") #needed for debug...
invisible(
  lapply(
    list.files("R", pattern = "\\.R$", full.names = TRUE),
    function(file) {cat("\nSourcing file ", file); source(file)}
  )
)
invisible(
  lapply(
    list.files("modules", pattern = "\\.R$", full.names = TRUE),
    source
  )
)

if(!require("BiocManager", character.only = T)) install.packages("BiocManager")
pkgs.list <- readLines("r-requirements.txt")

for (i in 1:length(pkgs.list)){
  if(!require(pkgs.list[i], character.only = T)){
    BiocManager::install(pkgs.list[i], Ncpus = ceiling(parallel::detectCores()/1.7))
    require(pkgs.list[i], character.only = TRUE)
  }else{require(pkgs.list[1],character.only = TRUE)}
}

teClassification <- read.table("orozco_classification-2024_mchelper.csv", sep = ";", header = TRUE)
teClassification <- teClassification %>%
  mutate(AppName = paste(Class, Order, Superfamily, sep ="/") %>% sub("/$", "", .) %>% sub("/$", "", .))
teClassification <- rbind(
  teClassification
  , c("", "Unclassified", "", "Unclassified")
)

input <- list()
output <- list()
nCores <- ceiling(min(parallel::detectCores()/2, 10))
fileNames <- initFiles()
teLibs <- list()

masterTable <- buildMasterTable(fileNames) %>%
  as.data.frame() %>%
  addActionButton() %>%
  addProgressBar()

masterTable %>% 
  select(Species, Strain, Genome, Raw_lib, Status)

selectedRow <- 2

fileNames <- updateFileNames(fileNames, masterTable, selectedRow)
# masterTable <- remove_assembly(fileNames)

teLibs <- loadLibs(fileNames, teLibs)

## 0 Run repeat modeling ----

run_heliano(
  teGenome = fileNames$teGenome
  , outDir = fileNames$helOutDir
  , nCores = nCores
  , modal = modal
)

## 1 Automatic curation ----
run_MCH_automatic(
  fileNames = fileNames
  , cores = nCores
  , mchDb = fileNames$teMchDb
  , sParam = 60
  , eParam = 500
  , xParam = 16
  , buscoLib = "./data/BUSCO_libs/diptera_odb12_ALL.hmm" 
)

extend_consensus(
  genome = fileNames$teGenome
  , fasta_in = fileNames$teAutoCuratedTmpLib
  , min_perc_length = 90
  , flank = 50
  , outdir = "output"
  , cores = 11
  , logFile = "output/test.log"
)
msa_data <- loadMsaData(msa_path = "output/rnd-1_family-146.aln.fa")
msaPlot <- teMsaPlot(msa_data = msa_data)
p <- teMsaPlotly(
  msa_data = msa_data,
  leftTrim = NULL,
  rightTrim = NULL
) 
# Now it comes manual inspection with the app

teSeq <- teLibs$teCompleteLib[5]
seqName <- names(teSeq) %>% gsub(pattern = "#.*", replacement = "", x = .)
blastFiles <- list.files(dirname(fileNames$teCompleteLib), pattern = glob2rx(paste0(seqName, ".fa*genome.blastn*")), recursive = TRUE, full.names = TRUE) %>% grep(pattern = "MI_MCH", value = TRUE)
blastFiles <- list.files(dirname(fileNames$teCompleteLib), pattern = glob2rx(paste0(seqName, ".fa*self.blastn*")), recursive = TRUE, full.names = TRUE) %>% grep(pattern = "MI_MCH", value = TRUE)
mchFile <- list.files(dirname(fileNames$teCompleteLib), pattern = "denovo", recursive = TRUE, full.names = TRUE)
teTable <- read.table(mchFile, sep = "\t", header = TRUE)

p <-teConsStructurePlotly(teSeq = teSeq, blastFiles = blastFiles, leftTrim = 1, rightTrim = length(teSeq))
p
add_MCH_ORF(p = p, MCH_structural_table = teTable, seqName)


# restart_automatic_curation(fileNames, teLibs)

## 2 Complete models ----

restart_complete_models(fileNames, teLibs)

if(validate_complete_models(fileNames, teLibs)) {
  run_808080_pipeline(
    teLib = fileNames$teCompleteModelsLib
    , fileNames = fileNames
    , teLibs = teLibs
    , cores = nCores
    , dbFile = fileNames$teMchDb
    , blastFile = fileNames$te80Blast
    , blastLog = fileNames$te80BlastLog
    , assignLog = fileNames$te80AssignLog
    , non80Lib = fileNames$teNon80Lib
    , tmpLib = fileNames$teNon80TmpLib
    , miDir = fileNames$te80OutDir
    , mchLog = fileNames$te80MchLog
  )
}



# Now it comes manual inspection with the app

## 3 Standby models ----

restart_standby_models(fileNames, teLibs)

run_standby_pipeline(
    fileNames
    , nCores = nCores
    , modal = FALSE
)
  
## 4 Incomplete models ----

# Running for Incomplete models

restart_incomplete_models(fileNames, teLibs)

run_808080_pipeline(
  teLib = fileNames$teIncompleteModelsLib
  , fileNames = fileNames
  , teLibs = teLibs
  , cores = nCores
  , dbFile = fileNames$te70InputDb
  , blastFile = fileNames$teIncompleteBlast
  , blastLog = fileNames$teIncompleteBlastLog
  , assignLog = fileNames$teIncompleteAssignLog
  , non80Lib = fileNames$teIncompleteNon80
  , tmpLib = fileNames$teIncompleteNon80Tmp
  , miDir = fileNames$teIncompleteMiDir
  , mchLog = fileNames$teIncompleteNon80Log
)

# Now it comes manual inspection with the app

## 5 Final library ----

restart_final_pipeline(fileNames, teLibs)

run_final_pipeline(fileNames, nCores = nCores)

run_MCH_MI(
  libPath = fileNames$teAutoCuratedLib
  , genome = fileNames$teGenome
  , outDir = fileNames$teAutoMiDir
  , cores = nCores
  , logFile = fileNames$teAutoMiLog
)

