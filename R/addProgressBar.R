
addProgressBar <- function(tbl) {
  steps <- c("RM2 running", "No repeat lib", "Curation to start", "Automatic curation running", "Automatic curation running", "MI automatic curation", "MI automatic curation", 
             "Complete models", "MI complete models", "Complete models finished", "Standby models", "Incomplete models", "Final MI", "Completed")
  
  tbl$Progress <- vapply(seq_len(nrow(tbl)), function(i) {
    status <- tbl[i, "Status"]
    # Status -2 = RM2 running (index 1)
    # Status -1 = No repeat lib (index 2)
    # Status 0+ = normal pipeline (index 3+)
    current_step <- steps[status + 3]
    
    # Crear un elemento HTML para la barra de progreso
    sprintf(
      '<div class="progress-container" style="position: relative; width: 100%%; cursor: pointer;" title="%s" data-step="%s">
     <div class="progress-bar" style="width: %.0f%%; background-color: #bbff00;">&nbsp;</div>
     <span style="position: absolute; top: 50%%; left: 50%%; transform: translate(-50%%, -10%%); color: black; font-weight: bold;">%s</span>
   </div>',
      current_step,                        # para title y data-step
      current_step,
      (status / length(steps)) * 100,      # ancho de la barra en %
      current_step                          # texto a mostrar encima
    )
    
    
  }, character(1))
  
  tbl
}


# addProgressBar(masterTable)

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
