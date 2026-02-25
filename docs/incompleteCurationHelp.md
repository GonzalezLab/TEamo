# Processing of Incomplete TE Models  

The main goal of this module is to **recover as many bona fide TE families as possible**,
while avoiding the inclusion of chimeric or artifactual sequences. MCHelper assigns
the *incomplete* label to consensus sequences that do not fully
match the expected structural patterns of canonical TE models. Importantly, this
category contains a mixture of **true but atypical TEs** and **false positives**.
Careful manual inspection allows you to significantly improve the **completeness and biological relevance**
of the final TE library while maintaining high quality standards.

> **Curation tip**: curator must keep al TIR without Tase as MITE, keep rare TE families
(Mavericks, Penelopes...), and might recover solo LTR if they present a lot of FLC. 
Curator might discard vast majority of the sequences.

---

## Why Are Sequences Classified as Incomplete?

MCHelper labels sequences as *incomplete* when they fall into one or more of the following categories:

- They lack some expected structural features  
  (e.g. solo LTRs, truncated elements, or very old and eroded TEs).
- They show unexpected combinations of features  
  (e.g. LINEs with LTRs, LTR elements with YR or EN domains).
- They were initially unclassified but later recovered by MCHelper  
  (often TIRs, MITEs, or atypical LTR elements).
- They do not conform to the structure of common TE orders  
  (e.g. Mavericks, Penelopes, or other less frequent TE types).

---

## Help usage

The only parameter that user has to choose is **number of CPU cores**.
When clicking on "Run pipeline" button, the app will follow this workflow:

### Step 1. 80-80-80 BLASTn Against the Extended Database
  
An **80-80 (identity–coverage)** BLASTn is run using the incomplete sequences
against the **extended (temporary) database** generated in the previous module.


### Step 2. Automatic Family Assignment (80-80-80)

Family assignment is performed using the **80-80-80 rule** proposed by Wicker et al. (2007), based on BLASTn results:

- Sequences that **satisfy the 80-80-80 rule** are automatically assigned to a family and saved to
`data/<species>/<strain>/MCH_output/InompleteModels/incomplete_808080.fa`

- Sequences that **do not meet the 80-80-80 criteria** are extracted for further inspection and saved to
`data/<species>/<strain>/MCH_output/IncompleteModels/incomplete_non808080.fa`

These non-808080 sequences are passed to a **second round of manual inspection**.

---

### Step 3. Manual Inspection of Non-808080 Incomplete Models

Sequences without an 80-80-80 hit are manually inspected using the **Manual Inspection (MI) submodule**.

During this inspection, the following actions are available:

- **Trim / undo trimming**  
As explained in previous modules, trimming can be applied to remove spurious regions.
- **Save sequence** with the selected annotation.
- **Discard sequence**: sequences that clearly represent chimeras, simple repeats
or assembly artifacts should be removed from the pipeline.

