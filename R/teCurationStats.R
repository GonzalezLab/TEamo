#' Summarise TE library sizes across all curation steps
#'
#' Computes, for each loaded TE library, the total number of sequences and
#' the counts of complete vs. incomplete models, returning a data frame with
#' human-readable row labels.
#'
#' @param teLibList Named list of \code{DNAStringSet} objects (typically the
#'   contents of the \code{teLibs} reactiveValues container, converted with
#'   \code{reactiveValuesToList()}).
#'
#' @return A data frame with one row per library and three columns:
#' \describe{
#'   \item{\code{nSeqs}}{Total number of sequences.}
#'   \item{\code{nComplete}}{Number of complete models (IDs without
#'     \code{_inc} or \code{_unconfirmed}).}
#'   \item{\code{nIncomplete}}{Number of incomplete models (IDs containing
#'     \code{_inc} or \code{_unconfirmed}).}
#' }
#' Row names are mapped to human-readable labels (e.g.
#' \code{"teRepeatLib"} → \code{"Raw lib"}).
#'
#' @examples
#' \dontrun{
#' stats <- teCurationStats(reactiveValuesToList(teLibs))
#' }
teCurationStats <- function(teLibList){
  libNames <- c("teRepeatLib" = "Raw lib", "teCleanLib" = "Clean lib"
                , "teAutoCuratedLib" = "Curated seqs", "teCompleteModelsLib" = "Complete models"
                , "teIncompleteModelsLib" = "Incomplete models"
                , "teAutoCuratedTmp" = "Remaining to MI"
                , "te80Lib" = "808080 lib", "teNon80TmpLib" = "Remaining to MI"
                , "teNon80Lib" = "Non 808080"
                , "te80RecovLib" = "808080 recovered"
                , "teStandbyLib" = "Stand by lib"
                , "te70FiltLib" = "Filtered 707070"
                , "teIncompleteRecovLib" = "Incomplete 808080 recovered"
                , "teIncompleteNon80Tmp" = "Remaining to MI"
                , "teFinalNR" = "Final lib"
  )
  
  teStats <- sapply(teLibList, function(lib){
    list(
      nSeqs = names(lib) %>% length()
      , nComplete = names(lib)[!grepl(names(lib), pattern = "_inc|_unconfirmed")] %>% length()
      , nIncomplete = names(lib)[grepl(names(lib), pattern = "_inc|_unconfirmed")] %>% length()
    ) %>% do.call(cbind, .)
  }, USE.NAMES = TRUE, simplify = FALSE) %>% do.call(rbind.data.frame, .)
  rownames(teStats) <- libNames[rownames(teStats)]
  teStats
}