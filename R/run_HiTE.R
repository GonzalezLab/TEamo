
run_HiTE <- function(teGenome, outDir, nCores, modal, libraryFile = "RM2-Heliano-HiTE-rawLib.fa") {
  
  reticulate::conda_run2(
    envname = "HiTE"
    , cmd = "python"
    , args = c(
      # "HiTE/configure.py"
      # , "&& source ~/.bashrc"
      # , "&&"
      # , "python"
      "HiTE/main.py"
      , "--genome", teGenome
      , "--thread", nCores
      , "--out_dir", outDir
    )
  )
  
}

# # example, not run
# run_HiTE(
#   teGenome = fileNames$teGenome
#   , outDir = fileNames$hiteDir
#   , nCores = 10
#   , libraryFile = "hola"
# )

## This is the command line from nextflow
# python ${launchDir}/HiTE/main.py \\
# --genome ${clean_genome} \\
# --thread ${threads} \\
# --out_dir HiTE_output
# 
# # we use this file name so TEamo accepts it
# # if has no classification (low confidence models), add one
# cat HiTE_output/all_TE.fa | \\
# sed '/^>/ {/#/! s/\$/#Unknown/g}' | \\
# sed '/^>/ {s@[^A-Za-z0-9#>/_-]@-@g}' > HiTE-families.fa