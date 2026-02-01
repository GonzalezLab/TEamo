#!/bin/bash
# 
# Start TEammo in developer mode
# This enables the delete button (red trash icon) for advanced users
#
# ⚠️ WARNING: Developer mode enables destructive operations that can
# permanently delete all data for a sample. Use with caution!

set -e  # Exit on error

export DEV_MODE=true
Rscript TEammo_app.R
