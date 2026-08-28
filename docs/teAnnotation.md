# TE annotation

When TE curation is finished, curators can use the TE annotation module present in the app sidebar. Its layout includes two tabs:

* Select data: layout is shown in [Figure 9](#fig-app-annotation-layout)A and includes a table with genome assemblies for which TE curation has been finished. Upon clicking on the play button, the app moves to the “Annotation Pipeline” tab.  
* Annotation Pipeline: layout is shown in [Figure 9](#fig-app-annotation-layout)B and is a sidebar layout. In the sidebar, the user can modify the annotation parameters. The main panel shows the genome browser when the annotation pipeline finishes ([Figure 9](#fig-app-annotation-layout)C). Users can navigate through the genome browser as they do in a normal JBrowse2. Selectable parameters include:  
  * Search engine: selectable dropdown menu to select the engine used in the RepeatMasker run. Defaults to rmblast.  
  * Number of cores: numeric input to select the computational resources. Defaults to ⅙ of the maximum computational resources of the computer.  
  * Curator ID: text input to identify the curator. This will be included in the source column of the resulting GFF3.  
  * Run annotation: button to process RepeatMasker and OneCodeToFindThemAll.  
  * Reset: button to undo annotation.

The result of this pipeline is an annotation file in GFF3 format, that is present in data/\<species\>/\<strain\>/Annotation/OCTFTA/element\_sorted.gff. 

<a id="fig-app-annotation-layout"></a>

![](images/Teammo_Fig9_Annotation-layout.png)

***Figure 9**. TE annotation module sections. A) Select data shows a table with the status of the different genome assemblies available. B) Section to run annotation pipeline for a selected genome assembly. C) Genome browser shown once annotation pipeline is finished.*

