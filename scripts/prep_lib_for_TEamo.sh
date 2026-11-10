#!/usr/bin/env bash
#SBATCH --output=slurm.%j.out
#SBATCH --error=slurm.%j.err
#SBATCH --partition=normal
#SBATCH --cpus-per-task=8
#SBATCH --mem-per-cpu=4GB
#SBATCH --threads-per-core=2
#SBATCH --job-name=pTEamo

set -euo pipefail
eval "$(conda shell.bash hook)"

conda activate TEamo

LAUNCH_DIR="$(pwd)"

OUTDIR="data"
PERC_SSR=60
EXT_NUCL=500
NUM_ITE=16
THREADS="${SLURM_CPUS_PER_TASK:-4}"

usage() {
    echo "Usage: sbatch prep_lib_for_TEamo.sh -s D_melanogaster -m test1 -b diptera_odb12 -g MCHelper/Test_dir/fasta_input/Dmel_genome.fna.gz -f MCHelper/Test_dir/fasta_input/TE_lib_toy.fa"
    echo "To skip MCHelper auto: sbatch prep_lib_for_TEamo.sh -s D_melanogaster -m test1 -b diptera_odb12 -g MCHelper/Test_dir/fasta_input/Dmel_genome.fna.gz -f MCHelper/Test_dir/fasta_input/TE_lib_toy.fa -a"
    echo "Run from the TEamo directory"
    echo "Options:"
    echo "  -s <string>   Species name (A-Z, a-z, _ only)"
    echo "  -m <string>   Strain name (A-Z, a-z, _ only)"
    echo "  -b <string>   BUSCO database name e.g. nematoda_odb10"
    echo "  -g <file>     Path to genome fasta"
    echo "  -f <file>     Path to TE library fasta"
    echo "  -a            Skip running MCHelper auto if this flag provided"
    echo "  -h            Show this help message"
    exit 1
}

SKIP_AUTO=false

# --- PARSE COMMAND LINE ARGUMENTS ---
while getopts "s:m:b:g:f:ha" opt; do
    case "${opt}" in
        s) SPECIES="${OPTARG}" ;;
        m) STRAIN="${OPTARG}" ;;
        b) BUSCO_DB="${OPTARG}" ;;
        g) GENOME="${OPTARG}" ;;
        f) TE_FAMILIES="${OPTARG}" ;;
        a) SKIP_AUTO=true ;;
        h) usage ;;
        *) usage ;;
    esac
done

if [ -z "${SPECIES:-}" ] || [ -z "${STRAIN:-}" ] || [ -z "${BUSCO_DB:-}" ] || [ -z "${GENOME:-}" ] || [ -z "${TE_FAMILIES:-}" ]; then
    echo "Error: Missing required arguments." >&2
    usage
fi


GENOME=$(realpath ${GENOME})
TE_FAMILIES=$(realpath ${TE_FAMILIES})


# Decompress if it ends with .gz
if [[ "${GENOME}" == *.gz ]]; then
    echo "Decompressing gzipped genome"
    gunzip -k -f "${GENOME}"
    GENOME="${GENOME%.gz}"
fi


# if curations done before it will be mchelper, otherwise use db with added seqs from previous curations
if [ -f "${LAUNCH_DIR}/data/db/allDatabases.clustered_rename.fa" ]; then
    DB_FILE="${LAUNCH_DIR}/data/db/allDatabases.clustered_rename.fa"
else
    DB_FILE="${LAUNCH_DIR}/MCHelper/db/allDatabases.clustered_rename.fa"
fi
echo "Using MCHelper database: ${DB_FILE}"

# where the outputs will go
PUBLISH_DIR="${LAUNCH_DIR}/${OUTDIR}/${SPECIES}/${STRAIN}/MCH_output"
RAW_DIR="${LAUNCH_DIR}/${OUTDIR}/${SPECIES}/${STRAIN}/0_raw"
RM2_DIR="${LAUNCH_DIR}/${OUTDIR}/${SPECIES}/${STRAIN}/RM2_output"

WORK_DIR="work/prep_lib_for_TEamo/${SPECIES}/${STRAIN}"
mkdir -p "${WORK_DIR}"
cd "${WORK_DIR}"

MERGED_HMM="${BUSCO_DB}_ALL.hmm"

if [ ! -f "${MERGED_HMM}" ]; then

