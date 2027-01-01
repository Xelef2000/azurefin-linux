#!/bin/bash
set -euo pipefail
cd "$(dirname "$0")/.."
export AZUREFIN_WORK="$PWD/work/ubuntu"
bash scripts/make-srpm.sh --sources-only
podman run --rm --network none -e JOBS="${JOBS:-14}" -v "$PWD:/src:Z" localhost/azurefin74-build:fc44 bash /src/ubuntu/compile.sh
bash ubuntu/pack.sh
