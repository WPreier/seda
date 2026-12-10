# Seda 0.2.10 – Neustart und Unit (2026-12-10)

0.2.9 ist die fachliche Härtung. 0.2.10 korrigiert zwei Folgen, die einen
Start mit der mitgelieferten Unit und mit einem liegen gebliebenen Socket
verhinderten. Schema bleibt 2. Keine neuen Abhängigkeiten.

## Socket-Elternverzeichnis

Die Unit startet als root und legt `/run/seda` an. `RuntimeDirectoryMode` ist
`0700`, passend zur Prüfung beim Binden. `ConfigurationDirectoryMode` bleibt
`0750`.

Gehört das Elternverzeichnis bereits dem bindenden Benutzer und ist nur zu
weit (`0755`/`0750`), setzt Seda die Rechte auf `0700`. Ein fremdes
Verzeichnis wird nicht verändert und der Start endet mit einem Fehler. Der
Fehlertext nennt den bindenden Benutzer, nicht `server.user`: der Drop auf
`seda` erfolgt erst nach dem Binden.

Produktion soll den Socket nicht in `state_dir` legen. Dieses Verzeichnis muss
für den unprivilegierten Prozess erreichbar bleiben; der Socket-Ordner darf
von diesem Konto nicht beschreibbar sein. Der dokumentierte Pfad ist
`/run/seda/admin.sock`.

## Liegen gebliebener Socket

`lstat` entscheidet:

- Socket-Inode: der Verzeichniseintrag wird ersetzt und neu gebunden.
- Symlink, normale Datei oder anderes: der Pfad bleibt, der Start bricht ab.

`unlink` entfernt den letzten Pfadbestandteil und folgt ihm nicht. Die frühere
Variante hat `exists` plus `remove_file` auf beliebige Einträge angewendet.
Die Ablehnung jedes Eintrags in 0.2.9 hat dafür jeden systemd-Neustart
außerhalb von `RuntimeDirectory` blockiert, weil der Socket-Inode nach dem
Prozessende liegen bleibt. `RuntimeDirectory` räumt `/run/seda` beim Stoppen
zusätzlich ab.

## Content-Tests

Ein Site-File über `max_content_bytes` wird abgelehnt. Unter Unix bricht ein
Symlink im Site-Root das Laden ab. Die kmbhelp-Inhalte unter
`/opt/malama/theweb`, `/opt/ppc/theweb2`, `/opt/tesign/theweb` und
`/opt/revier/theweb` enthalten beim Review keine Symlinks.

## Weiterhin offen

Dieselben Punkte wie in 0.2.9: Reload ohne eigene Zeitgrenze, keine
Peer-Credentials, keine race-freie Traversierung, kein zusätzliches Budget für
die gleichzeitige alte und neue Site-Kopie, keine ausgeführten ARM64-Builds.
Die vollständige Liste inklusive HTTP-Serving-Lücken steht in
[STATUS.md](STATUS.md).
