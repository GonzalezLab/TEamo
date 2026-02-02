library(shiny)
library(JBrowseR)

jbrowseUi <- function(id){
  ns <- NS(id)
  tagList(
    titlePanel("C. elegans – JBrowse2 (local)"),
    
    JBrowseROutput(ns("jbrowse"), height = "600px")
  )
}

jbrowseServer <- function(
    id
) {
  moduleServer(id, function(input, output, session) {
    
    ns <- session$ns
    
    # 1. Definir la referencia
    assembly <- assembly(assembly_data = "/jbrowse_data/c_elegans.PRJNA13758.WS296.genomic.fa.gz", bgzip = TRUE)
    # 2. Crear el viewer
    output$jbrowse <- renderJBrowseR({
      JBrowseR(
        "View"
        , assembly = assembly
        # defaultSession = defaultSession(
        #   name = "C. elegans WS296",
        #   view = list(
        #     id = "linearGenomeView",
        #     type = "LinearGenomeView",
        #     displayedRegions = list(
        #       list(
        #         refName = "I",
        #         start = 0,
        #         end = 15000000
        #       )
        #     )
        #   )
        # )
      )
    })
  })
}
# server <- function(input, output, session) {
#   
  # # 1. Definir la referencia
  # assembly <- assembly(assembly_data = "/jbrowse_data/c_elegans.PRJNA13758.WS296.genomic.fa.gz", bgzip = TRUE
  #   # name = "celegans_WS296",
  #   # sequence = fasta(
  #   #   url = "c_elegans.PRJNA13758.WS296.genomic.fa.gz"
  #   # )
  # )
#   
  # # 2. Crear el viewer
  # output$jbrowse <- renderJBrowseR({
  #   JBrowseR(
  #     "View"
  #     , assembly = assembly
  #     # defaultSession = defaultSession(
  #     #   name = "C. elegans WS296",
  #     #   view = list(
  #     #     id = "linearGenomeView",
  #     #     type = "LinearGenomeView",
  #     #     displayedRegions = list(
  #     #       list(
  #     #         refName = "I",
  #     #         start = 0,
  #     #         end = 15000000
  #     #       )
  #     #     )
  #     #   )
  #     # )
  #   )
  # })
# }
# 
# shinyApp(ui, server, options = list(port = 38421, host = "127.0.0.1"))
