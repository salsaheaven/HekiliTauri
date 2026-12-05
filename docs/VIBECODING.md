# Vibecoding-Leitfaden für HekiliTauri

Dieses Addon ist vollständig KI-gestützt entstanden: Ein Mensch spielt und testet, eine KI (hier Claude) liest Code, Spelldaten und Kampflogs, ändert das Addon und beweist jede Änderung mit Tests. Dieser Leitfaden beschreibt, wie das zuverlässig klappt – auch wenn du selbst kaum Lua kannst.

## 1. Die Rollen

| Mensch (Tester*in) | KI |
|---|---|
| spielt, beobachtet, meldet konkret („Symbol X erscheint, obwohl …“, Screenshot, Kampflog) | reproduziert das im Mock, sucht die Ursache im Code/den Spelldaten |
| entscheidet, was gebaut wird | schlägt vor, rechnet nach (SimC), baut, testet |
| prüft im Spiel und meldet zurück | dokumentiert (Changelog, Tests, `docs/`) |

Der wichtigste Beitrag des Menschen ist **genaues Beobachten**. „Das Addon ist komisch“ kostet Runden; „Treffsicherheit: erstes Symbol ist eine Pfeife, ich habe Einsamer Wolf“ führt direkt zur Ursache.

## 2. Goldene Regeln

1. **Erst reproduzieren, dann fixen.** Jeder Fehlerbericht wird zuerst in der Testumgebung (`tools/loadtest.py`) nachgestellt. Ein Fix ohne vorher roten Test ist geraten.
2. **Jede Zahl braucht einen Beleg.** Kosten, Abklingzeiten, Dauern, IDs kommen aus der SimC-Spelldatenbank (`simc spell_query=…`), nicht aus dem Gedächtnis oder aus Retail-Guides. Legion 7.3.5 ≠ heutiges WoW.
3. **Nach jeder Änderung `bash tools/regress.sh`.** Erwartung: alles OK. Neue Funktion → neuer Test, und die Erwartung in `regress.sh` anpassen.
4. **Gegen das Original prüfen.** Bei merkwürdigem Verhalten mit `HROOT=<Original>` dieselbe Prüfung laufen lassen: Liegt der Fehler im Fork oder schon im Original?
5. **SimC ist die Referenz, nicht das Bauchgefühl.** Prioritätslisten nur ändern, wenn eine Simulation die Änderung stützt (`tools/run.py`, `variants.py`). Handangepasste Listen des Original-Autors (Jäger, Verstärkung, Wildheit) nicht blind durch SimC ersetzen.
6. **Fakten über das Spiel recherchieren, nicht erinnern.** Auch eine KI verwechselt Legion mit späteren Erweiterungen (Beispiel aus diesem Projekt: „Beruhigender Schuss“ gab es in 7.3.5 gar nicht). Im Zweifel in den Spelldaten nachsehen.
7. **Byte-genau arbeiten.** CRLF-Zeilenenden erhalten, Dateien binär lesen/schreiben (`docs/ARCHITEKTUR.md`, Fallstrick 19).
8. **Kleine Versionen.** Version in `HekiliTauri.toc` hochzählen, Eintrag in `HekiliTauri/TAURI.md` und `CHANGELOG.md`, ein Commit + Tag pro Version.

## 3. Eine neue KI-Sitzung starten

Gib der KI zu Beginn diesen Kontext (Prompt-Vorlage):

```
Wir arbeiten an HekiliTauri, einem Fork von Hekili 7.3.5.24 für den Legion-Privatserver Tauri.
Lies bitte zuerst docs/ARCHITEKTUR.md, docs/SPEC-NOTIZEN.md und docs/WERKZEUGE.md.
Richte die Umgebung ein (bash tools/setup.sh, optional --simc) und starte bash tools/regress.sh –
das muss vollständig grün sein, bevor wir etwas ändern.
Regeln: Fehler erst im Mock reproduzieren, jede Zahl mit SimC-Spelldaten belegen,
nach jeder Änderung regress.sh, für neue Funktionen Tests schreiben.
Aufgabe: <deine Aufgabe>
```

## 4. Rezepte

