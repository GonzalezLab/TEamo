# Processing of the Standby Library

After processing the genome and completing the curation of **complete TE models**, the curated library is divided into two groups:

- **High-confidence models**, which will directly contribute to the final TE library.
- **Standby models**, which include sequences that are likely TEs but lack enough evidence to be confidently classified.

In this module, the objective is to **recover true TE models from the standby set**
by using a more permissive homology-based strategy combined with additional validation steps.

>**Curation tip**: it is a fully automated step. Curator does not need to take decisions.

---

## Help usage

The only parameter that user has to choose is **number of CPU cores**.
When clicking on "Run pipeline" button, the app will follow this workflow:

### Step 1. Extend the Reference Database

All **high-confidence TE models** obtained in previous steps are temporarily added to the reference database, creating an **extended (temporary) database**.

This extended database increases the chance of detecting homology for:
- lineage-specific TEs,
- diverged families,
- low-copy-number elements.

> ℹ️ This database is temporary and is used only during the standby recovery process.

---

### Step 2. 70-70-70 BLASTn of Standby Models

Standby consensus sequences are aligned against the extended database using **BLASTn**, applying a more permissive homology rule:

- ≥ **70% sequence identity**
- ≥ **70% alignment coverage**
- ≥ **70% of the consensus length**

Sequences with at least one positive hit are **recovered as candidate TEs** and passed to the next validation step.

---

### Step 3. Selection of High-Confidence 70-70-70 Models Using cross_match

To further validate the recovered candidates and reduce false positives, an additional analysis is performed using **cross_match**:

- Tool reference: http://www.phrap.org/phredphrapconsed.html

#### Validation Strategy

1. Each recovered standby sequence is aligned using cross_match against a **reference TE database**.
2. Sequences are retained if they show:
   - **Significant alignments (score > 300)**  
   - Matches exclusively to **TEs of the same order or superfamily**

3. Sequences with **no matches** at this stage are aligned again against the **high-confidence models** obtained in earlier steps.
4. Those satisfying the same criteria (score > 300 and consistency in order/superfamily) are also retained.

This step provides **independent evidence** that the recovered sequences are genuine TEs.
