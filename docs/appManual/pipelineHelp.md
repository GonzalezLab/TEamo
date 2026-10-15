# Automatic curation steps

If the pipeline has been already executed and finished, the click on "Run pipeline"
loads the [Manual Inspection]() panel. If it has not been executed, the click
executes the pipeline depending on the manual curation step:

<details markdown="1" class="admonition info">
<summary class="admonition title">Show more for 1st MC</summary>

<blockquote markdown="1">
The workflow starts by running **MCHelper** in fully automated mode (parameters: `-r A -a F`).


**Basic parameters**

- **BUSCO library**: used by MCHelper to assess coding potential and completeness. BUSCO libraries can be downloaded by clicking **Add BUSCO library**.
- **Number of CPU cores**: computational resources for the MCHelper run. By default, the app uses approximately **one sixth of the available cores**, which is safe for most systems.

**Advanced parameters**

- **% of max length SSR**: `-s` parameter in MCHelper, maximum length covered by single repetitions (in percentage between 0–100) allowed for a TE not to be removed. `Default=60`
- **# nucleotides (BEE)**: `-e` parameter in MCHelper, number of nucleotides to extend each side of the element. `Default=500`
- **# iterations (BEE)**: `-x` parameter in MCHelper, number of iterations to extend the elements. `Default=16`
</blockquote>

**All models are manually inspected**
</details>


<details markdown="1" class="admonition info">
<summary class="admonition title">Show more for 2nd MC</summary>

<blockquote markdown="1">

The only parameter that user has to choose is **number of CPU cores**.
When clicking on "Run pipeline" button, the app executes this workflow:

---

**Step 1: 80-80 BLASTn Against the Reference Database**

All complete consensus sequences are aligned (**BLASTn**) against the database
shown in the field `Reference TE database`, evaluating:

- ≥ **80% sequence identity**
- ≥ **80% alignment coverage**

---

**Step 2. Automatic Family Assignment (80-80-80)**

Family assignment is performed using the **80-80-80 rule** proposed by Wicker et al. (2007), based on BLASTn results.

- Sequences that **satisfy the 80-80-80 rule** are automatically assigned to a family and saved to
`data/<species>/<strain>/MCH_output/CompleteIncomplete/CompleteModels/KeptModels/complete_kept_808080.fa`

- Sequences that **do not meet the 80-80-80 criteria** are extracted for further inspection and saved to
`data/<species>/<strain>/MCH_output/CompleteIncomplete/CompleteModels/KeptModels/complete_kept_non808080.fa`

These non-808080 sequences are passed to a **second round of manual inspection**.
These are potential new TE families.

---

</blockquote>
**Complete models without a family are manually inspected**
</details>

<details markdown="1" class="admonition info">
<summary class="admonition title">Show more for 3rd MC</summary>

<blockquote markdown="1">

This is an **optional** step to curate **incomplete models**. To skip this step,
press the button `Skip`. If the user wants to execute the workflow, the only parameter
needed is **number of CPU cores**. When clicking on "Run pipeline" button,
the app executes this workflow:

---

**Step 1: 80-80 BLASTn Against the Reference Database**

Incomplete consensus sequences are aligned (**BLASTn**) against the database
shown in the field `Reference TE database`, evaluating:

- ≥ **80% sequence identity**
- ≥ **80% alignment coverage**

---

**Step 2. Automatic Family Assignment (80-80-80)**

Family assignment is performed using the **80-80-80 rule** proposed by Wicker et al. (2007), based on BLASTn results.

- Sequences that **satisfy the 80-80-80 rule** are automatically assigned to a family and saved to
`data/<species>/<strain>/MCH_output/CompleteIncomplete/IncompleteModels/incomplete_808080.fa`

- Sequences that **do not meet the 80-80-80 criteria** are extracted for further inspection and saved to
`data/<species>/<strain>/MCH_output/CompleteIncomplete/IncompleteModels/incomplete_non808080.fa`

These non-808080 sequences are passed to a **second round of manual inspection**.
These are potential new TE families.

---

</blockquote>
**Incomplete models without a family are manually inspected**
</details>

