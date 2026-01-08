
validate_repeat <- function() {
  
}

run_repeat_modeling <- function(fileNames, nCores, modal = FALSE) {
  
  dir.create(fileNames$rm2Dir, recursive = TRUE)
  strain <- fileNames$teGenome
  run_heliano(
    teGenome = fileNames$teGenome
    , outDir = fileNames$helOutDir
    , nCores = nCores
    , modal = modal
  )
  
  strain <- fileNames$teGenome %>% parsePath(position = 5)
  create_db(
    teGenome = fileNames$teGenome
    , outDir = fileNames$rm2Dir
    , strain = strain
    , modal = modal
  )
  print(strain)
  rm2Log <- paste0(fileNames$rm2Dir, "/", strain, "-rmod.log")
  run_RM2(
    outDir = fileNames$rm2Dir
    , strain = strain
    , nCores = nCores
    , modal = modal
    , logFile = rm2Log
  )
  
}

run_heliano <- function(teGenome, outDir, nCores, modal) {
  if (dir.exists(outDir)) {
    warning("Heliano already executed, skipping")
    return(invisible(FALSE))
  }
  if(modal){
    showModal(modalDialog(
      title = paste("Running heliano for ", teGenome)
      , tags$div(
        style = "text-align: center;",
        icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
        tags$p("Please wait")
      )
      , footer = NULL
      , easyClose = TRUE
    ))
  }
  system2(
    "heliano/bin/heliano"
    , args = c(
      "-g", teGenome
      , "-o", outDir
      , "-n", nCores
      , "&& heliano/bin/heliano_cons"
      , "-g", teGenome
      , "-r", paste0(outDir, "/RC.representative.bed")
      , "-o", paste0(outDir, "/heliano_cons")
      , "-n", nCores
      # Need to assign family
      , "&& sed -i '/^>/ s@$@#CLASSII/HELITRON@'", paste0(outDir, "/heliano_cons/RC.representative.cons.fa")
    )
    , wait = FALSE
  )
}

create_db <- function(teGenome, outDir, strain, modal) {
  #Execute RM2
  system2(
    "conda"
    , args = c(
      "run -n tetools --no-capture-output BuildDatabase -name"
      , paste0(outDir, "/", strain)
      , teGenome
    )
    , wait = TRUE
  )
  message(paste0(teGenome, " database created"))
}

run_RM2 <- function(outDir, strain, nCores, modal, logFile) {
  
  tmpRm2 <- grep("RM_", fixed = TRUE, x = list.dirs(outDir, recursive = FALSE), value = TRUE)
  
  if(file.exists(logFile)){
    warning("RM2 Finished !!")
    logModalServer(id = "RM2_finished", log_path = logFile, title = "RM2 has finished!")
    return(invisible(FALSE))
  } else if(length(tmpRm2) > 0) {
    rmod <- list.files(outDir, pattern = "rmod.log$", recursive = TRUE, full.names = TRUE)
    logPanelServer(id = "RM2_running", log_path = rmod, title = "RM2 is running!")
    return(invisible(FALSE))
  }
  
  system2(
    "cd"
    , args = c(
      outDir
      , "&& conda run -n tetools --no-capture-output RepeatModeler -database"
      , strain
      , " -threads ", parallel::detectCores()/2, "-LTRStruct" #-genomeSampleSizeMax 110MB"
      , "&& cat"
      , paste0(strain, "-families.fa")
      , paste0("heliano/heliano_cons/RC.representative.cons.fa")
      , "> ", paste0("RM2-Heliano-families.fa")
    )
    , wait = FALSE)
  Sys.sleep(2)#required to wait for RM2 generate the log
  if(modal) logPanelServer(id = "RM2_running", log_path = list.files(outDir, pattern = "rmod.log$", recursive = TRUE, full.names = TRUE), title = "RM2 is running!")
}
