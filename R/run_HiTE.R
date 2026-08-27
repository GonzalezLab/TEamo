
run_HiTE <- function(teGenome, outDir, nCores, modal, logFile = file.path(outDir, "hite.log"), libraryFile = "RM2-Heliano-HiTE-rawLib.fa") {
  
  cmd <- sprintf(
    "conda run --no-capture-output -n HiTE python HiTE/main.py --genome %s --thread %s --out_dir %s --install_path HiTE > %s 2>&1",
    shQuote(teGenome),
    shQuote(as.character(nCores)),
    shQuote(outDir),
    shQuote(logFile)
  )
  
  p <- processx::process$new(
    command = "bash",
    args = c("-c", cmd)
  )
  # reticulate::conda_run2(
  #   envname = "HiTE"
  #   , cmd = "python"
  #   , args = c(
  #     "HiTE/main.py"
  #     , "--genome", teGenome
  #     , "--thread", nCores
  #     , "--out_dir", outDir
  #     , "--install_path", "HiTE"
  #     , "&& cat",
  #     file.path(outDir, "all_TE.fa")
  #     , '| sed "/^>/ {/#/! s/\\$/#Unknown/g}"'
  #     , '| sed "/^>/ {s@[^A-Za-z0-9#>/_-]@-@g}"'
  #     , ">>", libraryFile
  #   )
  # )
  return(p)
}

# # # example, not run
# test <- run_HiTE(
#   teGenome = fileNames$teGenome
#   , outDir = fileNames$hiteDir
#   , nCores = 10
#   , libraryFile = "test"
# )
# test$is_alive()
# 
# if(!test$is_alive()) {
#   
# }
# 
# test$get_status()
# test$get_result()
