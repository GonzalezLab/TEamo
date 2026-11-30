# AGENTS.md

Guidance for AI coding agents working in the TEamo repository.

## What TEamo is

TEamo is an R/Shiny web app for **transposable element (TE) discovery, curation and
annotation** in eukaryotic genomes. It wraps several external TE tools
(RepeatModeler2, Heliano, HiTE, MCHelper, TE-Aid, RepeatMasker, OneCodeToFindThemAll)
behind a single interface where researchers inspect candidate TE consensus sequences
and record curation decisions.

Public docs (MkDocs): https://gonzalezlab.github.io/TEamo/ — sources in `docs/`.

## Architecture at a glance

```
browser ──► node/server.js (Express, :3001)
              ├─ /jbrowse_data → static files from ./data (byte-range for JBrowse2)
              └─ /             → proxy (HTTP + WS) to Shiny on 127.0.0.1:38421
                                     │
                                     ▼
                              TEamo_app.R (shinydashboard)
                                ├─ modules/*.R   Shiny modules (UI + server pairs)
                                ├─ R/*.R         helpers, pipeline runners, plots
                                └─ TEamo_functions.R  legacy shared helpers
                                     │ system2(...) / conda run -n TEamo
                                     ▼
                     external tools (submodules + conda env "TEamo"/"HiTE")
```

- **`TEamo_app.R`** — entry point. Loads packages from `r-requirements.txt`, then
  `source()`s every file in `modules/` and `R/` (alphabetical, no package/namespace),
  then `TEamo_functions.R`. Defines the UI (`mchelper_ui`) and server
  (`mchelper_server` → `initMainServer`). Also bootstraps MCHelper BLAST/Pfam DBs if
  missing.
- **`run_app.sh`** — starts Shiny (`Rscript TEamo_app.R`), waits for port 38421, then
  launches the Node proxy. Optional `-c/--credentials <tsv>` enables the demo login
  gate (`modules/loginModule.R`, env `CREDENTIALS_FILE`). Env `DEV_MODE=true` enables
  destructive delete buttons and verbose package loading.
- **`node/`** — tiny Express proxy (`express`, `http-proxy-middleware`,
  `serve-index`). Pinned versions in `package.json`.
- **`nextflow/`** — batch pipeline (`main.nf` + `nf_modules/*.nf`) that runs the
  heavy automatic steps (NCBI download, genome cleaning, RM2, Heliano, HiTE, BUSCO,
  MCHelper automatic + TE-Aid) for many genomes from a samplesheet
  (`samplesheet_template.tsv`). Profiles: `standard` (apptainer), `singularity`,
  `docker`, `slurm` (`conf/slurm.config`). Vendorized from `dmckeow/TEamo_nf`.
- **`scripts/`** — standalone Python/shell utilities (`curation_toolkit.py`,
  `complete_incomplete.py`, `prep_lib_for_TEamo.sh`, ...) called from R.

### App sections (sidebar tabs)

1. **TE discovery** (`teRepeatModelling`) — upload genome (`modules/fileUpload.R`),
   run RepeatModeler2 (+ optional Heliano) via `modules/repeatModelling.R` /
   `R/repeat_modeling.R`.
2. **TE curation** (`teMchelper`) — tabset of curation steps, each an instance of
   `curationUI/curationServer` (`modules/curationModule.R`) with different flags:
   `mchAuto` (1st MC, automatic MCHelper), `mchManual` (2nd MC, kept models / 80-80-80),
   `mchIncomplete` (3rd MC), `mchFinal` (finalize; `modules/finishCuration.R`).
   Manual inspection UI lives in `modules/manualInspection.R` with plots from
   `R/teConsensus*.R`, `R/teMsaPlot.R`, trimming in `R/teTrim.R`.
3. **TE annotation** (`teAnnotation`, dev badge) — RepeatMasker + OneCode
   (`modules/annotationModule.R`, `R/run_repeatmasker.R`, `R/run_onecode.R`) and a
   JBrowse2 viewer (`modules/jbrowseModule.R`).

### State model — important

There is **no database**: pipeline state is derived from the **filesystem**.

- All data lives under `./data/<species>/<strain>/` (git-ignored; a symlink to
  `/data` in Docker). Genomes are standardized to `0_raw/assembly_for_TEamo.fasta`;
  raw libraries match `*-rawLib.fa`.
