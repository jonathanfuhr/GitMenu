# GitMenu

Eine Mac-App für die Menüleiste. Sie listet alle Repos deines GitHub-Kontos auf und erledigt für die lokalen Klone Pull, Push, Fetch und Branch-Wechsel. Repos, die noch nicht auf dem Mac liegen, lassen sich mit Ordnerauswahl klonen.

```
THD-Projektuebersicht   ↓1     ▸  Im Browser öffnen
                                  ~/Claude/BackupJob
                                  Branch: main ▸
                                  ────
                                  Pull (1 neuer Commit)
                                  Push
                                  Fetch
                                  ────
                                  Im Terminal öffnen
                                  In VS Code öffnen
                                  In Claude öffnen
                                    Weiter: Synology-Hetzner Backup-Strategie
                                  ────
                                  Codezeilen zählen
── Nur auf GitHub ──
Brandvault                     ▸  Im Browser öffnen
                                  Clonen …
                                  Vorhandenen Ordner zuweisen …
```

Hinter dem Namen steht der Kurzstatus: `● 3` geänderte Dateien, `↑2` Commits zum Pushen, `↓1` Commits zum Pullen (Stand des letzten Fetch).

## Bauen und starten

Voraussetzung: macOS 14 oder neuer, Xcode bzw. die Command Line Tools.

```bash
./scripts/build-app.sh
```

```bash
open build/GitMenu.app
```

Mit `./scripts/build-app.sh --install` landet die App zusätzlich in `/Applications`. Danach kann man im Menü „Beim Anmelden starten“ einschalten.

## Anmeldung bei GitHub

„Mit GitHub verbinden …“ bietet zwei Wege:

- **GitHub-CLI mitbenutzen:** Ist `gh` installiert und angemeldet, holt sich GitMenu das Token bei jedem Laden frisch über `gh auth token`. Gespeichert wird dabei nichts.
- **Eigenes Token:** Ein Personal Access Token (classic, Bereich `repo`). Es wird im Schlüsselbund gespeichert (Dienst `de.fuhrzwei.GitMenu`).

Für Push, Pull und Clone über HTTPS gibt GitMenu dieses Token an git weiter. Andere Zugangsdaten für github.com (etwa aus osxkeychain) werden dabei übergangen, das Token taucht in keiner Befehlszeile auf. SSH-Remotes laufen wie gewohnt über deine Schlüssel.

## Wie lokale Repos gefunden werden

- Die Suchordner (Standard: `~/Claude`) werden bis zu 3 Ebenen tief nach Ordnern mit `.git` durchsucht. Bare-Repos, `node_modules`, `DerivedData` und `Pods` werden übersprungen.
- Zugeordnet wird über die Remote-Adresse (bevorzugt `origin`), nicht über den Ordnernamen.
- Was außerhalb der Suchordner geklont oder per „Vorhandenen Ordner zuweisen …“ hinzugefügt wird, merkt sich die App einzeln.
- Lokale Repos, die nicht zum Konto gehören, erscheinen ebenfalls unter „Auf diesem Mac“.

Der Status wird beim Öffnen des Menüs (höchstens alle 5 Sekunden) und jede Minute aktualisiert, die Repo-Liste von GitHub alle 10 Minuten oder mit „Aktualisieren“ (⌘R bei offenem Menü).

## Öffnen in Terminal, VS Code und Claude

Die drei Einträge erscheinen nur, wenn die jeweilige App installiert ist.

**In Claude öffnen** springt in den Code-Tab der Claude-App:

- Gibt es zum Repo schon eine (nicht archivierte) Claude-Code-Session, wird die zuletzt benutzte fortgesetzt (`claude://code/continue?session=…`). Die Unterzeile im Menü nennt ihren Titel.
- Sonst öffnet sich eine neue Session mit dem Repo-Ordner (`claude://code/new?folder=…`). Kennt die Claude-App den Ordner noch nicht, fragt sie zuerst, ob sie ihm vertrauen soll.
- Mit gedrückter ⌥-Taste wird daraus „Neue Session in Claude“, auch wenn es schon eine gibt.

Die Sessions liest GitMenu aus `~/Library/Application Support/Claude/claude-code-sessions` (nur lesend). Zugeordnet wird über den Ordner, in dem die Session angelegt wurde, Worktree-Sessions zählen also zu ihrem Repo. Das Dateiformat ist nicht dokumentiert. Ändert es sich, findet GitMenu keine Sessions mehr und startet immer eine neue.

