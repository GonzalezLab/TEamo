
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
