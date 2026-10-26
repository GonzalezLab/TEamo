#!/usr/bin/env bash

# Install nextflow module by default
NF_MODULE=true
while getopts n: flag
do
    case "${flag}" in

        n) NF_MODULE=${OPTARG};;
    esac
done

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

if $NF_MODULE; then 
	echo "Configuring nextflow dependency"

# Sync nextflow.config useMamba setting with the available solver
# Use perl -i for portable in-place editing (works on macOS and Linux)
NF_CONFIG="nextflow/nextflow.config"
if [ "$SOLVER" = "mamba" ]; then
    perl -i -pe 's/useMamba\s*=\s*false/useMamba = true/' "$NF_CONFIG"
    echo "nextflow.config: useMamba set to true"
else
    perl -i -pe 's/useMamba\s*=\s*true/useMamba = false/' "$NF_CONFIG"
    echo "nextflow.config: useMamba set to false (mamba not available)"
fi

CONDA_PREFIX=$(conda info --base)
## Check nextflow installation
if command -v nextflow >/dev/null 2>&1; then
  echo "Nextflow is present in the path"
else
  echo "Nextflow is not present in the path, installing it in base conda environment"
  $SOLVER install -y bioconda::nextflow && $SOLVER clean --all --yes
fi
# This is just to create the conda environments, heliano fails as has not been configured yet
$SOLVER run -n base nextflow run nextflow/nf_modules/install.nf -c nextflow/nextflow.config && $SOLVER clean --all --yes
echo "Created conda environments using nextflow"

TEamo_env_path=$(ls -td ~/.nextflow/conda/env-* | head -n 1)
HiTE_env_path=$(ls -td ~/.nextflow/conda/env-* | head -n 2 | tail -n 1)

## temporary setting
CONDA_VERBOSITY=1

## Check for TEamo env

if $SOLVER list --name TEamo >/dev/null 2>&1; then
    echo "TEamo environment exists"
else
    echo "TEamo environment does not exist, symlink it to nextflow conda environment"
    ln -s $TEamo_env_path $CONDA_PREFIX/envs/TEamo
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
cd heliano && $SOLVER run -n TEamo bash configure.sh
cd ..

# Setup HiTE

$SOLVER run -n HiTE python HiTE/configure.py
### This exports the executables from HiTE to the user PATH, needs to source it
source ~/.bashrc

else
	echo "Skipping nextflow module install"
fi

# Setup MCHelper databases

# --- Check for MCHelper databases ---
if [ ! -f "MCHelper/db/allDatabases.clustered_rename.fa" ]; then
    echo -e "\nAdding MCHelper databases ----"

    $SOLVER run -n TEamo unzip -o -d MCHelper/db/ "MCHelper/db/*.zip"

    $SOLVER run -n TEamo \
        makeblastdb \
        -in MCHelper/db/allDatabases.clustered_rename.fa \
        -dbtype nucl

    echo "MCHelper databases created (only shown first time executed) ----"
else
    echo "MCHelper databases already exist ----"
fi

download_pfam() {
    local FILE="ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm.tar.gz"

    local OFFICIAL_URL="https://urgi.versailles.inrae.fr/download/repet/profiles/${FILE}"
    local MIRROR_URL="https://pfam.atsanchez.es/dl/7d94b8a1f6f1e0f3/${FILE}?token=7c8fd8b61f0b2e4b56d7b8a4d3e6c91"

    local USER_AGENT="TEamo/1.0"

    echo "Trying official download..."

    rm -f "$FILE"

    wget \
        --user-agent="$USER_AGENT" \
        --tries=1 \
        --timeout=20 \
        -O "$FILE" \
        "$OFFICIAL_URL"

    # ¿Es realmente un tar.gz?
    if tar -tzf "$FILE" >/dev/null 2>&1; then
        echo "Downloaded from official source."
        return 0
    fi

    echo "Official download failed (invalid archive). Trying mirror..."

    rm -f "$FILE"

    wget \
        --user-agent="$USER_AGENT" \
        -O "$FILE" \
        "$MIRROR_URL" || return 1

    if tar -tzf "$FILE" >/dev/null 2>&1; then
        echo "Downloaded from mirror."
        return 0
    fi

    echo "ERROR: Mirror returned an invalid archive."
    rm -f "$FILE"
    return 1
}

# --- Adding Repet databases ---
if [ ! -f "MCHelper/db/Pfam35.0.hmm" ]; then
    echo "Downloading protein database from Dfam (Pfam35.0)..."

    download_pfam || exit 1

    tar xvf ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm.tar.gz

    mv ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm MCHelper/db/Pfam35.0.hmm

    rm ProfilesBankForREPET_Pfam35.0_GypsyDB.hmm.tar.gz
else
    echo "Pfam database already existing ----"
fi