## Codezeilen zählen

„Codezeilen zählen“ im Untermenü eines lokalen Repos öffnet ein Fenster mit Code-, Kommentar- und Leerzeilen: je Sprache, als Ordnerbaum und je Datei, jede Spalte sortierbar. Gezählt wird bei jedem Öffnen neu und nur im Speicher. Anders als VS Code Counter legt GitMenu keinen `.VSCodeCounter`-Ordner und keine anderen Dateien im Repo an. „Als Markdown kopieren“ legt das Ergebnis als Tabellen in die Zwischenablage.

Gezählt wird wie mit VS Code Counter in den Standardeinstellungen:

- **Welche Dateien:** was git kennt, dazu neue, nicht ignorierte Dateien (`git ls-files --cached --others --exclude-standard`). Ausgelassen werden `node_modules`, `.vscode`, `.VSCodeCounter`, `.gitignore` und `.DS_Store`. Dateien in Sprachen, die VS Code Counter nicht kennt (Bilder, `.txt` ohne Sprache …), zählen nicht mit.
- **Sprachen und Kommentarzeichen:** übernommen aus VS Code Counter und den Sprachdefinitionen von VS Code, siehe `Sources/GitMenuCore/CodeLanguages.swift`.
- **Zeilenarten:** Eine Zeile ist Kommentar, wenn sie mit einem Kommentar beginnt und kein Code darauf steht. Zeilen in Blockkommentaren sind Kommentar, auch leere, Zeilen in mehrzeiligen Strings sind Code. Die leere Zeile nach dem letzten Zeilenumbruch zählt als Leerzeile mit.

Doppelklick auf eine Datei öffnet sie in VS Code, ein Rechtsklick bietet „Im Finder zeigen“. ⌘R zählt neu, Esc oder ⌘W schließt das Fenster.

## Verhalten bei Problemen

GitMenu löst nichts automatisch auf. Bei Konflikten, im Weg stehenden lokalen Änderungen, abgelehntem Push oder auseinandergelaufenen Branches erscheint ein Dialog mit Hinweis und dem Knopf „Im Terminal öffnen“. Git fragt dabei nie nach einer Eingabe: Merge-Nachrichten werden unverändert übernommen, und hängende Übertragungen brechen nach 30 Sekunden ab.

## Entwicklung

```bash
swift test
```

```bash
swift run GitMenu --dump --gh
```

`--dump` gibt das komplette Menü als Text aus, ohne Menüleiste. `--gh` nutzt dafür die Anmeldung der GitHub-CLI, ohne sie zu speichern.

```bash
swift run GitMenu --count ~/GitHub/GitMenu
```

`--count <Ordner>` gibt die Codezeilen als Markdown aus, `--show-count <Ordner>` startet die App und öffnet gleich das Fenster dazu.

Die Sprachtabelle wird aus der installierten VS-Code-Counter-Erweiterung und den Sprachen von VS Code erzeugt (braucht Node):

```bash
node scripts/make-code-languages.mjs > Sources/GitMenuCore/CodeLanguages.swift
```

| Ordner | Inhalt |
|---|---|
| `Sources/GitMenuCore` | GitHub-API, git-Aufrufe, Repo-Suche und Zuordnung, Zeilenzähler, ohne Oberfläche |
| `Sources/GitMenu` | Menüleisten-App (AppKit): Menü, Dialoge, Anmeldung, Einstellungen, Codezeilen-Fenster (SwiftUI) |
| `Tests/GitMenuCoreTests` | Parser-Tests, Zeilenzähler und Git-Tests gegen ein lokales Bare-Repo |
| `Support/Info.plist` | App-Bundle (`LSUIElement`: kein Dock-Symbol) |
| `Support/AppIcon.icns` | App-Icon, erzeugt von `swift scripts/make-icon.swift Support/AppIcon.icns` |

Die App ist ad-hoc signiert und nicht in einer Sandbox, weil sie git in beliebigen Ordnern aufrufen muss. Für die Weitergabe an andere Macs müsste sie mit einer Developer ID signiert und notarisiert werden.

## Noch offen

- Anmeldung über eine eigene GitHub-OAuth-App (Device Flow) statt gh oder Token
- Commit aus dem Menü (mit Nachricht)
- Fortschrittsanzeige beim Klonen großer Repos
- Suchfeld, wenn die Liste lang wird
