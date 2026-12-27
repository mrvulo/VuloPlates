# VuloPlates auf CurseForge hochladen

Projekt-ID: 1909180 (steht als `X-Curse-Project-ID` in `VuloPlates.toc`).

## Projekt anlegen (einmalig)

| Feld | Eintrag |
|---|---|
| Name | VuloPlates |
| Kurzbeschreibung | Enemy nameplates for World of Warcraft: Forever: health, cast bar, threat colours, debuffs, target effects, and an Overpower alert for warriors. |
| Hauptkategorie | Unit Frames |
| Lizenz | MIT License |
| Logo | `docs/logo.png` (512 x 512) |
| Beschreibung | Inhalt von `docs/curseforge-description.md`, als Markdown einfügen |
| Bilder | zwei bis vier Screenshots aus dem Spiel, siehe unten |

## Datei hochladen

| Feld | Eintrag |
|---|---|
| Datei | `VuloPlates-0.1.0.zip` |
| Anzeigename | VuloPlates 0.1.0 |
| Art | Beta, bis alles im Spiel bestätigt ist, danach Release |
| Spielversion | World of Warcraft: Forever, 1.60.1 |
| Änderungsliste | der Abschnitt `0.1.0` aus `CHANGELOG.md`, als Markdown |
| Abhängigkeiten | keine |

## Screenshots

1. Eine Gegnergruppe im Kampf, eine Plakette mit laufender Zauberleiste.
2. Das eigene Ziel mit Schwächungszaubern und dem Überwältigen-Symbol.
3. Das Einstellungsfenster mit der Vorschau oben.

## Neue Version packen

`## Version` in `VuloPlates.toc` und den Abschnitt in `CHANGELOG.md` anpassen,
committen, dann `python3 tools/pack.py`. Die ZIP liegt in `../_release/`.
