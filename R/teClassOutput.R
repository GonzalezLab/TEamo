#' Extract classification, coding, and structural information for a TE sequence
#'
#' Parses the MCHelper classification table for a single TE consensus sequence
#' and returns three separate data frames: general classification info, coding
#' domain hits with e-values, and structural features.
#'
#' @param deNovoClass Data frame. The MCHelper classification table
#'   (`denovoLibTEs_PC.classif`), with at least the columns \code{Seq_name},
#'   \code{class}, \code{order}, \code{sFamily}, \code{other}, \code{strand},
#'   \code{coding}, and \code{struct}.
#' @param seqName Character string. The name of the sequence to look up in
#'   \code{deNovoClass}.
#'
#' @return A named list with three elements:
#' \describe{
#'   \item{\code{teInfo}}{A data frame with one row containing general
#'     classification columns: \code{Seq_name}, \code{class}, \code{order},
#'     \code{sFamily}, \code{other}, \code{strand}.}
#'   \item{\code{teCoding}}{A data frame with columns \code{Coding} and
#'     \code{Evalue} for each detected protein domain. An empty data frame if
#'     no coding information is available.}
#'   \item{\code{teStruc}}{A transposed data frame (or matrix) of structural
#'     features parsed from the \code{struct} field. An empty data frame if
#'     no structural information is available.}
#' }
#'
#' @examples
#' \dontrun{
#' classif <- read.table("denovoLibTEs_PC.classif", sep = "\t", header = TRUE)
#' teClassOutput(classif, "rnd-6_family-30")
#' }
# teClassOutput(deNovoClass, seqName)
teClassOutput <- function(deNovoClass, seqName){
  teInfo <- deNovoClass %>% subset(Seq_name == seqName) %>% select(Seq_name, class, order, sFamily,  other, strand)
  
  teCoding <- tryCatch({
    teCoding <- deNovoClass %>% subset(Seq_name == seqName) %>% 
      pull(coding) %>% strsplit("profiles:", fixed = TRUE) %>% lapply("[[", 2) %>% unlist() %>%
      gsub(pattern = ")", replacement = "", x = .) %>%
      strsplit(",", fixed = TRUE) %>% unlist() %>% #trimws() %>%
      strsplit(":", fixed = TRUE) %>% lapply(., trimws) %>%
      do.call(rbind.data.frame, .)
    colnames(teCoding) <- c("Coding", "Evalue")
    # teCoding$Evalue <- as.numeric(teCoding$Evalue)
    teCoding$Evalue <- strsplit(teCoding$Evalue, split = "e") %>% 
      lapply(function(vec) paste(substr(vec[1], start = 1, stop = 5), ifelse(length(vec) == 2, yes = vec[2], no = 0), sep = "e")) %>%
      unlist()
    teCoding
  }
  , error = function(e) teCoding <- data.frame()
  )
  
  teStruc <- tryCatch({
    teStruc <- deNovoClass %>% subset(Seq_name == seqName) %>% 
      pull(struct) %>% strsplit("struct=(", fixed = TRUE) %>% lapply("[[", 2) %>% unlist() %>%
      gsub(pattern = ")", replacement = "", x = .) %>%
      strsplit(";", fixed = TRUE)%>% lapply(., trimws) %>%
      do.call(rbind.data.frame, .) %>% t()
    # Filter out MCH ORFs, included in the plot
    teStruc[grepl(pattern = "TElength|TermRep", x = teStruc[,1])]
    # colnames(teStruc) <- "Structure"
    # teStruc %>% select(Structure)
  }, error = function(e) teStruc <- data.frame())
  return(list(
    teInfo = teInfo
    , teCoding = teCoding
    , teStruc = teStruc
  ))
}

# teClassOutput(deNovoClass, seqName)