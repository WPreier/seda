# Seda – Status und offene Punkte

Dieses Dokument und das Projekt sind unter der [Apache License 2.0](../LICENSE) lizenziert.

Stand: **0.2.11**, Schema **2** (2026-12-10). Seda ist als synchrones
HTTP/1.1-Backend hinter SeDat produktionsfähig. TLS, HTTP/2 und HTTP/3 gehören
an den SeDat-Edge und sind hier absichtlich nicht geplant.

## Vorhanden

- Mehrere benannte Site-Listener in einem Prozess; Content vollständig im RAM
- Trust 2B: Allowlist-Peers, PROXY v1/v2 oder plain HTTP laut `proxy.protocol`
- Fail-closed Config-Lifecycle (`--resetconfig`, `--validate`, aktive Kopie)
- Atomarer Reload über Admin-Socket / SIGHUP; Listener- und Metrics-Adressen
  erfordern einen Neustart
- Eingebettete Demo-Doku `/sedat` und `/seda`, eingebettete 404-Seite
- Absolute Request-Frist, Admin-Sitzungslimit, Privilege-Drop, systemd
  notify/watchdog
- Optionaler Prometheus-Listener nur auf Loopback
- Linux-Installationspfad und `scripts/update-seda.sh`

## Offen (Härtung)

Dokumentiert auch in
[SECURITY_REMEDIATION_0.2.9.md](SECURITY_REMEDIATION_0.2.9.md) und
[SECURITY_REMEDIATION_0.2.10.md](SECURITY_REMEDIATION_0.2.10.md):

| Thema | Ist-Zustand |
|-------|-------------|
| Reload-Dauer | Config- und Content-Laden liegen außerhalb der 10-Sekunden-Admin-Frist |
| Admin-Auth | Kein `SO_PEERCRED`; Same-User im privaten Socket-Verzeichnis gilt als vertrauenswürdig |
| Content-Walk | Symlinks werden abgelehnt; Prüfung und `open` sind nicht race-frei |
| Reload-Speicher | Alte und neue Site-Kopien können gleichzeitig im RAM liegen |
| ARM64 | Targets in `deny.toml` konfiguriert; eigene Builds und Advisory-Läufe fehlen |
| CI-Sicherheit | Workflow prüft fmt/test/clippy; `cargo deny` / `cargo audit` laufen lokal über die Security-Scripts |

## Offen (HTTP-Serving)

| Thema | Ist-Zustand |
|-------|-------------|
| URL-Dekodierung | Request-Pfade werden nicht percent-decoded; Dateinamen mit Leerzeichen/Umlauten treffen nicht |
| Idle-Timeout | `idle_timeout_secs` verkürzt nur die Request-Frist; Keep-alive gibt es nicht (`Connection: close`) |
| Caching / Range | Kein ETag, kein `Last-Modified`, kein `304`, kein `206` |
| Host-Header | HTTP/1.1 ohne `Host` wird trotzdem bedient |
| Graceful Stop | Kein SIGTERM-Pfad, der laufende Antworten geordnet zu Ende schreibt |
| Große Antworten | Die absolute Request-Frist gilt auch für das Schreiben der Antwort |

## Plattform

Unter Windows werden HTTP und Config unterstützt. Unix-Admin-Socket, SIGHUP,
Privilege-Drop und systemd-Integration fehlen dort bewusst.

## Altlasten im Arbeitsbaum

- Ein untracked Nested-Checkout `seda/` (historisch ~0.2.2) gehört nicht zum
  Release und wird nicht committed.
- `.cursor/` ist lokal und bleibt untracked.
- `examples/README.md` zeigt Schema-1-Beispiele nur noch als Migrationshinweis;
  Produktion nutzt Schema 2.
