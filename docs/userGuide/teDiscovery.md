# Using TE Discovery Tools from the App

!!! info
    _De novo_ TE discovery involves tools with heavy computational requirements,
    specially for large and/or complex genomes. It is advised to use the nextflow
    pipeline for these long and automatic steps (see [how to run nextflow](../how_to/runNextflow.md)).
    If you prefer to run TE discovery directly from the app, the input file is a genome
    assembly that can be uploaded manually.

!!! note
    TE discovery is an optional module: install it with
    `bash configure.sh --discovery`. HiTE is only available through the
    Nextflow pipeline.

## Upload a genome

The transposable element annotation process starts with a genome assembly that has
to be uploaded to the app. To upload a genome assembly:

1. In the sidebar, navigate to the **TE discovery** section.
2. Click the **Browse** button and select the file to upload. Compressed genomic
   FASTA are supported in gzip, bzip or zip.
3. Fill in the two text input boxes (ideally with the species and the strain name)
   and click **Upload data**.

![TE discovery](imgs/TEamo_Repeat-finder.png)

!!! tip "Example files"
    To try the app without your own data, download one of the example genomes
    (and the example raw library) listed in
    [Toy datasets](../toyData.md#example-input-files).

!!! info
    TEamo creates a copy of the genome named
    `data/<species>/<strain>/0_raw/assembly_for_TEamo.fasta` with sanitized
    sequence headers (only alphanumeric characters, `_` and `-`) truncated to
    20 characters, as required by RepeatMasker.

## Run TE discovery tools

Then, the table will show up the uploaded genome with the progress `No raw library`
and a play button. When clicked, a dialog will appear to select the TE discovery
tools (RepeatModeler2 with default parameters, mandatory; Heliano, optional, for
Helitron identification) and the number of CPU cores:

![Dialog shown to execute TE discovery tools](imgs/TEamo_Repeat-finder2.png)

When clicking on **Run**, the app runs the selected tools in the background. The
user can use the app meanwhile (for instance, to add another genome or to curate
a library already present). When finished, the raw TE library appears in the
master table with the status `To curate`.

Output files are stored under `data/<species>/<strain>/RM2_output/` following the naming convention:

| Tools selected        | Output filename           |
|-----------------------|---------------------------|
| RM2 only              | `RM2-rawLib.fa`           |
| RM2 + Heliano         | `RM2-Heliano-rawLib.fa`   |
| User-uploaded library | `User-rawLib.fa`          |

Consensus sequences keep the names given by each tool: `rnd-*` / `ltr-*`
(RepeatModeler2, with LTR_retriever) and `HLE1_*` / `HLE2_*` (Heliano, tagged as
`#CLASSII/HELITRON`). These prefixes are used at the end of the curation to
identify and name the [new families](finalCurationHelp.md#finishing-the-curation-and-naming-new-families).
