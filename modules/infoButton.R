
#' Info Button UI Module
#'
#' Renders a small action button with an info icon. Clicking it triggers
#' \code{markdownInfoServer} to display a modal with help content.
#'
#' @param id Character. Shiny module namespace ID.
#' @param label Character. Button label text. Default is \code{"Info"}.
#'
#' @return A \code{tagList} containing an \code{actionButton}.
infoButtonUI <- function(id, label = "Info") {
  ns <- NS(id)
  actionButton(
    ns("info"),
    label = label,
    icon = icon("info-circle")
  )
}

#' Markdown Info Modal Server Module
#'
#' Displays a Markdown help document inside a Shiny modal when the info button
#' (created by \code{infoButtonUI}) is clicked. Supports both a file path and
#' inline text as the content source.
#'
#' @param id Character. Shiny module namespace ID.
#' @param md_path Optional character string. Path to a \code{.md} file to
#'   render. Takes precedence over \code{md_text}.
#' @param md_text Optional character string. Raw Markdown text to render when
#'   \code{md_path} is not supplied.
#' @param title Character string. Modal dialog title. Default is
#'   \code{"Information"}.
#'
#' @return None. Called for side-effects.
markdownInfoServer <- function(
    id,
    md_path = NULL,
    md_text = NULL,
    title = "Information"
) {
  moduleServer(id, function(input, output, session) {
    
    observeEvent(input$info, {
      
      # --- Leer markdown ---
      md_content <- NULL
      
      if (!is.null(md_path)) {
        req(file.exists(md_path))
        md_content <- paste(readLines(md_path, warn = FALSE), collapse = "\n")
      } else if (!is.null(md_text)) {
        md_content <- md_text
      } else {
        md_content <- "No information available."
      }
      
      # --- Convertir markdown a HTML ---
      html_content <- markdown::markdownToHTML(
        text = md_content,
        fragment.only = TRUE
      )
      
      # --- Make all links open in a new tab ---
      html_content <- gsub('<a ', '<a target="_blank" ', html_content, fixed = FALSE)
      
      # --- Mostrar modal ---
      showModal(modalDialog(
        title = title,
        HTML(html_content),
        size = "l",
        easyClose = TRUE
        , footer = modalButton("Close")
      ))
    })
    
  })
}
