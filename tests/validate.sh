#!/bin/bash
set -Eeuo pipefail
cd "$(dirname "$0")/.."
for file in docker/*.sh tests/*.sh scripts/*.sh validate.sh; do bash -n "$file"; done
python3 -m json.tool egg/egg-webstack.json >/dev/null
python3 -c 'import json;print(json.load(open("egg/egg-webstack.json"))["scripts"]["installation"]["script"])' | bash -n
source docker/credentials.sh
source docker/console.sh
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
CONFIG_DIR=$tmp
DB_ENV_FILE=$tmp/database.env
fatal() { echo "$*" >&2; exit 1; }
log() { echo "$*"; }
validate_identifier() { [[ $1 =~ ^[A-Za-z0-9_]{1,64}$ ]] || fatal 'bad name'; }
cat > "$DB_ENV_FILE" <<'DATA'
DB_HOST=127.0.0.1
DB_PORT=3306
DB_NAME=site
DB_USER=site
DB_PASSWORD=sample
DB_ADMIN_USER=operator
DB_ADMIN_PASSWORD=other
DB_ROOT_PASSWORD=third
DATA
load_credentials
write_app_credentials
test "$(stat -c %a "$CONFIG_DIR/app/database.env")" = 600
diff -u <(head -5 "$DB_ENV_FILE") "$CONFIG_DIR/app/database.env"
cp "$DB_ENV_FILE" "$tmp/original"
reject() { if (load_credentials) 2>/dev/null; then echo 'Expected rejection'; exit 1; fi; }
echo 'DB_PASSWORD=duplicate' >> "$DB_ENV_FILE"
reject
head -7 "$tmp/original" > "$DB_ENV_FILE"
reject
sed 's/^DB_ADMIN_USER=.*/DB_ADMIN_USER=site/' "$tmp/original" > "$DB_ENV_FILE"
reject
printf 'help\r\nunknown\n' > "$tmp/input"
exec 3<"$tmp/input"
console_loop <&3 > "$tmp/output" &
wait "$!"
grep -Fx 'help | status | check | versions' "$tmp/output"
grep -Fx 'Unknown command. Type help.' "$tmp/output"
echo 'Credential and console checks passed.'
python3 tests/maintenance.py
