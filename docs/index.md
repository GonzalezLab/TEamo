# TEamo

TEamo is a shiny app written in R that has been designed to facilitate the manual curation of transposable elements (TEs). In addition to the main module for TE library curation, it also includes two modules with the tools needed for de novo TE library construction and TE genome annotation.

## Key Features

- **De novo TE library generation**: Generate TE libraries using RepeatModeler2 (mandatory) and optional Heliano for helitron enrichment
- **Automated curation**: MCHelper-based curation pipeline for high-quality TE libraries
- **Manual inspection**: Fine-grained control over TE classification and curation
- **Extensible naming**: Clear, standardized naming for raw TE libraries reflecting tool combinations

---

## Installation

### Windows

TEamo was originally developed on Linux, as it is intended to be executed on servers or workstations with relatively high capacities. The app is a Shiny app written in R, so potentially it can be executed from an R installation on Windows with conda. However, some dependencies like bedtools do not work on Windows, so it will fail.

Nevertheless, it can be executed within the Windows Subsystem for Linux (WSL). You might want to install it following [official instructions](https://learn.microsoft.com/en-us/windows/wsl/install). We have recorded a [how to video](https://saco.csic.es/s/z8pxSyys4we6658) to help with Windows installation.

Once in the WSL, proceed with the [Linux instructions](#linux).

### Linux

TEamo has dependencies on external programs (TE-Aid, MCHelper and HELIANO), and they should be added to work properly.

**0. Prerequisites:** Install any [anaconda](https://anaconda.org/channels/anaconda/packages/conda/overview) flavour. We encourage installing miniforge3, but any conda or miniconda should work.

**1. Clone the repository with the submodules**

```bash
git clone --recurse-submodules git@github.com:AdriTara/TEamo.git
```

**2. Create conda environment for TEamo**

```bash
cd TEamo
conda env create -f TEamo.yml
conda activate TEamo
```

**3. Install Heliano**

```bash
cd heliano && bash configure.sh
```

---

## Running the App

The recommended way to start TEamo is with the provided startup script, which launches both the Shiny backend and the Node proxy server:

```bash
cd TEamo
conda activate TEamo
bash run_app.sh
```

Once running, open a browser and navigate to `http://localhost:3001` (or `http://<server-IP>:3001` for remote installations).

To run directly with R (without the Node proxy):

```bash
Rscript TEamo_app.R
```

This serves the app on [http://0.0.0.0:3001](http://0.0.0.0:3001).

All the data generated and used by TEamo will be located under the “data” directory, which will be created if it is not present.

### Running with credentials (demo mode)

To enable the login gate, pass a credentials file:

```bash
bash run_app.sh --credentials credentials.tsv
```

Credentials are stored in a TSV file:

```
username	password
demo2a97516c354b68848cdbd8f54a226a0a55b21ed138e207ad6c5cbb9c00aa5aea
```

The `password` column stores a SHA-256 hash of the plain-text password. Generate one with:

```bash
echo -n "yourpassword" | sha256sum
```

or in R:

```r
digest::digest("yourpassword", algo = "sha256", serialize = FALSE)
```

!!! warning
    Replace the default credentials before sharing a demo instance. The repository ships with a default `demo`/`demo` account.

---

## Nextflow Pipeline

We provide a [nextflow](https://www.nextflow.io/) pipeline to run **in batch** the TE discovery automatic steps (RepeatModeler2, Heliano, HiTE, MCHelper automatic) needed for manual curation using the app. Nextflow is already included in the TEamo environment (see [`TEamo.yml`](https://github.com/AdriTara/TEamo/blob/main/TEamo.yml)).

The pipeline can:

- Connect to NCBI and download a genome assembly by providing the accession number.
- Process local genome assemblies by providing the path.
- Run on local systems and SLURM HPC systems.

### Usage

**1. Activate conda environment**

```bash
conda activate TEamo
```

**2. Create a `samplesheet.tsv` input file**

| Column      | Description                                                                                           |
|-------------|-------------------------------------------------------------------------------------------------------|
| `fasta`     | Path to genome FASTA file.                                                                            |
| `accession` | NCBI accession code. Used to download via NCBI datasets.                                              |
| `species`   | Sample name used in outputs. Allowed characters: letters, numbers, `_`, `.`.                          |
| `strain`    | Secondary identifier. Must be **unique across all samples**.                                          |
| `busco_db`  | BUSCO lineage (e.g. `diptera_odb10`). See [official webpage](https://busco.ezlab.org/list_of_lineages.html). |
| `rawLib`    | *(Optional)* Path to existing raw TE library in FASTA. Skips TE discovery tools when provided.           |

**3. Execute the pipeline**

```bash
nextflow run nextflow/main.nf --input samplesheet.tsv
```

| Flag            | Description                                                       |
|:---------------:|:-----------------------------------------------------------------:|
| `--input`       | Path to input samplesheet file (default: `samplesheet.tsv`)      |
| `--workdir`     | Path to directory for intermediate outputs (default: `./work`)    |
| `--threads`     | Number of threads to use (default: `4`)                           |
| `--mem_per_cpu` | Memory per thread (default: `2.GB`)                               |
| `--heliano`     | Run Heliano (default: `true`)                                     |
| `--hite`        | Run HiTE (default: `true`)                                        |
| `-stub-run`     | Nextflow built-in option for development/testing                  |

### Running the example test pipeline

The repository ships with a ready-to-use test samplesheet ([`samplesheet_test.tsv`](https://github.com/AdriTara/TEamo/blob/main/samplesheet_test.tsv)) containing two entries:

| Entry | Description |
|-------|-------------|
| `dev / N2` | *C. elegans* N2 genome subsample — very fast, good for verifying the installation |
| `dev / toy` | *D. melanogaster* genome with a pre-provided TE library — good for exploring the curation app without waiting for RepeatModeler2 |

To run the test pipeline:

```bash
conda activate TEamo
nextflow run nextflow/main.nf --input samplesheet_test.tsv --threads 4
```

Once the pipeline finishes, the processed data will be available in the `data/` directory, and you can open the app to start curation.

!!! tip
    For a quick smoke test, add `-stub-run` to execute stub blocks instead of the actual tools:
    ```bash
    nextflow run nextflow/main.nf --input samplesheet_test.tsv -stub-run
    ```

#### On HPC with SLURM

```bash
sbatch sbatch.sh nextflow run nextflow/main.nf -profile standard,slurm --input samplesheet.tsv
```

### Providing your own TE library

If you already have a raw TE library, add its path to the `rawLib` column in your samplesheet. All TE discovery modules (RM2, Heliano, HiTE) will be skipped and the supplied library will be used directly. The library must be in FASTA format and follow the RepeatModeler2 naming convention, e.g. `te_family#order/superfamily`. Unclassified TEs should be named `any_name#Unknown`.

---

## Using TE Discovery Tools from the App

If you prefer to run TE discovery interactively from the TEamo app (without Nextflow), follow these steps after starting the app:

1. **Upload a genome**: In the sidebar, navigate to the **TE discovery** section. Use the upload form to provide:
   - A genome FASTA file (`.fna`, `.fa`, `.fasta`, or gzip-compressed).
   - A species name and a strain identifier (letters, numbers, `_`, `-` only).
   - *(Optional)* A pre-existing raw TE library to skip TE discovery tools.

2. **Select tools**: A dialog will appear to configure the run:
   - **RepeatModeler2** is always run (mandatory).
   - **Heliano** (for helitron enrichment) is selected by default but can be deselected.
   - Set the number of CPU cores to use.

3. **Run**: Click **Run** to start. The app will show live log panels for both RepeatModeler2 and Heliano while they run in the background.

4. **Monitor progress**: The master table in the main panel updates automatically. Once the raw TE library (`*-rawLib.fa`) is ready, the status column will reflect the new state and the row will become available for curation.

The raw library files are stored under `data/<species>/<strain>/RM2_output/` and follow the naming convention:

| Tools selected        | Output filename           |
|-----------------------|---------------------------|
| RM2 only              | `RM2-rawLib.fa`           |
| RM2 + Heliano         | `RM2-Heliano-rawLib.fa`   |
| User-uploaded library | `User-rawLib.fa`          |

---

## Manual Curation Workflow

Once the Nextflow pipeline (or the in-app TE discovery tools) has produced a raw TE library and MCHelper automatic curation has been run, the TEamo app guides you through a structured manual curation workflow. Each step is documented in detail in the App Guide section.

