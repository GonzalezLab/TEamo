# TEammo
TEammo: the final toolkit for genome-wide transposable element annotation


# Installation instructions

TEammo has dependencies on external programs (TE-Aid and MCHelper), and they should be added to work properly.

0. Pre-requistes: install conda or miniconda.

1. Clone the repository with the submodules

```
git clone --recurse-submodules git@github.com:AdriTara/TEammo.git
```

2. [Install MCHelper](https://github.com/AdriTara/MCHelper?tab=readme-ov-file#installation) with conda.

```
conda env create -f TEammo/mchelper-ats/MCHelper.yml
```

3. Run the app for the first time

```
cd TEammo
Rscript TEammo_app.R
```

# Known bugs

- LTR-retriever doesn't work in tarball installation. [See github issue](https://github.com/Dfam-consortium/RepeatModeler/issues/201)

# Citation
Dont tcite me