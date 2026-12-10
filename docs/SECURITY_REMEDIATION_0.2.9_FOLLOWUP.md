# Seda 0.2.9 – Korrektur nach dem Diagnose-Lauf

2026-12-10. GitHub-Lauf 48442291608, Job 148796851916: `rustfmt` meldete sechs
Formatierungsstellen. Der Compiler brach mit E0308 ab, weil die 503-Antwort
bei Überlast noch den rohen `TcpStream` an den Helfer übergab, der bereits
`DeadlineStream` erwartet.

Die Überlast-Antwort wird seit Commit `53ad409` mit einer eigenen 100-ms-Frist
geschrieben. `rustfmt` ist eingearbeitet. Tests prüfen eine bereits abgelaufene
Frist für Lesen und Schreiben sowie, dass eine normale Datei am Socket-Pfad
nicht gelöscht wird. `cargo fmt --check` im Diagnose-Workflow bricht bei
Abweichungen ab (`continue-on-error` ist entfernt).

Der Workflow archiviert exakt `GITHUB_SHA` und lädt das Archiv als Artifact.
Dafür braucht der Snapshot-Job `actions: write`; das setzt 0.2.10. Der
Diagnose-Job bleibt bei `contents: read`.

Kein Lauf wird hier als Freigabe für ARM64 oder für die offenen Punkte aus
[SECURITY_REMEDIATION_0.2.9.md](SECURITY_REMEDIATION_0.2.9.md) gewertet.
