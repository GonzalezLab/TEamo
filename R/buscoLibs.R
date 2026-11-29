# BUSCO lineages offered in the curation module (listed with the busco CLI).
# Wrapped in tryCatch so a broken BUSCO install does not prevent the app from
# starting; the curation module is then reported as not configured.
# Uses the base conda (CONDA_EXE) when available rather than a conda binary that
# may be installed inside the TEamo env (e.g. via mamba), which cannot activate envs.
busco_conda <- Sys.getenv("CONDA_EXE")
if (!nzchar(busco_conda)) busco_conda <- "conda"

run_busco_cli <- function(args) {
  out <- suppressWarnings(system2(
    busco_conda
    , c("run", "-n", "TEamo", "--no-capture-output", "busco", args)
    , stdout = TRUE, stderr = FALSE
  ))
  if (!is.null(attr(out, "status"))) stop("busco ", paste(args, collapse = " "), " failed")
  out
}

busco_datasets <- tryCatch({
  run_busco_cli("--list-datasets") %>%
    trimws() %>%
    grep(pattern = "odb", value = TRUE) %>%
    strsplit(" ", fixed = TRUE) %>% lapply("[[", 2) %>%
    unlist()
}, error = function(e) {
  warning("Could not list BUSCO datasets: ", conditionMessage(e))
  character(0)
})
busco_version <- tryCatch(
  run_busco_cli("--version")[1]
  , error = function(e) "BUSCO"
)
