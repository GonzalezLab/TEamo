# TEamo

TEamo: the final toolkit for genome-wide transposable element annotation

## Branching Strategy

This repository follows a branch-based development workflow with three main branches:

- **`main`**: Production-ready code. Updates are only allowed through pull requests from `test`.
- **`test`**: Integration and testing branch. Updates are allowed through pull requests from `dev`.
- **`dev`**: Main development branch. Accepts direct pushes from the repository
maintainer and pull requests from feature or implementation-specific branches.

Additional branches are created for individual features or implementations.
Once development is complete, these branches are merged into `dev` through pull requests.
Changes are then promoted from `dev` to `test` for validation and, once approved, from `test` to `main` for production deployment.

This workflow separates ongoing development, testing, and production releases while keeping changes traceable through pull requests.


## Table of Contents

- [Key Features](#key-features)
- [Installation instructions](#installation-instructions)
  - [Linux and MacOS](#linux-and-macos)
  - [Windows](#windows)
- [Running the App](#running-the-app)
  - [Running with credentials](#running-with-credentials)
  - [Developer Mode](#developer-mode)
- [Nextflow module](#nextflow-module)
  - [Usage](#usage)
    - [Running the example test pipeline](#running-the-example-test-pipeline)
  - [On HPC with SLURM](#on-hpc-with-slurm)
- [Known bugs](#known-bugs)
- [Citation](#citation)

## Key Features

- **De novo TE library generation**: Generate TE libraries using RepeatModeler2 (mandatory) and optional Heliano for helitron enrichment
- **Automated curation**: MCHelper-based curation pipeline for high-quality TE libraries
- **Manual inspection**: Fine-grained control over TE classification and curation
- **Annotation**: curated TE libraries are annotated using RepeatMasker and fragmentation is reduced
using OneCodeToFindThemAll.

# Installation instructions


## Linux and MacOS

We provide a bash script that checks and installs all the requirements. As a toolkit,
it runs different software programs and dependencies are installed under confined
conda environments.

```
bash configure.sh
```

## Windows

TEamo was originally developed in a linux system, as it is thought to be executed 
in servers or workstations with relatively high capacities. The app is a shiny app written in R,
so potentially it can be executed from an R installation in Windows with conda. However,
some dependencies like bedtools do not work on windows, so it will fail.

Nevertheless, it can be executed within the Windows Subsystem for Linux (WSL). You might want
to install it following [official instructions](https://learn.microsoft.com/en-us/windows/wsl/install).
We have recorded a [how to video](https://saco.csic.es/s/z8pxSyys4we6658) to help with windows installation.

Once in the WSL, you might proceed with the [Linux instructions](#Linux-inst)

# Running the App

The recommended way to start TEamo is with the provided startup script, which launches both the Shiny backend and the Node proxy server:

```bash
cd TEamo
conda activate TEamo
bash run_app.sh
```

Once the app is running, open a browser and navigate to `http://localhost:3001` (or `http://<server-IP>:3001` for remote installations).

## Running with credentials

To enable the login gate, pass a credentials file:

```bash
bash run_app.sh --credentials credentials.tsv
```

Credentials are stored in a tab-separated file. The `password` column must contain a SHA-256 hash:

```
username	password
demo	2a97516c354b68848cdbd8f54a226a0a55b21ed138e207ad6c5cbb9c00aa5aea
```

Generate a hash with `echo -n "yourpassword" | sha256sum` or in R with `digest::digest("yourpassword", algo = "sha256", serialize = FALSE)`.

> **Warning:** Replace the default credentials before sharing a demo instance. The repository ships with a default `demo`/`demo` account.


## Developer Mode

TEamo includes a developer mode that enables additional destructive operations for advanced users and development purposes.

**⚠️ Warning:** Developer mode enables the "Delete" button (red trash icon) that can permanently delete all data for a sample, including:

- Raw families
- Genomes  
- Automatic and manual curation data

To enable developer mode, you can either:

1. Use the provided startup script (DEV_MODE is set to true inside `run_app.sh`):
```bash
bash run_app.sh
```

2. Or manually set the environment variable before starting the app:
```bash
export DEV_MODE=true
Rscript TEamo_app.R
```

By default, developer mode is disabled (DEV_MODE is unset or not equal to 'true').


# Nextflow module

We provide a [nextflow](https://www.nextflow.io/) pipeline to run **in batch**
the automatic steps (RepeatModeler2, Heliano, MCHelper automatic) needed for manual
curation using the app. The only requirement is to have a conda flavour as Nextflow
is already included in the TEamo environment (see [`TEamo.yml`](TEamo.yml)).
It is a vendorized version of the project [TEamo_nf](https://github.com/dmckeow/TEamo_nf) started by @dmckeow.

At the moment, the nextflow pipeline is able to:

- Connect to NCBI and download a genome assembly by providing the accession number.

- Process local genome assemblies by providing the path.

- Compatible with local system and SLURM HPC systems. With some knowledge of Nextflow
it can be configured for any other systems (we thank a lot PR!).

## Usage

1. Activate conda environment

```
conda activate TEamo
```

2. Create a `samplesheet.tsv` file as input. We provide a test file
[samplesheet_test.tsv](samplesheet_test.tsv) and a template file 
[samplesheet_template.tsv](samplesheet_template.tsv) as examples. This file is a
tab-separated file with headers and, at least, 6 columns:


| Column     | Description                                                            |
|------------|------------------------------------------------------------------------|
| `fasta` | Path to genome FASTA file.                                                    |
| `accession` | NCBI accession code. Used to download via NCBI datasets.                   |
| `species` | Sample name used in outputs. Allowed characters: letters, numbers, `_`, `.`.                 |
| `strain` | Secondary identifier. Must be **unique across all samples**.                   |
| `busco_db` | BUSCO lineage (e.g. `diptera_odb10`). See [official webpage](https://busco.ezlab.org/list_of_lineages.html) or execute `busco --list-datasets` for a more updated list.            |
| `rawLib` | *(Optional)* Path to existing raw TE library in FASTA. If provided, TE discovery tools (RM2, Heliano, HiTE) are skipped.                   |

3. Execute `nextflow run nextflow/main.nf`. Note that the first run might take a while, specially
with conda/mamba profiles as they need to be created by nextflow.

| Flag | Description |
|:---:|:----------------------------------------------:|
| `--input` | Path to input samplesheet file (default: samplesheet.tsv)  |
| `--workdir` | Path to directory in which to store intermediate outputs (default: ./work). |
| `--threads` | Number of threads to use (default: 4).  |
| `--mem_per_cpu` | Amount of memory assigned per thread (default: 2.GB)  |
| `--heliano` | If true, Heliano will also be run (default: true) |
| `--hite` | If true, HiTE will be run (default: true) |
| `-stub-run` | Nextflow built-in option for development/testing; executes `stub:` blocks for quicker test runs |

### Running the example test pipeline

The repository ships with a ready-to-use test samplesheet (`samplesheet_test.tsv`) containing two entries:

| Entry | Description |
|-------|-------------|
| `dev / N2` | *C. elegans* N2 genome subsample — very fast, good for verifying the installation |
| `dev / toy` | *D. melanogaster* genome with a pre-provided TE library — skips TE discovery tools, good for exploring the curation app |

Run the test pipeline with:

```bash
conda activate TEamo
nextflow run nextflow/main.nf --input samplesheet_test.tsv --threads 4
```

For a quick smoke test without running actual tools:

```bash
nextflow run nextflow/main.nf --input samplesheet_test.tsv -stub-run
```

## On HPC with SLURM

**Warning:** this needs to be tested, I have not tried

```bash
sbatch nextflow/sbatch.sh nextflow run nextflow/main.nf -profile standard,slurm
```

# Known bugs


# Citation

