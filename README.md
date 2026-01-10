# TEammo

TEammo: the final toolkit for genome-wide transposable element annotation


# Installation instructions

TEammo has dependencies on external programs (TE-Aid, MCHelper and HELIANO), and they should be added to work properly.

0. Pre-requistes: install conda or miniconda.

<!-- docker pull condaforge/miniforge3 -->

1. Clone the repository with the submodules

```
git clone -b conda --recurse-submodules git@github.com:AdriTara/TEammo.git teammo
```
<!-- docker run -it -v `pwd`/teammo:/teammo -p 3002:3001 condaforge/miniforge3 bash -->

2. Create conda environment for TEammo.

```
conda env create -f TEammo/mchelper-ats/MCHelper.yml
```

3. Install Heliano

```
cd heliano && bash configure.sh
cp bin/heliano* ~/bin/
```

Exit or source bashrc to be able to run heliano and dependencies.


4. Run the app for the first time

```
cd TEammo
Rscript TEammo_app.R
```

# Known bugs

- LTR-retriever doesn't work in tarball installation. [See github issue](https://github.com/Dfam-consortium/RepeatModeler/issues/201)

# Citation
Dont tcite me