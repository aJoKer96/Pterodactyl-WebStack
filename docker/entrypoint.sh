#!/bin/bash
set -Eeuo pipefail
cd /home/container
# Only the fixed startup shipped in the Egg is supported.
if [[ ${STARTUP:-/opt/webstack/start.sh} != /opt/webstack/start.sh ]]; then
    echo '[webstack] Set STARTUP to /opt/webstack/start.sh' >&2
    exit 1
fi
exec /opt/webstack/start.sh
