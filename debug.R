

#####-
# Debug----
# #####-
setwd("~/6_TransposableElements/TEammo")
source("TEammo_functions.R")
invisible(
  lapply(
    list.files("R", pattern = "\\.R$", full.names = TRUE),
    source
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

use_condaenv("MCHelper")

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
fileNames <- list(teGenomes = list.files(path = "./data/0_raw", pattern = "assembly_for_TEammo.fasta$", recursive = TRUE, full.names = TRUE)
                  , teRm2Files = list.files("./data/RM2_output", pattern = "RM2-Heliano-families.fa$", recursive = TRUE, full.names = TRUE)
                  , teMchDb = ifelse(file.exists("./data/db/allDatabases.clustered_rename.fa")
                                     , yes = "./data/db/allDatabases.clustered_rename.fa" #use the growed database
                                     , no = "mchelper-ats/db/allDatabases.clustered_rename.fa" #if does not exist, use the included in MCHelper
                  )
)

genomeData <- buildGenomeData(fileNames)

teData <- buildTeData(fileNames, genomeData)

selectedRow <- 3

fileNames <- updateFileNames(fileNames, teData, selectedRow)
teLibs <- list()
teLibs <- loadLibs(fileNames, teLibs)

teData

## 1 Automatic curation ----
run_MCH_automatic(
  fileNames = fileNames
  , cores = nCores
  , buscoLib = "./data/BUSCO_libs/diptera_odb12_ALL.hmm" 
)

# Now it comes manual inspection with the app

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

