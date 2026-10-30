When de novo TE discovery finishes, the raw library will be created with a suffix
`-rawLib.fa`, where prefix contain information about the repeat finder tools being
executed (for example, a raw consensus library for which RM2 and Heliano have been
run will be named RM2-Heliano-rawLib.fa, if only RM2 has been run, the library will
be named RM2-rawLib.fa).

Users must click on **TE curation** on the app sidebar and the body is divided
into 4 tabs:

![Here goes a GIF uploading data and selecting an assembly to curate]()

| Select data | 1st MC | 2nd MC | 3rd MC | Finish curation |
| ----------- | ---- | ----| ---- | ---- |

## Upload data

Users can upload their own raw TE libraries and the corresponding genome assembly
by using the two corresponding **Browse** buttons, giving a species and strain name
in the text input and clicking on **Upload data**. The name of the input file is
totally free, the app will process it and return a file named `User-rawLib.fa`
and the progress will be automatically set to **To curate**.


## Select data

This page shows a table with available assemblies and their progress status.
In the guide's example, the table shows the `dev-dev` assembly with **To curate**
in the progress column. 

!!! info
      If the user has not uploaded any genome assembly, a message is shown. 

When clicking on the play button of a given row/assembly, the app will automatically
recognize the curation step in which that particular genome is and take you to the
corresponding curation tab.

If the progress status is “To curate” , when clicking on the play button, the app
takes you to the first curation step page (“1st MC” tab).

Every curation step (1st, 2nd and 3rd) is divided into 2 sequential steps:
[Automatic curation](pipelineHelp.md) and a [Manual inspection](manualInspectionHelp.md),
each one doing a small different pipeline.

