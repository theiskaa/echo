#!/bin/bash
# Makes the download for Omarchy in linux/dist, Echo-<version>-omarchy.tar.gz: the program, built for each processor
# Omarchy runs on, and everything omarchy/install.sh puts in place. FFmpeg's source goes beside it. It needs Docker, and
# nothing else of the computer it runs on.
set -euo pipefail

cd "$(dirname "$0")/../.."
docker buildx build --file linux/release/Dockerfile --output type=local,dest=linux/dist .
