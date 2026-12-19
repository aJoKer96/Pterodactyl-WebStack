#!/bin/bash
set -Eeuo pipefail
cd "$(dirname "$0")"
bash tests/validate.sh
if command -v docker >/dev/null 2>&1; then
    docker build --pull -t pterodactyl-webstack:test .
    bash tests/smoke.sh pterodactyl-webstack:test
else
    echo 'Docker not found. Image and runtime checks skipped.'
fi
