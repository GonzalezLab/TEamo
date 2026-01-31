#!/bin/bash
#
# Start TEammo in developer mode
# This enables the delete button (red trash icon) for advanced users
#
# ⚠️ WARNING: Developer mode enables destructive operations that can
# permanently delete all data for a sample. Use with caution!

set -e  # Exit on error

export DEV_MODE=true

DATA_DIR="data/dev/msa/0_raw"
FASTA_FILE="chr.fasta"
FASTA_PATH="$DATA_DIR/$FASTA_FILE"
FASTA_URL="https://github.com/annaprotasio/TE_ManAnnot/raw/refs/heads/main/tutorial_data/chr.fasta"

mkdir -p "$DATA_DIR"

if [[ ! -f "$FASTA_PATH" ]]; then
  echo "Downloading $FASTA_FILE..."
  wget "$FASTA_URL" -O "$FASTA_PATH"
  cp "$FASTA_PATH" "data/dev/msa/assembly_for_TEammo.fasta"
else
  echo "$FASTA_FILE already exists, skipping download."
fi

Rscript TEammo_app.R
