
# Automatic curation steps

All curation steps are similar, the body is divided in a sidebar layout with a 
left sidebar that contains the parameters for running the pipeline (which is
dependent on each step, click on them to read more) and some buttons:

- **Instructions**: button that shows a help panel with instructions related to the curation step.

- **Reference TE database**: TE database used as reference by MCHelper and for blast.
By default is the MCHelper database. A user-defined database can be used by placing a file named
`allDatabases.clustered_rename.fa` under the path (`data/db/`).

- **Number of cores**: numeric input set by default to approx ⅙ of the computer's
capacity. It refers to the computational resources for the pipeline.

- **Run pipeline**: will run the pipeline in the background. 

- **Restart pipeline**: button to remove the automatic curation performed by MCHelper
and the curation done by the user. This assembly will return to the **To start** status.

- **Restart MC**: button to restart manual curation. This button removes the manual
curation done and re-sets curation status to 0.

On the right, the panel contains an interactive plot showing the composition of
the different libraries (how many consensus sequences belong to each TE classification).


![TE curation step overview](imgs/TEammo-2_TE-curation_1stMC.png)

If the pipeline has been already executed and finished, the click on **Run pipeline**
loads the [Manual Inspection](manualInspectionHelp.md) panel. If it has not been executed, the click
executes the pipeline depending on the manual curation step:

<details markdown="1" class="admonition info">
<summary class="admonition title">Show more for 1st MC</summary>

<blockquote markdown="1">
The workflow starts by running **MCHelper** in fully automated mode (parameters: `-r A -a F`),
which will process the raw library to discard the TE candidates that have a bad structure,
and give an automatic classification for each model. Then, it will split the library into
complete models (will be curated in the 1st and the 2nd MC) and incomplete models (
will be curated in the 3rd MC).


**Basic parameters**

- **BUSCO library**: used by MCHelper to assess coding potential and completeness.
BUSCO libraries can be downloaded by clicking **Add BUSCO library**.
- **Number of CPU cores**: computational resources for the MCHelper run.
By default, the app uses approximately **one sixth of the available cores**, which is safe for most systems.

**Advanced parameters**

- **% of max length SSR**: `-s` parameter in MCHelper, maximum length covered by single repetitions (in percentage between 0–100) allowed for a TE not to be removed. `Default=60`
- **# nucleotides (BEE)**: `-e` parameter in MCHelper, number of nucleotides to extend each side of the element. `Default=500`
- **# iterations (BEE)**: `-x` parameter in MCHelper, number of iterations to extend the elements. `Default=16`
</blockquote>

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

**Complete models without a family are manually inspected**
</blockquote>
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

**Incomplete models without a family are manually inspected**
</blockquote>
</details>

