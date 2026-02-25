
#' Read and normalise a TE library from a FASTA file
#'
#' Reads a FASTA file containing transposable element (TE) consensus sequences,
#' standardises classification names to the TEammo nomenclature, and attaches
#' metadata (species, strain, library identifier) to the returned object.
#'
#' @param libPath Character string. Path to the FASTA library file, expected to
#'   follow the TEammo directory convention
#'   `"./data/<species>/<strain>/<filename>.fa"`.
#' @param libIdentifier Optional character string used to label the library
#'   (e.g. `"Raw lib"`, `"Curated sequences"`). Stored in
#'   `teLib@metadata$libID`. Defaults to `NULL`.
#'
#' @return A \code{DNAStringSet} with additional metadata:
#' \describe{
#'   \item{\code{@metadata$species}}{Species extracted from the path.}
#'   \item{\code{@metadata$strain}}{Strain extracted from the path.}
#'   \item{\code{@metadata$libID}}{Library identifier supplied by the caller.}
#'   \item{\code{@ranges@metadata$repetitiveType}}{Mapped TE classification
#'     names as used in the app (from \code{teClassification}).}
#' }
#' Returns \code{NULL} if the file does not exist or contains no sequences.
#'
#' @seealso \code{\link{loadLibs}}, \code{\link{tePlotLib}}
#'
#' @examples
#' \dontrun{
#' lib <- teReadLib("./data/Drosophila/melanogaster/RM2-rawLib.fa",
#'                  libIdentifier = "Raw lib")
#' }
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




#' Extract classification, coding, and structural information for a TE sequence
#'
#' Parses the MCHelper classification table for a single TE consensus sequence
#' and returns three separate data frames: general classification info, coding
#' domain hits with e-values, and structural features.
#'
#' @param deNovoClass Data frame. The MCHelper classification table
#'   (`denovoLibTEs_PC.classif`), with at least the columns \code{Seq_name},
#'   \code{class}, \code{order}, \code{sFamily}, \code{other}, \code{strand},
#'   \code{coding}, and \code{struct}.
#' @param seqName Character string. The name of the sequence to look up in
#'   \code{deNovoClass}.
#'
#' @return A named list with three elements:
#' \describe{
#'   \item{\code{teInfo}}{A data frame with one row containing general
#'     classification columns: \code{Seq_name}, \code{class}, \code{order},
#'     \code{sFamily}, \code{other}, \code{strand}.}
#'   \item{\code{teCoding}}{A data frame with columns \code{Coding} and
#'     \code{Evalue} for each detected protein domain. An empty data frame if
#'     no coding information is available.}
#'   \item{\code{teStruc}}{A transposed data frame (or matrix) of structural
#'     features parsed from the \code{struct} field. An empty data frame if
#'     no structural information is available.}
#' }
#'
#' @examples
#' \dontrun{
#' classif <- read.table("denovoLibTEs_PC.classif", sep = "\t", header = TRUE)
#' teClassOutput(classif, "rnd-6_family-30")
#' }
# teClassOutput(deNovoClass, seqName)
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


#' Fetch available BUSCO lineage library files from the EZlab server
#'
#' Retrieves the list of downloadable BUSCO lineage library archives
#' (`.tar.gz` or `.gz`) from the specified BUSCO data URL.
#'
#' @param buscoUrl Character string. URL of the BUSCO lineage data directory.
#'   Defaults to the BUSCO v5 EZlab server:
#'   `"https://busco-data.ezlab.org/v5/data/lineages/"`.
#'   Pass `""` or `NULL` to use the default URL.
#'
#' @return A character vector of file names (hrefs) available at the given URL
#'   that match compressed archive extensions (`.tar.gz`, `.gz`).
#'
#' @examples
#' \dontrun{
#' libs <- teBuscoLibs()
#' head(libs)
#' }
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


#' Move a sequence to the last position in a TE library
#'
#' Reorders a \code{DNAStringSet} so that the sequence identified by
#' \code{seqID} is placed at the end, keeping all other sequences in their
#' original relative order. Used after background trimming to defer the
#' trimmed sequence until re-analysis is complete.
#'
#' @param teLib A \code{DNAStringSet} TE library.
#' @param seqID Character string. Name of the sequence to move to the last
#'   position.
#'
#' @return The reordered \code{DNAStringSet}.
#'
#' @examples
#' \dontrun{
#' lib <- moveToLast(lib, "rnd-4_family-1#LTR/Gypsy")
#' }
moveToLast <- function(teLib, seqID) {
  seqIDs <- names(teLib)
  idxToLast <- which(seqIDs == seqID)
  newOrder <- c(setdiff(seq_along(teLib), idxToLast), idxToLast)
  teLib <- teLib[newOrder]
  teLib
}

#' Set multiple Shiny output slots to NULL
#'
#' A convenience helper that iterates over a character vector of output IDs
#' and sets each to \code{NULL} in the provided Shiny \code{output} list.
#' Useful for clearing plots or tables when the user switches context.
#'
#' @param outIds Character vector of output IDs to nullify.
#' @param output The Shiny \code{output} reactive list (available inside
#'   \code{server()} or a module server function).
#'
#' @return \code{NULL} invisibly. Side effect: nullifies each slot in
#'   \code{output}.
#'
#' @examples
#' \dontrun{
#' nullifyOutput(c("teConsDivergence", "teConsCoverage"), output)
#' }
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


















