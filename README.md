# TEammo

Test for gh-pages

TEammo: the final toolkit for genome-wide transposable element annotation

## Key Features

- **De novo TE library generation**: Generate TE libraries using RepeatModeler2 (mandatory) and optional Heliano for helitron enrichment
- **Automated curation**: MCHelper-based curation pipeline for high-quality TE libraries
- **Manual inspection**: Fine-grained control over TE classification and curation
- **Extensible naming**: Clear, standardized naming for raw TE libraries reflecting tool combinations

# Installation instructions

## Windows

TEammo was originally developed in a linux system, as it is thought to be executed 
in servers or workstations with relatively high capacities. The app is a shiny app written in R,
so potentially it can be executed from an R installation in Windows with conda. However,
some dependencies like bedtools do not work on windows, so it will fail.

Nevertheless, it can be executed within the Windows Subsystem for Linux (WSL). You might want
to install it following [official instructions](https://learn.microsoft.com/en-us/windows/wsl/install).
We have recorded a [how to video](https://saco.csic.es/s/z8pxSyys4we6658) to help with windows installation.

Once in the WSL, you might proceed with the [Linux instructions](#Linux-inst)

## Linux

TEammo has dependencies on external programs (TE-Aid, MCHelper and HELIANO), and they should be added to work properly.

0. Pre-requistes: install any [anaconda](https://anaconda.org/channels/anaconda/packages/conda/overview) flavour. We encourage to install miniforge3, but any conda or miniconda should work, and also mamba flavours could work (not tested).

1. Clone the repository with the submodules

```
git clone --recurse-submodules git@github.com:AdriTara/TEammo.git 
```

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

## Running the App

The recommended way to start TEammo is with the provided startup script, which launches both the Shiny backend and the Node proxy server:

```bash
cd TEammo
conda activate TEammo
bash run_app.sh
```

Once the app is running, open a browser and navigate to `http://localhost:3001` (or `http://<server-IP>:3001` for remote installations).

To run directly with R (without the Node proxy):

```bash
Rscript TEammo_app.R
```

### Running with credentials (demo mode)

To enable the login gate, pass a credentials file:

```bash
bash run_app.sh --credentials credentials.tsv
```

Credentials are stored in a tab-separated file. The `password` column must contain a SHA-256 hash:

```
username	password
demo2a97516c354b68848cdbd8f54a226a0a55b21ed138e207ad6c5cbb9c00aa5aea
```

Generate a hash with `echo -n "yourpassword" | sha256sum` or in R with `digest::digest("yourpassword", algo = "sha256", serialize = FALSE)`.

> **Warning:** Replace the default credentials before sharing a demo instance. The repository ships with a default `demo`/`demo` account.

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
| `accession` | NCBI accession code. Used to download via NCBI datasets.                   |
| `species` | Sample name used in outputs. Allowed characters: letters, numbers, `_`, `.`.                 |
| `strain` | Secondary identifier. Must be **unique across all samples**.                   |
| `busco_db` | BUSCO lineage (e.g. `diptera_odb10`). See [official webpage](https://busco.ezlab.org/list_of_lineages.html) or execute `busco --list-datasets` for a more updated list.            |
| `rawLib` | *(Optional)* Path to existing raw TE library in FASTA. If provided, Repeat finders (RM2, Heliano, HiTE) are skipped.                   |

3. Execute `nextflow run main.nf`. Note that the first run might take a while, specially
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
| `dev / toy` | *D. melanogaster* genome with a pre-provided TE library — skips repeat finders, good for exploring the curation app |

Run the test pipeline with:

```bash
conda activate TEammo
nextflow run main.nf --input samplesheet_test.tsv --threads 4
```

For a quick smoke test without running actual tools:

```bash
nextflow run main.nf --input samplesheet_test.tsv -stub-run
```

#### On HPC with SLURM

**Warning:** this needs to be tested, I have not tried

```
sbatch sbatch.sh nextflow run main.nf -profile standard,slurm
```

## Using RepeatFinder Tools from the App

If you prefer to run repeat finding interactively (without Nextflow):

1. In the sidebar, navigate to the **Repeat Finder** section.
2. Upload a genome FASTA file, enter a species name and strain identifier.
   Optionally upload a pre-existing raw TE library to skip repeat finding.
3. A dialog will appear to select tools:
   - **RepeatModeler2** (always run, mandatory)
   - **Heliano** for helitron enrichment (selected by default, optional)
   - Set the number of CPU cores.
4. Click **Run**. Live log panels show progress for both tools.
5. Once finished, the raw TE library appears in the master table and the row becomes available for curation.

Output files are stored under `data/<species>/<strain>/RM2_output/` following the naming convention:

| Tools selected        | Output filename           |
|-----------------------|---------------------------|
| RM2 only              | `RM2-rawLib.fa`           |
| RM2 + Heliano         | `RM2-Heliano-rawLib.fa`   |
| User-uploaded library | `User-rawLib.fa`          |

## Manual Curation Workflow

Once RepeatFinder tools have run and MCHelper automatic curation is complete, the app guides you through a structured manual curation pipeline:

1. **Automatic Curation** — MCHelper automated mode + first manual inspection (trim and validate TE models).
2. **Complete Models** — Assign complete TE models to families (80-80-80 rule); inspect borderline sequences.
3. **Standby Library** — Automated recovery using a permissive 70-70-70 BLASTn and cross_match validation.
4. **Incomplete Models** — Recover solo LTRs, MITEs, Mavericks, and other atypical TEs.
5. **Final Library** — Unify, remove redundancy with CD-HIT, final manual check, and name new families.

See the [online documentation](https://adriTara.github.io/TEammo/) for detailed guidance on each step.

## Running Annotation

After completing curation and generating a final curated TE library:

1. In the MCHelper section, click **Run** on the row with status *finished*.
2. Open the **Annotation** tab in the sidebar.
3. Verify the selected assembly and curated library.
4. Click **Run Annotation**. RepeatMasker and OneCodeToFindThemAll will run in sequence.
5. View results in the embedded JBrowse2 genome browser.

Outputs are stored in `data/<species>/<strain>/Annotation/`.

## Login Page

TEammo includes a login page to facilitate secure demo sharing. Users must authenticate before accessing any functionality.

Credentials are stored in a `credentials.tsv` file in the project root directory. A sample file with a demo account is included in the repository. **Replace or update this file with your own credentials before sharing a demo instance.**

## Developer Mode

TEammo includes a developer mode that enables additional destructive operations for advanced users and development purposes.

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
Rscript TEammo_app.R
```

By default, developer mode is disabled (DEV_MODE is unset or not equal to 'true').

### Technical Notes

- [MSA Curation Evaluation: MCHelper vs Goubert et al.](docs/technical_notes/msa_curation_vs_goubert.md)

# Known bugs


# Citation

