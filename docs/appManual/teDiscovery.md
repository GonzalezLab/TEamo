# Using TE Discovery Tools from the App

_De novo_ TE discovery involves tools with heavy computational requirements,
specially for large and/or complex genomes. It is advised to use the nextflow
pipeline for this long and automatic steps (see [how to run nextflow](../how_to/runNextflow.md)).
If you prefer to run TE discovery directly from the app, the input file is a genome
assembly that can be uploaded manually:

1. In the sidebar, navigate to the **TE discovery** section.
2. Upload a genome FASTA file, enter a species and strain identifiers.

!!! info
      Compressed genomic FASTA are supported in gzip, bzip or zip.

Then, the table will show up the uploaded genome and a play button that, when clicked,
a dialog will appear to select the TE discovery tools and the number of CPU cores:

![Dialog shown to execute TE discovery tools](imgs/teDiscovery_dialog.png)

When clicking on **Run**, the app will the selected tools in the background. The
user can use the app meanwhile (for instance, to add another genome or to curate
an assembly already present). When finished, the raw TE library appears in the
master table with the status `To curate`.

Output files are stored under `data/<species>/<strain>/RM2_output/` following the naming convention:

| Tools selected        | Output filename           |
|-----------------------|---------------------------|
| RM2 only              | `RM2-rawLib.fa`           |
| RM2 + Heliano         | `RM2-Heliano-rawLib.fa`   |
| User-uploaded library | `User-rawLib.fa`          |
