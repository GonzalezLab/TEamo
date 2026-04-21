

# Using RepeatFinder Tools from the App

If you prefer to run repeat finding directly from the app (without Nextflow):

1. In the sidebar, navigate to the **Repeat Finder** section.
2. Upload a genome FASTA file, enter a species name and strain identifier.
3. A dialog will appear to select tools:
   - **RepeatModeler2** (always run, mandatory)
   - **Heliano** for helitron enrichment (selected by default, optional)
   - Set the number of CPU cores.
4. Click **Run**. 
5. Once finished, the raw TE library appears in the master table and the row becomes available for curation.

Output files are stored under `data/<species>/<strain>/RM2_output/` following the naming convention:

| Tools selected        | Output filename           |
|-----------------------|---------------------------|
| RM2 only              | `RM2-rawLib.fa`           |
| RM2 + Heliano         | `RM2-Heliano-rawLib.fa`   |
| User-uploaded library | `User-rawLib.fa`          |
