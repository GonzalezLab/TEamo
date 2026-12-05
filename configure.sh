#!/usr/bin/env bash
#
# Configure TEamo dependencies.
#
# Everything is installed in a single conda environment, TEamo, built in layers.
# By default only the "curator" layer is installed (TEamo.yml): the app plus
# the TE curation tools (MCHelper + TE-Aid, MCHelper databases and Pfam HMMs).
# Other modules are opt-in and can be added later by re-running the script:
#
#   --discovery    TE discovery: RepeatModeler2 + Heliano  (envs/discovery.yml)
#   --annotation   TE annotation: RepeatMasker + OneCodeToFindThemAll + JBrowseR
#                  (envs/annotation.yml)
#   --nextflow     Nextflow batch pipeline (envs/pipeline.yml) + HiTE env;
#                  implies --discovery
#   --all          all of the above
#   -h, --help     show this help
#
# Usage:
#   bash configure.sh                           # curator install (default)
#   bash configure.sh --discovery --annotation  # add modules to an existing install
#
# The app detects which modules are configured at startup.
# Deprecated: '-n true' == --nextflow, '-n false' == default.

set -e

usage() {
    sed -n '2,23p' "$0" | sed 's/^# \{0,1\}//'
}

# ---- Parse arguments --------------------------------------------------------
DISCOVERY=false
ANNOTATION=false
NF_MODULE=false
while [[ $# -gt 0 ]]; do
    case "$1" in
        --discovery)
            DISCOVERY=true
            shift
            ;;
        --annotation)
            ANNOTATION=true
            shift
            ;;
        --nextflow)
            NF_MODULE=true
            shift
            ;;
        --all|--full)
            DISCOVERY=true; ANNOTATION=true; NF_MODULE=true
            shift
            ;;
        -n)
            case "${2:-}" in
                true)  NF_MODULE=true ;;
                false) ;;
                *) echo "ERROR: -n expects 'true' or 'false'" >&2; exit 1 ;;
            esac
            echo "WARNING: '-n' is deprecated, use '--nextflow' instead (curator install is now the default)" >&2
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

# The Nextflow pipeline runs TE discovery
if $NF_MODULE; then
    DISCOVERY=true
fi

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

# 'conda env create/update' are non-interactive; mamba >= 2 needs -y to skip the prompt
YES_FLAG=""
[ "$SOLVER" = "mamba" ] && YES_FLAG="-y"

# Returns 0 if a conda environment with the given name exists
env_exists() {
    # Match on the env path (last column): mamba >= 2 shows symlinked envs with odd names
    $SOLVER env list | awk '{print $NF}' | grep -q "/envs/$1$"
}

# Returns 0 if all the given commands are available inside the TEamo env
teamo_has() {
    $SOLVER run -n TEamo bash -c 'for c in "$@"; do command -v "$c" >/dev/null 2>&1 || exit 1; done' _ "$@" >/dev/null 2>&1
}

# Returns 0 if all the given R packages are installed in the TEamo env
teamo_has_rpkg() {
    $SOLVER run -n TEamo Rscript -e 'quit(status = !all(sapply(commandArgs(TRUE), requireNamespace, quietly = TRUE)))' "$@" >/dev/null 2>&1
}

# Add a module layer (envs/<layer>.yml) to the TEamo env
add_layer() {
    echo "Adding module '$1' to the TEamo environment (envs/$1.yml)..."
    $SOLVER env update $YES_FLAG -n TEamo -f "envs/$1.yml"
    $SOLVER clean --all --yes
}

# ---- TEamo environment (core + TE curation) ---------------------------------

if env_exists TEamo; then
    echo "TEamo environment exists"
else
    echo "Creating TEamo environment from TEamo.yml (this might take a while)..."
    $SOLVER env create $YES_FLAG -n TEamo -f TEamo.yml
    $SOLVER clean --all --yes
    echo "TEamo environment created"
fi

# ---- TE-Aid (TE curation) ---------------------------------------------------

# Install a wrapper in the TEamo env bin/ so TE-Aid is on the PATH whenever the
# env is active (or used through 'conda run'), without editing ~/.bashrc.
# A symlink is not enough: TE-Aid finds its R scripts via BASH_SOURCE.
# The wrapper is rewritten on every run in case the repository was moved.
TEAMO_PREFIX=$($SOLVER run -n TEamo bash -c 'echo "$CONDA_PREFIX"')
TE_AID_SCRIPT="$(pwd -P)/TE-Aid/TE-Aid"
if [ -z "$TEAMO_PREFIX" ] || [ ! -d "$TEAMO_PREFIX/bin" ]; then
    echo "ERROR: could not locate the TEamo environment to install TE-Aid" >&2
    exit 1
fi
if [ ! -f "$TE_AID_SCRIPT" ]; then
    echo "ERROR: $TE_AID_SCRIPT not found. Clone TEamo with --recurse-submodules" >&2
    exit 1
fi
cat > "$TEAMO_PREFIX/bin/TE-Aid" <<EOF
#!/usr/bin/env bash
# Generated by TEamo configure.sh: runs the TE-Aid submodule
exec bash "$TE_AID_SCRIPT" "\$@"
EOF
chmod +x "$TEAMO_PREFIX/bin/TE-Aid"
echo "TE-Aid installed in the TEamo environment ($TEAMO_PREFIX/bin/TE-Aid)"

# ---- Optional: TE discovery (RepeatModeler2 + Heliano) ----------------------

if $DISCOVERY; then
    if teamo_has BuildDatabase RepeatModeler gt rnabob dialign2-2 && teamo_has_rpkg seqinr bedtoolsr; then
        echo "Module 'discovery' already installed in the TEamo environment"
    else
        add_layer discovery
    fi

    if [ -x "heliano/bin/heliano" ] && [ -x "heliano/bin/heliano_cons" ]; then
        echo "Heliano already configured"
    else
        echo "Configuring Heliano"
        (cd heliano && $SOLVER run -n TEamo bash configure.sh)
    fi
else
    echo "Skipping TE discovery (run 'bash configure.sh --discovery' to enable it)"
fi

# ---- Optional: TE annotation (RepeatMasker + OneCode + JBrowseR) ------------

if $ANNOTATION; then
    if teamo_has RepeatMasker perl && teamo_has_rpkg JBrowseR; then
        echo "Module 'annotation' already installed in the TEamo environment"
    else
        add_layer annotation
    fi
else
    echo "Skipping TE annotation (run 'bash configure.sh --annotation' to enable it)"
fi

# ---- Optional: Nextflow pipeline + HiTE environment -------------------------

if $NF_MODULE; then
    echo "Configuring Nextflow pipeline (optional module)"
    if teamo_has nextflow datasets seqkit; then
        echo "Module 'pipeline' already installed in the TEamo environment"
    else
        add_layer pipeline
    fi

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

    # Some MCHelper databases are stored with git LFS: if the repository was
    # cloned without git-lfs, replace the pointer files with the real content
    $SOLVER run -n TEamo python3 scripts/fetch_lfs_files.py MCHelper MCHelper/db/*.zip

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
