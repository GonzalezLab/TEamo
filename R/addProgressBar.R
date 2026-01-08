
addProgressBar <- function(tbl) {
  steps <- c("No repeat lib", "Not started", "MCHelper automatic running", "MI for Auto curation", "MI started", "MI finished", 
             "Non 80 MI started", "70 models", "Incomplete Models", "Step 9")
  
  tbl$Progress <- vapply(seq_len(nrow(tbl)), function(i) {
    status <- tbl[i, "Status"]
    current_step <- steps[status + 2]
    
    # Crear un elemento HTML para la barra de progreso
    sprintf(
      '<div class="progress-container" style="width: 100%%; cursor: pointer;" title="%s" data-step="%s" onclick="Shiny.setInputValue(\'progress_clicked\', this.getAttribute(\'data-step\'), {priority: \'event\'})">
       <div class="progress-bar" style="width: %.0f%%; background-color: #007bff;">%d</div>
     </div>',
      current_step, current_step, (status / length(steps)) * 100, status
    )
    
  }, character(1))
  
  tbl
}


# addProgressBar(masterTable)
