# Strategy: lightweight "curator" install

> Status: implemented in branch `improve/minimal-app` (BUSCO keeps using its own CLI).

Goal: `bash configure.sh` installs by default only what TE **curation** needs
(MCHelper + TE-Aid). TE **discovery** (RepeatModeler2, Heliano) and TE
**annotation** (RepeatMasker, OneCodeToFindThemAll, JBrowseR) become opt-in. The
app detects which modules are usable and, when a user starts a module that is not
configured, shows a modal explaining how to configure it.

## 1. Dependency map (from the code, Nov 2026)

| Module | Executables / files used | Python / R packages |
|---|---|---|
| **Core app** | `conda`, `node` (proxy), `unzip`, `wget`, `zip` (download button) | shiny, shinyjs, shinydashboard, plotly, dplyr, tidyr, tibble, purrr, ggplot2, DT, markdown, digest, Biostrings |
| **Curation** | MCHelper.py (`-r A`/`-r T`, `-a F`): `blastn`, `blastx`, `makeblastdb`, `cd-hit(-est)`, `mafft`, `hmmscan`/`hmmpress`, `getorf` (emboss), `trf`, `CIAlign`; TE-Aid: `blastn`, `makeblastdb`, `getorf`, `Rscript`; `scripts/*`: `bedtools`, `samtools`; `busco` CLI (lineage list/download) | numpy, pandas, biopython, scikit-learn (BEE extension), psutil, polars; R: Biostrings (app + TE-Aid), BiocParallel |
| **Discovery** | `BuildDatabase`, `RepeatModeler` (+ repeatscout, recon, rmblast, trf, ltr_retriever, genometools, ucsc twoBit tools for `-LTRStruct`); Heliano: `gt`, `hmmsearch`, `cd-hit-est`, `mafft`, `blastn`, `bedtools`, `dialign2-2`, `rnabob`, `getorf` | pybedtools; R: seqinr, bedtoolsr, ade4 (Heliano checks) |
| **Annotation** | `RepeatMasker` (+ rmblast), `perl` + `OneCodeToFindThemAll/*.pl` | R: JBrowseR, Rsamtools (FASTA/GFF indexing) |
| **Nextflow pipeline** | `nextflow`, `ncbi-datasets-cli`, `seqkit` + everything in Discovery + Curation; HiTE env | — |

Packages in `TEamo.yml` with **no use found** in the app, scripts or submodules
(drop after testing a real env build): `pysam`, `h5py`, `scipy`, `tqdm`,
`requests`, `gprofiler-official`, `mygene`, `biothings-client`, `bio`,
`entrez-direct`, `bcftools`, `tesorter`, `openmpi`/`mpi`, `pigz`, `pbzip2`,
`mamba` (inside the env; moved to the pipeline layer).

## 2. Environment layout: one env, layered files

Keep a **single `TEamo` env** (matches the current `conda run -n TEamo ...` calls
everywhere, no R code changes for env names). Split the spec into layers:

```
TEamo.yml              # core + curation  (default, "curator")
envs/discovery.yml     # repeatmodeler, repeatscout, recon, rmblast, ltr_retriever,
                       # genometools, ucsc-*, rnabob, dialign2, pybedtools,
                       # r-seqinr, r-bedtoolsr, r-ade4
envs/annotation.yml    # repeatmasker, rmblast, perl, r-jbrowser
envs/pipeline.yml      # nextflow, ncbi-datasets-cli, seqkit, mamba
```

Extra layers are added with `mamba env update -n TEamo -f envs/<layer>.yml`
(no new envs). Separate envs per module were considered and rejected: they would
force changing every `conda run -n TEamo` call and the Nextflow `teamo_env` label.

**BUSCO**: the app uses the `busco` CLI to list lineages (`R/buscoLibs.R`, at
startup, via `reticulate::conda_run2`) and to download one lineage
(`modules/curationModule.R`). It stays in the curator env and keeps using its own
CLI (direct HTTP downloads from busco-data.ezlab.org were discarded because the
website is not always reliable). `r-reticulate` stays as well.

## 3. `configure.sh` interface

```
bash configure.sh                      # curator (default): core + curation
bash configure.sh --discovery          # + RM2 + Heliano
bash configure.sh --annotation         # + RepeatMasker + OneCode + JBrowseR
bash configure.sh --nextflow           # + pipeline layer + discovery + HiTE env
bash configure.sh --all                # everything
```

- Flags are additive and idempotent: re-running with a new flag only applies the
  missing layer (`env update`), so a curator install can be upgraded later.
- Heliano `configure.sh` moves under `--discovery`. TE-Aid stays in the default
  install, exposed through a wrapper in the TEamo env `bin/` (no `~/.bashrc`
  edits, no `source` needed).
