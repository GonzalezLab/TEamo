# Using TE Discovery Tools from the App

## Upload a genome

The transposable element annotation process starts with a genome assembly that has
to be uploaded to the app. To upload a genome assembly: 

1. In the sidebar, navigate to the **TE discovery** section.
2. There is a “Browse” button, upon click, a window will open allowing you to select the file to upload.
!!! info
      Compressed genomic FASTA are supported in gzip, bzip or zip.
3. There are two text input boxes that users must fill in (ideally with the species and the strain name).


![TE discovery](imgs/TEamo_Repeat-finder.png)

## Run TE discovery tools

Then, the table will show up the uploaded genome and a play button that, when clicked,
a dialog will appear to select the TE discovery tools and the number of CPU cores:

![Dialog shown to execute TE discovery tools](imgs/TEamo_Repeat-finder2.png)

When clicking on **Run**, the app will the selected tools in the background. The
user can use the app meanwhile (for instance, to add another genome or to curate
an assembly already present). When finished, the raw TE library appears in the
master table with the status `To curate`.




!!! info
      _De novo_ TE discovery involves tools with heavy computational requirements,
specially for large and/or complex genomes. It is advised to use the nextflow
pipeline for this long and automatic steps (see [how to run nextflow](../how_to/runNextflow.md)).
If you prefer to run TE discovery directly from the app, the input file is a genome
assembly that can be uploaded manually:




Output files are stored under `data/<species>/<strain>/RM2_output/` following the naming convention:

| Tools selected        | Output filename           |
|-----------------------|---------------------------|
| RM2 only              | `RM2-rawLib.fa`           |
| RM2 + Heliano         | `RM2-Heliano-rawLib.fa`   |
| User-uploaded library | `User-rawLib.fa`          |
