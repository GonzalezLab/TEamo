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
