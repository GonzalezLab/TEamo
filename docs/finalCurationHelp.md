# Final Library Assembly and Naming

The goal of this module is to do a final manual inspection and **correct** misclassified
TE.

>**Curation tip**: curator only needs to check TE classification. Rarely discard
a sequence that migth have been included by mistake.

## Help usage

The only parameter that user has to choose is **number of CPU cores**.
When clicking on "Run pipeline" button, the app will follow this workflow:

### 1 Unification of Curated TE Models

The last step of the manual curation workflow consists of unifying all the **kept transposable element (TE) models**, both complete and incomplete, into a single non-redundant curated library.

To build the final curated library, the following three files are used:

- **complete_808080_recovered.fa**  
  Includes complete models with a valid 80-80-80 hit, as well as new families recovered during manual inspection in the *Complete Models* module.

- **standby_707070_filtered.fa**  
  Contains complete models without an 80-80-80 hit that passed the 70-70-70 BLASTn and cross_match filtering steps.

- **incomplete_808080_recovered.fa**  
  Includes incomplete models with an 80-80-80 hit and new families rescued during manual inspection in the *Incomplete Models* module.

---

### 2 **Rename sequences with duplicated IDs** to ensure uniqueness.

### 3 **Run CD-HIT** to remove redundancy and generate a non-redundant library.

### 4 Final Manual Inspection

This module allows a last round of manual validation of the curated library. The interface provides the following options:

- **Previous seq / Next seq**  
  Navigate through the sequences in the final library.
- **Discard seq**  
  Permanently remove a sequence from the final library.
- **Re-annotate**  
  Modify the TE classification without changing the sequence itself  
  (e.g. change a family annotated as *Gypsy* to a more generic LTR classification if evidence is insufficient).

This step is intended for fine-tuning and correcting remaining classification issues rather than major structural decisions.


## Finishing the Curation and Naming New Families

In the top panel, the **“Finish curation”** button completes the workflow. When clicked,
a new page will prompt the user to introduce **two identifiers (ID1 and ID2)**.

These identifiers are used to assign final names to **new TE families**, defined
as sequences that did not have a BLAST hit against the existing database.
Such sequences initially carry cryptic names derived from repeat modelers, for example:

- `ltr-*` (LTR retriever)
- `rnd-*` (RepeatModeler2)
- `HEL*` (Heliano)

These names will be replaced following this convention: <ID1>_<ID2>--newFamily#CLASSIFICATION. 
After renaming, the new families are **added to the global TE database**, generating
a new extended database that is renamed and indexed. This updated database can
then be used for the analysis of future genome assemblies.

### Output Files

This module generates two key output files:

1. **Final curated TE library with assigned family names**: `data/<species>/<strain>/MCH_output/<species>_<strain>_crated-TE-library.fa`.

2. **TE name correspondence table**  
A tab-separated file mapping original cryptic names to the final assigned names:
`data/<species>/<strain>/MCH_output/FinalLib/<species>_<strain>_TE-names-relation.tsv`

