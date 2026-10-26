#!/bin/bash
#
# Start TEamo in developer mode
# This enables the delete button (red trash icon) for advanced users
#
# ⚠️ WARNING: Developer mode enables destructive operations that can
# permanently delete all data for a sample. Use with caution!
#
# ⚠️ SECURITY WARNING: This script starts a web server that serves files
# from the ./data directory. In development mode (NODE_ENV=development),
# directory listings are enabled which may expose sensitive data. Ensure
# this is only run in secure, trusted environments and never expose the
# server to the public internet without proper access controls.

set -e  # Exit on error

export DEV_MODE=false

# Parse optional --credentials / -c flag
# Usage: ./run_app.sh --credentials /path/to/credentials.tsv
#        ./run_app.sh -c credentials.tsv
# When a credentials file is supplied the app starts in demo mode (login gate
# is shown). When omitted, the app opens directly without any login prompt.
CREDENTIALS_FILE=""
while [[ $# -gt 0 ]]; do
  case "$1" in
    --credentials|-c)
      if [[ -z "${2:-}" ]]; then
        echo "ERROR: --credentials requires a file path argument" >&2
        exit 1
      fi
      CREDENTIALS_FILE="$2"
      shift 2
      ;;
    *)
      echo "Unknown argument: $1" >&2
      exit 1
      ;;
  esac
done

if [[ -n "$CREDENTIALS_FILE" ]]; then
  if [[ ! -f "$CREDENTIALS_FILE" ]]; then
    echo "ERROR: credentials file not found: $CREDENTIALS_FILE" >&2
    exit 1
  fi
  export CREDENTIALS_FILE
  echo "Demo mode enabled — credentials: $CREDENTIALS_FILE"
fi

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

# 2. Node deps (using pinned versions from package.json)
if [ ! -d node/node_modules ]; then
  npm install --prefix node
fi

# 3. Launch Shiny app
echo "Starting Shiny..."
Rscript TEamo_app.R &
SHINY_PID=$!

# 4. Esperar a Shiny (with timeout)
MAX_RETRIES=600  # 300 seconds total (60 * 0.5s)
RETRY_COUNT=0
echo "Waiting for Shiny to start..."
until curl -s http://127.0.0.1:38421 >/dev/null; do
  RETRY_COUNT=$((RETRY_COUNT + 1))
  if [ $RETRY_COUNT -ge $MAX_RETRIES ]; then
    echo "ERROR: Shiny failed to start within timeout period (30 seconds)"
    echo "Shiny process status:"
    if kill -0 $SHINY_PID 2>/dev/null; then
      echo "  Shiny process is still running (PID: $SHINY_PID)"
    else
      echo "  Shiny process has terminated"
    fi
    echo "Please check for errors above or ensure curl is installed"
    cleanup
    exit 1
  fi
  sleep 0.5
done
echo "Shiny started successfully"

# 5. Lanzar Node
echo "Starting Node proxy..."
node node/server.js &
NODE_PID=$!

echo
echo "App available at:"
echo "  http://localhost:3001/"
echo

# 6. Esperar
wait
