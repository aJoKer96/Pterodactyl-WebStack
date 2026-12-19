# Pterodactyl-WebStack 0.1.2

Eine Website pro Wings-Container. Debian 13 Slim liefert Apache 2.4 mit mod_rewrite, PHP 8.4 über mod_php sowie MariaDB 11.8. phpMyAdmin 5.2.3 kommt aus dem offiziellen Archiv mit SHA256-Prüfung. TLS endet am vorgeschalteten Proxy.

## Bestand aktualisieren

Vor dem Push die [Update-Anleitung](SECURITY-UPDATES.md) lesen. Das bestehende Egg mit Tag `0.1.0` bekommt die neuen Builds beim nächsten Image-Pull. Das alte Egg bleibt im PHP-Kompatibilitätsmodus. Das neue Egg aktiviert für die Website standardmäßig eingeschränkte PHP-Dateipfade.

## Neue Instanz

1. Erfolgreichen Build in GitHub Actions abwarten. Wings braucht Lesezugriff auf `ghcr.io/ajoker96/pterodactyl-webstack:0.1.2`. Das Egg liegt in `egg/egg-webstack.json`. Startup als `/opt/webstack/start.sh` belassen.
2. Zwei unterschiedliche interne TCP-Allocations von 1024 bis 65535 wählen. Beispiel mit `172.18.0.1:15400` für die Website und `172.18.0.1:15404` für phpMyAdmin. `SERVER_PORT` kommt von Wings. `PHPMYADMIN_PORT` im Egg auf die zweite Portnummer setzen. Die tatsächliche Bridge-Adresse und Erreichbarkeit auf der Node prüfen.
3. Beide Ports vor direktem Internetzugriff schützen. Nur die Website über den [NGINX-Proxy](https://github.com/aJoKer96/Pterodactyl_NGINX-Proxy) veröffentlichen. Das Beispiel `nginx/example-site.conf` ist für einen nativen Host-NGINX gedacht. phpMyAdmin ausschließlich in einem geschützten Verwaltungsnetz bzw. per VPN nutzen. Das Entfernen eines VHosts schließt keinen veröffentlichten Docker-Port.
4. Unterschiedliche Konten für `DATABASE_USER` und `DATABASE_ADMIN_USER` wählen. Diese Variablen und `DATABASE_NAME` dienen der Erstinitialisierung. Beim ersten Start erzeugt der Stack Zufallspasswörter. Weitere Starts verwenden den Bestand. Auf `[webstack] ready` warten.
5. Die Beispielseite vor dem Überschreiben intern prüfen. `curl -fsS http://172.18.0.1:15400/__webstack/rewrite-test` sollte `mod_rewrite=ok` liefern. Danach die Website unter `public/` einspielen. Bei fehlender `index.php` oder `.htaccess` erzeugt der Start eine Beispieldatei.

## Persistente Dateien unter /home/container

| Pfad | Zweck |
| --- | --- |
| `public/` | Website und eigene .htaccess |
| `config/app/database.env` | Bei jedem Start erzeugte Kopie nur mit DB_HOST, DB_PORT, DB_NAME, DB_USER und DB_PASSWORD |
| `config/database.env` | Maßgebliche Zugangsdaten einschließlich Admin und Root. Nur für die Verwaltung |
| `config/phpmyadmin.secret` | Persistentes Cookie-Geheimnis |
| `database/` | MariaDB, nur Container-Loopback 127.0.0.1 auf TCP 3306 |
| `run/`, `tmp/`, `logs/` | Laufzeitdateien, Sitzungen und Logs |

PHP-Anwendungen können `parse_ini_file('/home/container/config/app/database.env', false, INI_SCANNER_RAW)` nutzen. Nie Zugangsdaten ausgeben oder im Webroot ablegen. Dateien unter `config/app/` sind im eingeschränkten Modus für die Website lesbar.

## Konsole

`help` zeigt alle erlaubten Befehle. `status` prüft beide Prozesse und eine angemeldete Datenbankabfrage. `check` prüft die Apache-Konfiguration. `versions` zeigt die Softwareversionen. Die Konsole führt keine freien Shell-Befehle aus. Stoppen über das Panel.

## Tests

`bash tests/validate.sh` prüft die Quellen mit Bash und Python 3. `bash validate.sh` startet bei vorhandenem Docker zusätzlich einen lokalen Build und Laufzeittests für beide PHP-Modi mit einem temporären Volume. Die CI prüft die drei PHP-Pakete, die Standardseite, Rewrite, phpMyAdmin per HTTP, eine Datenbankabfrage aus PHP, die Trennung der Konfiguration und den Neustart mit bestehenden Daten.

[Wartung, Scans und Wiederherstellung](SECURITY-UPDATES.md)
