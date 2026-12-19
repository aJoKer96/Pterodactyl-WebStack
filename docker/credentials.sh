# Data only. Never source the persistent env file as shell code.
load_credentials() {
    local line key value
    local -A seen=()
    [[ -s "$DB_ENV_FILE" && ! -L "$DB_ENV_FILE" ]] || fatal "Missing or invalid config/database.env"
    while IFS= read -r line || [[ -n "$line" ]]; do
        line="${line%$'\r'}"
        [[ -n "$line" && "$line" != \#* ]] || continue
        [[ "$line" == *=* ]] || fatal "Malformed config/database.env"
        key=${line%%=*}
        value=${line#*=}
        case "$key" in
            DB_HOST) [[ $value == 127.0.0.1 ]] || fatal "Invalid DB_HOST" ;;
            DB_PORT) [[ $value == 3306 ]] || fatal "Invalid DB_PORT" ;;
            DB_NAME|DB_USER|DB_ADMIN_USER) validate_identifier "$value" "$key" ;;
            DB_PASSWORD|DB_ADMIN_PASSWORD|DB_ROOT_PASSWORD)
                [[ "$value" =~ ^[a-zA-Z0-9._~-]+$ ]] || fatal "Invalid password format in config/database.env" ;;
            *) fatal "Unknown field in config/database.env" ;;
        esac
        [[ -z ${seen[$key]:-} ]] || fatal "Duplicate field in config/database.env"
        seen[$key]=1
        printf -v "$key" '%s' "$value"
    done < "$DB_ENV_FILE"
    [[ ${#seen[@]} == 8 ]] || fatal "Incomplete config/database.env"
    [[ "$DB_USER" != "$DB_ADMIN_USER" ]] || fatal "Application and admin accounts must differ"
    chmod 0600 "$DB_ENV_FILE"
}

write_app_credentials() {
    local dir="$CONFIG_DIR/app" temp
    [[ ! -L "$dir" ]] || fatal "Unexpected symlink in config/app"
    mkdir -p "$dir"
    chmod 0700 "$dir"
    temp=$(mktemp "$dir/.database.XXXXXXXX")
    printf 'DB_HOST=%s\nDB_PORT=%s\nDB_NAME=%s\nDB_USER=%s\nDB_PASSWORD=%s\n' \
        "$DB_HOST" "$DB_PORT" "$DB_NAME" "$DB_USER" "$DB_PASSWORD" > "$temp"
    mv -fT "$temp" "$dir/database.env"
}
