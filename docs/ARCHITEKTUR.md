# Architektur: Wie Hekili 7.3.5 funktioniert

Dieses Dokument ist das „Gehirn“ des Projekts. Wer (Mensch oder KI) am Addon arbeitet, sollte es einmal komplett lesen. Abschnitt 4 (Fallstricke) ist der wertvollste Teil: jede Zeile dort hat mindestens einen Fehler gekostet.

## 1. Ladereihenfolge und Dateien

Laut `HekiliTauri.toc`: `embeds.xml` (Libs) → `TauriCheck.lua` → `Hekili.lua` → `Utils` → `Formatting` → `MultilineEditor` → `Constants` → `State` → `Events` → `Classes` → `Classes\*.lua` → `Targets` → `Options` → `UI` → `Scripts` → `Core`.

| Datei | Inhalt / wichtig |
|---|---|
| `Hekili.lua` | AceAddon mit internem Namen `Hekili` (bleibt so!) **plus `_G[addon] = Hekili`** – alle Dateien holen das Addon per `_G[<Ordnername>]`. Version via `GetAddOnMetadata("HekiliTauri")` |
| `Constants.lua` | `Resources`-Tabelle Name → PowerType (`ns.getResourceID`). **Jede neue Ressource hier eintragen** (z. B. `astral_power`). Spec-IDs/-Namen |
| `State.lua` | Vorhersage-Zustand `ns.state`: Buffs (`mt_buffs`; unbekannte Aura → `unknown_buff` = inaktiv), Abklingzeiten (`mt_cooldowns`, Ladungen via `GetSpellCharges(ability.id)`), Ressourcen-Reset (`UnitPower('player', getResourceID(k))`), `isKnown`, `isUsable`, Variablen (`mt_variable`), `spell_haste` = 1/(1+Tempo) wie SimC |
| `Events.lua` | `updateTalents` (Talente per **Name** gematcht), Tastenbelegungen, Event-Registrierung (`ns.RegisterEvent` unterstützt mehrere Handler je Event) |
| `Classes.lua` | API: `addAbility`, `modifyAbility`, `addHandler`, `addAura`, `modifyAura`, `addTalent`, `addTrait`, `addGearSet`, `addResource`, `addHook`, `addMetaFunction`, `setRegenModel`, `storeDefault`, `restoreDefaults`. Generische Fähigkeiten (Tränke, Rassen, Kampfrausch …) |
| `Classes/<Klasse>.lua` | `ns.initializeClassModule`: Talente, Artefakt-Traits, Auren, Fähigkeiten, Hooks; am Ende `storeDefault(...)` für Aktionslisten und Anzeigen |
| `Scripts.lua` | `SimToLua` übersetzt SimC-Ausdrücke (`!`→not, `&`→and, `|`→or, `=`→`==`, `%`→`/`), `ns.checkScript` (pcall – Laufzeitfehler ⇒ Bedingung = false, kein Absturz) |
| `Core.lua` | Empfehlungsschleife. Variablen werden **pro Empfehlung zurückgesetzt** und beim Durchlaufen von `variable`-Aktionen registriert; Vorkampf-Liste nur bei `time == 0` |
| `Options.lua` | Einstellungsdialog, eingebauter SimC-Importer, `TableToString`/`StringToTable` |
| `UI.lua` | Anzeige-Buttons |
| `TauriCheck.lua` | Fork: Chat-Warnung, wenn das Original-Hekili aktiv ist |

## 2. Wie eine Empfehlung entsteht

1. `reset` liest den echten Spielzustand (Ressourcen, Auren, Abklingzeiten) in `ns.state`. Hooks `reset_precast`/`reset_postcast` erlauben Klassenmodulen eigene Korrekturen (z. B. Pseudo-Auren für Effekte ohne Spieler-Buff).
2. Die Aktionsliste der Anzeige wird von oben nach unten ausgewertet. Für jede Zeile: Ist die Fähigkeit bekannt (`known`), nutzbar (`usable`), bezahlbar, und ist die Bedingung (`Script`) wahr?
3. Die erste passende Fähigkeit wird empfohlen. Für die weiteren Symbole wird sie **simuliert**: Kosten abziehen (`spend`), Handler ausführen (Buffs anwenden, Abklingzeit setzen), Zeit vorspulen (Regeneration über `setRegenModel`), dann erneut auswerten.
4. Klassenmodule definieren über `addHandler` was eine Fähigkeit im Zustand verändert. **Die Qualität der Vorhersage ab Symbol 2 hängt komplett an diesen Handlern.**

