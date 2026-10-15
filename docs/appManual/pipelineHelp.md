# Automatic curation steps

If the pipeline has been already executed and finished, the click on "Run pipeline"
loads the [Manual Inspection]() panel. If it has not been executed, the click
executes the pipeline depending on the manual curation step:

<details markdown="1" class="admonition info">
<summary class="admonition title">Show more for 1st MC</summary>

<blockquote markdown="1">
The workflow starts by running **MCHelper** in fully automated mode (parameters: `-r A -a F`).


### Basic parameters

- **BUSCO library**: used by MCHelper to assess coding potential and completeness. BUSCO libraries can be downloaded by clicking **Add BUSCO library**.
- **Number of CPU cores**: computational resources for the MCHelper run. By default, the app uses approximately **one sixth of the available cores**, which is safe for most systems.

### Advanced parameters

- **% of max length SSR**: `-s` parameter in MCHelper, maximum length covered by single repetitions (in percentage between 0–100) allowed for a TE not to be removed. `Default=60`
- **# nucleotides (BEE)**: `-e` parameter in MCHelper, number of nucleotides to extend each side of the element. `Default=500`
- **# iterations (BEE)**: `-x` parameter in MCHelper, number of iterations to extend the elements. `Default=16`
</blockquote>
</details>


<details markdown="1" class="admonition info">
<summary class="admonition title">Show more for 2nd MC</summary>

<blockquote markdown="1">
The workflow starts by running **MCHelper** in fully automated mode (parameters: `-r A -a F`).


### Basic parameters

- **BUSCO library**: used by MCHelper to assess coding potential and completeness. BUSCO libraries can be downloaded by clicking **Add BUSCO library**.
- **Number of CPU cores**: computational resources for the MCHelper run. By default, the app uses approximately **one sixth of the available cores**, which is safe for most systems.

### Advanced parameters

- **% of max length SSR**: `-s` parameter in MCHelper, maximum length covered by single repetitions (in percentage between 0–100) allowed for a TE not to be removed. `Default=60`
- **# nucleotides (BEE)**: `-e` parameter in MCHelper, number of nucleotides to extend each side of the element. `Default=500`
- **# iterations (BEE)**: `-x` parameter in MCHelper, number of iterations to extend the elements. `Default=16`
</blockquote>
</details>