- At the end, print a summary of configured modules.
- Dockerfile: build two tags, `teamo:curator` (default) and `teamo:full`
  (`--all`), via a build arg `TEAMO_MODULES`.

## 4. App: knowing what is available

New `R/teamoModules.R`, evaluated once at startup:

```r
teamoModuleRequirements <- list(
  curation   = list(cmds = c("python3","blastn","makeblastdb","hmmscan","mafft",
                             "cd-hit-est","getorf","trf","CIAlign"),
                    files = c("TE-Aid/TE-Aid", "MCHelper/db/Pfam35.0.hmm")),
  discovery  = list(cmds = c("BuildDatabase","RepeatModeler")),
  heliano    = list(files = c("heliano/bin/heliano","heliano/bin/heliano_cons")),
  annotation = list(cmds = c("RepeatMasker","perl"), rpkgs = "JBrowseR",
                    files = "OneCodeToFindThemAll/one_code_to_find_them_all.pl")
)
detectTeamoModules()  # -> list(<module> = list(ok = TRUE/FALSE, missing = chr))
```

- Executables are checked **inside the TEamo env** with a single call
  (`conda run -n TEamo bash -c 'command -v a b c ...'`), because the R process is
  not guaranteed to run with the env activated; falls back to `Sys.which()` when
  `conda` is not on PATH. Runtime detection (not a flag file written by
  `configure.sh`) is the source of truth, so manual installs also count.
- `r-requirements.txt` keeps only core packages (hard `require`); optional ones
  (JBrowseR) are loaded with `requireNamespace()` only if present, and
  `annotationUI()` renders a placeholder instead of `jbrowseUi()` when missing.

## 5. App: gating and modal

- Sidebar: unavailable modules keep their menu item but get a grey
  `"not configured"` badge, so users discover that the feature exists.
- `input$masterAction` "run": before calling `repeatModellingServer()` (context
  `genome`) or opening annotation (context `annotation`), check
  `teamoModules$<module>$ok`; if FALSE, show `moduleNotConfiguredModal(module)`:
  title "TE discovery is not configured", the missing tools, and the command to
  run (`bash configure.sh --discovery`, then restart the app). Same check in the
  annotation module's run button.
- Heliano checkbox in the RM2 modal is disabled (with tooltip) when
  `heliano` is not ok but `discovery` is.
- Curation without discovery already works: uploading a raw library writes a
  `User-rawLib.fa` plus a fake `-rmod.log` (`modules/fileUpload.R`), which puts
  the sample in status 2.
- If curation itself is missing (broken install), show a blocking modal at
  startup.

## 6. Rollout (one PR per step into `dev`)

1. `R/teamoModules.R` + gating modal + conditional JBrowseR (works with the
   current full env: everything detected as available).
2. Split `TEamo.yml` into layers, drop unused packages, `configure.sh` flags,
   Dockerfile tags, docs (`installation.md`, AGENTS.md).
3. Validation: build curator-only env from scratch and run toy data through all
   curation steps; then `--discovery` and `--annotation` upgrades on the same env;
   then Nextflow pipeline with `--nextflow`.

## 7. Curator env reduction (Dec 2026)

Audit of what MCHelper, TE-Aid, `scripts/` and the app actually execute:

- MCHelper imports `opencv`, `pdf2image` and `matplotlib` only for the interactive
  manual inspection (`-a` other than `F`); the app always uses `-a F`. These imports
  were made lazy in `manual_inspection()` (MCHelper fork), so the packages are no
  longer installed. `scikit-learn` **is** needed: the BEE consensus extension
  (`extension_by_saturation` → `seq_clus` → `DBSCAN`) runs in `-r A`.
- R packages dropped from the core: `rvest`, `purrr` (unused), `reticulate`
  (BUSCO CLI is now called with `system2`), `Rsamtools` (moved to the annotation
  layer, only used by the JBrowse viewer). `pip`/`setuptools`/`wheel` dropped.
- TE-Aid only needs base R + Biostrings (`Rcpp` path is disabled by default).
- Result: 374 packages / 6.6 GB installed vs 628 / 10.5 GB before (Qt, LLVM,
  OpenCV, ffmpeg, poppler gone). Remaining heavy items: `emboss` (~1.3 GB, only
  `getorf` used), `busco` (~1 GB: Java, augustus, bbmap, metaeuk...), the R
  compiler toolchain pulled by `r-base`.
- Validated by running the app's automatic curation chain (MCHelper `-r A`,
  `complete_incomplete.py`, MCHelper `-r T` with TE-Aid/CIAlign,
  `extend_consensus`, `curation_toolkit.py`) in a fresh curator env: identical
  output to the full env on the dev dataset.