### 4.1 Fehlerbericht aus dem Spiel bearbeiten
1. Beobachtung präzisieren: Spec, Talente, was angezeigt wird, was erwartet war, Screenshot. Bei Rotationsfragen ein Kampflog (`/combatlog`, Datei `Logs/WoWCombatLog.txt`; neue Datei entsteht erst nach `/combatlog` aus und an bzw. Neustart).
2. Ursache eingrenzen: Liste dekodieren (`tools/decode.py … | tools/show.py`), betroffene Zeile und Bedingung finden.
3. Zustand im Mock nachbauen (Buffs, Ressourcen, Abklingzeiten über die gestubbten API-Funktionen) – Beispiele in `tools/scen/` und `tools/*test.lua`.
4. Fix, Test grün, `regress.sh` grün, Changelog.
5. Nicht jeder Bericht ist ein Fehler: Manchmal ist die Empfehlung korrekt (z. B. „Begleiter rufen“ ohne Einsamer Wolf). Dann erklären statt ändern.

### 4.2 Neue Spezialisierung hinzufügen (so entstanden Gleichgewicht und Dämo/Zerstörung)
1. Finale SimC-Liste nehmen: `simc/profiles/Tier21/T21_<Klasse>_<Spec>.simc` (Branch `legion-dev`). Vorkampf-Variablen mit `tools/hoistvars.py` hochziehen.
2. Alle Fähigkeiten, Auren, Talente, Artefakt-Traits und Setboni der Liste sammeln und mit `simc spell_query` belegen (IDs, Kosten, Abklingzeit, Dauer, Ladungen, GCD).
3. Im Klassenmodul (`Classes/<Klasse>.lua`) einen klar markierten Block anlegen: `addTalent`, `addTrait` (mit ID!), `addAura`, `addAbility` + `addHandler` (was ändert die Fähigkeit im Zustand?), ggf. `addResource` + Eintrag in `Constants.lua`, Regenmodelle, Hooks erweitern (nicht überschreiben).
4. Liste importieren: `tools/build.py` (behebt `spell_targets`, Aliasse, deaktivierte Fähigkeiten). Anzeigen klonen: `tools/clonedisplay.py`.
5. Prüfen: `listcheck.py` (keine unbekannten Schlüssel), `varcheck.py`, `scripttest.lua` mit `SPEC=<id>` (0 Fehler).
6. Szenario-Tests mit der echten Engine schreiben (Vorlage `tools/scen/wl_harness.lua`): typische Situationen durchspielen und prüfen, dass die Empfehlung der SimC-Priorität entspricht.
7. Optional: Varianten simulieren, bevor man von SimC abweicht.

### 4.3 Liste aktualisieren oder verbessern
1. `tools/apldiff.py` gegen die SimC-Fassung – Unterschiede verstehen (Handkorrekturen des Autors?).
2. Variante als Regex in `tools/variants.py`/`skvar.py` formulieren, mit SimC simulieren (genug Iterationen, Fehlerbalken beachten).
3. Nur übernehmen, wenn messbar besser; Ergebnis in `docs/SPEC-NOTIZEN.md` festhalten (auch negative Ergebnisse – sie sparen später Zeit).

### 4.4 Anzeigen/Optionen ändern
Defaults mit `tools/patchdefault.py` oder `tools/unifylayout.py` ändern und die **Version** des `storeDefault` erhöhen. Bedenken: Bestehende Installationen übernehmen geänderte Felder nicht automatisch (`docs/ARCHITEKTUR.md` §3) – ggf. eine einmalige Migration wie in 0.2.8.

## 5. Typische KI-Fehler (und wie man sie abfängt)

| Fehler | Gegenmittel |
|---|---|
| Werte aus Retail/späteren Erweiterungen | Spelldaten-Beleg verlangen |
| „Fix“ ohne Reproduktion, der etwas anderes kaputtmacht | erst roter Test, dann `regress.sh` |
| Hook überschrieben statt erweitert | Fallstrick 3; `grep addHook` vor jeder Änderung |
| WoW-API in `setfenv`-Funktionen benutzt | Fallstrick 4 |
| Mock-Artefakt für echten Fehler gehalten (oder umgekehrt) | Gegenprobe mit dem Original (`HROOT`) |
| Mock zu nachsichtig (Platzhalter verdecken Fehler) | Mock ehrlich halten; neuer Fehlerbericht ⇒ Mock muss ihn zeigen |
| Zeilenenden zerstört | binär schreiben, `git diff --stat` prüfen |

## 6. Grenzen

- Die Testumgebung kann das Spiel nicht vollständig ersetzen. Server-Eigenheiten (Tauri ist „blizzlike“, aber nicht identisch) zeigen sich nur im Spiel oder in Kampflogs.
- SimC rechnet Idealbedingungen. Für Mythic+ und Bewegung sind die Listen eine gute, aber keine perfekte Grundlage.
