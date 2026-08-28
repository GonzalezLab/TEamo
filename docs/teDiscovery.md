# TE discovery

The transposable element annotation process starts with a genome assembly that has to be uploaded to the app. In the app sidebar ([Figure 2](#fig-app-layout)B) there is a tab called “TE discovery”, when clicked, it takes you to the screen shown in [Figure 3](#fig-app-te_discovery)A.
**Note** that these instructions are for running the TE discovery within the app. Alternatively, we provide a scalable Nextflow pipeline that performs TE discovery, which is recommended for large genomes or large projects with many genomes ([See Nextflow Pipeline](index.md#nextflow-pipeline)).

<a id="fig-app-layout"></a>

![](images/TEammo_general-layout.png)

***Figure 2**. General layout of the TEamo app. A) App header with the app name and menu button. B) App sidebar. C) App body.*


<a id="fig-app-te_discovery"></a>

![](images/TEammo-1_Repeat-finder.png)

***Figure 3**. TE discovery module. A) Empty TE discovery app section. B) TE discovery section with a genome assembly uploaded. C) Dialog panel with user input to run de novo TE discovery tools.*


## Upload a genome assembly

From the tab shown in [Figure 3](#fig-app-te_discovery)A, there is a “Browse” button, upon click, a window will open allowing you to select the file\* to upload. There are two text input boxes that users **must** fill in (ideally with the species and the strain name).

Then you can click on the “Upload data” button, and the table will show an additional row with your just added assembly with an action button and progress column saying “No repeat lib” ([Figure 3](#fig-app-te_discovery)B).

\*The genome assembly file might be compressed with gzip, bzip or zip. The app takes care of the processing and creates a copy called assembly\_for\_TEamo.fasta with the sequence headers sanitized (only alphanumeric characters and “\_”) and chopped to a maximum of 20 characters (as required by RepeatMasker).

## Execute de novo TE discovery tools

Clicking the play button opens a dialog panel ([Figure 3](#fig-app-te_discovery)C) that contains:

* a numeric input where users can select the number of cores for the process.  
* a checkbox group to select the tools for de novo TE discovery. At present, it includes RepeatModeler2 with default parameters (mandatory) and Heliano (optional, for helitron identification).   
* “Run” button, the app will execute the tools and show a spinner indicating RM2 is running.  
* “Cancel” button to close the dialog without running the tools.
* **Note**. Currently, HiTE is not available via the app, and is only run when using the Nextflow pipeline.

Output files are stored under `data/<species>/<strain>/RM2_output/` following the naming convention:

| Tools selected        | Output filename           |
|-----------------------|---------------------------|
| RM2 only              | `RM2-rawLib.fa`           |
| RM2 + Heliano         | `RM2-Heliano-rawLib.fa`   |
| User-uploaded library | `User-rawLib.fa`          |
