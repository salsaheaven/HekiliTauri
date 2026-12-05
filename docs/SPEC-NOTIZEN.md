# Technische Notizen zu den Specs des Forks

## Druide – Gleichgewicht (neu seit 0.2, vollständig geprüft in 0.2.6)

- Block „HekiliTauri: Gleichgewicht“ in `Classes/Druid.lua` vor `-- Abilities`.
- Ressource `astral_power` (SPELL_POWER_LUNAR_POWER). Multiplikator `state.ap_mult()`: ×1,5 unter Himmlischer Ausrichtung/Inkarnation, ×1,25 mit Segen von Elune (nur Sonnenzorn/Mondschlag).
- Werte aus der SimC-Spelldatenbank: Sonnenzorn +8, Mondschlag +12, Sternensog 40, Sternenregen 60 (−20 mit Soul of the Forest), Sternenfackel 10, Mond-/Sonnenfeuer +3, Monde +10/20/40 (1/2/3 s Zauberzeit, 3 Ladungen à 15 s).
- **Mondphase:** alle drei Monde nutzen `id = 202767` (gemeinsame Ladungen). Phase aus dem Zauberbuch-Link des Neumond-Platzes, aber erst vertraut, nachdem einmal eine Override-ID (202768/202771) gesehen wurde; sonst Zählung über `UNIT_SPELLCAST_SUCCEEDED`.
- Mond-Handler synchronisieren die Ladungsfelder aller Mond-Schlüssel per `rawget`/`rawset` (siehe ARCHITEKTUR Fallstrick 9).
- Sternenregen hat keinen Spieler-Buff → Pseudo-Buff 8 s ab letztem Cast (`reset_precast`).
- Krieger von Elune: nur nutzbar ohne aktiven Buff, Abklingzeit startet erst nach der letzten Ladung.
- Regenmodelle: Blessing of An'she (+2 alle 3 s), Fury of Elune (−6 alle 0,5 s bis 0).
- Tests: `tools/baltest2.lua` (35), `tools/scen/balance_all.lua` (47 Szenarien mit echter Engine).

## Hexenmeister (0.2.7)

### Zerstörung
- Seelensplitter-Bruchstücke: `UnitPower(p, 7, true) / 10`, nur wenn plausibel zum Ganzzahlwert (sonst ganzzahlig). Gewinne über `state.gain`: Verbrennen +0,2 (× Ziele mit Feuer und Schwefel), Feuersbrunst/Schattenbrand +0,5, Dimensionsriss +0,3.
- Rückzug: 2 Stapel je Feuersbrunst, max. 4. `active_havoc` als Pseudo-Aura (ID −80240) aus dem Kampflog, 10 s, Aktion mit Indicator `cycle`.
- Schattenbrand ersetzt Feuersbrunst (`known` nur ohne Schattenbrand).

### Dämonologie
- **Dämonen-Verfolgung** über das Kampflog (eigener CLEU-Handler). NPC-IDs aus den Summon-Effekten: Wildwichtel 55659/99737, Schreckenspirscher 98035, Dunkler Blick 103673, Verdammniswache 11859, Höllenbestie 89; Grimoire per Spell 111859/95/96/97/98 (27 s).
- Dauer wie SimC: Wichtel 12 s, Pirscher 12 s (+2,5 mit T19-4er), Dunkler Blick 12 s, Verdammniswache/Höllenbestie 25 s.
- Dämonische Ermächtigung (193396) je GUID; Implosion und `UNIT_DIED` entfernen Dämonen. Unbekannter NPC < 1 s nach Pirscher-Zauber mit „Verbesserte Pirscher“ zählt als Wichtel.
- Vorhersage-Liste `state.warlock_demons`, beim Reset aus echten Daten aufgebaut. Ausdrücke als Meta-Funktionen: `wild_imp_count`, `*_no_de`, `*_remaining_duration` (−1 wenn keiner), `pet_count`.
- Hand von Gul'dan verbraucht bis zu 4 Splitter, Wichtel erscheinen nach 0,7 s Flugzeit.
- Dämonenzorn-Zeile „nur in Bewegung“: Script `moving` (Fallstrick 11).

### Gebrechen – Fehler aus dem Original behoben
- Instabiles Gebrechen: Slot-Schleife ohne `break` legte alle Slots auf einmal an; Aura `unstable_affliction_6` → `_5`.
- Seelenernte 106098 → 196098; Absolute Verderbnis 3600 s.
- Grimoire-Zeile `summon_felhunter` → `grimoire_felhunter`; `equipped.reap_and_sow` in Rechnungen → `set_bonus.reap_and_sow`; `trinket.stack_proc` → `stacking_proc`.

Tests: `tools/scen/wl_harness.lua` + `destro.lua` (23), `destro_mech.lua` (26), `demo.lua` (53), `affli.lua` (12).

## Schamane

- **Elementar:** finale SimC-7.3.5-Listen (T21). Tauri-Anpassungen aus Simulation und Kampflogs:
  - Eisfuror-Build: Lavaeruption vor Sturmhüter, solange Mahlstrom < 110 (+0,25 %).
  - Sturmhüter-Blitzschläge direkt nach Flammenschock, sobald `buff.stormkeeper.remains < gcd * (buff.stormkeeper.stack + 1)` – vorher verfielen Ladungen (+0,4–0,6 %).
- **Verstärkung:** Doom Winds gab im Original fälschlich 15 Mahlstrom je Schlag (in 7.3.5: keinen Extra-Mahlstrom). Regenmodell korrigiert. Test `tools/dwtest.lua`.

## Jäger
- Listen sind die finalen 7.3.5-Listen des Original-Autors (geprüft, unverändert).
- Salve (194386): off-GCD laut Spelldaten, Abklingzeit 1,5 s ohne Tempo-Skalierung (0.2.8).
- „Begleiter rufen“ wird empfohlen, wenn kein Begleiter da ist und Einsamer Wolf nicht gewählt ist – das ist Absicht.

## Anzeigen (0.2.8)
- `tools/unifylayout.py <version>` setzt bei allen Primary/AOE-Defaults (außer Wächter/Braumeister) die Layoutfelder aus „Balance Primary/AOE“: Hauptzeile x 0 / y −230, 4 Symbole (erstes 50 px); AOE x −135 / y −230, 1 Symbol 40 px. Logikfelder bleiben.
- Weil `restoreDefaults` nur `nil`-Felder füllt (Fallstrick in ARCHITEKTUR §3), überschreibt `Classes.lua` die Felder aus `ns.tauriLayoutKeys` einmalig, wenn `gespeichert.Release < ns.tauriLayoutVersion` und die Anzeige `Default = true` hat. Test: `tools/layouttest.lua` (12).

## Tastenbelegung
- ElvUI-Leisten werden direkt über `ElvUI_Bar<b>Button<i>` gelesen; Off-by-one des Originals für Plätze 73–120 behoben. Mond-Taste wird zwischen den drei Monden geteilt. Tests: `tools/elvkey.lua`, `tools/elvkey_sham.lua`, `tools/moonkey.lua`.

## Simulationsergebnisse (SimC legion-dev, Itemlevel 880, Patchwerk 300 s)
- Elementar Talentreihe 100: Einzelziel Eisfuror vorn (+2 %), ab 3 Zielen Blitzableiter vorn (+10 %).
- Gleichgewicht, Tierherrschaft, Verstärkung: getestete Abweichungen von der SimC-Liste waren gleich oder schlechter → Listen unverändert.
- Verstärkung: Felsbeißer vor Sturmschlag ist schlechter (−0,9 %).