# get BUSCO lib if not exist already
echo "Downloading BUSCO database..."
busco --download "${BUSCO_DB}"
cat busco_downloads/lineages/${BUSCO_DB}/hmms/*.hmm > "${MERGED_HMM}"

else

echo "Found existing ${MERGED_HMM}, skipping download step."

fi

mkdir -p AutoCurated AutoCurated/MI_MCH KeptModels
mkdir -p scripts

cp "${LAUNCH_DIR}/scripts/make_fasta_from_blast.sh" scripts/
chmod +x scripts/make_fasta_from_blast.sh

if [ "$SKIP_AUTO" = true ]; then
    echo "Skipping MCHelper auto step because -a flag was provided."
    # Make dummy logs and copy library when skipping
    echo "MCHelper finished" > mchelper_automatic.log
    echo "TE Aid successfully ran" > complete-incomplete.log
    cp "${TE_FAMILIES}" AutoCurated/curated_sequences_NR.fa

elif [ -f AutoCurated/curated_sequences_NR.fa ]; then
    echo "Found existing autocurated MCHelper library, skipping MCHelper auto."
else
    echo "Running MCHelper automatic"
    python3 "${LAUNCH_DIR}/MCHelper/MCHelper.py" \
        -r A  \
        -a F \
        --input_type fasta \
        -l "${TE_FAMILIES}" \
        -g "${GENOME}" \
        -b "${MERGED_HMM}" \
        -o AutoCurated \
        -c 1 \
        -t "${THREADS}" \
        --db_file "${DB_FILE}" \
        -s "${PERC_SSR}" \
        -e "${EXT_NUCL}" \
        -x "${NUM_ITE}" \
        -v Y > mchelper_automatic.log
fi


echo "Splitting complete and incomplete models..."
python3 "${LAUNCH_DIR}/scripts/complete_incomplete.py" \
    -i AutoCurated/curated_sequences_NR.fa \
    -o CompleteIncomplete \
    -t "${THREADS}" > complete-incomplete.log

mkdir -p CompleteIncomplete/CompleteModels/KeptModels CompleteIncomplete/IncompleteModels
cp CompleteIncomplete/curated_sequences_NR.incomplete.fa CompleteIncomplete/IncompleteModels/incomplete_models.fa
cp CompleteIncomplete/curated_sequences_NR.complete.fa CompleteIncomplete/CompleteModels/KeptModels
cp CompleteIncomplete/curated_sequences_NR.complete.fa CompleteIncomplete/CompleteModels/tmp_curated_sequences_NR.complete.fa


# Check if the log file exists AND contains the phrase
MANUAL_LOG="CompleteIncomplete/CompleteModels/mchelper_manual.log"
if [ -f "$MANUAL_LOG" ] && grep -q "MCHelper with TE-Aid successfully run" "$MANUAL_LOG"; then
    echo "MCHelper with TE-Aid has already run successfully. Skipping..."
else
echo "Running TE Aid via MCHelper"
python3 "${LAUNCH_DIR}/MCHelper/MCHelper.py" \
    -r T \
    --input_type fasta \
    -l CompleteIncomplete/CompleteModels/tmp_curated_sequences_NR.complete.fa \
    -g "${GENOME}" \
    -o CompleteIncomplete/CompleteModels/MI_MCH \
    -t "${THREADS}" \
    --db_file "${DB_FILE}" \
    -s "${PERC_SSR}" \
    -e "${EXT_NUCL}" \
    -x "${NUM_ITE}" \
    -v Y > "${MANUAL_LOG}"
fi

if [ -f "$MANUAL_LOG" ] && grep -q "Consensus were extended successfully!" "$MANUAL_LOG"; then
    echo "Consensus already extended, skipping"
else

echo "Extending consensus seqs"
Rscript -e "source('${LAUNCH_DIR}/R/extend_consensus.R'); \
    extend_consensus(genome='${GENOME}', \
    fasta_in='CompleteIncomplete/CompleteModels/tmp_curated_sequences_NR.complete.fa', \
    outdir='CompleteIncomplete/CompleteModels/MI_MCH/MSA_extended', cores=${THREADS}, \
    logFile='CompleteIncomplete/CompleteModels/mchelper_manual.log' \
)"
fi


echo "DONE. Copying outputs to data folder"
mkdir -p "${PUBLISH_DIR}"
cp -r ./* "${PUBLISH_DIR}/"

# copy other stuff so app works
mkdir -p "${RAW_DIR}"
cp "${GENOME}" "${RAW_DIR}/assembly_for_TEamo.fasta"
mkdir -p "${RM2_DIR}"
cp "${TE_FAMILIES}" "${RM2_DIR}/User-rawLib.fa"
echo "Dummy rmod.log for ${TE_FAMILIES}" > "${RM2_DIR}/${SPECIES}_${STRAIN}-rmod.log"

echo "Done! Outputs written to ${PUBLISH_DIR}"