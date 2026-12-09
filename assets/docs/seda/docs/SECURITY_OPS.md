# Seda – Security & Operations

- Default-Bind `127.0.0.1:9080`; nur Loopback, private und Link-Local-Adressen.
- TCP-Peer-Allowlist vor jeder Auswertung von PROXY v1/v2.
- Begrenzte Verbindungen, Header, Timeouts und Content-Größe.
- Site-Root- und Symlink-Escape-Prüfung; Request-Auslieferung ohne Dateisystem.
- Unix: optionaler Group-/User-Drop, Admin-Socket `0600`, SIGHUP sowie systemd
  notify/watchdog.

Windows hat derzeit keinen Admin-Socket, SIGHUP oder Privilege-Drop.
Die eingebetteten `/sedat`- und `/seda`-Pfade sind konfigurierbar.

## Kryptografie-Grenze

Seda bleibt ein HTTP-Backend ohne TLS, Zertifikate, RSA oder ECDSA. TLS und
Schlüsselmaterial gehören ausschließlich zu SeDat am Edge. Neue RSA-/ECDSA-,
OpenSSL-, `chrono`- und `rustls-pemfile`-Abhängigkeiten sind gesperrt.

Der SeDat-Migrationspfad inventarisiert zuerst reale Clients und Zertifikate,
erzwingt danach TLS 1.3 mit bevorzugtem X25519 und ersetzt RSA/ECDSA durch
Ed25519, sobald ACME, WebPKI und alle unterstützten Clients kompatibel sind.
Ein standardisierter hybrider X25519+ML-KEM-Modus folgt erst nach stabiler
Unterstützung in rustls und dem gesamten CA-/Client-Ökosystem. Eigene
Kryptografie ist verboten.

## Sicherheitsbericht

Die Repository-Skripte `scripts/security-report.sh` und
`scripts/security-report.ps1` prüfen eigenen Code, Tests, alle Cargo-
Abhängigkeiten, RustSec, Lizenz-/Quellenregeln und erzeugen eine CycloneDX-SBOM.
Details stehen in der Security Policy des Repositorys.
