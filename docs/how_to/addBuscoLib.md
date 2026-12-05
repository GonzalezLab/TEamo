# Add a BUSCO library

MCHelper needs a BUSCO library to assess the coding potential of the TE models
during the automatic curation (**1st MC**). TEamo ships **without** any BUSCO
library, so you must add one before clicking **Run pipeline** (the app asks you
to select one if the field is empty).

Choose the BUSCO lineage closest to the species under analysis (e.g. `diptera`
for _Drosophila_ species).

## Download an official BUSCO library from the app

1. In **TE curation → 1st MC**, click **Add BUSCO library**.
2. The dialog lists the lineages available in the official BUSCO repository
   (retrieved with the `busco` command line tool installed in the TEamo
   environment). Select one in **Available libraries**.
3. Click **Download BUSCO library**. The app downloads the lineage, joins its
   HMM profiles into a single file and stores it as
   `data/BUSCO_libs/<lineage>_ALL.hmm`.
4. Close the dialog: the new library can now be selected in the
   **Busco library** field.

!!! info
    The lineage is downloaded into `busco_downloads/` in the TEamo folder. It
    can be removed once the `_ALL.hmm` file has been created.

## Use a custom BUSCO library

Any HMM file placed in `data/BUSCO_libs/` whose name ends in `ALL.hmm` is
offered in the **Busco library** field, for example:

```bash
cat my_lineage/hmms/*.hmm > data/BUSCO_libs/my_lineage_ALL.hmm
```
