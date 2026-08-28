
# TE curation

When de novo TE discovery finishes, the raw library will be created with a suffix \-rawLib.fa, where prefix contain information about the repeat finder tools being executed (for example, a raw consensus library for which RM2 and Heliano have been run will be named RM2-Heliano-rawLib.fa, if only RM2 has been run, the library will be named RM2-rawLib.fa).

Users must click on TE curation on the app sidebar\* and the landing page shown in [Figure 4](#fig-app-te_curation_module)A will be shown. The body of this app tab is divided into 4 tabs:

* Select data  
* 1st MC  
* 2nd MC  
* 3rd MC  
* Finish curation

## Select data

This page shows a table with available assemblies and their status/progress. In this manual example, the table shows the dev-dev assembly with “To curate” in the progress column. If the user has not uploaded any genome assembly, the landing page would be [Figure 4](#fig-app-te_curation_module)B.

When clicking on the play button of a given row/assembly, the app will automatically recognize the curation step in which that particular genome is and take you to the corresponding curation tab (e.g. 1st MC, if it is the first time you are curating the library. If the progress status is “To curate” , when clicking on the play button, the app takes you to the first curation step page shown in [Figure 5](#fig-app-te_curation_landing_page) (“1st MC” tab).

### Upload a raw TE library

Users can upload their own raw TE libraries and the corresponding genome assembly by using the two corresponding “Browse” buttons, giving a species and strain name in the text input and clicking on “Upload data”. The name of the input file is totally free, the app will process it and return a file named User-rawLib.fa and the progress will be automatically set to “To curate” ([Figure 4](#fig-app-te_curation_module)C).

<a id="fig-app-te_curation_module"></a>

![](images/TEammo-2_TE-curation_upload.png)

***Figure 4**: TE curation module A) Screenshot of the app when the TE discovery has successfully finished for the dev–dev genome assembly. B) Screenshot of the app when there are no genome assemblies nor raw TE libraries. C) Screenshot of the app when the TE discovery has successfully finished for the dev–dev genome assembly and the user uploads a raw TE library and genome for the *D. planitibia* species.*

## First manual curation (1st MC)

The page of this step is shown in [Figure 5](#fig-app-te_curation_landing_page), whose body  panel is divided in two sides:

1. Sidebar panel: on the left, with grey background. Includes a set of user inputs and buttons. Please note that default values are probably useful for most users:  
   1. **Instructions**: button that shows a help panel with instructions related to the curation step.  
   2. **Number of cores**: numeric input set by default to approx ⅙ of the computer capacity. It refers to the computational resources to perform the automatic curation.  
   3. **Busco library**: selectable input with the available BUSCO libraries, by default there is no BUSCO library, so users have to download the appropriate library or MCHelper execution will fail. See its [dedicated section](#add-a-busco-library) for more information.  
   4. **Add BUSCO library**: button to add a new busco library. See its [dedicated section](#add-a-busco-library) for more information.  
   5. **Database used for blast**: TE database file that will be used as reference by MCHelper. By default is the MCHelper database. A user-defined database can be used by placing a file named allDatabases.clustered\_rename.fa under the path (data/db/).  
   6. **% of max length SSR**: numeric input for `-s` parameter of MCHelper, maximum length covered by single repetitions (in percentage between 0-100) allowed for a TE not to be removed. Default=60.  
   7. **\# nucleotides (BEE)**: numeric input for `-e` parameter of MCHelper, number of nucleotides to extend each size of the element. Default=500.  
   8. **\# iterations**: numeric input for `-x` parameter in MCHelper, number of iterations to extend the elements. Default=16.  
   9. **Run pipeline**: button to execute MCHelper. Upon click, the app executes:  
      1. MCHelper in the fully automated module (parameters: \-r A \-a F). You can find more information about MCHelper parameters on the [official github repository](https://github.com/GonzalezLab/MCHelper). The output folder is data/\<species\>/\<strain\>/AutoCurated in which there will be the automatic curated library (curated\_sequences\_NR.fa).   
      2. Complete-incomplete script that classifies the models into complete models or incomplete models depending on the following structural criteria:  
1. Complete models of any type must not have a tandem repeat longer than a third of the model’s length  
2. Complete TIRs or MITEs must have TIRs  
3. Complete LTRs must have LTRs over 150 bp long and at least one ORF over 1800 bp  
4. Complete SINEs must be 150-500 bp long and have no tandem repeats longer than 10 bp  
5. Complete LINEs must be 3000-14000 bp long and have at least 1 ORF over 12000 bp  
6. Complete Helitrons must be over 5000 bp long and have at least 1 ORF over 4000 bp  
7. Complete DIRS must be 4000-12000 bp long and must have at least 1 ORF over 2000 bp, TIRs at least 4 bp long, and no tandem repeats longer than their TIRs or LTRs  
8. Complete Mavericks must be at least 12000 bp long and have at least 1 ORF over 1200 bp  
9. Any other TE classification are classed as Complete, including Cryptons, PLEs, and Unknown or Unclassified   
   3. TE+Aid using the module of MCHelper and get flanking regions of the consensus full length copies for multiple sequence alignment (MSA). All these files are located in  data/\<species\>/\<strain\>/AutoCurated/MI\_MCH.  
   10. **Restart pipeline**: button to remove the automatic curation performed by MCHelper and the curation done by the user. This assembly will return to the “To start” status.   
   11. **Restart MC**: button to restart manual curation. This button removes the manual curation done and re-sets curation status to 0\.  
2. Main panel (on the right): It contains an interactive plot showing the composition of the different libraries (how many consensus sequences belong to each TE classification).

<a id="fig-app-te_curation_landing_page"></a>

![](images/TEammo-2_TE-curation_1stMC.png)

***Figure 5**: Landing page for the first manual curation step.*

#### Add a BUSCO library

The user must select the BUSCO library closest to the species under analysis (e.g: diptera for *Drosophila* species). Official BUSCO libraries could be added directly from the app by clicking on the  “Add BUSCO library” button, which opens a dialog panel as shown in [Figure 6](#fig-app-te_curation_busco)A. The app connects to the official download BUSCO database through the command line interface and lists the available BUSCO libraries in a dropdown menu. Once selected the BUSCO library to download, users have to press “Download BUSCO library” and the app takes care of the processing (download, extract, rename and place it in the correct place) ([Figure 6](#fig-app-te_curation_busco)B) and make it selectable in the main page ([Figure 6](#fig-app-te_curation_busco)C).

Users might add “personal/self-made” BUSCO libraries by adding the ALL.hmm file to the data/BUSCO\_libs folder  data/BUSCO\_libs/user-selected-file\_ALL.hmm. 

<a id="fig-app-te_curation_busco"></a>

![](images/TEammo_Fig6_BUSCO-lib.png)

***Figure 6**: Add BUSCO library. A) Screenshot of the dialog panel when clicking on “Add BUSCO library”. B) Screenshot of the dialog panel when clicking on “Download BUSCO library”. C) Screenshot of the MC sidebar panel with the recently downloaded BUSCO library selected.*

### Manual Inspection

When the pipeline is finished , the app shows/loads the Manual Inspection panel ([Figure 7](#fig-app-te_mi_panel)) at the bottom. This panel is divided in two subpanels and includes: 

**On the left** there is a sidebar panel with grey background, in which it is shown:

- **TE library under inspection** (it might shown tmp\_\*, which is just a temporal library created to store the manual inspection progress).

- **Select sequence to inspect:** a dropdown menu to select the consensus whose structure will be shown.

- **Trim left and Trim right:** Two numeric inputs labelled as left and right trim. These numeric inputs should be modified to do trimming of the consensus sequence, and they can be modified manually or by interacting with any of the TE+Aid plots, selecting the range with the mouse.

- **Trim seq**: when pressed, a new (sub-)sequence is generated and TE-structure plots and information are recalculated. This process could take a while depending on TE complexity (e.g. length, coding regions, structure)

- **Wait for trimming**: it is a checkbox to control the behaviour of the app while trimming. If checked (default), upon clicking on “Trim seq” the app gets temporarily blocked during the trimming process: a new (sub-)sequence is generated and TE-structure plots and information must be recalculated. If unchecked, this process is sent to the background and the user can continue analyzing the library without having to wait, the consensus sequence will be moved to the last position of the dropdown menu to analyze.

- **Undo trimming**: it is a button to undo sequence trimming

- **TE classification**, a dropdown menu showing the current TE classification. It can be modified by the user and the selected classification will be updated on clicking on the “Save seq” button.

- **Save seq**: when pressed, the consensus sequence will be classified according to the TE classification menu and the trimming status (trimmed if a trimming is present and as-is if there is no trimming). In this first manual inspection, the app sends consensus sequence to data/\<species\>/\<strain\>/MCH\_output/KeptModels/curated\_kept\_models.fa 

- **Discard seq**: when pressed, this consensus sequence will be discarded from the library and thus no longer included in the next modules.

- **Show extended MSA:** a checkbox option to show/load the MSA plot including the consensus and the 10 longest full length copies with the flanks extended by 50 bp each side. Upon selecting this checkbox, the MSA plot will be shown on the top part of the panel, hence displacing content to the bottom ([Figure 7](#fig-app-te_mi_panel)A). Note that the top sequence is always the consensus itself and will miss the flanking regions. This is an interactive plot that allows users to zoom in. When zoomed in up to 100bp, the nucleotide bases will be shown. Users can navigate through the MSA by pressing shift and dragging on the plot.

- **TE coding table**: a table of coding domains with its significance e-value given by MCHelper.

- **TE structure table**: a table of TE structure showing terminal repeats, their lengths and the coding domains according to MCHelper.

**On the right** panel there are four different TE structure plots generated by TE+Aid ([Figure 7](#fig-app-te_mi_panel)C). Please refer to the [official github repo](https://github.com/clemgoub/TE-Aid) for further information.

1) **Copy divergence to the consensus**, top-left plot: genomic hits (horizontal lines) are represented to the query (TE consensus), the y axis represent the blastn divergence.  
2) **TE genomic coverage**, top-right plot: pileup of the genomic hits relative to position along the query (TE consensus).  
3) **TE consensus self-dotplot**, bottom-left plot.  
4) **TE structure and protein hits**, bottom-right plot. Includes putative ORFs searched with emboss getorf and the peptides are queried against a TE protein database distributed with RepeatMasker.


<a id="fig-app-te_mi_panel"></a>

![](images/TEammo_Fig7_MI-panel.png)

***Figure 7**: Manual Curation section. A) Panel view when showing MSA plot. B) Sidebar for user instructions and interaction. C) Panel view for TE+Aid plots.*

Please note that TEamo may display complementary information, particularly for the TE structure and protein hits. MCHelper (left panel) obtains coding information with a multilayered approach: 

* hmmscan against “Pfam35.0.hmm” to detect TE protein domains in ORFs  
* blastx against “Dfam\_3.7\_curatedonly\_aa.fasta” to look for curated TE proteins  
* tblastx against “Dfam\_3.7\_curatedonly.fa” to look for match between translation of the consensus and the Dfam consensus,

while TE+Aid (right panel) obtains ORFs longer than 400bp by executing getorf from emboss package and a blastp against “RepeatPeps.lib” database from Dfam. 

## Second manual curation (2nd MC)

The layout is a simplified version of [Figure 5](#fig-app-te_curation_landing_page). Briefly, upon clicking on the “Run pipeline” button, the app automatically checks the homology of the TE consensus sequences classified as complete by the script and kept in the 1st MC against the TE database, following the 80-80-80 rule. The output is separated into two files:

* complete\_kept\_808080.fa, the library of consensus sequences with homology.  
* complete\_kept\_non808080.fa, the library of consensus sequences without homology (potential new TE consensus). These sequences are manually inspected ([Figure 7](#fig-app-te_mi_panel)) to recover new TE consensus. 

### Manual Inspection

Its panel is the same as [Figure 7](#fig-app-te_mi_panel). In this step, only the curated\_kept\_non808080.fa are manually inspected.

## Third manual curation (3rd MC)

The layout is a simplified version of [Figure 5](#fig-app-te_curation_landing_page). Briefly, upon clicking on the “Run pipeline” button, the app automatically checks the homology of the TE consensus sequences classified as incomplete by the script against the TE database, following the 80-80-80 rule. The output is separated into two files:

* incomplete\_808080.fa, the library of consensus sequences with homology.  
* incomplete\_non808080.fa, the library of consensus sequences without homology (potential new TE consensus). These sequences are manually inspected ([Figure 7](#fig-app-te_mi_panel)) to recover new TE consensus. 

### Skip Manual Inspection

In the manual curation panel there is an extra button (“**Skip step”)**, which allows the user to skip the manual inspection of the incomplete models. Upon click, the app recovers the TE consensus with an 80 80 80 hit on the TE database and adds it to the final TE library. Thus, the models without an 80 80 80 hit are directly discarded and no manual inspection is required.

### Manual Inspection

If the user presses the “**Run pipeline**” button, the app executes the pipeline for the incomplete models and shows the manual inspection panel ([Figure 7](#fig-app-te_mi_panel)). In this step, only the incomplete\_non808080.fa are manually inspected.

## Finalize curation

The layout is a simplified version of [Figure 5](#fig-app-te_curation_landing_page) with the extra button “**Finish curation**”, users can select the computational resources for the process and, upon clicking on “**Run pipeline**” the app joins:

1) The complete TE models with 80 80 80 homology.  
2) The recovered/new TE models from the 2nd MC step  
3) The incomplete TE models with 80 80 80 homology  
4) (If not skipped) The recovered/new TE models from the 3rd MC

and then:

1. Renames sequences with duplicated IDs.  
2. Run CD-HIT to remove redundancy, generating the file data/\<species\>/\<strain\>/FinalLib/final\_curated\_NR.fa.  
3. Run TE+Aid through MCHelper wrapper and get flanking regions of the consensus full length copies (identity \> 90%) for multiple sequence alignment (MSA) of the final consensus sequences. All these files are located in  data/\<species\>/\<strain\>/FinalLib/MI\_MCH.

### Manual Inspection

The goal of this manual inspection is to do a final check regarding TE classification and remove models that might have been included by mistake. The layout is similar to [Figure 7](#fig-app-te_mi_panel), with two extra buttons in the sidebar panel:

1. **Previous seq and Next seq**: used to easily navigate through the consensus sequences of the final library.

2. **Re-classify**: this button will just change the TE classification (e.g. a TE without enough evidence to say it is a GYPSY but that the family assigned is a GYPSY).

The button “Finish curation” is only enabled when the pipeline has been executed (independently if the user has done a final check or not). Upon pressing, the app opens a dialog panel ([Figure 8](#fig-app-te_mi_finish_curation)A) with:

1. Lib ID 1: text input to assign the first term of the sequence ID to the new consensus, e.g. the species name.  
   2. Lib ID 2: text input to assign the second term of the sequence ID, e.g. the strain name.  
   3. Cancel: button to close the dialog without finishing the curation.  
   4. Finish: button to finish curation. Upon pressing, the new TE consensus included in the TE curated library are given new sequence IDs following this convention: \<Lib ID 1\>\_\<Lib ID 2\>--newFamily\#CLASSIFICATION. 

It generates 2 files for easy traceback:

- data/\<species\>/\<strain\>/MCH\_output/\<species\>\_\<strain\>\_curated-TE-library.fa, which is the curated TE library with the human friendly sequence IDs.

- data/\<species\>/\<strain\>/MCH\_output/FinalLib/\<species\>\_\<strain\>\_TE-names-relation.tsv, which is a table with the equivalence between the new sequence IDs and the original sequence IDs.

<a id="fig-app-te_mi_finish_curation"></a>

![](images/TEammo_Fig8_Finish-curation.png)

***Figure 8**: Finish curation section. A) Dialog panel with two text inputs to assign a sequence ID to new consensus. B) Message being shown while “Finalize curation” is being processed. C) TE curation select data page with a finished TE curation.*

Once the TE curation has been finished, the app takes you to the Select data tab to start the curation of the next genome assembly. The “Progress” column of the curated assembly is set to “Curation complete” ([Figure 8](#fig-app-te_mi_finish_curation)C).
