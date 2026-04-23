#' Add Library to Database UI Module
#'
#' Renders a single action button that triggers the workflow to rename and
#' merge the final curated TE library into the global database.
#'
#' @param id Character. Shiny module namespace ID.
#'
#' @return A \code{tagList} containing an \code{actionButton}.
addLibToDbUI <- function(id) {
  ns <- NS(id)
  actionButton(ns("add"), "Add curated library to DB")
}


#' Add Library to Database Server Module
#'
#' Prompts the user for two identifier strings (e.g. genus/species
#' abbreviations), renames new TE families in the final curated library, and
#' merges the library into the global BLAST database. Guards against
#' re-submission if the library has already been added.
#'
#' @param id Character. Shiny module namespace ID.
#' @param fileNames A \code{reactiveValues} (or plain list) containing all
#'   pipeline file paths as populated by \code{updateFileNames()}.
#' @param teLibs A \code{reactiveValues} container holding loaded TE libraries.
#' @param modal Logical. Whether to show modal spinners during processing.
#'   Default is \code{TRUE}.
#' @param mchStatus Reactive value holding the current pipeline status code.
#'
#' @return None. Called for side-effects.
addLibToDbServer <- function(id, fileNames, teLibs, modal = TRUE, mchStatus) {
  moduleServer(id, function(input, output, session) {
    message("Finish Curation module is called")
      
    req(length(teLibs$teFinalNR) > 0)
    
    if (!canAddLibToDb(fileNames)) {
      showModal(modalDialog(
        title = "Library already merged",
        "This curated library has already been added."
        , footer = modalButton("Close")
      ))
      return()
    }
    
    # Extract species and strain from fileNames using path_split
    species <- teLibs$teFinalNR@metadata$species
    strain <- teLibs$teFinalNR@metadata$strain
    
    showModal(modalDialog(
      title = "Choose IDs",
      textInput(session$ns("id1"), "Lib ID 1", placeholder = species),
      textInput(session$ns("id2"), "Lib ID 2", placeholder = strain),
      footer = tagList(modalButton("Close"), actionButton(session$ns("confirm"),
      "Finish", class = "btn btn-success"))
    ))
    
    observeEvent(input$confirm, {
      
      # Validate ID inputs
      validation1 <- validateIdInput(input$id1, "Lib ID 1")
      validation2 <- validateIdInput(input$id2, "Lib ID 2")
      
      # Check if either validation failed
      if (!validation1$valid) {
        showNotification(validation1$message, type = "error", duration = 5)
        return()
      }
      
      if (!validation2$valid) {
        showNotification(validation2$message, type = "error", duration = 5)
        return()
      }
      
      modalSpinner(
        title = "Assigning names to new families"
        , close = FALSE
      )
      
      res <- renameFinalLibrary(
        teLibs$teFinalNR,
        input$id1,
        input$id2,
        teClassification$AppName
      )
      
      modalSpinner(
        title = "Adding library to database"
        , text = paste("The app will: 1) Rename library and create a table for traceability", "2) back up previous database", "3) Extend the database, rename duplicates and index it.", sep = "\n")
        , close = FALSE
      )
      
      mergeLibraryIntoDb(
        renamedLib = res$renamedLib,
        relations  = res$relations,
        fileNames  = fileNames,
        species    = teLibs$teFinalNR@metadata$species,
        strain     = teLibs$teFinalNR@metadata$strain
        , finishLog = fileNames$teFinishLog
      )
      removeModal()
      
      showNotification("Library successfully added to DB", type = "message")
      mchStatus("mchInput")
    })
  })
}
