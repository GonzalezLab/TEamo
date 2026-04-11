# TEammo

TEammo: the final toolkit for genome-wide transposable element annotation

## Key Features

- **De novo TE library generation**: Generate TE libraries using RepeatModeler2 (mandatory) and optional Heliano for helitron enrichment
- **Automated curation**: MCHelper-based curation pipeline for high-quality TE libraries
- **Manual inspection**: Fine-grained control over TE classification and curation
- **Extensible naming**: Clear, standardized naming for raw TE libraries reflecting tool combinations

For details on TE library naming conventions and tool execution, see [Library Naming Guide](docs/libraryNamingGuide.md).

# Installation instructions

## Windows

TEammo was originally developed in a linux system, as it is thought to be executed 
in servers or workstations with relatively high capacities. The app is a shiny app written in R,
so potentially it can be executed from an R installation in Windows with conda. However,
some dependencies like bedtools do not work on windows, so it will fail.

Nevertheless, it can be executed within the Windows Subsystem for Linux (WSL). You might want
to install it following [official instructions](https://learn.microsoft.com/en-us/windows/wsl/install).
We have recorded a [how to video](https://saco.csic.es/s/z8pxSyys4we6658) to help with windows installation. <!--The video could be uploaded to zenodo together with the source code of TEammo in a fixed version-->

Once in the WSL, you migh proceed with the [Linux instructions](#Linux-inst)

## Linux

TEammo has dependencies on external programs (TE-Aid, MCHelper and HELIANO), and they should be added to work properly.

0. Pre-requistes: install any [anaconda](https://anaconda.org/channels/anaconda/packages/conda/overview) flavour. We encourage to install miniforge3, but any conda or miniconda should work, and also mamba flavours could work (not tested).

<!-- docker pull condaforge/miniforge3 -->

1. Clone the repository with the submodules

```
git clone --recurse-submodules git@github.com:AdriTara/TEammo.git 
```
<!-- docker run -it -v `pwd`/TEammo:/teammo -p 3002:3001 condaforge/miniforge3 bash -->

2. Create conda environment for TEammo.

```
cd TEammo
conda env create -f TEammo.yml
conda activate TEammo
```

3. Install Heliano.

```
cd heliano && bash configure.sh
```

4. Run the app for the first time

```
cd ..
Rscript TEammo_app.R
```

Once the app is running, the terminal will have a message: `Listening on http://0.0.0.0:3001`,
which means that is being served through port 3001. You can open a browser and write the in the
search bar the <server IP>:<3001> (e.g: http://localhost:3001 if it is a local installation).

## Nextflow module usage

We provide a [nextflow](https://www.nextflow.io/) pipeline to run **in batch**
the automatic steps (RepeatModeler2, Heliano, MCHelper automatic) needed for manual
curation using the app. The only requirement is to have a conda flavour as Nextflow
is already included in the TEammo environment (see [`TEammo.yml`](TEammo.yml)).
It is a vendorized version of the project [TEammo_nf](https://github.com/dmckeow/TEammo_nf) started by @dmckeow.

At the moment, the nextflow pipeline is able to:

- Connect to NCBI and download a genome assembly by providing the accession number.

- Process local genome assemblies by providing the path.

- Compatible with local system and SLURM HPC systems. With some knowledge of Nextflow
it can be configured for any other systems (we thank a lot PR!).

### Usage

1. Activate conda environment

```
conda activate TEammo
```

2. Create a `samplesheet.tsv` file as input. We provide a test file
[samplesheet_test.tsv](samplesheet_test.tsv) and a template file 
[samplesheet_template.tsv](samplesheet_template.tsv) as examples. This file is a
tab-separated file with headers and, at least, 6 columns:


| Column     | Description                                                            |
|------------|------------------------------------------------------------------------|
| `fasta` | Path to genome FASTA file.                                                    |
| `accession` | NCBI accession code. Used to download via NCBI datasets. Use `--storedir` to avoid repeated downloads.                   |
| `species` | Sample name used in outputs. Allowed characters: letters, numbers, `_`, `.`.                 |
| `strain` | Secondary identifier. Must be **unique across all samples**.                   |
| `busco_db` | BUSCO lineage (e.g. `diptera_odb10`). See [official webpage](https://busco.ezlab.org/list_of_lineages.html) or execute `busco --list-datasets` for a more updated list.            |
| `rawLib` | *(Optional)* Path to existing raw TE library in FASTA. If provided, Repeat finders (RM2, Heliano, HiTE) are skipped.                   |

Example samplesheet file for nextflow pipeline:

```
fasta	accession	species	strain	busco_db	rawLib
N2_subset3.fna.gz	NA	dev	N2	nematoda_odb10	NA
mchelper-ats/Test_dir/fasta_input/Dmel_genome.fna.gz	NA	dev	toy	diptera_odb12	mchelper-ats/Test_dir/fasta_input/TE_lib_toy.fa
```


3. Execute `nextflow run main.nf`. Note that the first run might take a while, specially
with conda/mamba profiles as they need to be created by nextflow.

| Flag | Description |
|:---:|:----------------------------------------------:|
| `--input` | Path to input samplesheet file (default: samplesheet.tsv)  |
| `--storedir` | Path to directory in which to store persistent outputs. Useful to prevent downloading the same genome or BUSCO database mutliple times (default: ./data).  |
| `--workdir` | Path to directory in which to store intermediate outputs (default: ./work). |
| `--threads` | Number of threads to use (default: 4).  |
| `--mem_per_cpu` | Amount of memory assigned per thread (default: 2.GB)  |
| `--heliano` | If true, Heliano will also be run (default: true) |
| `--hite` | If true, HiTE will be run (default: true) |
| `-stub-run` | Nextflow built-in option for development/testing; executes `stub:` blocks for quicker test runs |

: Accepted arguments in nextflow pipeline {.stripped .hover}


#### On HPC with SLURM

**Warning:** this needs to be tested, I have not tried

```
sbatch sbatch.sh nextflow run main.nf -profile standard,slurm
```

### Changing how the pipeline runs

- **Changing parameters**. All parameters are controlled by setting them in `nextflow.config` or via the commandline as arguments.

    - To change parameters of specific tools, provide them via `ext.args` in the
    process section of `nextflow.config` e.g. under Heliano `ext.args = ''`.
    Generally speaking, you probably don't have any reason to change any tools parameters.

- **Other libraries**. You can provide any TE library via the rawLib column
in the samplesheet. It must be a fasta file, and follow the sequence naming convention
of RepeatModeler2, e.g. te_family#order/superfamily. Unclassified TEs should be named
any_name#Unknown. The family name before the # should have no characters other than letters, digits, and underscores or dashes.
 

## Login Page

TEammo includes a login page to facilitate secure demo sharing. Users must authenticate before accessing any functionality.

Credentials are stored in a `credentials.tsv` file in the project root directory. A sample file with a demo account is included in the repository. **Replace or update this file with your own credentials before sharing a demo instance.**

### credentials.tsv format

The file is a tab-separated values (TSV) file with a header row and one row per user:

```
username	password
demo	2a97516c354b68848cdbd8f54a226a0a55b21ed138e207ad6c5cbb9c00aa5aea
```

| Column     | Description                                                            |
|------------|------------------------------------------------------------------------|
| `username` | Plain-text username                                                    |
| `password` | SHA-256 hash of the password (hex string, lowercase)                   |

### Generating a password hash

To generate a SHA-256 hash for a new password, run the following in R:

```r
digest::digest("yourpassword", algo = "sha256", serialize = FALSE)
```

Or with the shell:

```bash
echo -n "yourpassword" | sha256sum
```

### Default demo credentials

The repository ships with a sample `credentials.tsv` containing one demo account:

| Username | Password |
|----------|----------|
| `demo`   | `demo`   |

**Change these credentials** before sharing a demo instance.

## Developer Mode

TEammo includes a developer mode that enables additional destructive operations for advanced users and development purposes.

**⚠️ Warning:** Developer mode enables the "Delete" button (red trash icon) that can permanently delete all data for a sample, including:

- Raw families
- Genomes  
- Automatic and manual curation data

This is a destructive operation that cannot be undone and should only be used by experienced users.

To enable developer mode, you can either:

1. Use the provided startup script:
```bash
./start_dev.sh
```

2. Or manually set the environment variable before starting the app:
```bash
export DEV_MODE=true
Rscript TEammo_app.R
```

By default, developer mode is disabled (DEV_MODE is unset or not equal to 'true'), which hides the delete button for end-user safety.

### Documentación técnica

- [Evaluación del MSA para curación manual de TEs](docs/technical_notes/msa_curation_vs_goubert.md)

# Known bugs


# Citation

