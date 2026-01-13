# TEammo

TEammo: the final toolkit for genome-wide transposable element annotation


# Installation instructions

TEammo has dependencies on external programs (TE-Aid, MCHelper and HELIANO), and they should be added to work properly.

0. Pre-requistes: install any [anaconda](https://anaconda.org/channels/anaconda/packages/conda/overview) flavour. We encourage to install miniforge3, but any conda or miniconda should work, and also mamba flavours could work (not tested).

<!-- docker pull condaforge/miniforge3 -->

1. Clone the repository with the submodules

```
git clone -b dev --recurse-submodules git@github.com:AdriTara/TEammo.git 
```
<!-- docker run -it -v `pwd`/TEammo:/teammo -p 3002:3001 condaforge/miniforge3 bash -->

2. Create conda environment for TEammo.

```
cd TEammo
conda env create -f TEammo.yml
conda activate TEammo
```

3. Install Heliano.

```
cd heliano && bash configure.sh
```

Exit or source bashrc to be able to run heliano and dependencies.


4. Run the app for the first time

```
cd ..
Rscript TEammo_app.R
```

# Known bugs

- LTR-retriever doesn't work in tarball installation installation. [See github issue](https://github.com/Dfam-consortium/RepeatModeler/issues/201)

# Citation

