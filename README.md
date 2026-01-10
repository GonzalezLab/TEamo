# TEammo

TEammo: the final toolkit for genome-wide transposable element annotation


# Installation instructions

TEammo has dependencies on external programs (TE-Aid, MCHelper and HELIANO), and they should be added to work properly.

0. Pre-requistes: install conda or miniconda.

1. Clone the repository with the submodules

```
git clone -b conda --recurse-submodules git@github.com:AdriTara/TEammo.git
```

2. [Install MCHelper](https://github.com/AdriTara/MCHelper?tab=readme-ov-file#installation) with conda.

```
conda env create -f TEammo/mchelper-ats/MCHelper.yml
```

3. [Install Heliano]()

Installing heliano through conda has given me a lots of problems while executing. Here are some instructions to install from source, good luck:

3.1 Rnabob dependency. Install it at user level but include it in the path.

```
cd
mkdir bin #this might exist
wget http://eddylab.org/software/rnabob/rnabob.tar.gz
mkdir -p man/man1
tar -xzf rnabob.tar.gz --no-same-owner && cd rnabob-* && make && make install
rm -rdf rnabob* #to remove installation files (optional)
#check rnabob is added
which rnabob
```

3.2 CD-hit and mafft.

```
sudo apt install cd-hit mafft hmmer genometools bedtools emboss ncbi-blast+ -y #or ask to administrator
```

3.3 Install python dependencies

```
conda activate MCHelper
pip install --break-system-packages pdf2image Bio cialign pybedtools
```

3.4 Install R dependencies

```
Rscript -e 'install.packages(c("remotes", "seqinr"), repos = "https://cloud.r-project.org"); remotes::install_github("PhanstielLab/bedtoolsr")'
```

3.5 Clone heliano repo and make executables

```
git clone https://github.com/Zhenlisme/HELIANO.git heliano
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