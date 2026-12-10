# Seda – Security & Operations

Dieses Dokument und das Projekt sind unter der [Apache License 2.0](../LICENSE) lizenziert.

## Netzwerk und Trust

- Default-Bind ist `127.0.0.1:9080`. Global routbare und Wildcard-Adressen
  werden abgelehnt; private und Link-Local-Netze sind für getrennte
  Proxy-Backend-Netze erlaubt.
- TCP-Peers müssen in `trust.allowed_peers` stehen. Die Liste darf nicht leer
  sein. PROXY v1/v2 wird ausschließlich nach dieser Prüfung vertraut.
- Forwarded-HTTP-Header werden nur protokolliert, nicht authentifiziert.

## Härtung und Grenzen

Verbindungen, Headeranzahl/-größe, Request-/Idle-Zeit und geladener Site-Content
sind begrenzt. Die Request-Frist ist absolut und gilt für PROXY-Preamble,
Header und Antwort, auch für die kurze 503-Antwort bei Überlast. Site-Roots
verbieten `..`. Jeder Symlink im Baum bricht das Laden ab; der Root muss ein
echtes Verzeichnis sein. Nach dem Laden bedient der Request-Pfad keine
Dateisystemzugriffe. Auf Unix bindet Seda Listener und Admin-Socket vor dem
optionalen Group-/User-Drop. Der Socket-Elternordner gehört dem bindenden
Benutzer und hat Modus `0700`.

## Betrieb

Der Unix-Admin-Socket hat Modus `0600` und unterstützt `status`, `reload`,
`help`, `quit`. Eine Sitzung dauert höchstens 10 Sekunden, akzeptiert 16
Befehle und Zeilen bis 256 Byte. SIGHUP nutzt denselben serialisierten,
fail-closed Reload. Die Reload-Arbeit selbst ist nicht Teil der 10-Sekunden-Frist.
`deploy/seda.service` aktiviert systemd notify/watchdog und Härtungsoptionen.
Windows unterstützt derzeit keinen Admin-Socket, SIGHUP oder Privilege-Drop.

Die eingebetteten Demo-Pfade `/sedat` und `/seda` sind standardmäßig aktiv und
können über `[embedded_docs] enabled = false` deaktiviert werden.

Offene Härtungs- und Serving-Punkte (Reload-Zeitgrenze, Peer-Credentials,
race-freier Content-Walk, URL-Dekodierung, Graceful-Stop u. a.) stehen in
[STATUS.md](STATUS.md).

## Kryptografie-Grenze

Seda spricht ausschließlich HTTP im vertrauenswürdigen Backend-Netz und besitzt
keine TLS-, Zertifikats-, RSA- oder ECDSA-Implementierung. Diese Grenze bleibt
verbindlich: TLS und Schlüsselmaterial gehören zu SeDat am Edge. Neue
RSA-/ECDSA-, OpenSSL-, `chrono`- und `rustls-pemfile`-Abhängigkeiten sind in
`deny.toml` gesperrt.

Die eingebettete SeDat-Dokumentation lehnt TLS 1.0/1.1, SSLv2/3 und eine feste
OpenSSL-Abhängigkeit bereits ab. Ihre Empfehlung für TLS 1.2/1.3 ist nicht
veraltet. Änderungen an dieser Edge-Policy gehören in das SeDat-Repository und
benötigen eigene Kompatibilitäts- und Rollback-Tests.

## Wiederholbarer Sicherheitsbericht

[`../SECURITY.md`](../SECURITY.md) beschreibt Installation und Ausführung.
`scripts/security-report.sh` und `scripts/security-report.ps1` prüfen eigenen
Code, Tests, den vollständigen Cargo-Graphen, RustSec-Advisories,
Lizenz-/Quellenregeln und verbotene Crates. Bei installiertem
`cargo-cyclonedx` entsteht zusätzlich eine CycloneDX-JSON-SBOM. Fehlende
Sicherheitstools lassen den Bericht bewusst fehlschlagen.