## 3. Datenformat der Standardlisten und Anzeigen

- `storeDefault( [[Name]], 'actionLists'|'displays', <version float>, [[<b64>]] )`
- b64 = Hekilis eigenes Alphabet `a-zA-Z0-9()` über LibCompress-Huffman über AceSerializer. Werkzeuge: `tools/decode.py`, `tools/patchdefault.py`.
- Aktionsliste: `{Name, Release, Specialization, Default=true, Actions={[1]={Ability, Name, Enabled, Script, Args, ModName, ModVarName, Indicator, Release, …}, …}}`
- `call_action_list`/`run_action_list`: `ModName` = `ModVarName` = Ziel-Listenname, `Args='name="<Ziel>"'`. `variable`: `ModVarName` = Variablenname, `Script` = Wert.
- Anzeige: u. a. `Name, Specialization, defaultAPL, precombatAPL` (Listen **per Name**), Layoutfelder (`x, y, numIcons, primaryIconSize …`), Logikfelder (`displayType, minAuto, maxAuto, visibilityType …`).
- `restoreDefaults` lädt einen Default nur neu, wenn `gespeichert.Release < version`, und überschreibt dabei nur Felder, die `nil` sind. Wichtig: Wegen des AceDB-Templates `'**'` sind fast alle Anzeigefelder nie `nil` → Layout-Änderungen kommen ohne Extra-Code nicht bei bestehenden Installationen an (gelöst in 0.2.8, siehe SPEC-NOTIZEN).
- Spec-IDs: DK 250/251/252, DH 577/581, Druide 102 Gleichgewicht/103 Wildheit/104 Wächter/105, Jäger 253 BM/254 MM/255 SV, Mönch 268/269/270, Pala 65/66/70, Schurke 259/260/261, Schami 262 Ele/263 Verst./264, Hexer 265 Gebr./266 Dämo/267 Zerst., Krieger 71/72/73.

## 4. Fallstricke (teuer gelernt)

### Engine
1. **Ressourcen:** `addResource` reicht nicht – der Name muss in `Constants.lua` `Resources` stehen, sonst `UnitPower(..., nil)`.
2. **Variablen:** Im Kampf existieren nur Variablen aus Listen, die gerade durchlaufen werden. SimC-Vorkampf-Variablen mit `tools/hoistvars.py` in die Standardliste kopieren.
3. **Hooks:** `addHook` erlaubt **einen** Hook pro Name und überschreibt. Bestehende Hooks (`specializationChanged`, `reset_precast`) erweitern, nicht neu anlegen.
4. **`setfenv(state)`:** Ability-/Aura-Funktionen, Handler und Modifier laufen in der Umgebung `state`. WoW-Globals sind dort nicht erreichbar → vorher als Upvalue sichern oder `local G = _G` und `G.UnitExists(...)`. `GetTime` **nicht** lokal sichern (Tests setzen die Zeit über das Global).
5. **`known` per `modifyAbility`** geht nicht → `class.abilities.X.elem.known = setfenv(function … end, state)`.
6. **Talente** werden per Name gematcht (`GetSpellInfo(id)`). Talente mit spec-abhängigem Namen (Inkarnation) brauchen einen Hook, der die ID setzt und `ns.updateTalents()` erneut ruft.
7. **Artefakt-Traits** werden über `class.traits[id]` oder den lokalisierten Namen gefunden → auf deutschen Clients immer IDs hinterlegen.
8. **Kosten:** `spendResources` deutet `0 < cost < 1` als Prozent des Maximums. `spend()` mit negativen Werten begrenzt **nicht** aufs Maximum, `state.gain()` schon → Gewinne immer über `gain`.
9. **Abklingzeit-Metatabelle:** Fehlt eines der Felder `duration/expires/next_charge/charge/recharge_began`, rechnet `mt_default_cooldown` beim **Lesen** aus der API neu und überschreibt Vorhersagewerte. Felder, die man kopieren will, per `rawget`/`rawset` behandeln.
10. **Kampflog:** Der Kern-CLEU-Handler kehrt bei `SPELL_SUMMON` früh zurück → Module brauchen ein eigenes `ns.RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED", …)`.
11. **`moving=1`** aus SimC wird von Hekili 7.3.5 importiert, aber **nie ausgewertet** → `moving` direkt ins Script schreiben (`state.moving` = `GetUnitSpeed('player') > 0`).
12. **Pets:** `state.summonPet(name, dauer)`; `state.pet.*.expires` wird bei jedem Reset auf 0 gesetzt → aus echten Daten im `reset_precast` neu aufbauen.
13. **Meta-Funktionen** (`addMetaFunction('state', name, fn)`) werden bei jedem Zugriff neu berechnet – ideal für abgeleitete Werte wie `wild_imp_count`.
14. **Indicator `cycle`** an einer Aktion zeigt ein Zielwechsel-Symbol (z. B. Chaos auf Zweitziel).

