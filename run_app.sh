#!/bin/bash
# 
# Start TEammo in developer mode
# This enables the delete button (red trash icon) for advanced users
#
# ⚠️ WARNING: Developer mode enables destructive operations that can
# permanently delete all data for a sample. Use with caution!

export DEV_MODE=true

#!/usr/bin/env bash
set -e

echo "== Starting JBrowseR Shiny app =="

cleanup() {
  echo
  echo "== Shutting down =="
  [[ -n "$SHINY_PID" ]] && kill $SHINY_PID 2>/dev/null || true
  [[ -n "$NODE_PID" ]] && kill $NODE_PID 2>/dev/null || true
  exit 0
}

trap cleanup INT TERM

# 1. Activar conda (si aplica)
# source ~/miniconda3/etc/profile.d/conda.sh
# conda activate jbrowse_env

# 2. Node deps
if [ ! -d node_modules ]; then
  npm install express http-proxy-middleware serve-index
fi

# 3. Lanzar Shiny
echo "Starting Shiny..."
#Rscript -e "shiny::runApp('TEammo_app.R', port=38421, host='127.0.0.1')" &
Rscript TEammo_app.R &
SHINY_PID=$!

# 4. Esperar a Shiny
until curl -s http://127.0.0.1:38421 >/dev/null; do
  sleep 0.5
done

# 5. Lanzar Node
echo "Starting Node proxy..."
node server.js &
NODE_PID=$!

echo
echo "App available at:"
echo "  http://localhost:3001/"
echo

# 6. Esperar
wait