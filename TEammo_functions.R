
teReadLib <- function(libPath, libIdentifier = NULL){#libpath in the format ("./outDir/species/strain/lib.fa")
  if(file.exists(libPath)){
    cat("Loading TE library:", libPath, "\n")
    teLib <- Biostrings::readDNAStringSet(libPath)
    species <- libPath %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 3) %>% unlist()
    strain <- libPath %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 4) %>% unlist()
    teLib@metadata$species <- species
    teLib@metadata$strain <- strain
    teLib@ranges@NAMES <- gsub(pattern = "#DNA", replacement = "#TIR", teLib@ranges@NAMES)
    teLib@ranges@NAMES <- gsub(pattern = "#Unknown", replacement = "#Unclassified", teLib@ranges@NAMES)
    teLib@ranges@NAMES <- gsub(pattern = "?", replacement = "", teLib@ranges@NAMES, fixed = TRUE)
    teLib@metadata$libID <- libIdentifier
    if(length(teLib) > 0){#prevent error when there are no sequences in the fasta file
      repType <- teLib@ranges@NAMES %>%
        strsplit("#") %>% lapply("[[", 2) %>% unlist() %>% #separate header by the # and select the second part (eliminate rnd-X...)
        strsplit(" ") %>% lapply("[[", 1) %>% unlist() #separate the second part of the header by the space and take the repetitive family type
      teOrder <- repType %>% strsplit("/", fixed = TRUE) %>% lapply("[[", 1) %>% unlist()
      teType <- ifelse(!is.na(match(teOrder, teClassification$Order))
      , yes = teClassification$AppName[match(teOrder, teClassification$Order)]
      , no = repType)
      teLib@ranges@metadata$repetitiveType <- teType
      cat(libPath, " successfully loaded\n")
    } else {
      cat("There are no sequences in the selected library: ", libPath, " -------\n")
      teLib <- NULL
    }
  } else {
    cat(libPath, " does not exist\n")
    teLib <- NULL
  }
  teLib #return the library
}

tePlotLib <- function(teLibList, libType = "Please identify the library plot!!", libIdentifier = "Please identify the library"){
  if(class(teLibList) == "list"){
    # cat("This is executed")
    teLibList <- teLibList[!grepl(pattern = "Tmp", x = names(teLibList))]
    inputDataComb <- lapply(teLibList, function(teLib){
      # teLib <- teLibList[[6]] #debug
      if(length(teLib) >= 1){
        inputData <- data.frame(
          element = teLib@ranges@metadata$repetitiveType
          , width = teLib@ranges@width
          , species = teLib@metadata$species, strain = teLib@metadata$strain
          , libID = teLib@metadata$libID
        )
      }else{
        cat("There are empty libraries", teLib, "\n")
        inputData <- data.frame(element = character(), width = numeric(), species = character(), strain = character(), libID = character())
      }
      inputData  
    }) %>% do.call(rbind, .)
    # cat("Data for plotting is generated")
    p <- inputDataComb %>%
      ggplot(aes(x = element)) + theme_classic() +
      geom_bar(aes(fill = libID), position = "dodge") +
      theme(axis.text.x = element_text(angle = 90, vjust = 0.5, hjust = 1), legend.position = "inside", legend.position.inside = c(0.9,1)
            ,plot.title = element_text(hjust = 0.5), plot.subtitle = element_text(hjust = 0.5)) +
      labs(x = "", y = "Count", title = paste0(unique(inputDataComb$species), "--", unique(inputDataComb$strain))) +
      scale_fill_discrete(name = "Library type")
    ggplotly(p) %>% layout(bargap = 0.3, legend = list(orientation = 'h', x = 0.1, y = 1))
  } else {
    teLib <- teLibs
    inputData <- data.frame(
      element = teLib@ranges@metadata$repetitiveType
      , width = teLib@ranges@width
      , species = teLib@metadata$species, strain = teLib@metadata$strain
    )
    p2 <- inputData %>%
      ggplot(aes(x = element)) + theme_classic() +
      geom_bar(aes(fill = element), position = "dodge", show.legend = FALSE) +
      theme(axis.text.x = element_text(angle = 90, vjust = 0.5, hjust = 1), legend.position = "bottom"
            ,plot.title = element_text(hjust = 0.5), plot.subtitle = element_text(hjust = 0.5)) +
      labs(x = "", y = "Count", title = paste0(unique(inputData$species), "--", unique(inputData$strain)), subtitle = libType)
    p2
  }
}



