# Curation step 1: Automatic Curation and Manual Inspection

This first step combines an automated curation of transposable element (TE) consensus sequences
using **MCHelper** with a **first round of manual inspection**. The goal is to clean, validate,
and correctly classify the TE models before proceeding to more refined curation steps.

## Decision-Making Guidelines for Curators

**Manual curation tip**: in this step you must **trim** the sequences the best as possible and
to assign correct TE classification. Curator must **only** discard very bad TE models.

The main objective of manual inspection is to **validate the biological authenticity** of each TE consensus sequence.

During this step, the curator should ensure that:

* The sequence represents a **true transposable element**, not a false positive such as:

  * Satellite DNA
  * Simple repeats
  * Low-complexity artifacts

* The consensus corresponds to **a single TE model**

  * Avoid chimeric consensuses
  * Avoid nested insertions combining multiple TEs into one sequence

* Trimming removes obvious non-TE flanking regions while preserving:

  * Terminal repeats
  * Coding regions
  * Internal structural coherence

At this stage, the goal is **not perfection**, but to discard clearly invalid models and produce a clean, 
well-annotated set of candidate TE consensuses for subsequent refinement steps.

---

## Help usage

When click on "Run pipeline" button, the workflow starts by running **MCHelper** in fully automated mode 
(parameters: `-r A -a F`). Detailed information about these parameters can be found in the official MCHelper GitHub repository.

### Basic parameters

* **BUSCO library**: used by MCHelper to assess coding potential and completeness. The app includes
**Diptera BUSCO v12**, but additional BUSCO libraries can be downloaded by clicking **“Download BUSCO lib”**, which:
  * This connects to the official BUSCO database (EZlab v5)
  * A selection panel will open with the available libraries
  * Once downloaded, the library is processed automatically and stored under `data/BUSCO_libs`
  * The new library will then appear in the BUSCO dropdown menu
  
* **number of CPU cores**: computational resources for the MCHelper run. By default, 
the app uses approximately **one sixth of the available cores**, which is safe for most systems.

### Advanced parameters:

  * **% of max length SSR**: `-s` parameter in MCHelper, maximum length covered by single repetitions (in percentage between 0-100) allowed for a TE not to be removed
  * **# nucleotides (BEE)**: `-e` parameter in MCHelper, number of nucleotides to extend each size of the element. Default=500
  * **# iterations (BEE)**: `-x` parameter in MCHelper, number of iterations to extend the elements. Default=16
  
Once these parameters are set, clicking **"Run pipeline"** starts the automatic curation and launches the **Manual Inspection** module once finished.
Subsequent clicks on **"Run pipeline"** will show the logs of MCHelper, which can be used to see the progress.
