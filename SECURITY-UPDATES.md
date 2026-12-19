# WebStack 0.1.2 einspielen

## Vor dem Push prüfen

- Der Push auf `main` aktualisiert bei Erfolg auch die rollenden Tags `0.1.0`, `0.1.1`, `php8.4` und `latest`. Das kann bestehende Server beim nächsten Image-Pull betreffen. Für einen kontrollierten Wechsel vorab den bisherigen Digest bzw. Build-Tag sichern und gegebenenfalls fest einstellen. Erst an einer Kopie testen.
- Unterstützt wird das mitgelieferte Startup `/opt/webstack/start.sh`. Individuelle Startkommandos und freie Shell-Befehle in der Konsole entfallen.
- Das vom ursprünglichen Stack erzeugte `config/database.env` bleibt erhalten. Der Parser akzeptiert die acht ursprünglichen Schlüssel, lokale Standardadresse und Port, einfache Namen und Passwörter aus Buchstaben, Zahlen und `._~-`. Eigene Shell-Ausdrücke, Anführungszeichen, Sonderformate, identische App-/Admin-Namen oder Symlinks vorab prüfen. Bei ungültigen Daten bricht der Start ab. Die Datei nicht löschen und die Datenbank nicht neu initialisieren.
- `config/app/database.env` ist ab jetzt eine generierte Datei. Vorhandene eigene Dateien an diesem Pfad vorher sichern und verschieben.

## Sicher wechseln

1. Vor dem Wechsel das alte Egg und die Startup-Einstellungen exportieren. Bisherigen Build-Tag oder Image-Digest dokumentieren. Datenbank konsistent sichern, Server sauber stoppen und den vollständigen Inhalt von `/home/container` inklusive Datenbank, Website, Konfiguration und Geheimnissen sichern. Wiederherstellbarkeit prüfen.
2. Erfolgreiche Veröffentlichung in GitHub Actions prüfen. Bei Bedarf auf der Node `docker pull ghcr.io/ajoker96/pterodactyl-webstack:0.1.2` ausführen. Für die ersten Tests kann das alte Egg mit dem aktualisierten Kompatibilitätstag bleiben. Ein normaler Panel-Start mit Image-Pull genügt. Kein Reinstall nötig.
3. Ohne neue Egg-Variable verwendet der Stack `compat`. Nach dem ersten Start die Website auf `/home/container/config/app/database.env` umstellen. Den tatsächlichen PHP-Code mit einem Testzugriff prüfen.
4. Für `restricted` das vorhandene Egg aus `egg/egg-webstack.json` aktualisieren und die Auswahl des Images sowie beide Ports je Instanz kontrollieren. Die neue Variable ist standardmäßig `restricted`. Bei mehreren Servern am gleichen Egg vorher **alle** Anwendungen prüfen oder ein eigenes Test-Egg nutzen. Bei Bedarf vor Start `WEBSTACK_PHP_SCOPE=compat` einstellen.
5. Im Panel starten. `status` und `check` ausführen. Website, Uploads, Login und Datenbank testen. Auf der Node `docker exec <ID> dpkg-query -W php8.4-cli php8.4-common libapache2-mod-php8.4` prüfen. Die ID aus `docker inspect -f '{{.Image}}' <ID>` mit `docker image inspect -f '{{.Id}}' <Image:Tag>` für den tatsächlich ausgewählten Tag vergleichen.
6. Bei PHP-Pfadproblemen zunächst auf `compat` zurückstellen und neu starten. Für vollständiges Rollback Server stoppen, altes Egg und frühere Einstellungen sowie den gesicherten Build wieder auswählen. Bei inkompatiblem Datenbankstand konsistenten Backup-Stand wiederherstellen. Ein rollender Versionsalias taugt nicht zum Downgrade.

## Grenzen

`restricted` begrenzt über `php_admin_value open_basedir` den normalen PHP-Dateizugriff des Website-VHosts auf `public/`, `config/app/`, `tmp/web/`, `/etc/ssl/certs` und `/usr/share/zoneinfo`. Eigene Frameworks mit Dateien oberhalb von `public/` benötigen eine Anpassung. Sessions liegen im eingeschränkten Modus separat. Beim Wechsel kann eine neue Anmeldung nötig sein.