# deNovoClass <- read.table("MCHelper/Anopheles/gambiae/1_MI_MCH/denovoLibTEs_PC.classif", sep = "\t", header = TRUE)
# seqName <- "rnd-6_family-30"
teClassOutput <- function(deNovoClass, seqName){
  teInfo <- deNovoClass %>% subset(Seq_name == seqName) %>% select(Seq_name, class, order, sFamily,  other, strand)
  
  teCoding <- tryCatch({
    teCoding <- deNovoClass %>% subset(Seq_name == seqName) %>% 
      pull(coding) %>% strsplit("profiles:", fixed = TRUE) %>% lapply("[[", 2) %>% unlist() %>%
      gsub(pattern = ")", replacement = "", x = .) %>%
      strsplit(",", fixed = TRUE) %>% unlist() %>% #trimws() %>%
      strsplit(":", fixed = TRUE) %>% lapply(., trimws) %>%
      do.call(rbind.data.frame, .)
    colnames(teCoding) <- c("Coding", "Evalue")
    # teCoding$Evalue <- as.numeric(teCoding$Evalue)
    teCoding$Evalue <- strsplit(teCoding$Evalue, split = "e") %>% 
      lapply(function(vec) paste(substr(vec[1], start = 1, stop = 5), ifelse(length(vec) == 2, yes = vec[2], no = 0), sep = "e")) %>%
      unlist()
    teCoding
  }
    , error = function(e) teCoding <- data.frame()
  )
  
  teStruc <- tryCatch({
    teStruc <- deNovoClass %>% subset(Seq_name == seqName) %>% 
      pull(struct) %>% strsplit("struct=(", fixed = TRUE) %>% lapply("[[", 2) %>% unlist() %>%
      gsub(pattern = ")", replacement = "", x = .) %>%
      strsplit(";", fixed = TRUE)%>% lapply(., trimws) %>%
      do.call(rbind.data.frame, .) %>% t()
    # colnames(teStruc) <- "Structure"
    # teStruc %>% select(Structure)
  }, error = function(e) teStruc <- data.frame())
  return(list(
    teInfo = teInfo
    , teCoding = teCoding
    , teStruc = teStruc
  ))
}

# teClassOutput(deNovoClass, seqName)

library(rvest)

teBuscoLibs <- function(buscoUrl = "https://busco-data.ezlab.org/v5/data/lineages/"){
  if(buscoUrl == "" | is.null(buscoUrl)){
    #use BUSCO v5 if no URL is given
    buscoUrl <- "https://busco-data.ezlab.org/v5/data/lineages/"
  }
  page <- read_html(buscoUrl)
  
  # Extraer enlaces (generalmente <a> tags contienen los enlaces)
  links <- page %>%
    html_elements("a") %>%
    html_attr("href")
  
  # Filtrar solo archivos relevantes (por ejemplo, .zip, .txt, etc.)
  file_links <- links[grepl("\\.(tar.gz|gz|)$", links)]
  file_links
}

#' Get available RepeatMasker engines
#' 
#' This function detects available RepeatMasker search engines in the conda environment
#' 
#' @return character vector of available engine names
#' @export
teGetRMEngines <- function() {
  # Default engines that should be available with RepeatMasker
  # These are the commonly supported engines
  engines <- c("ncbi", "rmblast", "abblast", "wublast", "crossmatch")
  
  # Return all potential engines - RepeatMasker will validate
  # which ones are actually available when it runs
  return(engines)
}

