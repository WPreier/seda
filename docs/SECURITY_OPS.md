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
sind begrenzt. Site-Roots verbieten `..`; kanonische Pfade und Symlinks dürfen
den Root nicht verlassen. Nach dem Laden bedient der Request-Pfad keine
Dateisystemzugriffe. Auf Unix bindet Seda Listener und Admin-Socket vor dem
optionalen Group-/User-Drop.

## Betrieb

Der Unix-Admin-Socket hat Modus `0600` und unterstützt `status`, `reload`,
`help`, `quit`. SIGHUP nutzt denselben serialisierten, fail-closed Reload.
`deploy/seda.service` aktiviert systemd notify/watchdog und Härtungsoptionen.
Windows unterstützt derzeit keinen Admin-Socket, SIGHUP oder Privilege-Drop.

Die eingebetteten Demo-Pfade `/sedat` und `/seda` sind standardmäßig aktiv und
können über `[embedded_docs] enabled = false` deaktiviert werden.

## Kryptografie-Grenze

Seda spricht ausschließlich HTTP im vertrauenswürdigen Backend-Netz und besitzt
keine TLS-, Zertifikats-, RSA- oder ECDSA-Implementierung. Diese Grenze bleibt
verbindlich: TLS und Schlüsselmaterial gehören zu SeDat am Edge. Neue
RSA-/ECDSA-, OpenSSL-, `chrono`- und `rustls-pemfile`-Abhängigkeiten sind in
`deny.toml` gesperrt.

Für den gemeinsamen Stack gilt als Ziel:

1. SeDat inventarisiert ausgehandelte TLS-Versionen, Gruppen und
   Zertifikat-Signaturalgorithmen.
2. TLS 1.3 wird verpflichtend und X25519 zur bevorzugten Schlüsselvereinbarung.
3. Ed25519-Zertifikate ersetzen RSA/ECDSA nach ACME-, WebPKI- und
   Client-Kompatibilitätstests.
4. Ein standardisierter hybrider X25519+ML-KEM-TLS-1.3-Modus folgt erst nach
   produktiver Unterstützung in rustls und im gesamten Client-/CA-Ökosystem.

Ed25519 (Signatur) und X25519 (Schlüsselvereinbarung) erfüllen unterschiedliche
Aufgaben. Es wird keine eigene Kryptografie implementiert und kein
inkompatibler Zertifikatswechsel ohne Canary-/Rollback-Nachweis durchgeführt.

## Wiederholbarer Sicherheitsbericht

[`../SECURITY.md`](../SECURITY.md) beschreibt Installation und Ausführung.
`scripts/security-report.sh` und `scripts/security-report.ps1` prüfen eigenen
Code, Tests, den vollständigen Cargo-Graphen, RustSec-Advisories,
Lizenz-/Quellenregeln und verbotene Crates. Bei installiertem
`cargo-cyclonedx` entsteht zusätzlich eine CycloneDX-JSON-SBOM. Fehlende
Sicherheitstools lassen den Bericht bewusst fehlschlagen.
