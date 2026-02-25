# Processing Complete models


After the first round of automatic curation with **MCHelper** and the initial manual
inspection (where low-quality consensus sequences were removed or reclassified),
the next step is to **assign each remaining consensus sequence to a TE family**.

In this module, we focus **exclusively on the _complete_ models**. MCHelper 
classifies as complete model sequences that contain all the expected
structural features for the classification.

> **Curation TIP**: in this step you must **only save** new families that fullfill
all the expected structural features. Curator must send not-clear sequences
to standby library for extra checking.

---

## Help usage

The only parameter that user has to choose is **number of CPU cores**.
When clicking on "Run pipeline" button, the app will follow this workflow:

  
### Step 1. 80-80 BLASTn Against the Reference Database

All complete consensus sequences are aligned (**BLASTn**) against:

a) reference library distributed with MCHelper (`mchelper-ats/db/allDatabases.clustered_rename.fa`.)

b) the extended database -in case that you already curated a library with this app installation- (`data/db/allDatabases.clustered_rename.fa`).

Evaluating:

- ≥ **80% sequence identity**
- ≥ **80% alignment coverage**

> ⚠️ Note  
> Since sequences shorter than 100 bp have already been removed in previous steps, the usual requirement of a minimum alignment length of 80 bp is not applied here.

---

### Step 2. Automatic Family Assignment (80-80-80)

Family assignment is performed using the **80-80-80 rule** proposed by Wicker et al. (2007), based on BLASTn results.

- Sequences that **satisfy the 80-80-80 rule** are automatically assigned to a family and saved to
`data/<species>/<strain>/MCH_output/CompleteModels/complete_808080.fa`

- Sequences that **do not meet the 80-80-80 criteria** are extracted for further inspection and saved to
`data/<species>/<strain>/MCH_output/CompleteModels/complete_non808080.fa`

These non-808080 sequences are passed to a **second round of manual inspection**.

---

### Step 3. Second Manual Inspection of Non-808080 Complete Models

In this step, you manually curate **complete models that lack a confident homology hit**.  
The goal is to decide whether each sequence should be, with three main decission buttons:

- **"Save seq"** button: included as a **new family**, use this option only for **almost perfect TE models**, meaning sequences that:

  - show all expected structural features (e.g. TIRs, LTRs, polyA tails),
  - contain the expected coding domains,
  - show non-patchy genomic coverage,
  - have multiple full-length genomic copies.
      
- **"Standby seq"**: deferred for automated processing in next curation step, use it when:

    
  - the sequence looks like a TE but lacks sufficient evidence, or  
  - the classification is uncertain, or  
  - key features are incomplete or ambiguous.

- **"Discard seq"**: Discard sequences that are clearly not TEs or do not meet minimal quality standards.  
Discarded sequences will **not be included in any subsequent steps**.