#' Get default RepeatMasker engine
#' 
#' This function returns the default RepeatMasker engine
#' 
#' @return character string of default engine name
#' @export
teGetDefaultRMEngine <- function() {
  return("ncbi")
}

#' Get Dfam species list
#' 
#' This function returns a curated list of common species for RepeatMasker
#' 
#' @return character vector of species names
#' @export
teDfamSpecies <- function() {
  tryCatch({
    # Return a curated list of common model organisms
    # Using genus names consistently for RepeatMasker compatibility
    # In future, this could be enhanced to fetch from Dfam API
    species <- c(
      "drosophila", "homo", "mus", "rattus", "danio", 
      "arabidopsis", "oryza", "zea", "caenorhabditis", "saccharomyces"
    )
    return(species)
  }, error = function(e) {
    warning("Could not fetch Dfam species: ", e$message)
    return(character(0))
  })
}

moveToLast <- function(teLib, seqID) {
  seqIDs <- names(teLib)
  idxToLast <- which(seqIDs == seqID)
  newOrder <- c(setdiff(seq_along(teLib), idxToLast), idxToLast)
  teLib <- teLib[newOrder]
  teLib
}

nullifyOutput <- function(outIds, output) {
  for(outId in outIds){
    output[[outId]] <- NULL
  }
}


# teBuscoLibs("")
# teBuscoLibs()
# Mostrar los archivos
# print(file_links)

# input <- list()
# input$genomeFile <- list(datapath = "./GCF_000002985.6_WBcel235_genomic.fna.zip", name = "GCF_000002985.6_WBcel235_genomic.fna.zip")
# processGenomeUpload(strain = strain, species = species, shinyInput = input$genomeFile)


# names(teLibs)

# teCurationStats(teLibs)

# lib1 <- teReadLib("./MCHelper/Drosophila/monieri/MCH_final/final_curated_NR.fa", libIdentifier = "Adrian")
# lib2 <- teReadLib("../D.monieri/Drosophila/monieri/final_curated_NR.fa", libIdentifier = "Marta")
# lib3 <- teReadLib("../D.monieri/Drosophila/monieri/D.monieri.TE_library.fasta", libIdentifier = "Simon")
# lib3 <- teLib
# lib3@metadata$libID <- "Simon"
# lib3@metadata$species <- "Drosophila"
# lib3@metadata$strain <- "monieri"
# lib3
# tePlotLib(list(lib3, lib2, lib1))
# 
# table(names(lib3) %in% names(lib2))
# table(names(lib1) %in% names(lib2))
# 
# # blastn -q seq[i]
# 
# adriBlast <- data.table::fread("../D.monieri/Drosophila/monieri/adri_vs_Simon.blast.out", sep = "\t")
# 
# unique(adriBlast$V1)
# 
# martaBlast <- data.table::fread("../D.monieri/Drosophila/monieri/marta_vs_Simon.blast.out")
# martaBlast$V1 %>% unique()
# 
# 
# setdiff( names(lib1), adriBlast$V1)
# 
# adriBlast2 <- data.table::fread("../D.monieri/Drosophila/monieri/adri_vs_Marta.blast.out", sep = "\t")
# 
# adriBlast2$V1 %>% unique()
# 
# setdiff(names(lib1), adriBlast2$V1) %>% unique()
# 
# intersect(names(lib3), names(lib2))
# setdiff(martaBlast$V1, adriBlast$V1) %>% unique()

