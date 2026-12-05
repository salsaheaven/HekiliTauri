# HekiliTauri

**Rotationshelfer für World of Warcraft Legion 7.3.5 – angepasst für den Privatserver Tauri.**
Fork von [Hekili](https://github.com/Hekili/hekili) 7.3.5.24 (letzte Legion-Version, Mai 2018) mit aktualisierten Aktionslisten, neuen Spezialisierungen und vielen Fehlerkorrekturen.

> 🇬🇧 *Short version:* A fork of the Hekili priority helper (7.3.5.24) for the Legion private server Tauri. Adds Balance Druid, Demonology and Destruction Warlock, updates many action lists to the final SimulationCraft 7.3.5 lists and fixes a number of bugs in the original. Docs are in German; the code comments are mixed German/English. See [docs/VIBECODING.md](docs/VIBECODING.md) for the development workflow.

Das Addon zeigt dir in Echtzeit, welche Fähigkeit als Nächstes dran ist. Grundlage sind die Prioritätslisten von SimulationCraft, ausgewertet gegen deinen tatsächlichen Spielzustand (Ressourcen, Buffs, Abklingzeiten, Gegnerzahl).

---

## Inhalt

- [Installation](#installation)
- [Bedienung](#bedienung)
- [Unterstützte Spezialisierungen](#unterstützte-spezialisierungen)
- [Was ist anders als im Original?](#was-ist-anders-als-im-original)
- [Für Entwickler*innen und Vibecoder*innen](#für-entwicklerinnen-und-vibecoderinnen)
- [Aufbau des Repositorys](#aufbau-des-repositorys)
- [Danksagung und Rechtliches](#danksagung-und-rechtliches)

---

## Installation

1. Den Ordner **`HekiliTauri`** aus diesem Repository nach `World of Warcraft/Interface/AddOns/` kopieren.
   (Über GitHub: *Code → Download ZIP*, entpacken, nur den Unterordner `HekiliTauri` kopieren. Fertige Pakete gibt es unter *Releases*.)
2. Falls vorhanden: das Original-Addon **Hekili** im Addon-Menü deaktivieren. Beide nutzen intern denselben Namen und dürfen nicht gleichzeitig laufen. HekiliTauri warnt im Chat, wenn das Original aktiv ist.
3. Einstellungen liegen getrennt in `HekiliTauriDB` – alte Hekili-Einstellungen bleiben unangetastet.

## Bedienung

- `/hekili` (oder `/hek`) öffnet die Einstellungen.
- **Hauptanzeige („Primary“):** große Symbolzeile, empfiehlt für die aktuell erkannte Gegnerzahl.
- **AOE-Anzeige:** kleines Einzelsymbol links daneben, zeigt die Empfehlung für 3+ Gegner.
- **Verschieben:** `/hekili` → *General* → Haken bei **Locked** entfernen, Anzeigen mit der Maus ziehen, wieder sperren.
- **Nur eine Anzeige:** `/hekili` → *Displays* → „AOE“ wählen → **Enabled** aus.
- Die kleine Zahl unten rechts am ersten Symbol ist die Anzahl erkannter Gegner.
- Kampfrausch/Heldentum und große Abklingzeiten lassen sich per Tastenkürzel ein-/ausschalten (siehe Einstellungen → *Toggles*).

## Unterstützte Spezialisierungen

| Klasse | Spezialisierung | Stand | Quelle der Liste |
|---|---|---|---|
| Druide | Gleichgewicht | **neu im Fork**, vollständig geprüft | SimC 7.3.5 final |
| Druide | Wildheit | geprüft | Original (finale 7.3.5-Liste) |
| Druide | Wächter | aktualisiert | SimC 7.3.5 final |
| Hexenmeister | Gebrechen | Fehler aus dem Original behoben | Original ≈ SimC final |
| Hexenmeister | Dämonologie | **neu im Fork** (inkl. Dämonen-Verfolgung) | SimC 7.3.5 final |
| Hexenmeister | Zerstörung | **neu im Fork** | SimC 7.3.5 final |
| Jäger | Tierherrschaft, Treffsicherheit, Überleben | geprüft, Salve-Fix | Original (finale 7.3.5-Listen) |
| Schamane | Elementar | aktualisiert + Verbesserungen aus Simulation/Kampflogs | SimC 7.3.5 final, angepasst |
| Schamane | Verstärkung | geprüft, Doom-Winds-Fix | Original (finale 7.3.5-Liste) |
| Todesritter | Frost, Unheilig | aus dem Original übernommen | Original |
| Dämonenjäger | Verwüstung, Rachsucht | aus dem Original übernommen | Original |
| Mönch | Braumeister, Windläufer | aus dem Original übernommen | Original |
| Paladin | Vergeltung, Schutz | aus dem Original übernommen | Original |
| Schurke | Täuschung | aus dem Original übernommen | Original |
| Krieger | Waffen, Furor, Schutz | aus dem Original übernommen | Original |

**Fehlt noch:** Magier, Priester (komplett), Schurke Meucheln/Gesetzlosigkeit, Todesritter Blut. Heiler unterstützt Hekili grundsätzlich nicht.

„Geprüft“ heißt: Liste Zeile für Zeile gegen die finale SimulationCraft-Liste verglichen, Werte gegen die Spelldatenbank geprüft, automatische Tests vorhanden. Details: [HekiliTauri/TESTBERICHT.md](HekiliTauri/TESTBERICHT.md).

## Was ist anders als im Original?

Kurzfassung (vollständig in [CHANGELOG.md](CHANGELOG.md)):

- **Neue Specs:** Gleichgewicht, Dämonologie, Zerstörung.
- **Aktuelle Listen:** Elementar und Wächter auf die finale SimC-7.3.5-Liste gehoben (das Original war teils Stand 7.3.0).
- **Fehlerkorrekturen im Original:** u. a. Doom Winds gab fälschlich Mahlstrom, Instabiles Gebrechen füllte alle Slots auf einmal, falsche Aura-IDs, `spell_targets`-Importfehler, Tastenbelegung für Aktionsplätze 73–120 verschoben, ElvUI-Leisten wurden nicht erkannt, Salve (Jäger) löste fälschlich einen GCD aus.
- **Einheitliche Anzeigen** für alle Schadens-Specs.
- **Chat-Warnung**, wenn das Original-Hekili parallel läuft.

## Für Entwickler*innen und Vibecoder*innen

Dieses Projekt ist komplett KI-gestützt entstanden („Vibecoding“): Ein Mensch testet im Spiel und meldet Auffälligkeiten, eine KI analysiert, ändert den Code und prüft jede Änderung mit einer nachgebauten WoW-Umgebung. Damit das reproduzierbar bleibt, liegt alles bei, was dafür nötig ist:

| Dokument | Wofür |
|---|---|
| [docs/VIBECODING.md](docs/VIBECODING.md) | **Hier anfangen.** Arbeitsweise, goldene Regeln, Rezepte (neue Spec, Fehlerbericht, Liste aktualisieren), Prompt-Vorlagen |
| [docs/ARCHITEKTUR.md](docs/ARCHITEKTUR.md) | Wie Hekili 7.3.5 intern funktioniert, Datenformate, teuer gelernte Fallstricke |
| [docs/SPEC-NOTIZEN.md](docs/SPEC-NOTIZEN.md) | Technische Details der neuen/geänderten Specs (Gleichgewicht, Hexer, Elementar, Anzeigen) |
| [docs/WERKZEUGE.md](docs/WERKZEUGE.md) | Alle Skripte in `tools/`, Testumgebung, SimulationCraft |

Schnellstart:

```bash
git clone <dieses-repo> HekiliTauri-repo && cd HekiliTauri-repo
bash tools/setup.sh          # installiert lupa (Lua in Python)
bash tools/regress.sh        # kompletter Regressionslauf, erwartet: 39 OK, 0 FAIL
```

## Aufbau des Repositorys

```
HekiliTauri/          ← das Addon (genau dieser Ordner kommt nach Interface/AddOns)
  Classes/<Klasse>.lua    Klassenmodule: Fähigkeiten, Auren, Talente, Standardlisten
  State.lua, Core.lua …   Vorhersage-Engine (aus dem Original)
  TAURI.md                Änderungsprotokoll für Spieler*innen
  TESTBERICHT.md          was wie getestet wurde
tools/                ← Entwicklungswerkzeuge (Python + Lua), Mock-WoW, Tests, SimC-Profile
docs/                 ← Entwickler-Dokumentation
CHANGELOG.md
```

Die Git-Historie enthält jede veröffentlichte Version als eigenen Commit (Tags `v0.1` … `v0.2.8`), beginnend mit dem unveränderten Original. `git diff v0.2.6 v0.2.7` zeigt also genau, was eine Version geändert hat.

## Danksagung und Rechtliches

- **Hekili** (Original-Addon) © Hekili – [github.com/Hekili/hekili](https://github.com/Hekili/hekili). Ohne diese Arbeit gäbe es den Fork nicht. Bitte Fehler dieses Forks **nicht** beim Original-Autor melden.
- **SimulationCraft** – Quelle der Prioritätslisten und Spelldaten ([simulationcraft/simc](https://github.com/simulationcraft/simc), Branch `legion-dev`).
- Mitgelieferte Bibliotheken (Ace3, LibStub, LibCompress u. a. in `HekiliTauri/Libs`) unterliegen ihren eigenen Lizenzen.
- Siehe [NOTICE.md](NOTICE.md) zur Lizenzlage.
- World of Warcraft ist eine Marke von Blizzard Entertainment. Dieses Projekt steht in keiner Verbindung zu Blizzard oder zum Server Tauri.
