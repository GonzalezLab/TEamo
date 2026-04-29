#!/bin/bash
#SBATCH --no-requeue
#SBATCH --mem 4G
#SBATCH --partition=long
#SBATCH --output=slurm.%j.out
#SBATCH --error=slurm.%j.err

# Setup signal handling for job cancellation
trap 'kill -TERM $pid 2>/dev/null' TERM INT

# Run command in background
"$@" -ansi-log false & pid=$!

# Wait for completion
wait $pid
exit $?
