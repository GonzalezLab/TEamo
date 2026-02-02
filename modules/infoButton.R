
infoButtonUI <- function(id, label = "Info") {
  ns <- NS(id)
  actionButton(
    ns("info"),
    label = label,
    icon = icon("info-circle")
  )
}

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
