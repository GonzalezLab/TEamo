# Notes to the instructor

- We provide 5 raw libs from different species for training. Each one contains a
different number of consensus (_A. thaliana_ 24, _E. guttata_ 45, _D. magna_ 48,
_D. melanogaster_ 160 and _P. fluviatilis 263_, in increasing time consuming).

- The assembly strain identifiers are coposed of a "T_" and the starting curation status.
This way, instructors can pre-load an assembly if desired (e.g: there can be an
assembly from _D. melanogaster_ to start curation (strain `T_To_curate`) and an
assembly from _D. melanogaster_ with the automatic curation pre-executed (strain
`T_1st_MC`).

The easiest way to setup a training session is by using the docker image tagged
as training-dmel (`docker pull atsanchez/teamo:training-dmel`).

# Instructions to do the training

From the TEamo root folder, one can execute the nextflow pipeline as follows:

```
conda activate TEamo #conda environment needs to exist
nextflow run nextflow/main.nf --input Training/samplesheet_training_libs.tsv --threads 10
```