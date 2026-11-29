
#' Requirements of each optional TEamo module
#'
#' Executables (\code{cmds}) are looked up inside the TEamo conda environment,
#' \code{files} are paths relative to the TEamo root and \code{rpkgs} are R
#' packages that must be installed in the running R session. \code{flag} is the
#' \code{configure.sh} option that installs the module.
#'
#' @seealso \code{\link{detectTeamoModules}}
teamoModuleRequirements <- list(
  curation = list(
    label = "TE curation"
    , flag = ""
    , cmds = c(
      "python3", "Rscript", "blastn", "blastx", "makeblastdb", "hmmscan", "hmmpress"
      , "mafft", "cd-hit-est", "getorf", "trf", "CIAlign", "bedtools", "samtools"
      , "busco", "TE-Aid"
    )
    , files = c("MCHelper/MCHelper.py", "MCHelper/db/Pfam35.0.hmm")
    , rpkgs = c("Rsamtools", "BiocParallel", "rvest", "reticulate")
  )
  , discovery = list(
    label = "TE discovery"
    , flag = "--discovery"
    , cmds = c("BuildDatabase", "RepeatModeler")
    , files = character(0)
    , rpkgs = character(0)
  )
  , heliano = list(
    label = "Heliano"
    , flag = "--discovery"
    , cmds = c("gt", "rnabob", "dialign2-2")
    , files = c("heliano/bin/heliano", "heliano/bin/heliano_cons")
    , rpkgs = character(0)
  )
  , annotation = list(
    label = "TE annotation"
    , flag = "--annotation"
    , cmds = c("RepeatMasker", "perl")
    , files = c(
      "OneCodeToFindThemAll/build_dictionary.pl"
      , "OneCodeToFindThemAll/one_code_to_find_them_all.pl"
    )
    , rpkgs = "JBrowseR"
  )
)


#' Find which executables are available in the TEamo conda environment
#'
#' Runs a single \code{conda run -n TEamo} call (external tools are executed
#' the same way by the app), falling back to \code{Sys.which()} when conda is
#' not available or the environment cannot be used.
#'
#' @param cmds Character vector of executable names.
#'
#' @return Logical vector (named by \code{cmds}).
whichInTeamoEnv <- function(cmds) {
  found <- NULL
  if (nzchar(Sys.which("conda"))) {
    script <- paste0(
      "for c in ", paste(shQuote(cmds), collapse = " ")
      , "; do command -v \"$c\" >/dev/null 2>&1 && echo \"$c\"; done; exit 0"
    )
    out <- tryCatch(
      suppressWarnings(system2(
        "conda"
        , c("run", "-n", "TEamo", "--no-capture-output", "bash", "-c", shQuote(script))
        , stdout = TRUE, stderr = FALSE
      ))
      , error = function(e) NULL
    )
    if (!is.null(out) && is.null(attr(out, "status"))) {
      found <- cmds %in% trimws(out)
    }
  }
  if (is.null(found)) {
    found <- nzchar(Sys.which(cmds))
  }
  setNames(found, cmds)
}


#' Detect which TEamo modules are configured
#'
#' Checks executables, files and R packages listed in
#' \code{teamoModuleRequirements}. Runtime detection is the source of truth, so
#' tools installed manually are also recognised.
#'
#' @param requirements Named list as \code{teamoModuleRequirements}.
#'
#' @return Named list (one entry per module) with \code{ok} (logical) and
#'   \code{missing} (character vector of missing tools, files or R packages).
detectTeamoModules <- function(requirements = teamoModuleRequirements) {
  allCmds <- unique(unlist(lapply(requirements, `[[`, "cmds")))
  cmdFound <- whichInTeamoEnv(allCmds)

  lapply(requirements, function(req) {
    missingPkgs <- Filter(function(p) !requireNamespace(p, quietly = TRUE), req$rpkgs)
    missing <- c(
      req$cmds[!cmdFound[req$cmds]]
      , req$files[!file.exists(req$files)]
      , sprintf("R package %s", unlist(missingPkgs))
    )
    list(ok = length(missing) == 0, missing = missing)
  })
}


