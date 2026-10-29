# Final Library Assembly and Naming

The last step of the curation is to do a final manual inspection and **correct** misclassified
TEs. There is no possibility to further trim the TEs.


!!! tip
    ??? Show tip
          curator only needs to check TE classification. Rarely discard
          a sequence that migth have been included by mistake.

The only parameter that user has to choose is **number of CPU cores**.
When clicking on "Run pipeline" button, the app will follow this workflow:

<details markdown="1" class="admonition tip">
<summary markdown="1">
**1 Unification of Curated TE Models**
</summary>
<blocquote markdown="1">
The last step of the manual curation workflow consists of unifying all the **kept transposable element (TE) models**
, both complete and incomplete, into a single non-redundant curated library.
</blocquote>
</details>

<details markdown="1" class="admonition tip">
<summary markdown="1">
**2 Rename sequences with duplicated IDs**
</summary>
<blocquote markdown="1">
To ensure uniqueness.
</blocquote>
</details>

<details markdown="1" class="admonition tip">
<summary markdown="1">
**3 Run CD-HIT**
</summary>
<blocquote markdown="1">
To remove redundancy and generate a non-redundant library.
</blocquote>
</details>

<details markdown="1" class="admonition tip">
<summary markdown="1">
**4 Prepare the manual inspection**
</summary>
<blocquote markdown="1">
To remove redundancy and generate a non-redundant library.
</blocquote>
</details>

---

## Finishing the Curation and Naming New Families

In the top panel, the **“Finish curation”** button completes the workflow. When clicked,
a new page will prompt the user to introduce **two identifiers (ID1 and ID2)**.

These identifiers are used to assign final names to **new TE families**, defined
as sequences that did not have a BLAST hit against the existing database.
Such sequences initially carry cryptic names derived from TE discovery tools, for example:

- `ltr-*` (LTR retriever)
- `rnd-*` (RepeatModeler2)
- `HEL*` (Heliano)

These names will be replaced following this convention: `ID1`_`ID2`--newFamily#CLASSIFICATION. 
After renaming, the new families are **added to the reference TE database** to
help with the incoming curations.

## Output Files

This module generates two key output files:

1. **Final curated TE library with assigned family names**: `data/<species>/<strain>/MCH_output/<species>_<strain>_crated-TE-library.fa`.

2. **TE name correspondence table**  
A tab-separated file mapping original cryptic names to the final assigned names:
`data/<species>/<strain>/MCH_output/FinalLib/<species>_<strain>_TE-names-relation.tsv`

