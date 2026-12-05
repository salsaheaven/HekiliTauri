# Werkzeuge (`tools/`)

Alle Skripte laufen mit Python 3 + [`lupa`](https://pypi.org/project/lupa/) (Lua in Python). Pfade werden relativ zum Repo bestimmt; überschreibbar per Umgebungsvariable:

| Variable | Standard | Bedeutung |
|---|---|---|
| `HROOT` | `<repo>/HekiliTauri/` | Addon-Wurzel, gegen die getestet wird (z. B. Original zum Vergleich) |
| `HEKILI_ORIG` | `<repo>/../Hekili-7.3.5.24/Hekili/` | Original-Hekili als Referenz (optional, `setup.sh --orig`) |
| `SIMC` | `<repo>/../simc/engine/simc` | SimulationCraft-Binary (optional, `setup.sh --simc`) |
| `SPEC` | – | Spec-ID für `scripttest.lua` |
| `KEYOUT` | `/tmp/keys_<KLASSE>.json` | Ziel für exportierte Laufzeit-Schlüssel |

## Testumgebung: Mock-WoW

`loadtest.py <KLASSE> <test.lua> [export]` baut eine WoW-Umgebung in **Lua 5.1** (wie der Client) nach, lädt alle Dateien laut TOC, initialisiert das Klassenmodul und führt danach `<test.lua>` aus. Im Test stehen `ns`, `Hekili`, `ns.state` und gestubbte WoW-API-Funktionen zur Verfügung, die man überschreiben kann (`UnitBuff`, `UnitPower`, `GetSpellCooldown`, `GetTime` …).

Grenzen: Auren/Talente sind standardmäßig leer, `UnitPower` 0; alle `SPELL_POWER_*` sind im Mock 3. Fehler wie „compare table with dummy“ sind meist Mock-Artefakte → mit dem Original gegenprüfen (`HROOT=…`). Die Umgebung liefert für unbekannte Globals nur bei WoW-artigen Namen Platzhalter, nie für `Hekili*` – sonst würden echte Startfehler verdeckt (genau das passierte bei 0.2.1).

## Skripte

| Skript | Zweck | Aufruf (aus `tools/`) |
|---|---|---|
| `regress.sh` | **Kompletter Regressionslauf** – nach jeder Änderung | `bash regress.sh` → 39 OK, 0 FAIL |
| `setup.sh` | Abhängigkeiten, optional Original + SimC | `bash setup.sh [--orig Hekili.zip] [--simc]` |
| `syntaxcheck.py` | alle Lua-Dateien mit Lua 5.1 kompilieren | `python3 syntaxcheck.py [<root>]` |
| `inittest.py` + `inittest_loadtest.py` + `oninit.lua` | echter Start mit echten Ace-Libs (`OnInitialize`/`OnEnable`, Slash-Befehle, Minimap) | `python3 inittest.py && REALLIBS=1 python3 inittest_loadtest.py SHAMAN oninit.lua` |
| `loadtest.py` | Mock-WoW, siehe oben | `python3 loadtest.py DRUID baltest2.lua` |
| `decode.py` / `show.py` | Standardlisten/Anzeigen dekodieren → JSON / lesbar | `python3 decode.py ../HekiliTauri/Classes/Druid.lua "Balance" \| python3 show.py` |
| `listcheck.py` | Vollprüfung aller Listen/Anzeigen gegen exportierte Laufzeit-Schlüssel (Fähigkeiten, Auren, Talente, Traits, Variablen, Listenverweise) | `python3 listcheck.py ../HekiliTauri/ /tmp out.txt` |
| `baseline_issues_original.txt` | Befunde des unveränderten Originals – nur Abweichungen davon zählen | |
| `varcheck.py` | Variablen, die nur im Vorkampf gesetzt werden | `python3 varcheck.py ../HekiliTauri/` |
| `refcheck.py`, `tokcheck.py`, `check.py` | schnelle Referenz-/Token-/Kompilierprüfungen | |
| `apldiff.py` | Listen zweier Dateien vergleichen | `python3 apldiff.py alt.lua neu.lua "<Filter>"` |
| `importer.py` | Hekilis SimC-Importer offline | intern von `build.py` |
| `build.py` | SimC-Datei → Standardlisten ersetzen/anhängen | `python3 build.py <Klasse.lua> <simc> <specID> '<{"simcliste":"Hekili-Name"}>' '<{"alias":"ability"}>' '<["deaktiviert"]>' <version>` |
| `hoistvars.py` | Vorkampf-`variable` an den Anfang der Standardliste kopieren | `python3 hoistvars.py in.simc out.simc` |
| `patchdefault.py` | einzelnen Default gezielt ändern (Python-Snippet bekommt die Tabelle `t`) | `python3 patchdefault.py <Klasse.lua> "<Name>" actionLists\|displays <version> <snippet.py>` |
| `clonedisplay.py` | Anzeige für neue Spec klonen | `python3 clonedisplay.py <Klasse.lua> "<Quelle>" "<Neu>" <spec> "<defaultAPL>" "<precombatAPL>" <version>` |
| `unifylayout.py` | Layout aller Anzeigen vereinheitlichen | `python3 unifylayout.py <version>` |
| `run.py`, `variants.py`, `skvar.py` | SimC-Läufe und APL-Varianten (Regex-Ersetzungen) | braucht SimC |
| `logs/parse.py`, `logs/timeline.py` | Kampflog auswerten (DPS, Ø-Treffer, Ablauf, Uptimes) | `PLAYER=Name-realm python3 logs/parse.py WoWCombatLog.txt` |
| `logs/myvar.py` | APL-Varianten mit eigenem Charakterprofil | braucht SimC + `/tmp/prof.simc` |

## Tests

| Datei | Inhalt | Erwartung |
|---|---|---|
| `baltest2/3/4.lua` | Gleichgewicht, Wildheit/Wächter-Regression | 35 / 16 / 9 PASS |
| `scen/balance_all.lua` | Gleichgewicht mit echter Empfehlungs-Engine | 47 PASS |
| `scen/wl_harness.lua` + `destro/destro_mech/demo/affli.lua` | Hexenmeister (zusammenkleben: `cat scen/wl_harness.lua scen/demo.lua > /tmp/x.lua`) | 23 / 26 / 53 / 12 |
| `sktest.lua` | Elementar Sturmhüter (`SPEC=262`) | 10 |
| `dwtest.lua` | Doom Winds | 4 |
| `elvkey.lua`, `elvkey_sham.lua`, `moonkey.lua` | Tastenbelegung ElvUI/Monde | 5 / 5 / 5 |
| `layouttest.lua` | Anzeigen-Layout-Migration + Salve | 12 |
| `scripttest.lua` | jede Bedingung einer Spec im Mock auswerten (`SPEC=<id>`) | 0 Kompilier-, 0 Laufzeitfehler |

## SimulationCraft

- Quelle: `github.com/simulationcraft/simc`, Branch **`legion-dev`** (letzter Stand Juli 2018 = finale 7.3.5-Listen). Profile unter `profiles/Tier19|20|21/`.
- Bauen: `bash tools/setup.sh --simc` (gcc 13 braucht Zusatz-Includes, sind im Skript).
- Übliche Einstellungen: `scale_to_itemlevel=880`, Patchwerk 300 s, `optimal_raid=1`.
- Spelldaten nachschlagen: `simc spell_query=spell.id=<id>` bzw. `talent.name=<name>`. **Jeder Zahlenwert im Addon sollte hier belegt sein.**
- `tools/simc/`: verwendete Profile, teils Tauri-Fassungen (`balance2.simc`, `guardian2.simc`, `T21_Warlock_Demonology_tauri.simc`, `T21_ele_tauri.simc`).