- `R/updateFileNames.R` is the **single source of truth for every path** (RM2_output,
  MCH_output/AutoCurated, CompleteIncomplete, KeptModels, FinalLib, Annotation, ...).
  Add new paths there rather than building them ad hoc.
- `R/getMchStatus.R` inspects which files/logs exist and returns an integer status
  (0 none → 1 discovery running → 2 raw lib ready → 3/4 auto curation → 5/6 kept
  models → 8 final lib → 9 curation finished → 10 annotated). UI gating
  (`status >= 9` for download/annotation, etc.) depends on these codes; keep them
  consistent when adding steps.
- `R/buildMasterTable.R` builds the master table of assemblies shown in every tab;
  row buttons dispatch through `input$masterAction` (`"<action>_<row>"`).
- Long jobs are launched as background shell commands and progress is detected
  by log files / finish tokens (e.g. `"MCHelper with TE-Aid successfully run"`,
  `"Program Time:"`). Changing log text or filenames can silently break status
  detection.
- The custom MCHelper reference DB may be extended by users in `data/db/`
  (`initFiles()` prefers it over the bundled one).

### Optional modules — detection and gating

- `R/teamoModules.R` declares what each module needs (`teamoModuleRequirements`:
  executables looked up inside the TEamo env, files, R packages) and
  `detectTeamoModules()` checks it once at startup into the global `teamoModules`
  (printed to the console). Modules: `curation`, `discovery`, `heliano`, `annotation`.
- Gate any action that needs an optional module with
  `if (!requireTeamoModule("<module>")) return()` (shows the "not configured" modal
  with the `configure.sh` flag); use `isTeamoModuleAvailable()` for silent checks.
  Sidebar items use `moduleMenuItem()` to show a *not configured* badge.
- `r-requirements.txt` holds only core packages (hard `require` at startup).
  Optional packages (JBrowseR) are attached in `TEamo_app.R` only if installed;
  never `library()` them at the top of a module file.
- Curator-only installs start curation by uploading a raw library: `fileUpload.R`
  writes `User-rawLib.fa` plus a placeholder `-rmod.log`, giving status 2.

## External dependencies

- **Git submodules** (forks under `AdriTara/` for MCHelper, OneCodeToFindThemAll,
  TE-Aid; upstream for heliano and HiTE). Clone with `--recurse-submodules`. Do not
  edit submodule code from this repo unless the task is explicitly about that fork.
- **Conda env `TEamo`**, built in layers (one env, no per-module envs):
  `TEamo.yml` = core app + TE curation ("curator": R/Shiny, Node, MCHelper/TE-Aid
  tools, BUSCO); `envs/discovery.yml` (RepeatModeler2, Heliano deps),
  `envs/annotation.yml` (RepeatMasker, perl, JBrowseR), `envs/pipeline.yml`
  (Nextflow, ncbi-datasets, seqkit). R code calls tools with
  `system2("conda", c("run -n TEamo --no-capture-output", ...))` or plain
  `system2()` assuming the env is active. Add new tools to the layer of the module
  that uses them, and to `teamoModuleRequirements` (see below).
- **`configure.sh [--discovery] [--annotation] [--nextflow] [--all]`** — default is
  the **curator install**: installs mamba/conda if needed, creates `TEamo` from
  `TEamo.yml`, installs a `TE-Aid` wrapper in the env's `bin/` (on PATH whenever
  the env is active, no `~/.bashrc` edits), unpacks MCHelper DBs and downloads Pfam35.0 HMMs.
  Each flag runs `env update` with its layer (idempotent, can be added later);
  `--discovery` also builds `heliano/bin`; `--nextflow` implies `--discovery` and
  also creates the separate `HiTE` env (via `nextflow/nf_modules/install.nf`; HiTE
  is only used by the pipeline). `-n true|false` is a deprecated alias.
- **Docker** — `Dockerfile` builds from miniforge, creates the env and runs
  `configure.sh ${TEAMO_MODULES}` (build arg, default curator), exposes 3001.
- **Nextflow modules** run in the existing TEamo env through the `teamo_env` label
  (`params.teamo_env`, overridable with `--teamo_env`); never hardcode env paths. Images: `atsanchez/teamo:test`,
  `atsanchez/teamo:training-dmel`.

