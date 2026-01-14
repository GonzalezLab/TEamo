
confirmModal <- function() {
  modalDialog(
    title = "Confirm restart",
    "Are you sure you want to restart the pipeline?",
    footer = tagList(
      # tags$button(
      #   "Yes",
      #   class = "btn btn-danger",
      #   onclick = "Shiny.setInputValue('rmConfirm', TRUE, {priority: 'event'})"
      # ),
      actionButton("rmConfirm", label = "Yes", class = "btn btn-danger")
      , modalButton("Cancel")
    ),
    easyClose = TRUE
  )
}