Alle Dienste laufen weiterhin unter derselben UID. [open_basedir](https://www.php.net/manual/en/ini.core.php#ini.open-basedir) ist eine zusätzliche PHP-Beschränkung. Sie isoliert weder Prozesse noch Shell-Befehle, CLI-PHP oder Panel-Dateizugriff. Für fremden Code Admin-Geheimnisse und Datenbank in einen eigenen Dienst mit getrennter Identität auslagern.

Die CI verlangt mindestens `8.4.29-1~deb13u1` für PHP CLI, Common und das Apache-Modul gemäß [DSA-6720-1](https://security-tracker.debian.org/tracker/DSA-6720-1). phpMyAdmin 5.2.3 bleibt fest eingebunden. [GHSA-hmm7-jqq6-vwhr](https://github.com/advisories/GHSA-hmm7-jqq6-vwhr) betrifft die WebAuthn-Prüfung. Der Zugang gehört in ein geschütztes Verwaltungsnetz. Die Versionsprüfung vergleicht den Pin mit dem [offiziellen Feed](https://www.phpmyadmin.net/home_page/version.json). Bei Abweichung die [Veröffentlichung](https://www.phpmyadmin.net/downloads/) prüfen, Version und SHA256 für das Archiv all-languages.tar.gz im Dockerfile zusammen aktualisieren und testen.

## Automatische Wartung

- Der Workflow `build-image.yml` baut bei Push auf `main`, täglich um 03:23 UTC und auf manuellen Aufruf. Pull Requests nach `main` führen Tests und Scan ohne Veröffentlichung aus. Nur Läufe auf `main` außerhalb eines Pull Requests veröffentlichen das geprüfte Image. Eindeutige Tags sind `build-<Run-ID>-<Versuch>`. Für einen festen Stand den Digest sichern. Wings wird nicht automatisch neu gestartet.
- APT, Buildx, Image-Build, Scanner-Downloads und Push erhalten Wiederholungsversuche. Fehlgeschlagene Container-Tests verhindern die Veröffentlichung. Trivy prüft das erzeugte Image als TAR ohne Docker-Socket. HIGH- und CRITICAL-Funde erscheinen als Warnung im Build und mit Paketdetails im Log. Sie blockieren keine neuen Debian-Patches. Ein technisch fehlgeschlagener Scan verhindert den Push. Den Trivy-Pin in `scripts/scan.sh` separat überprüfen.
- Dependabot prüft Actions und Dockerfile wöchentlich. Vorschläge vor dem Merge testen. Debian bleibt im Zweig 13.
- `maintenance.yml` prüft täglich um 15:41 UTC für **beide** öffentlichen Repos, ob innerhalb von 48 Stunden ein geplanter Build auf `main` erfolgreich war. Der separate Job schlägt bei Überfälligkeit oder Abfragefehlern fehl. Benachrichtigungen für fehlgeschlagene GitHub Actions im eigenen Konto prüfen. Bei deaktivierten Zeitplänen in beiden Repos bleibt auch die Gegenprüfung aus.
- Unabhängige Kontrolle auf einem anderen Rechner mit Python 3.9 oder neuer und Internetzugang per `python3 scripts/maintenance.py` aus dem Checkout. Exitcode 1 als Alarm in die eigene Überwachung einbinden. Beispiel für einen bereits überwachten Cron-Host, Pfad anpassen und Alarmzustellung testen.

```cron
17 19 * * * /usr/bin/python3 /opt/Pterodactyl-WebStack/scripts/maintenance.py
```

GitHub kann [geplante Workflows nach 60 Tagen ohne Aktivität deaktivieren](https://docs.github.com/en/actions/how-tos/manage-workflow-runs/disable-and-enable-workflows). Bei Alarm die Actions-Seite prüfen und deaktivierte Workflows wieder einschalten. Ein manueller Lauf kann ein Image kurzfristig erneuern. Die Überfälligkeitsprüfung wartet bewusst auf einen erfolgreichen Zeitplanlauf.
