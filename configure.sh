#!/usr/bin/env bash
#
# Configure TEamo dependencies.
#
# By default a MINIMAL installation is performed, using only the TEamo conda
# environment (TEamo.yml). This is enough to run the whole app:
#   - TE discovery: RepeatModeler2 + Heliano (both run inside the TEamo env)
#   - TE curation:  MCHelper + TE-Aid (+ MCHelper databases and Pfam HMMs)
#   - TE annotation: RepeatMasker + OneCodeToFindThemAll + JBrowseR
#
# The Nextflow batch pipeline (nextflow/) is optional. It needs an extra conda
# environment for HiTE and is only configured when requested with --nextflow.
#
# Usage:
#   bash configure.sh               # minimal install (TEamo env only)
#   bash configure.sh --nextflow    # also configure the Nextflow pipeline + HiTE env
#   bash configure.sh -h            # show help
#
# Deprecated (kept for backwards compatibility):
#   -n true   same as --nextflow
#   -n false  same as the default minimal install

set -e

usage() {
    sed -n '2,21p' "$0" | sed 's/^# \{0,1\}//'
}

# ---- Parse arguments --------------------------------------------------------
NF_MODULE=false
while [[ $# -gt 0 ]]; do
    case "$1" in
        --nextflow|--full)
            NF_MODULE=true
            shift
            ;;
        -n)
            case "${2:-}" in
                true)  NF_MODULE=true ;;
                false) NF_MODULE=false ;;
                *) echo "ERROR: -n expects 'true' or 'false'" >&2; exit 1 ;;
            esac
            echo "WARNING: '-n' is deprecated, use '--nextflow' instead (minimal install is now the default)" >&2
            shift 2
            ;;
        -h|--help)
            usage
            exit 0
            ;;
        *)
            echo "Unknown argument: $1" >&2
            usage
            exit 1
            ;;
    esac
done

# Run from the repository root regardless of where the script is called from
cd "$(dirname "$0")"

# ---- Setup conda / mamba ----------------------------------------------------

if command -v mamba >/dev/null 2>&1; then
    echo "mamba is available"
    SOLVER="mamba"

elif command -v conda >/dev/null 2>&1; then
    echo "conda is available"
    echo "Attempting to install mamba from conda-forge..."

    conda install -y -n base -c conda-forge mamba >/dev/null 2>&1 || true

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
    bash Miniforge3-$(uname)-$(uname -m).sh -b
    # Load conda manually (important!)
    CONDA_PATH="$HOME/miniforge3"
    source "$CONDA_PATH/etc/profile.d/conda.sh"
    SOLVER="mamba"
    echo "Miniforge installed successfully"
fi

echo "Using solver: $SOLVER"

# Returns 0 if a conda environment with the given name exists
env_exists() {
    # Match on the env path (last column): mamba >= 2 shows symlinked envs with odd names
    $SOLVER env list | awk '{print $NF}' | grep -q "/envs/$1$"
}

# ---- TEamo environment ------------------------------------------------------

if env_exists TEamo; then
    echo "TEamo environment exists"
else
    echo "Creating TEamo environment from TEamo.yml (this might take a while)..."
    # 'conda env create' is non-interactive; mamba >= 2 needs -y to skip the prompt
    YES_FLAG=""
    [ "$SOLVER" = "mamba" ] && YES_FLAG="-y"
    $SOLVER env create $YES_FLAG -n TEamo -f TEamo.yml
    $SOLVER clean --all --yes
    echo "TEamo environment created"
fi

# ---- TE-Aid (TE curation) ---------------------------------------------------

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

# ---- Heliano (TE discovery, runs inside the TEamo env) ----------------------

if [ -x "heliano/bin/heliano" ] && [ -x "heliano/bin/heliano_cons" ]; then
    echo "Heliano already configured"
else
    echo "Configuring Heliano"
    (cd heliano && $SOLVER run -n TEamo bash configure.sh)
fi

# ---- Optional: Nextflow pipeline + HiTE environment -------------------------

if $NF_MODULE; then
    echo "Configuring Nextflow pipeline (optional module)"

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

    # Nextflow is shipped in the TEamo environment
    # Pre-build the HiTE environment in the Nextflow conda cache
    $SOLVER run -n TEamo nextflow run nextflow/nf_modules/install.nf -c nextflow/nextflow.config
    $SOLVER clean --all --yes
    echo "Created HiTE conda environment using nextflow"

    if env_exists HiTE; then
        echo "HiTE environment exists"
    else
        # Locate the HiTE env in the Nextflow cache (the only one with tensorflow installed)
        HiTE_env_path=$(ls -d ~/.nextflow/conda/env-*/conda-meta/tensorflow-[0-9]*.json 2>/dev/null | head -n 1 | xargs -r dirname | xargs -r dirname)
        if [ -z "$HiTE_env_path" ]; then
            echo "ERROR: could not find the HiTE environment in ~/.nextflow/conda" >&2
            exit 1
        fi
        echo "HiTE environment does not exist, symlink it to nextflow conda environment ($HiTE_env_path)"
        ln -s "$HiTE_env_path" "$CONDA_PREFIX/envs/HiTE"
    fi

    # This exports the executables from HiTE to the user PATH (open a new shell to use them)
    $SOLVER run -n HiTE python HiTE/configure.py
else
    echo "Skipping Nextflow pipeline and HiTE (run 'bash configure.sh --nextflow' to enable them)"
fi

# ---- MCHelper databases (TE curation) ---------------------------------------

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