#' Print a summary of the configured modules to the console
#'
#' @param modules Output of \code{detectTeamoModules()}.
reportTeamoModules <- function(modules) {
  cat("\nTEamo modules ----\n")
  for (m in names(modules)) {
    if (modules[[m]]$ok) {
      cat(sprintf("  [x] %s\n", teamoModuleRequirements[[m]]$label))
    } else {
      cat(sprintf(
        "  [ ] %s (missing: %s)\n"
        , teamoModuleRequirements[[m]]$label
        , paste(modules[[m]]$missing, collapse = ", ")
      ))
    }
  }
  cat("\n")
}


#' Is a module configured?
#'
#' @param module Module name (a name of \code{teamoModuleRequirements}).
#' @param modules Output of \code{detectTeamoModules()}. Defaults to the global
#'   \code{teamoModules} computed at app startup.
#'
#' @return \code{TRUE} if every requirement of the module is available.
isTeamoModuleAvailable <- function(module, modules = teamoModules) {
  isTRUE(modules[[module]]$ok)
}


#' Modal shown when a user tries to use a module that is not configured
#'
#' @param module Module name (a name of \code{teamoModuleRequirements}).
#' @param modules Output of \code{detectTeamoModules()}.
#'
#' @return A \code{modalDialog}.
moduleNotConfiguredModal <- function(module, modules = teamoModules) {
  req <- teamoModuleRequirements[[module]]
  missing <- modules[[module]]$missing
  modalDialog(
    title = tagList(icon("triangle-exclamation"), paste(req$label, "is not configured"))
    , p(
      "This TEamo installation does not include the tools needed for "
      , strong(req$label), "."
    )
    , if (length(missing)) p("Missing: ", code(paste(missing, collapse = ", ")))
    , p("To enable it, stop the app and run from the TEamo folder:")
    , pre(trimws(paste("bash configure.sh", req$flag)))
    , p("Then restart the app.")
    , footer = modalButton("Close")
    , easyClose = TRUE
  )
}


#' Check that a module is configured, otherwise show the modal
#'
#' @param module Module name (a name of \code{teamoModuleRequirements}).
#' @param modules Output of \code{detectTeamoModules()}.
#'
#' @return \code{TRUE} if available; \code{FALSE} (and shows the modal)
#'   otherwise.
requireTeamoModule <- function(module, modules = teamoModules) {
  if (isTeamoModuleAvailable(module, modules)) return(TRUE)
  showModal(moduleNotConfiguredModal(module, modules))
  FALSE
}


#' Sidebar badge for a module
#'
#' @param module Module name.
#' @param default Named list with \code{label} and \code{color} used when the
#'   module is available (e.g. the "dev" badge), or \code{NULL}.
#' @param modules Output of \code{detectTeamoModules()}.
#'
#' @return Named list with \code{badgeLabel} and \code{badgeColor} (empty
#'   list when no badge is needed), to be spliced into
#'   \code{shinydashboard::menuItem()} with \code{do.call()}.
moduleBadge <- function(module, default = NULL, modules = teamoModules) {
  if (!isTeamoModuleAvailable(module, modules)) {
    return(list(badgeLabel = "not configured", badgeColor = "black"))
  }
  if (is.null(default)) return(list())
  list(badgeLabel = default$label, badgeColor = default$color)
}


#' Sidebar menu item flagged when its module is not configured
#'
#' @param text,tabName,... Passed to \code{shinydashboard::menuItem()}.
#' @param module Module name.
#' @param default Default badge (see \code{moduleBadge()}).
#'
#' @return A \code{menuItem}.
moduleMenuItem <- function(text, tabName, module, default = NULL, ...) {
  do.call(menuItem, c(list(text, tabName = tabName, ...), moduleBadge(module, default)))
}
