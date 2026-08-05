
#' Create a confirmation modal dialog
#'
#' Builds a \code{modalDialog} asking the user to confirm a potentially
#' destructive action. The dialog content and button labels are determined
#' by the \code{type} argument.
#'
#' @param type Character string specifying the action type. One of:
#' \describe{
#'   \item{\code{"delete"}}{Confirm deletion of all sample data.}
#'   \item{\code{"restart_pipeline"}}{Confirm full pipeline restart.}
#'   \item{\code{"restart_mi"}}{Confirm manual-inspection restart only.}
#' }
#' Any other value falls back to a generic confirmation message.
#' @param buttonId Character string. The \code{inputId} of the confirmation
#'   action button. Defaults to \code{"rmConfirm"}.
#' @param ns Optional namespace function (typically \code{session$ns}) used
#'   to scope the button ID inside a Shiny module. Pass \code{NULL} for
#'   top-level server code.
#'
#' @return A \code{modalDialog} object ready to be passed to
#'   \code{showModal()}.
#'
#' @examples
#' \dontrun{
#' showModal(confirmModal("delete", "deleteConfirm", ns = ns))
#' }
confirmModal <- function(type = "delete", buttonId = "rmConfirm", ns = NULL) {
  if (type == "delete") {
    title <- "⚠️ Confirm Deletion - Restart Everything"
    message <- tagList(
      tags$p(tags$strong("This action will delete ALL data for the selected sample:")),
      tags$ul(
        tags$li("Raw families"),
        tags$li("Genomes"),
        tags$li("Automatic curation data"),
        tags$li("Manual inspection data")
      ),
      tags$p(tags$strong(style = "color: #d9534f;", "This is a destructive operation and cannot be undone!"))
    )
    confirmLabel <- "Yes, delete everything"
  } else if (type == "restart_pipeline") {
    title <- "⚠️ Confirm Restart Pipeline"
    message <- tagList(
      tags$p(tags$strong("This action will restart the pipeline and:")),
      tags$ul(
        tags$li("Restart automatic MCHelper curation"),
        tags$li("Restart manual inspection steps"),
        tags$li("Remove all downstream processing results")
      ),
      tags$p(tags$strong("Your previous work in this step will be lost."))
    )
    confirmLabel <- "Yes, restart pipeline"
  } else if (type == "restart_mi") {
    title <- "⚠️ Confirm Restart Manual Inspection"
    message <- tagList(
      tags$p(tags$strong("This action will:")),
      tags$ul(
        tags$li("Restart manual inspection and all downstream steps"),
        tags$li(tags$strong("NOT"), " restart automatic MCHelper curation"),
        tags$li("Allow you to begin again from the manual inspection step")
      ),
      tags$p(tags$strong("Your previous manual inspection work will be lost."))
    )
    confirmLabel <- "Yes, restart MI"
  } else if (type == "skip_pipeline") {
    title <- "⚠️ Confirm Skip Step"
    message <- tagList(
      tags$p(tags$strong("This action will skip the current curation step and continue the pipeline.")),
      tags$p(tags$strong("You can restart this step later if needed."))
    )
    confirmLabel <- "Yes, skip step"
  } else {
    # Generic fallback
    title <- "⚠️ Confirm Action"
    message <- "Are you sure you want to proceed with this action?"
    confirmLabel <- "Yes, proceed"
  }
  
  # Apply namespace if provided
  if (!is.null(ns)) {
    buttonId <- ns(buttonId)
  }
  
  modalDialog(
    title = title,
    message,
    footer = tagList(
      actionButton(buttonId, label = confirmLabel, class = "btn btn-danger")
      , modalButton("Cancel")
    ),
    easyClose = FALSE  # Changed to FALSE for safety - user must click Cancel or confirm
  )
}
