# TEammo

**TEammo** is the final toolkit for genome-wide transposable element (TE) annotation.

## Key Features

- **De novo TE library generation**: Generate TE libraries using RepeatModeler2 (mandatory) and optional Heliano for helitron enrichment
- **Automated curation**: MCHelper-based curation pipeline for high-quality TE libraries
- **Manual inspection**: Fine-grained control over TE classification and curation
- **Extensible naming**: Clear, standardized naming for raw TE libraries reflecting tool combinations

---

## Installation

### Windows

TEammo was originally developed on Linux, as it is intended to be executed on servers or workstations with relatively high capacities. The app is a Shiny app written in R, so potentially it can be executed from an R installation on Windows with conda. However, some dependencies like bedtools do not work on Windows, so it will fail.

Nevertheless, it can be executed within the Windows Subsystem for Linux (WSL). You might want to install it following [official instructions](https://learn.microsoft.com/en-us/windows/wsl/install). We have recorded a [how to video](https://saco.csic.es/s/z8pxSyys4we6658) to help with Windows installation.

Once in the WSL, proceed with the [Linux instructions](#linux).

### Linux

TEammo has dependencies on external programs (TE-Aid, MCHelper and HELIANO), and they should be added to work properly.

**0. Prerequisites:** Install any [anaconda](https://anaconda.org/channels/anaconda/packages/conda/overview) flavour. We encourage installing miniforge3, but any conda or miniconda should work.

**1. Clone the repository with the submodules**

```bash
git clone --recurse-submodules git@github.com:AdriTara/TEammo.git
```

**2. Create conda environment for TEammo**

```bash
cd TEammo
conda env create -f TEammo.yml
conda activate TEammo
```

**3. Install Heliano**

```bash
cd heliano && bash configure.sh
```

**4. Run the app for the first time**

```bash
cd ..
Rscript TEammo_app.R
```

Once the app is running, the terminal will display: `Listening on http://0.0.0.0:3001`.  
Open a browser and navigate to `<server IP>:3001` (e.g. `http://localhost:3001` for a local installation).

---

## Nextflow Pipeline

We provide a [nextflow](https://www.nextflow.io/) pipeline to run **in batch** the automatic steps (RepeatModeler2, Heliano, MCHelper automatic) needed for manual curation using the app.

The pipeline can:

- Connect to NCBI and download a genome assembly by providing the accession number.
- Process local genome assemblies by providing the path.
- Run on local systems and SLURM HPC systems.

### Usage

**1. Activate conda environment**

```bash
conda activate TEammo
```

**2. Create a `samplesheet.tsv` input file**

| Column      | Description                                                                                           |
|-------------|-------------------------------------------------------------------------------------------------------|
| `fasta`     | Path to genome FASTA file.                                                                            |
| `accession` | NCBI accession code. Used to download via NCBI datasets.                                              |
| `species`   | Sample name used in outputs. Allowed characters: letters, numbers, `_`, `.`.                          |
| `strain`    | Secondary identifier. Must be **unique across all samples**.                                          |
| `busco_db`  | BUSCO lineage (e.g. `diptera_odb10`). See [official webpage](https://busco.ezlab.org/list_of_lineages.html). |
| `rawLib`    | *(Optional)* Path to existing raw TE library in FASTA. Skips repeat finders when provided.           |

Example:

```
fasta	accession	species	strain	busco_db	rawLib
N2_subset3.fna.gz	NA	dev	N2	nematoda_odb10	NA
```

**3. Execute the pipeline**

```bash
nextflow run main.nf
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

#### On HPC with SLURM

```bash
sbatch sbatch.sh nextflow run main.nf -profile standard,slurm
```

---

## Login & Credentials

TEammo includes a login page. Credentials are stored in `credentials.tsv` in the project root.

```
username	password
demo	2a97516c354b68848cdbd8f54a226a0a55b21ed138e207ad6c5cbb9c00aa5aea
```

Generate a SHA-256 password hash in R:

```r
digest::digest("yourpassword", algo = "sha256", serialize = FALSE)
```

Or with the shell:

```bash
echo -n "yourpassword" | sha256sum
```

!!! warning
    Replace the default credentials before sharing a demo instance.

---

## Developer Mode

Set the environment variable `DEV_MODE=true` to enable destructive operations (e.g. permanent sample deletion). Disabled by default.

```bash
export DEV_MODE=true
Rscript TEammo_app.R
```

---

## Citation

*(Coming soon)*
