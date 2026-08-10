#' Load TE libraries into a reactiveValues container (server-only, no ID)
#'
#' Server-side helper function for Shiny apps that reads multiple
#' transposable element (TE) libraries from disk and stores them
#' into a provided `reactiveValues` object. Unlike a standard
#' Shiny module, this function does **not require an `id`**
#' and can be called freely from different points in the app.
#'
#' Each library is read using `teReadLib()` and assigned to a named slot
#' inside `teLibs`. Existing values with the same names will be overwritten.
#'
#' @param fileNames List or named object containing file paths to the
#'   different TE libraries. Each element must correspond to a valid
#'   path on disk and is passed to `teReadLib()`.
#' @param teLibs A `reactiveValues` object where the loaded TE libraries
#'   will be stored.
#'
#' @details
#' This function does not define a UI component and is intended to
#' be invoked inside `server()` or `observeEvent()` blocks.
#' It performs side effects by updating `teLibs` reactiveValues.
#'
#' Expected entries in `fileNames`:
#' \itemize{
#'   \item teRepeatLib
#'   \item teCleanLib
#'   \item teAutoCuratedLib
#'   \item teCompleteModelsLib
#'   \item teIncompleteModelsLib
#'   \item teAutoCuratedTmpLib
#'   \item te80Lib
#'   \item teNon80Lib
#'   \item te80RecovLib
#'   \item teStandbyLib
#'   \item te70Lib
#'   \item teIncompleteRecovLib
#'   \item te70FiltLib
#'   \item teFinalNR
#' }
#'
#' Assumes `teReadLib()` is available in the calling environment.
#'
#' @return None. Updates `teLibs` in place.
#'
#' @examples
#' \dontrun{
#' teLibs <- reactiveValues()
#'
#' observeEvent(input$load_libs, {
#'   loadLibsNoID(fileNames, teLibs)
#' })
#' }
#' 
loadLibs <- function(fileNames, teLibs) {
  
  teLibs$teRepeatLib <-
    teReadLib(fileNames$teRepeatLib, libIdentifier = "Raw lib")
  
  teLibs$teCleanLib <-
    teReadLib(fileNames$teCleanLib, libIdentifier = "Clean lib")
  
  teLibs$teAutoCuratedLib <-
    teReadLib(fileNames$teAutoCuratedLib, libIdentifier = "Curated sequences")
  
  teLibs$teAutoCuratedTmp <-
    teReadLib(fileNames$teAutoCuratedTmpLib)
  
  teLibs$teCompleteLib <- 
    teReadLib(fileNames$teCompleteLib, libIdentifier = "Complete library")
  
  # teLibs$teCompleteKeptLib <- 
  #   teReadLib(fileNames$teCompleteKeptLib, libIdentifier = "Complete kept")
  
  teLibs$teIncompleteLib <- 
    teReadLib(fileNames$teIncompleteKeptLib, libIdentifier = "Incomplete library")
  
  # teLibs$teComplete80Lib <-
  #   teReadLib(fileNames$teComplete80Lib, libIdentifier = "Complete 808080 lib")
  
  teLibs$teCompleteRecovered <- 
    teReadLib(fileNames$teCompleteNon80RecovLib, "Complete recovered")
  
  teLibs$teIncompleteRecovered <- 
    teReadLib(fileNames$teIncompleteNon80RecovLib, "Incomplete recovered")

  # teLibs$teNon80Lib <-
  #   teReadLib(fileNames$teNon80Lib, libIdentifier = "Non 80-80-80 lib")
  # 
  # teLibs$teNon80TmpLib <-
  #   teReadLib(fileNames$teNon80TmpLib, libIdentifier = "Non 80-80-80 temporal lib")
  # 
  # teLibs$te80RecovLib <-
  #   teReadLib(fileNames$te80RecovLib, libIdentifier = "Complete 808080 recovered")
  # 
  # 
  teLibs$teFinalNR <-
    teReadLib(fileNames$teFinalNR, libIdentifier = "Final curated TE library")
  
  teLibs
}
