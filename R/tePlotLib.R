#' Plot TE library composition as an interactive bar chart
#'
#' Generates an interactive Plotly bar chart showing the number of sequences
#' per TE classification in one or more libraries. When a list of libraries
#' is supplied each library is shown as a separate bar series (grouped
#' bars), allowing direct comparison across curation stages or curators.
#'
#' @param teLibList Either a named list of \code{DNAStringSet} objects (one
#'   per library) or a single \code{DNAStringSet}. Temporary libraries
#'   (names containing \code{"Tmp"}) are automatically excluded.
#' @param libType Character string used as the plot subtitle when a single
#'   library is supplied. Default is a reminder string.
#' @param libIdentifier Character string label used when a single library is
#'   supplied (currently unused in the list branch). Default is a reminder
#'   string.
#'
#' @return A \code{plotly} object (list branch) or a \code{ggplot} object
#'   (single library branch).
#'
#' @details
#' When \code{teLibList} is a list the function:
#' \enumerate{
#'   \item Filters out entries whose name contains \code{"Tmp"}.
#'   \item Combines all libraries into a single long data frame.
#'   \item Renders grouped bars (one per \code{libID}) with TE classification
#'     on the x-axis, converting the ggplot to an interactive Plotly chart.
#' }
#'
#' @seealso \code{\link{teReadLib}}, \code{\link{teCurationStats}}
#'
#' @examples
#' \dontrun{
#' tePlotLib(reactiveValuesToList(teLibs)[c("teRepeatLib", "teAutoCuratedLib")])
#' }
tePlotLib <- function(teLibList, libType = "Please identify the library plot!!", libIdentifier = "Please identify the library"){
  if(class(teLibList) == "list"){
    # cat("This is executed")
    teLibList <- teLibList[!grepl(pattern = "Tmp", x = names(teLibList))]
    inputDataComb <- lapply(teLibList, function(teLib){
      # teLib <- teLibList[[6]] #debug
      if(length(teLib) >= 1){
        inputData <- data.frame(
          element = teLib@ranges@metadata$repetitiveType
          , width = teLib@ranges@width
          , species = teLib@metadata$species, strain = teLib@metadata$strain
          , libID = teLib@metadata$libID
        )
      }else{
        cat("There are empty libraries", teLib, "\n")
        inputData <- data.frame(element = character(), width = numeric(), species = character(), strain = character(), libID = character())
      }
      inputData  
    }) %>% do.call(rbind, .)
    # cat("Data for plotting is generated")
    p <- inputDataComb %>%
      ggplot(aes(x = element)) + theme_classic() +
      geom_bar(aes(fill = libID), position = "dodge") +
      ggplot2::theme(axis.text.x = element_text(angle = 90, vjust = 0.5, hjust = 1), legend.position = "inside", legend.position.inside = c(0.9,1)
            ,plot.title = element_text(hjust = 0.5), plot.subtitle = element_text(hjust = 0.5)) +
      labs(x = "", y = "Count", title = paste0(unique(inputDataComb$species), "--", unique(inputDataComb$strain))) +
      scale_fill_discrete(name = "Library type")
    ggplotly(p) %>% layout(bargap = 0.3, legend = list(orientation = 'h', x = 0.1, y = 1))
  } else {
    teLib <- teLibs
    inputData <- data.frame(
      element = teLib@ranges@metadata$repetitiveType
      , width = teLib@ranges@width
      , species = teLib@metadata$species, strain = teLib@metadata$strain
    )
    p2 <- inputData %>%
      ggplot(aes(x = element)) + theme_classic() +
      geom_bar(aes(fill = element), position = "dodge", show.legend = FALSE) +
      ggplot2::theme(axis.text.x = element_text(angle = 90, vjust = 0.5, hjust = 1), legend.position = "bottom"
            ,plot.title = element_text(hjust = 0.5), plot.subtitle = element_text(hjust = 0.5)) +
      labs(x = "", y = "Count", title = paste0(unique(inputData$species), "--", unique(inputData$strain)), subtitle = libType)
    p2
  }
}