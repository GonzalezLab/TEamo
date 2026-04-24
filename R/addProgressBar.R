
#' Add a pipeline progress bar column to the master table
#'
#' Appends a \code{Progress} column to the master table data frame containing
#' HTML-rendered progress bars. Each bar reflects the current curation
#' pipeline status for a sample row.
#'
#' Pipeline status codes:
#' \itemize{
#'   \item \code{0}  — No repeat library yet
#'   \item \code{1}  — Repeat finder running
#'   \item \code{2}  — Repeat finder done; ready to curate
#'   \item \code{3}  — Automatic curation running
#'   \item \code{4}  — 1st manual curation (1st MC)
#'   \item \code{5}  — Kept-models manual inspection (KeptModels MI)
#'   \item \code{6}  — Ready to create final library (Finish MC)
#'   \item \code{7}  — (unused; reserved)
#'   \item \code{8}  — Manual inspection of final library (Finish MC)
#'   \item \code{9}  — Curation complete
#'   \item \code{10} — Annotation done
#' }
#'
#' @param tbl Data frame representing the master table (one row per sample)
#'   with at least a \code{Status} column containing integer status codes.
#'
#' @return The same data frame with an additional \code{Progress} column
#'   containing HTML progress bar strings.
#'
#' @seealso \code{\link{addProgressBar2}}, \code{\link{addActionButton}}
#'
#' @examples
#' \dontrun{
#' master <- addProgressBar(master)
#' }
addProgressBar <- function(tbl) {
  steps <- c(
    "No raw library",       # status 0
    "Running repeat finder",        # status 1
    "To curate",           # status 2
    "Running automatic curation",   # status 3
    "1st manual curation",          # status 4
    "2nd manual curation",          # status 5
    "To create final library",          # status 6
    "To create final library",       # status 7
    "To review final library",         # status 8
    "Curation complete",            # status 9
    "Annotation done"               # status 10
  )
  
  tbl$Progress <- vapply(seq_len(nrow(tbl)), function(i) {
    status <- tbl[i, "Status"]
    # Status 0 = no library (index 1), status 1 = running (index 2), etc.
    current_step <- steps[status + 1]
    
    # Crear un elemento HTML para la barra de progreso
    sprintf(
      '<div class="progress-container" style="position: relative; width: 100%%; cursor: pointer;" title="%s" data-step="%s">
     <div class="progress-bar" style="width: %.0f%%; background-color: #bbff00;">&nbsp;</div>
     <span style="position: absolute; top: 50%%; left: 50%%; transform: translate(-50%%, -10%%); color: black; font-weight: bold;">%s</span>
   </div>',
      current_step,                        # para title y data-step
      current_step,
      (status / (length(steps) - 1)) * 100,  # ancho de la barra en %
      current_step                         # texto a mostrar encima
    )
    
    
  }, character(1))
  
  tbl
}


#' Render a single manual-inspection progress bar
#'
#' Generates an HTML progress bar string indicating how many consensus
#' sequences have been inspected out of the total in the current library.
#' Used inside the Manual Inspection module to track curator progress.
#'
#' @param inspected Integer. Number of sequences already inspected.
#' @param totalSeqs Integer. Total number of sequences in the library.
#'
#' @return A character string containing an HTML \code{<div>} progress bar.
#'
#' @seealso \code{\link{addProgressBar}}
#'
#' @examples
#' \dontrun{
#' html <- addProgressBar2(5, 20)
#' }
addProgressBar2 <- function(inspected, totalSeqs) {
  # Crear un elemento HTML para la barra de progreso
  progress_text <- paste0("Consensus seqs inspected: ", inspected, "/", totalSeqs)
  sprintf(
    '<div class="progress-container" style="position: relative; width: 100%%; cursor: pointer;" title="%s" data-step="%s">
     <div class="progress-bar" style="width: %.0f%%; background-color: #bbff00;">&nbsp;</div>
     <span style="position: absolute; top: 50%%; left: 50%%; transform: translate(-50%%, -10%%); color: black; font-weight: bold;">%s</span>
   </div>',
    progress_text,                        # para title
    progress_text,                        # para data-step
    (inspected / totalSeqs) * 100,        # ancho de la barra en %
    progress_text                         # texto a mostrar encima
  )
}

# addProgressBar2(2, 10)