# martaBlast$V1 %>% unique()
# martaBlast$V2 %>% unique() #recupera 116 de Simon
# 
# #secuencias de simon que marta recupera
# 
# #secuencias de simon que marta no recupera
# martaNotSimon <- lib3[!names(lib3) %in% unique(martaBlast$V2)] # las secuencias que Marta no recupera de simon
# 
# 
# adriBlast$V1 %>% unique()
# adriBlast$V2 %>% unique() # recupero 113 de Simon
# adriNotSimon <- lib3[!names(lib3) %in% unique(adriBlast$V2)] #estas son las 14 de simon que no me quedo yo
# 
# intersect(names(adriNotSimon),
# names(martaNotSimon))
# 
# 
# lib2[martaBlast$V1 %>% unique()] %>%
#   Biostrings::writeXStringSet(filepath = "../D.monieri/Drosophila/monieri/final_curated_NR_80Simon.fa")
# # makeblastdb -in final_curated_NR_80Simon.fa -dbtype "nucl"
# 
# cat("blastn -query final_curated_NR_Adri.fa -db final_curated_NR_80Simon.fa -outfmt 6 -qcov_hsp_perc 80 -perc_identity 80 -max_hsps 1 -out adri_vs_Marta.blast.out")
# 
# adriMalSeqs <- setdiff(martaBlast$V2,adriBlast$V2) #secuencias de Simon que marta recupera y yo no
# lib3[adriMalSeqs] %>% 
#   Biostrings::writeXStringSet(filepath = "../D.monieri/Drosophila/monieri/adriNotIncluded.fa")
# # conda run -n MCHelper python3 mchelper-ats/MCHelper.py 
# " conda run -n MCHelper --no-capture-output python3 ../../../TEammo_app-dev/mchelper-ats/MCHelper.py -r T --input_type fasta -l adriNotIncluded.fa -g ../../../TEammo_app_v2.1/0_raw/Drosophila/monieri/GCA_035047585.1.fna -o adriNotIncluded_MCH -t 5"
# adriMalSeqs2 <- martaBlast %>% subset(V2 %in% adriMalSeqs)
# adriMalSeqs2$V1 %in% names(lib1) #el gypsy yo también lo tengo pero no me ha hecho homología 80 con el de Simon
# lib2[adriMalSeqs2$V1] %>%
#   Biostrings::writeXStringSet(filepath = "../D.monieri/Drosophila/monieri/adriNotIncluded2.fa")
# 
# "conda run -n MCHelper --no-capture-output python3 ../../../TEammo_app-dev/mchelper-ats/MCHelper.py -r T --input_type fasta -l adriNotIncluded2.fa -g ../../../TEammo_app_v2.1/0_raw/Drosophila/monieri/GCA_035047585.1.fna -o adriNotIncluded2_MCH -t 5"
# martaMalSeqs <- setdiff(adriBlast$V2, martaBlast$V2) #secuencias de Simon que Adri recupera y Marta no
# martaMalSeqs2 <- adriBlast %>% subset(V2 %in% martaMalSeqs)
# 
# 
# 
# 
# blastFinal <- data.table::fread("HELIANO/C.elegans/N2/hel-NR_vs_final-curated-NR.blast")
# blastAll_80 <- data.table::fread("HELIANO/C.elegans/N2/hel-NR_vs_allDB-merged.blast")
# blastAll_Final <- data.table::fread("HELIANO/C.elegans/N2/hel-NR_vs_allDB-final.blast")
# blastAll <- data.table::fread("HELIANO/C.elegans/N2/hel-NR_vs_allDB.blast")
# ggvenn::ggvenn(list(
#   Final = blastFinal$V1
#   , all80 = blastAll_80$V1
#   , allFinal = blastAll_Final$V1
#   , all = blastAll$V1
#   )) +
#   labs(title = "Query Helitrons recovered in each database") + 
#   theme(plot.title = element_text(hjust = 0.5))
# 
# 
# ggvenn::ggvenn(list(
#   Final = blastFinal$V2
#   , all80 = blastAll_80$V2
#   , allFinal = blastAll_Final$V2
#   , all = blastAll$V2
# )) +
#   labs(title = "Database Helitrons recovered in each database") + 
#   theme(plot.title = element_text(hjust = 0.5))
# 


