## Running

```bash
conda activate TEamo
bash run_app.sh                     # open http://localhost:3001
bash run_app.sh -c credentials.tsv  # demo mode with login gate
```

- "Load toy data" in the sidebar calls `initFiles(dev_mode = TRUE)` and creates a
  small dev genome from `N2_subset3.fna.gz` at `data/dev/dev/` and the Dmel genome +
  37-consensus raw library from `MCHelper/Test_dir/` at `data/dev/toy/`
  (described in `docs/toyData.md`).
- `debug.R` sources everything into an interactive R session for debugging
  (contains a hard-coded `setwd`; adapt locally, don't commit personal paths).
- Nextflow: `nextflow run nextflow/main.nf --input samplesheet.tsv --outdir data -profile <p>`
  (see `docs/how_to/runNextflow.md`, `nextflow run nextflow/main.nf --help`).
- Docs: `pip install mkdocs-material && mkdocs serve`. Deployed by
  `.github/workflows/docs.yml` on push to `main`, `test`, `docs`.

There is **no automated test suite or linter**. Verify changes by running the app
with toy data (or the `Training/` libraries) and exercising the affected tab.

## Conventions

- R style: comma-first argument lists, `%>%` pipes (dplyr), `## Section ----` /
  `###-` headers for RStudio outline. Roxygen-style `#'` docs on helpers — keep them
  updated when changing signatures.
- Shiny modules follow `xxxUI(id)` / `xxxServer(id, ...)` with `NS(id)`. Shared
  mutable state is passed as `reactiveValues` (`fileNames`, `teLibs`) and
  `reactiveVal` (`mchStatus`).
- Because files are `source()`d into the global env, **function names must be
  globally unique** across `R/`, `modules/` and `TEamo_functions.R`.
- New R packages: core ones go to `r-requirements.txt` **and** `TEamo.yml` (as
  `r-<pkg>` / `bioconductor-<pkg>`); module-only ones go to the module layer in
  `envs/` and to `teamoModuleRequirements`, never to `r-requirements.txt`.
- TE classification uses `orozco_classification-2024_mchelper.csv` (`;`-separated,
  Class/Order/Superfamily).
- User-facing help shown in the app comes from `docs/userGuide/*.md` (rendered via
  `modules/infoButton.R`), so editing those files changes in-app text too.
- Upload size limit: `fileSizeLimit` (GB) in `TEamo_app.R`.

## Git workflow

- Feature branches from `dev` → PR into `dev` (squash allowed).
- `dev` → `test` → `main` via PRs with **merge commits**; sync `main` back into `dev`
  after releases. Reference GitHub issues in commits/PRs.
- Never commit contents of `data/`, `work/`, `site/`, `busco_downloads/`,
  `node_modules/`, large outputs (see `.gitignore`).
- `credentials.tsv` holds demo credentials; treat credentials as sensitive and do not
  add real ones.

## Repository map

| Path | Contents |
|------|----------|
| `TEamo_app.R` | App entry: UI, server, startup bootstrapping |
| `TEamo_functions.R` | Legacy helpers (`teReadLib`, `moveToLast`, `nullifyOutput`) |
| `modules/` | Shiny modules (upload, curation, manual inspection, annotation, JBrowse, login, logs, download) |
| `R/` | Helpers: file paths/status, pipeline runners (`run_*`), plots (`te*Plot*`), curation step helpers |
| `scripts/` | Python/shell utilities used by pipelines |
| `nextflow/` | Batch pre-processing pipeline and configs |
| `node/` | Express proxy for Shiny + JBrowse data |
| `docs/`, `mkdocs.yml` | MkDocs documentation and in-app help |
| `Training/`, `Training_libs/` | Raw TE libraries and samplesheet for training sessions |
| `MCHelper/`, `TE-Aid/`, `heliano/`, `HiTE/`, `OneCodeToFindThemAll/` | Git submodules (external tools) |
| `configure.sh`, `Dockerfile`, `TEamo.yml`, `envs/`, `r-requirements.txt` | Environment setup (core + optional module layers) |
| `samplesheet_*.tsv` | Nextflow input examples |
