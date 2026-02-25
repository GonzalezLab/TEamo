
#' Show a modal dialog with a spinning loading indicator
#'
#' Displays a Shiny modal containing a centered Font Awesome spinner icon
#' and an optional text message. Intended to block the UI while a long
#' background computation is in progress.
#'
#' @param title Character string. Title text shown at the top of the modal.
#'   Default is \code{""}.
#' @param text Character string. Explanatory text shown below the spinner.
#'   Default is \code{""}.
#' @param close Logical. Whether to display a "Close" button and allow
#'   easy-close behaviour. Set to \code{FALSE} to prevent users from
#'   dismissing the modal until the operation completes. Default is
#'   \code{TRUE}.
#'
#' @return Called for its side effects (\code{showModal()}). Invisibly
#'   \code{NULL}.
#'
#' @examples
#' \dontrun{
#' modalSpinner(title = "Running MCHelper", text = "Please wait...", close = FALSE)
#' # ... long operation ...
#' removeModal()
#' }
modalSpinner <- function(
    title = ""
    , text = ""
    , close = TRUE
){
  showModal(modalDialog(
    title = title
    , tags$div(
      style = "text-align: center;",
      icon("spinner", class = "fa-spin", style = "font-size: 40px;"),
      tags$p(text)
    )
    , footer = if(close) modalButton("Close") else NULL
    , easyClose = close
  ))
}
