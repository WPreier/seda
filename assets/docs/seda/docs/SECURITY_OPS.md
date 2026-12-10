# Seda – Security & Operations

- Default-Bind `127.0.0.1:9080`; nur Loopback, private und Link-Local-Adressen.
- TCP-Peer-Allowlist vor jeder Auswertung von PROXY v1/v2.
- Begrenzte Verbindungen, Header, Timeouts und Content-Größe. Die
  Request-Frist gilt absolut für Preamble, Header und Antwort.
- Site-Roots verbieten `..` und jeden Symlink. Request-Auslieferung ohne
  Dateisystem.
- Unix: optionaler Group-/User-Drop nach dem Binden. Admin-Socket `0600` in
  einem Elternverzeichnis `0700` des bindenden Benutzers. SIGHUP sowie systemd
  notify/watchdog.

Windows hat derzeit keinen Admin-Socket, SIGHUP oder Privilege-Drop.
Die eingebetteten `/sedat`- und `/seda`-Pfade sind konfigurierbar.

## Kryptografie-Grenze

Seda bleibt ein HTTP-Backend ohne TLS, Zertifikate, RSA oder ECDSA. TLS und
Schlüsselmaterial gehören ausschließlich zu SeDat am Edge. Neue RSA-/ECDSA-,
OpenSSL-, `chrono`- und `rustls-pemfile`-Abhängigkeiten sind gesperrt.

Die eingebettete SeDat-Dokumentation lehnt TLS 1.0/1.1, SSLv2/3 und eine feste
OpenSSL-Abhängigkeit bereits ab. Ihre Empfehlung für TLS 1.2/1.3 ist nicht
veraltet. Änderungen an dieser Edge-Policy gehören in das SeDat-Repository und
benötigen eigene Kompatibilitäts- und Rollback-Tests.

## Sicherheitsbericht

Die Repository-Skripte `scripts/security-report.sh` und
`scripts/security-report.ps1` prüfen eigenen Code, Tests, alle Cargo-
Abhängigkeiten, RustSec, Lizenz-/Quellenregeln und erzeugen eine CycloneDX-SBOM.
Details stehen in der Security Policy des Repositorys.
