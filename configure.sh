#!/usr/bin/env bash

# Setup conda and conda environment

## Define solver

if command -v mamba >/dev/null 2>&1; then
    echo "mamba is available"
    SOLVER="mamba"

elif command -v conda >/dev/null 2>&1; then
    echo "conda is available"
    echo "Attempting to install mamba from conda-forge..."

    conda install -y -n base -c conda-forge mamba >/dev/null 2>&1

    if command -v mamba >/dev/null 2>&1; then
        echo "mamba installed successfully"
        SOLVER="mamba"
    else
        echo "mamba installation failed, falling back to conda"
        SOLVER="conda"
    fi

else
    echo "Neither conda nor mamba is installed"
    curl -L -O "https://github.com/conda-forge/miniforge/releases/latest/download/Miniforge3-$(uname)-$(uname -m).sh"
    bash Miniforge3-$(uname)-$(uname -m).sh -b -c
    source ~/.bashrc
    # exit 1
    # Load conda manually (important!)
    CONDA_PATH="$HOME/miniforge3"
    source "$CONDA_PATH/etc/profile.d/conda.sh"
    SOLVER="mamba"
    echo "Miniforge installed successfully"
fi

echo "Using solver: $SOLVER"
CONDA_PREFIX=$(conda info --base)
## Check nextflow installation
if command -v nextflow >/dev/null 2>&1; then
  echo "Nextflow is present in the path"
else
  echo "Nextflow is not present in the path, installing it in base conda environment"
  $SOLVER install -y bioconda::nextflow
fi
# This is just to create the conda environments, heliano fails as has not been configured yet
$SOLVER run -n base nextflow run nf_modules/install.nf
echo "Created conda environments using nextflow"

TEammo_env_path=$(ls -td ~/.nextflow/conda/env-* | head -n 1)
HiTE_env_path=$(ls -td ~/.nextflow/conda/env-* | head -n 2 | tail -n 1)

## temporary setting
CONDA_VERBOSITY=1

## Check for TEammo env

if $SOLVER list --name TEammo >/dev/null 2>&1; then
    echo "TEammo environment exists"
else
    echo "TEammo environment does not exist, symlink it to nextflow conda environment"
    ln -s $TEammo_env_path $CONDA_PREFIX/envs/TEammo
fi

## Check for HiTE env

if $SOLVER list --name HiTE >/dev/null 2>&1; then
    echo "HiTE environment exists"
else
    echo "HiTE environment does not exist, symlink it to nextflow conda environment"
    ln -s $HiTE_env_path $CONDA_PREFIX/envs/HiTE
fi

# Setup TE+Aid

if command -v TE-Aid >/dev/null 2>&1; then
    echo "TE-Aid is available"
else
    TE_AID_PATH="$(pwd -P)/TE-Aid"
    BASHRC_PATH_LINE="export PATH=\"\$PATH:$TE_AID_PATH\""
    if grep -Fqx "$BASHRC_PATH_LINE" ~/.bashrc 2>/dev/null; then
        echo "TE-Aid path already present in ~/.bashrc"
    else
        printf '%s\n' "$BASHRC_PATH_LINE" >> ~/.bashrc
        echo "TE-Aid added to the path"
    fi
fi
# Setup Heliano
echo "Configuring Heliano"
cd heliano && $SOLVER run -n TEammo bash configure.sh
cd ..

# Setup HiTE

$SOLVER run -n HiTE python HiTE/configure.py
### This exports the executables from HiTE to the user PATH, needs to source it
source ~/.bashrc

# Setup MCHelper databases

# --- Check for MCHelper databases ---
if [ ! -f "mchelper-ats/db/allDatabases.clustered_rename.fa" ]; then
    echo -e "\nAdding MCHelper databases ----"
    
    $SOLVER run -n TEammo unzip -o -d mchelper-ats/db/ "mchelper-ats/db/*.zip"

    $SOLVER run -n TEammo \
        makeblastdb \
        -in mchelper-ats/db/allDatabases.clustered_rename.fa \
        -dbtype nucl

    echo "MCHelper databases created (only shown first time executed) ----"
else
    echo "MCHelper databases already exist ----"
fi


# --- Adding Repet databases ---
if [ ! -f "mchelper-ats/db/Pfam35.0.hmm" ]; then
    echo "Downloading protein database from Dfam (Pfam35.0)...."

    wget https://urgi.versailles.inrae.fr/download/repet/profiles/ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm.tar.gz

    tar xvf ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm.tar.gz

    mv ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm mchelper-ats/db/Pfam35.0.hmm

    rm ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm.tar.gz
else
    echo "Pfam database already existing ----"
fi


# --- Unzipping library for cross_match ---
if [ ! -f "Curation_toolkit/fastalib_Repbase_JS.fasta" ]; then
    echo "fastalib_Repbase_JS.fasta library not found, checking if gzipped file is present...."
    
    if [ -f "Curation_toolkit/fastalib_Repbase_JS.fasta.gz" ]; then
        gunzip -k Curation_toolkit/fastalib_Repbase_JS.fasta.gz
        echo "fastalib for curation toolkit cross_match created...."
    else
        echo "Please check TEammo installation, Curation_toolkit not found." >&2
        exit 1
    fi
fi
