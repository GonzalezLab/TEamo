# Overview of the app

The TE discovery module ([Figure 1](#fig-app-workflow)A) allows the user to generate a raw library of repetitive elements by executing de novo TE discovery tools such as Repeatmodeler2 (RM2, Flynn et al., 2020), Heliano (Li et al., 2024) or HiTE (Hu et al., 2024). The TE curation module ([Figure 1](#fig-app-workflow)B) allows the user to perform curation of the raw library by executing the tools MCHelper (Orozco-Arias et al., 2024) and TE+Aid (Goubert et al., 2022). TE curation is a multi-step process that is described in the TE Curation guidelines. Briefly, it consists of a first automatic curation using MCHelper followed by two manual curation steps. The TE annotation module ([Figure 1](#fig-app-workflow)C) allows the user to perform TE annotation on the genome assembly by executing RepeatMasker  [](Smit & Hubley, 2017 & 2025) and OneCodeToFindThemAll (Bailly-Bechet et al., 2014). This module also includes an interactive genome browser with the genome assembly and the TE library as basal tracks, but more tracks can be added.

To learn the structural properties of TEs, and the decision making process of TE Curation, [see the TE Curation Guidelines](link_once_published)

<a id="fig-app-workflow"></a>

![](images/TEammo_Fig1_workflow_simplified.png)

***Figure 1**. Flow chart of the TEamo workflow. \*Currently, HiTE is not available via the app, and is only run when using the Nextflow pipeline.*


The app layout is a dashboard with 3 main parts ([Figure 2](#fig-app-layout)):

1. App header: it is a horizontal yellow/orange space that hosts the app name and a hamburger (three horizontal lines) menu button (Figure 2, A.1).  
2. On the left there is a sidebar with different app tabs. This sidebar allows you to navigate between the different app modules, and can be hidden by pressing the menu button (Figure 2, A. 1\)  
3. On the right there is the main body of the app, which displays the contents of the app.

<a id="fig-app-layout"></a>

![](images/TEammo_general-layout.png)

***Figure 2**. General layout of the TEamo app. A) App header with the app name and menu button. B) App sidebar. C) App body.*


## Description of toy datasets

TEamo includes two toy datasets by default:

1) ### Development/App testing dataset

A subset of the *C. elegans* N2 genome. This dataset is for troubleshooting purposes \- if this dataset fails to complete the pipeline then the app is not functioning correctly. ([Figure 1](#bookmark=id.3tos79myxck4)A-C):

* Run TE discovery tools. RM2+Heliano from the app. It is quite fast and generates a raw library of \~15 consensus.   
* Run MC tools, the curated library has 7 consensus (6 complete and 1 incomplete).  
* Run TE annotation and visualize TE in the genome browser.

2) ### Manual curation testing dataset

A toy dataset with the whole *D. melanogaster* genome and a raw library with manually selected consensus. This dataset is intended for users to quickly trial the MC process on a small set of real TE models:

* The raw library contains 37 consensus from RM2 and HiTE.   
* Once 1st MC pipeline is finished, it is reduced to 27 consensus (13 complete and 14 incomplete). This MCHelper run lasts a bit more (\~10 minutes, depending on the computational resources used). The 1st MC consists in curating the 13 complete models.  
  * If all complete are accepted, 3 of them have no 80 80 80 hit, so they are potentially new families. These 3 consensus are the ones inspected in the 2nd MC.  
* The incomplete library has 14 consensus and can be skipped. If curated, there are both good and bad models. There is even a nested model that has to be trimmed and so on.

3) ### Manual curation training dataset

A training dataset with partial raw libraries filtered to include only complete models. This dataset is intended for users to practice curation on larger sets of real TE models:
* A samplesheet (`samplesheet_training_libs.tsv`) is provided to run TE discovery. This is the recommended way to run these training libs. The pipeline will skip *de novo* library generation and process the pre-existing libraries with MCHelper. It will also download the genomes using accessions provided.
* Four training libraries are provided (`Training_libs`). All were generated with RepeatModeler2, and filtered to remove incomplete models according to the complete/incomplete criteria (`scripts/complete_incomplete.py`):
  * **Accession**: GCF_020631705.1, **species**: Daphnia magna, **taxa**: arthropoda, **models**: 48
  * **Accession**: GCF_000001215.4, **species**: Drosophila melanogaster, **taxa**: diptera, **models**: 85
  * **Accession**: GCF_000504015.1, **species**: Erythranthe guttata, **taxa**: embryophyta, **models**: 45
  * **Accession**: GCF_010015445.1, **species**: Perca fluviatilis, **taxa**: vertebrate, **models**: 263


# References
Bailly-Bechet, M., Haudry, A., & Lerat, E. (2014). “One code to find them all”: A perl tool to conveniently parse RepeatMasker output files. Mobile DNA, 5(1), 13. https://doi.org/10.1186/1759-8753-5-13 
Flynn, J. M., Hubley, R., Goubert, C., Rosen, J., Clark, A. G., Feschotte, C., & Smit, A. F. (2020). RepeatModeler2 for automated genomic discovery of transposable element families. Proceedings of the National Academy of Sciences, 117(17), 9451-9457. https://doi.org/10.1073/pnas.1921046117 
Goubert, C., Craig, R. J., Bilat, A. F., Peona, V., Vogan, A. A., & Protasio, A. V. (2022). A beginner’s guide to manual curation of transposable elements. Mobile DNA, 13(1), 7. https://doi.org/10.1186/s13100-021-00259-7 
Hu, K., Ni, P., Xu, M., Zou, Y., Chang, J., Gao, X., Li, Y., Ruan, J., Hu, B., & Wang, J. (2024). HiTE: A fast and accurate dynamic boundary adjustment approach for full-length transposable element detection and annotation. Nature Communications, 15(1), 5573. https://doi.org/10.1038/s41467-024-49912-8 
Li, Z., Gilbert, C., Peng, H., & Pollet, N. (2024). Discovery of numerous novel Helitron-like elements in eukaryote genomes using HELIANO. Nucleic Acids Research, 52(17), e79. https://doi.org/10.1093/nar/gkae679 
Orozco-Arias, S., Sierra, P., Durbin, R., & González, J. (2024). MCHelper automatically curates transposable element libraries across eukaryotic species. Genome Research, 34(12), 2256-2268. https://doi.org/10.1101/gr.278821.123 
Smit, A., & Hubley, R. (2025). RepeatMasker (Versión 4.1.8) [Perl]. https://github.com/Dfam-consortium/RepeatMasker (Obra original publicada en 2017) 
