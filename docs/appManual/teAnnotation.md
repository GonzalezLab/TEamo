
# Running Annotation

After completing curation and generating a final curated TE library:

1. Open the **Annotation** tab in the sidebar.
2. Verify the selected assembly and curated library.
3. Click **Run Annotation**. RepeatMasker and OneCodeToFindThemAll will run in sequence.
4. View results in the embedded JBrowse2 genome browser.

Outputs are stored in `data/<species>/<strain>/Annotation/`.


## Annotation Pipeline

### Overview

The Annotation module allows you to annotate transposable elements (TEs) in your genome assembly using:

1. **RepeatMasker** - Screens DNA sequences for interspersed repeats and low complexity DNA sequences
2. **OneCodeToFindThemAll** - Identifies and annotates complete TE structures in the genome

The results are visualized in an interactive genome browser (JBrowse2 via JBrowseR) that displays the annotated TE features.

### Requirements

Before running the annotation pipeline, you must:

- Have completed the **entire curation process** in MCHelper
- Ensure curation status is **"finished"** (final library has been created)
- Have selected an assembly and curated library

### Running Annotation

1. **Select Assembly and Library**: Navigate to the MCHelper section and select your finished curation by clicking the "Run" button on the row with your assembly.

2. **Open Annotation Tab**: Click on the "Annotation" menu item in the sidebar.

3. **Verify Selection**: Check that the correct assembly and library are displayed in the sidebar panel.

4. **Set Parameters**: 
   - Adjust the number of CPU cores if needed (default is half of available cores)

5. **Run Annotation**: Click the "Run Annotation" button to start the pipeline.
   - RepeatMasker will run first to identify repeat regions
   - OneCodeToFindThemAll will then analyze the results to identify complete TE structures

6. **View Results**: Once annotation is complete, the genome browser will display your annotated TEs.

### Outputs

Annotation results are stored in `data/<species>/<strain>/Annotation/`:
- **RepeatMasker outputs** in `RM/` subdirectory:
  - `*.out` - RepeatMasker output file
  - `repeatmasker.log` - RepeatMasker execution log
- **OneCodeToFindThemAll outputs** in `OCTFTA/` subdirectory:
  - `element_sorted.gff` - Final GFF annotation file
  - `octfta.log` - OneCodeToFindThemAll execution log
  - `RM-clean.out` - Cleaned RepeatMasker output
  - `octfta_dict.txt` - LTR dictionary file

### Genome Browser

The embedded JBrowse2 genome browser allows you to:
- Browse the genome and view annotated TE features
- Zoom in/out to examine specific regions
- View detailed information about individual TE elements
- Navigate between chromosomes/contigs
- Export annotations for downstream analysis

The browser displays two default tracks:
1. **Reference Sequence Track**: The genome assembly sequence
2. **TE Annotation Track**: TE features identified by OneCodeToFindThemAll

**Note**: The genome browser requires the JBrowseR package and a FASTA index (.fai) file. If the index doesn't exist, the system will attempt to create it automatically using the Rsamtools package.

### Reset

Click the "Reset" button to clear annotation results and start fresh. This will delete all annotation output files.

### Troubleshooting

**"Curation Not Finished" error**: Complete the curation process in MCHelper's "Final library" tab and click the "Finish curation" button.

**"No Assembly Selected" error**: Go to the MCHelper section and click "Run" on a completed curation row.

**Annotation fails**: Check the log files in the Annotation output directory for error messages.

**Genome browser not loading**: 
- Ensure JBrowseR package is installed: `install.packages('JBrowseR')`
- Check that the genome FASTA file has an index (.fai). If not, install Rsamtools: `BiocManager::install('Rsamtools')`
- Verify that annotation output files exist:
  - RepeatMasker .out file in `data/<species>/<strain>/Annotation/RM/`
  - `element_sorted.gff` file in `data/<species>/<strain>/Annotation/OCTFTA/`

### Notes

- Annotation can take significant time depending on genome size and available CPU cores
- Ensure sufficient disk space for annotation outputs
- RepeatMasker and OneCodeToFindThemAll must be installed and available in the system PATH
- The genome browser automatically checks for required annotation outputs before loading
- FASTA indexing is required for genome visualization - the system attempts to create it automatically if missing
