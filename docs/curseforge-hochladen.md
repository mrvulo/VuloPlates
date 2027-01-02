# VuloPlates auf CurseForge hochladen

Projekt-ID: 1909180 (steht als `X-Curse-Project-ID` in `VuloPlates.toc`).

## Projekt anlegen (einmalig)

| Feld | Eintrag |
|---|---|
| Name | VuloPlates |
| Kurzbeschreibung | Enemy nameplates for Forever, Classic Era, Season of Discovery, Burning Crusade Anniversary and Titan Reforged: casts, threat, debuffs, quest progress. |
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
| Spielversion | World of Warcraft: Forever 1.60.1, Classic Era 1.15.9, Burning Crusade Anniversary 2.5.6, Titan Reforged 3.80.2 (beim automatischen Hochladen aus der Zeile `## Interface`) |
| Änderungsliste | der Abschnitt `0.1.0` aus `CHANGELOG.md`, als Markdown |
| Abhängigkeiten | keine |

## Screenshots

1. Eine Gegnergruppe im Kampf, eine Plakette mit laufender Zauberleiste.
2. Das eigene Ziel mit Schwächungszaubern und dem Überwältigen-Symbol.
3. Das Einstellungsfenster mit der Vorschau oben.

## Automatisch hochladen (wie bei VuloBiom)

Einmalig (erledigt am 27.12.2026):

1. GitHub-Repo `mrvulo/VuloPlates` anlegen und den Code hochladen.
2. Auf https://legacy.curseforge.com/account/api-tokens einen Token erzeugen.
3. Ihn im Repo unter Settings, Secrets and variables, Actions als
   `CF_API_KEY` speichern. Er steht nie in einer Datei und nie in einem Chat.

Danach je Version: `## Version` in `VuloPlates.toc` und den Abschnitt in
`CHANGELOG.md` anpassen, committen, `git tag vX.Y.Z` und den Tag pushen. Der Packager
(`.github/workflows/release.yml`, `.pkgmeta`) lädt sie zu CurseForge und GitHub
hoch. Eine Version, die schon von Hand hochgeladen wurde, bekommt keinen Tag:
0.1.0 kam von Hand, der erste Tag ist also `v0.1.1`.

## Von Hand packen

`python3 tools/pack.py`. Die ZIP liegt in `../_release/`.
