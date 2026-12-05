# Toy datasets

TEamo includes two toy datasets that are added to the app by clicking
**Load toy data** in the sidebar. They appear in the master tables as the
species `dev` with the strains `dev` and `toy`.

## Example input files

The same files can be downloaded from the browser and uploaded through the
app (TE discovery tab, or the TE curation tab for a raw library) to test it with
your own hands:

| Dataset | App field | File | Download |
|---------|-----------|------|----------|
| _C. elegans_ N2 subset (`dev` – `dev`) | Genome file | `N2_subset3.fna.gz` (0.4 MB), in the root of the TEamo repository | [Download](https://github.com/GonzalezLab/TEamo/raw/main/N2_subset3.fna.gz) |
| _D. melanogaster_ (`dev` – `toy`) | Genome file | `Test_dir/fasta_input/Dmel_genome.fna.gz` (42 MB), in the MCHelper submodule | [Download](https://github.com/AdriTara/MCHelper/raw/f87321e07ebace90560c5f215d656b33929f79b5/Test_dir/fasta_input/Dmel_genome.fna.gz) |
| _D. melanogaster_ (`dev` – `toy`) | Raw lib file | `Test_dir/fasta_input/TE_lib_toy.fa` (37 consensus sequences), in the MCHelper submodule | [Download](https://github.com/AdriTara/MCHelper/raw/f87321e07ebace90560c5f215d656b33929f79b5/Test_dir/fasta_input/TE_lib_toy.fa) |

If you cloned TEamo with `--recurse-submodules`, the files are already in your
local copy at `N2_subset3.fna.gz` and `MCHelper/Test_dir/fasta_input/`.

## a) Development / app testing dataset (`dev` – `dev`)

A subset of the _Caenorhabditis elegans_ N2 genome
(`data/dev/dev/0_raw/assembly_for_TEamo.fasta`). It is meant for
troubleshooting: if this dataset fails to complete the pipeline, the app is not
working correctly. It is loaded without a raw library (progress
`No raw library`) and lets you test the whole workflow quickly:

- **TE discovery**: run RepeatModeler2 + Heliano from the app (requires the
  discovery module). It is fast and generates a raw library of ~15 consensus
  sequences.
- **TE curation**: run the MC steps. The curated library contains a handful of
  consensus sequences (most of them complete and one incomplete).
- **TE annotation**: run the annotation and browse the TEs in the genome browser
  (requires the annotation module).

## b) Manual curation testing dataset (`dev` – `toy`)

The whole _Drosophila melanogaster_ genome and a raw library with 37 manually
selected consensus sequences from RepeatModeler2 and HiTE (included in the
MCHelper test data). It is loaded with the progress `To curate` and is intended
to quickly trial the manual curation process on a small set of real TE models:

- After the **1st MC** pipeline (MCHelper takes ~10 minutes, depending on the
  computational resources), the library is reduced to about 27 consensus
  sequences: 13 complete and 14 incomplete. The 1st MC consists in curating the
  complete models.
- If all complete models are kept, 3 of them have no 80-80-80 hit, so they are
  potential new families: these are the ones inspected in the **2nd MC**.
- The incomplete library (14 consensus sequences) can be skipped in the
  **3rd MC**. If curated, it contains both good and bad models, including a
  nested model that has to be trimmed.

!!! note
    The exact numbers may change slightly between MCHelper versions.
