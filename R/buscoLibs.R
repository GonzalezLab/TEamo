

busco_datasets <-   system("conda run -n TEamo --no-capture-output busco --list-datasets", intern = TRUE)
busco_datasets <- busco_datasets %>% trimws() %>% 
  grep(pattern = "odb", value = TRUE) %>%
  strsplit(" ", fixed = TRUE) %>% lapply("[[", 2) %>%
  unlist()
busco_version <- reticulate::conda_run2(cmd = "busco", args = c("--version"), envname = "TEamo")
