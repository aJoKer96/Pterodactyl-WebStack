#!/bin/bash
set -Eeuo pipefail
image=${1:?image required}
min=${MIN_PHP_DEB_VERSION:-8.4.29-1~deb13u1}
for package in php8.4-cli php8.4-common libapache2-mod-php8.4; do
    version=$(docker run --rm --entrypoint dpkg-query "$image" -W -f='${Version}' "$package")
    echo "$package $version"
    docker run --rm --entrypoint dpkg "$image" --compare-versions "$version" ge "$min"
done
docker run --rm --entrypoint mariadbd "$image" --version
docker run --rm --entrypoint apache2 "$image" -v
name="webstack-ci-$$"
volume="webstack-data-$$"
cleanup() {
    rc=$?
    if (( rc != 0 )); then docker logs "$name" 2>&1 || true; fi
    docker rm -f "$name" >/dev/null 2>&1 || true
    docker volume rm "$volume" >/dev/null 2>&1 || true
    exit "$rc"
}
trap cleanup EXIT
docker volume create "$volume" >/dev/null
for mode in compat restricted; do
    options=()
    if [[ $mode == restricted ]]; then options+=(-e WEBSTACK_PHP_SCOPE=restricted); fi
    docker run -di --name "$name" -v "$volume:/home/container" \
        -e STARTUP=/opt/webstack/start.sh -e SERVER_PORT=18081 -e PHPMYADMIN_PORT=18082 \
        -p 127.0.0.1::18081 -p 127.0.0.1::18082 "${options[@]}" "$image"
    web=http://$(docker port "$name" 18081/tcp)
    pma=http://$(docker port "$name" 18082/tcp)
    for i in $(seq 1 90); do
        if curl -fs --max-time 2 "$web/" | grep -q '^PHP=8\.4\.'; then break; fi
        [[ $(docker inspect -f '{{.State.Running}}' "$name") == true ]]
        sleep 2
    done
    curl -fsS --max-time 10 "$web/" | grep '^PHP=8\.4\.'
    curl -fsS --max-time 10 "$web/__webstack/rewrite-test" | grep -Fx 'mod_rewrite=ok'
    curl -fsS --max-time 10 "$pma/" -o /dev/null
    docker exec -i "$name" bash -c 'cat > public/ci.php' <<'PHP'
<?php
$cfg = parse_ini_file('/home/container/config/app/database.env', false, INI_SCANNER_RAW);
if (count($cfg) !== 5) exit('unexpected key count');
$conn = new mysqli($cfg['DB_HOST'], $cfg['DB_USER'], $cfg['DB_PASSWORD'], $cfg['DB_NAME']);
if ($conn->query('SELECT 1')->fetch_row()[0] !== '1') exit('database check failed');
session_start();
echo @is_readable('/home/container/config/database.env') ? 'compat' : 'restricted';
PHP
    [[ $(curl -fsS --max-time 10 "$web/ci.php") == "$mode" ]]
    docker exec "$name" rm public/ci.php
    if [[ $mode == compat ]]; then
        original=$(docker exec "$name" sha256sum config/database.env)
    else
        [[ $(docker exec "$name" sha256sum config/database.env) == "$original" ]]
    fi
    docker stop -t 60 "$name" >/dev/null
    [[ $(docker inspect -f '{{.State.ExitCode}}' "$name") == 0 ]]
    docker rm "$name" >/dev/null
done
echo 'Both scopes and restart with persistent data passed.'
