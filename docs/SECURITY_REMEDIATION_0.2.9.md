# Seda 0.2.9 – Sicherheitskorrekturen (2026-12-10)

Basis-Commit `47134a8a729769d704f9be4721d9282446d40df5`. Schema bleibt 2.
Keine neuen Abhängigkeiten. `chrono`, `rustls-pemfile`, OpenSSL und die
übrigen in `deny.toml` gesperrten Crates bleiben verboten. Die Lizenz bleibt
Apache-2.0.

Seda ist der interne HTTP-Hop hinter SeDat. TLS und Post-Quantum-Transport
gehören an den Rand, nicht in diesen Prozess. Netz- und Prozessisolation sind
getrennt nachzuweisen.

## XR-SEDA-002 – absolute Request-Frist

`DeadlineStream` setzt vor jedem Lese- und Schreibaufruf die verbleibende Zeit
bis zu einem festen Zeitpunkt. Die Frist umfasst PROXY-Preamble, HTTP-Header
und die Antwort. Eine Verbindung kann die Frist nicht mehr verlängern, indem
sie langsam einzelne Bytes sendet. Die 503-Antwort bei `max_connections` ist
auf 100 ms begrenzt, damit die Accept-Schleife nicht blockiert.

## XR-SEDA-003 / XR-SEDA-004 – Admin-Socket

Der Elternordner muss ein echtes Verzeichnis sein und dem Benutzer gehören,
der den Socket bindet. In der Unit ist das root, weil der Privilege-Drop erst
danach erfolgt. Gruppen- und Other-Bits sind verboten (`0700`). Der Socket
selbst bleibt `0600`.

Es gibt eine Admin-Sitzung. Sie läuft nicht mehr in einem unbegrenzt erzeugten
Thread. Die Sitzung dauert höchstens 10 Sekunden, akzeptiert 16 Befehle und
bricht Zeilen ab 256 Byte ab. Befehle sind `status`, `reload`, `help` und
`quit`.

0.2.9 hat jeden vorhandenen Pfad abgelehnt, auch einen eigenen alten Socket.
Dadurch scheitert ein Neustart, sobald der Socket-Inode liegen bleibt.
[0.2.10](SECURITY_REMEDIATION_0.2.10.md) ersetzt nur einen per `lstat`
erkannten Socket und lässt normale Dateien und Symlinks stehen.

## XR-SEDA-005 – Content

Site-Walks folgen keinen Symlinks. Jeder Symlink-Eintrag bricht das Laden der
Site ab. Vor dem Einlesen prüft Seda die Dateigröße gegen das verbleibende
`max_content_bytes` und begrenzt den anschließenden Read zusätzlich. Ein
gewachsenes File kann das Limit dadurch nicht überschreiten.

Das Staging-Verzeichnis bleibt eine Pflicht des Betreibers: unveränderlich und
nicht von der Anwendung beschrieben. Handle-relative Walks ohne Follow und ein
gemeinsames Speicherbudget für den überlappenden Reload sind offen.

## XR-SEDA-006 – Deny-Graph

`deny.toml` prüft zusätzlich `aarch64-unknown-linux-gnu` und
`aarch64-pc-windows-msvc`. Die Targets sind konfiguriert; eigene Builds und
Advisory-Läufe für ARM64 stehen noch aus.

## Offen

- Reload-Arbeit (Config lesen, Content laden) liegt nicht unter der
  10-Sekunden-Frist der Admin-Sitzung.
- Keine Peer-Credentials (`SO_PEERCRED`) am Admin-Socket.
- Vorfahren-Symlinks und der Abstand zwischen Prüfung und `open` sind nicht
  race-frei.
- Während eines Reloads können alte und neue Site-Kopien gleichzeitig im
  Speicher liegen.
- Ein Same-User-Angreifer im privaten Socket-Verzeichnis bleibt im
  Vertrauensbereich, solange Peer-Credentials fehlen.

Aktueller Katalog inklusive HTTP-Serving-Lücken:
[STATUS.md](STATUS.md).
