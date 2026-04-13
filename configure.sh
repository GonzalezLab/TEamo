#!/usr/bin/env bash

# Setup conda and conda environment

## Check/Install conda/mamba and define solver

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
    bash Miniforge3-$(uname)-$(uname -m).sh
    source ~/.bashrc
    # exit 1
    # Load conda manually (important!)
    CONDA_PATH="$HOME/miniforge3"
    source "$CONDA_PATH/etc/profile.d/conda.sh"

    echo "Miniforge installed successfully"
fi

echo "Using solver: $SOLVER"

## temporary setting
CONDA_VERBOSITY=1

## Check for TEammo env

if $SOLVER list --name TEammo >/dev/null 2>&1; then
    echo "TEammo environment exists"
else
    echo "TEammo environment does not exist, creating it with $SOLVER..."
    $SOLVER env create -f TEammo.yml -y
fi

## Check for HiTE env

if $SOLVER list --name HiTE >/dev/null 2>&1; then
    echo "HiTE environment exists"
else
    echo "HiTE environment does not exist, creating it with $SOLVER..."
    $SOLVER env create -f HiTE/environment.yml -y
fi

# Setup Heliano
echo "Configuring Heliano"
cd heliano && $SOLVER run -n TEammo bash configure.sh && cd ..

# Setup HiTE

$SOLVER run -n HiTE python HiTE/configure.py
### This exports the executables from HiTE to the user PATH, needs to source it
source ~/.bashrc

# Setup MCHelper databases

# --- Check for MCHelper databases ---
if [ ! -f "mchelper-ats/db/allDatabases.clustered_rename.fa" ]; then
    echo -e "\nAdding MCHelper databases ----"
    
    unzip -o -d mchelper-ats/db/ "mchelper-ats/db/*.zip"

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
