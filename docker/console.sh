console_loop() {
    local command
    while IFS= read -r command; do
        command="${command%$'\r'}"
        case "$command" in
            '') continue ;;
            help) log 'help | status | check | versions' ;;
            status)
                if kill -0 "$APACHE_PID" "$MARIADB_PID" 2>/dev/null && db_ready; then
                    log 'Apache and MariaDB running'
                else
                    log 'Service check failed'
                fi ;;
            check) /usr/sbin/apache2 -t -f "$APACHE_CONFIG" || log 'Apache check failed' ;;
            versions) php -v && /usr/sbin/apache2 -v && /usr/sbin/mariadbd --version || log 'Version check failed' ;;
            *) log 'Unknown command. Type help.' ;;
        esac
    done
}
