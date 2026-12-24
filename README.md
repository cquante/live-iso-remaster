# live-iso-remaster

Bash-Skripte, die aus einer originalen ISO von Linux Mint oder LMDE eine angepasste Live-ISO bauen: andere Sprache, aktuelle Pakete, KDE oder MATE als Oberfläche. Die neue ISO startet auf denselben Wegen wie das Original (BIOS, UEFI, USB) und lässt sich normal installieren.

> **English summary:** Bash scripts that turn an original Linux Mint or LMDE ISO into a customised live ISO (language, updates, KDE or MATE desktop). Run the numbered scripts in order. The script output is in English, this documentation is in German. This is an independent project, not affiliated with or endorsed by Linux Mint. Licensed under GPL-3.0-or-later.

Dies ist ein unabhängiges Projekt. Es gehört nicht zu Linux Mint und wird von dort weder unterstützt noch geprüft. ISOs sind hier nicht enthalten; die Originale gibt es auf [linuxmint.com](https://www.linuxmint.com/).

## Voraussetzungen

- ein Linux auf Debian- oder Ubuntu-Basis und ein normaler Benutzer mit `sudo`-Rechten
- Internetverbindung und etwa 25 GB freier Speicherplatz
- diese Pakete:

```bash
sudo apt install squashfs-tools xorriso genisoimage rsync
sudo apt install qemu-system-x86 qemu-utils   # nur zum Testen
```

## Ablauf

Alle Skripte werden als normaler Benutzer im Projektordner gestartet und fragen bei Bedarf nach dem `sudo`-Passwort.

```bash
./1-prepare.sh ~/Downloads/linuxmint-27-cinnamon-64bit.iso
./2.01-change-lang.sh
./2.02-upgrade.sh
./2.20-kde.sh
./3-mk-iso.sh
./10-test-img.sh
./5-finish.sh
```

Die fertige ISO liegt danach unter `ISOs/`, zum Beispiel `linuxmint-27-kde-64bit-de-20261224.iso`.

Version, Oberfläche und Architektur werden aus dem Dateinamen gelesen. Die Original-ISO darf deshalb nicht umbenannt werden.

| Skript | Aufgabe |
|---|---|
| `1-prepare.sh <ISO>` | Original entpacken und die Umgebung vorbereiten |
| `2.00-login-chroot.sh` | im System der ISO von Hand arbeiten |
| `2.01-change-lang.sh` | Sprache, Tastatur und Zeitzone wählen, Sprachpakete installieren |
| `2.02-upgrade.sh` | Pakete aktualisieren |
| `2.03-dist-upgrade.sh`, `2.04-full-upgrade.sh` | Pakete aktualisieren und dabei bei Bedarf andere entfernen |
| `2.05-kernel-upgrade.sh` | neuesten Standard-Kernel installieren |
| `2.06-fix-broken.sh` | beschädigte Paketabhängigkeiten reparieren |
| `2.20-kde.sh` | auf KDE umstellen (`kde-standard`) |
| `2.21-kde-full.sh` | auf KDE mit allen Programmen umstellen (`kde-full`) |
| `2.30-mate.sh` | auf MATE umstellen |
| `3-mk-iso.sh` | aufräumen und die neue ISO erstellen |
| `4-reopen.sh` | die Umgebung nach `3-mk-iso.sh` für weitere Änderungen wieder öffnen |
| `5-finish.sh` | Einhängungen lösen und temporäre Dateien löschen |
| `10-test-img.sh` | die neue ISO in QEMU starten |
| `11-test-img-hdd.sh` | die neue ISO in QEMU mit leerer Festplatte starten, um die Installation zu testen |
| `99-xxx-cancel.sh` | abbrechen und aufräumen (wie `5-finish.sh`) |

Die 2.xx-Skripte sind alle optional.

> **Wichtig:** Den Ordner `temp/` nie von Hand löschen, solange die Umgebung offen ist. Darin sind `/dev`, `/proc` und `/sys` des eigenen Rechners eingehängt. Immer `./5-finish.sh` verwenden.

Wenn ein Schritt Fehler meldet, stehen die Einzelheiten in `temp/error.log`. `./5-finish.sh` erst danach starten.

## Unterstützte Versionen

Deutsche Bootmenüs gibt es für Linux Mint 17 bis 22.3 und 27 sowie für LMDE 3 bis 7, englische für die meisten davon. Bei anderen Sprachen bleibt das Bootmenü des Originals erhalten.

Im Dezember 2026 in einer virtuellen Maschine gebaut und gestartet:

- Linux Mint 17.3, 18.3, 19.3, 20.3, 21, 21.3, 22.3 und 27
- LMDE 3, 4, 5, 6 und 7

Die übrigen Versionen haben eigene Vorlagen, wurden mit dem aktuellen Stand aber nicht erneut getestet.

## Bekannte Einschränkungen

- **Linux Mint 18.3:** Cinnamon oder MATE lassen sich nicht auf KDE umstellen, weil `kde-standard` in den Paketquellen fehlt. Für KDE die KDE-ISO von 18.3 verwenden.
- **Linux Mint 17.3 mit KDE:** Einzelne Beschriftungen bleiben englisch.
- **LMDE mit KDE:** Die Live-Sitzung meldet sich nicht automatisch an (getestet mit LMDE 7).
- **LMDE 3 bis 5:** Ein Teil der Pakete liegt nicht mehr auf den Debian-Servern. Sprachpakete oder Aktualisierungen können deshalb fehlschlagen.
- **KDE mit altem Kernel in QEMU:** Linux Mint 19.3 bleibt ohne vorheriges Upgrade schwarz, weil dem Kernel der Treiber für die Grafik `-vga std` fehlt. Mit `-vga virtio` startet die ISO.

## Aufbau

- `SCRIPTS/globals.sh`: Pfade und Einstellungen
- `SCRIPTS/library.sh`: gemeinsame Funktionen
- `DATA/<Distribution>/<Version>/<Architektur>/<Sprache>/`: Vorlagen für die Bootmenüs. `<Version>`, `<Desktop>`, `<UUID>` und `<Locale>` werden beim Erstellen der ISO ersetzt.

Der Branch `vor-mint-27` enthält die Skripte vor der Unterstützung von Linux Mint 27 zum Vergleich.

## Lizenz

Copyright (C) 2025-2026 Christian Quante

Dieses Programm ist freie Software. Es darf unter den Bedingungen der GNU General Public License, wie von der Free Software Foundation veröffentlicht, weitergegeben und verändert werden, entweder nach Version 3 der Lizenz oder (nach eigener Wahl) nach jeder späteren Version. Es wird ohne jede Gewährleistung bereitgestellt. Der vollständige Text steht in [LICENSE](LICENSE). Das gilt für alle Branches.

### Herkunft der Bootmenü-Vorlagen

Die Dateien unter `DATA/` sind übersetzte und angepasste Fassungen der Bootmenüs aus den originalen ISOs von Linux Mint und LMDE. Teile davon stammen aus [live-build](https://salsa.debian.org/live-team/live-build) des Debian-Live-Teams (GPL-3.0-or-later):

- Copyright (C) 2016-2020 The Debian Live team
- Copyright (C) 2016-2017 Raphaël Hertzog
- Copyright (C) 2006-2015 Daniel Baumann

### Marken

Linux Mint ist eine Marke des Linux-Mint-Projekts, Linux® ist eine eingetragene Marke von Linus Torvalds. Die Namen dienen hier nur dazu, die unterstützten Systeme zu benennen. Wer selbst gebaute ISOs weitergeben möchte, sollte vorher die [Regeln von Linux Mint zu Name und Logo](https://blog.linuxmint.com/?p=209) lesen.
