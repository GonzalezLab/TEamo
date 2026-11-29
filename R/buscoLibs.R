# BUSCO lineages offered in the curation module (listed with the busco CLI).
# Wrapped in tryCatch so a broken BUSCO install does not prevent the app from
# starting; the curation module is then reported as not configured.
# Use the base conda (CONDA_EXE) rather than letting reticulate pick a conda
# binary installed inside the TEamo env (e.g. via mamba), which cannot activate envs.
busco_conda <- Sys.getenv("CONDA_EXE")
if (!nzchar(busco_conda)) busco_conda <- "auto"
busco_datasets <- tryCatch({
  reticulate::conda_run2(
    envname = "TEamo"
    , conda = busco_conda
    , cmd = "busco"
    , args = c(
      "--list-datasets"
    )
    , intern = TRUE
  ) %>%
    trimws() %>%
    grep(pattern = "odb", value = TRUE) %>%
    strsplit(" ", fixed = TRUE) %>% lapply("[[", 2) %>%
    unlist()
}, error = function(e) {
  warning("Could not list BUSCO datasets: ", conditionMessage(e))
  character(0)
})
busco_version <- tryCatch(
  reticulate::conda_run2(cmd = "busco", args = c("--version"), envname = "TEamo", conda = busco_conda, intern = TRUE)
  , error = function(e) "BUSCO"
)