### SimC-Import
15. Hekilis Importer macht aus `spell_targets.X` → `active_enemies.X` (Laufzeitfehler) → vorher per Regex ersetzen (macht `tools/build.py`). Nicht unterstützt: `lowest_vuln_within`, `op=setif`, `raid_event` (wird entfernt).
16. `thrash_bear/swipe_bear/thrash_cat/swipe_cat/moonfire_cat` existieren nicht → Alias auf `thrash/swipe/moonfire`.
17. Lua-Bezeichner dürfen nicht mit Ziffern beginnen (`variable.3min` → `three_min`).
18. **Handangepasste Listen nicht blind überschreiben:** Jäger (alle), Verstärkung und Wildheit sind im Original bereits finale 7.3.5-Listen mit Korrekturen des Autors. Erst `tools/apldiff.py` gegen SimC, dann entscheiden.

### Dateien
19. **Zeilenenden:** Das Original nutzt CRLF. Python im Textmodus macht LF → Dateien binär lesen/schreiben. Im Repo sorgt `.gitattributes` (`* -text`) dafür, dass Git nichts umwandelt.
20. **Ordnername = Addon-Name:** Jede Datei macht `local addon, ns = ...; local Hekili = _G[addon]`. Nach einer Umbenennung muss `_G[addon] = Hekili` in `Hekili.lua` stehen (Version 0.2.1 startete deshalb nicht).
21. **Texturpfade** sind fest verdrahtet (`Interface\\Addons\\HekiliTauri\\Textures`).

### WoW 7.3.5
22. `UNIT_SPELLCAST_SUCCEEDED(event, unit, spellName, rank, lineID, spellID)`.
23. Kampflog (ADVANCED): `SPELL_*`: 9 spellId, 10 Name, 12–24 Advanced-Block (19 aktuelle Ressource), Schaden ab 25, Krit 31. `SWING_DAMAGE` hat keinen Spell-Block: Betrag 22, Krit 28.
24. ElvUI (Legion 10.73) benennt Aktionsknöpfe eigen (`ElvUI_Bar<b>Button<i>`, aktueller Platz in `btn._state_action`); Leiste 6 nutzt `ELVUIBAR6BUTTON`. Das Original kannte nur Blizzard-Namen.

## 5. Bekannte Fehler im Original, bewusst nicht geändert

- `State.lua` mt_cooldowns: `t[k].charge = charge or 1` (undefinierte Variable) → beim allerersten Abruf eines Ladungs-Eintrags pro Sitzung einmalig 1 Ladung. Ein naiver Fix läuft bei vollen Ladungen in einen nil-Fehler.
- `State.lua` prev_lookup: Zweig für `queued_ability` ist toter Code.
- Altbefunde in Listen von Dämonenjäger, Mönch, Paladin, Krieger (Verweise auf undefinierte Auren/Variablen). Betroffene Zeilen werden nie empfohlen, kein Absturz. Liste: `tools/baseline_issues_original.txt`.
