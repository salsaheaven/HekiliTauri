# HekiliTauri

Fork von Hekili 7.3.5.24 für den Legion-Privatserver Tauri (Patch 7.3.5).

## Installation
1. Ordner `HekiliTauri` nach `World of Warcraft/Interface/AddOns/` kopieren.
2. Das Original-Addon **Hekili** im Addon-Menü deaktivieren (beide nutzen intern denselben Namen und dürfen nicht gleichzeitig laufen).
3. Einstellungen liegen getrennt in `HekiliTauriDB` – deine alten Hekili-Einstellungen bleiben unangetastet.
4. Aufruf wie gewohnt mit `/hekili`.

## Änderungen

### 0.2.8 (05.12.2026) – Einheitliche Anzeigen
- Alle Schadens-Spezialisierungen (plus Schutz-Paladin und Rachsucht) nutzen jetzt dasselbe Layout: Hauptzeile mit 4 Symbolen (erstes groß, 50 px) mittig unten, AOE-Anzeige als einzelnes Symbol (40 px) links daneben. Vorher hatte jede Spezialisierung eigene, uneinheitliche Voreinstellungen aus dem Original (z. B. Treffsicherheit zwei gleich große Viererzeilen).
- Das Layout wird beim ersten Einloggen nach dem Update einmalig auch in bereits gespeicherte Anzeigen übernommen (Position, Größe, Symbolanzahl, Schrift). Danach bleiben eigene Änderungen erhalten. Wächter und Braumeister (mit Defensiv-Anzeige) bleiben unverändert.
- Jäger: Salve löst keinen globalen Cooldown mehr aus (laut Spelldaten off-GCD), ihre 1,5 s Abklingzeit ist nicht mehr fälschlich tempoabhängig.

### 0.2.7 (04.12.2026) – Hexenmeister komplett
**Neu: Dämonologie und Zerstörung** (finale SimC-7.3.5-Listen, alle Werte gegen die Spelldatenbank geprüft).
- Zerstörung: Seelensplitter-Bruchstücke (Verbrennen +0,2, Feuersbrunst/Schattenbrand +0,5, Dimensionsriss +0,3, Feuer und Schwefel je Ziel), Rückzug (2 Stapel, max. 4, −30 % Zauberzeit), Brüllende Flamme, Ausrottung, Chaos inkl. „Chaos auf Zweitziel aktiv“ (Symbol zeigt Zielwechsel), Herr der Flammen, Feuer und Flammen, T19-4er (3 Ladungen Feuersbrunst), Schattenbrand ersetzt Feuersbrunst.
- Dämonologie: eigene Dämonen-Verfolgung über das Kampflog (Wildwichtel, Schreckenspirscher, Dunkler Blick, Verdammniswache/Höllenbestie, Grimoire) inkl. Dämonischer Ermächtigung – Anzahl, kürzeste Restdauer und „ohne Ermächtigung“ wie SimC; Hand von Gul'dan verbraucht bis zu 4 Splitter und beschwört die Wichtel nach der Flugzeit; Schattenhafte Inspiration, Dämonischer Ruf, Drohender Untergang, Verbesserte Pirscher, Implosion, Thal'kiels Verzehrung.
- Dämonenzorn „nur in Bewegung“ greift jetzt wirklich nur in Bewegung (Hekili wertet `moving=1` sonst nicht aus).

**Gebrechen – Fehler aus dem Original behoben:**
- Instabiles Gebrechen: die Vorhersage legte beim 2. Zauber alle freien Slots auf einmal an; Aura 5 hatte einen Tippfehler.
- Grimoire: Teufelsjäger wurde nie vorgeschlagen (Liste nannte „Teufelsjäger beschwören“).
- Seelen ernten: zwei Zeilen konnten nie greifen (Rechnen mit wahr/falsch); Trank-Zeilen mit falschem Ausdruck.
- Seelenernte-Aura-ID, Absolute Verderbnis (dauerhaft), Todesumarmung, Konkordanz, Gequälte Agonie, Herr der Flammen ergänzt.

### 0.2.6 (02.12.2026) – Gleichgewicht komplett nachgeprüft
Geprüft: alle Listen Zeile für Zeile gegen SimC 7.3.5, alle Werte (Astralmacht, Abklingzeiten, Ladungen, Zauberzeiten, Laufzeiten, Item-/Talent-IDs) gegen die Spelldatenbank, 47 Szenarien mit der echten Empfehlungs-Engine.
- Krieger von Elune: wurde erneut vorgeschlagen, solange der Buff noch aktiv war. Jetzt erst wieder nach der letzten Ladung; die Abklingzeit startet wie im Spiel erst dann.
- Monde: Neu-, Halb- und Vollmond teilen sich jetzt auch in der Vorhersage (Symbole 2–4) die Aufladungen. Vorher konnten nach einem Neumond Halb- und Vollmond trotz leerer Ladungen angezeigt werden.
- Monde: Die aktuelle Phase wird zusätzlich aus dem Zauberbuch gelesen (wie bei Ovale). Nach /reload oder Login stimmt die Phase dadurch sofort, nicht erst nach dem ersten Mond.
- Segen von An'she: +2 Astralmacht alle 3 s fließen jetzt in die Vorhersage ein.
- Furor von Elune: Abzug von 12 Astralmacht/s wird vorhergesagt; die Dauer richtet sich nach der vorhandenen Astralmacht.

### 0.2.5 (27.11.2026)
- Elementar (Eisfuror): Sturmhüter-Aufladungen verfielen, weil Elementarschlag, Lavaeruption und Eisfuror den verstärkten Blitzschlag verdrängten. Neu steht der Blitzschlag direkt nach Flammenschock, sobald die Restzeit nur noch für die übrigen Ladungen plus einen GCD reicht (`buff.stormkeeper.remains < gcd * (buff.stormkeeper.stack + 1)`). Simuliert mit deinem Charakter: +0,4–0,6 %.

### 0.2.4 (26.11.2026) – Tastenbelegung mit ElvUI
- **Behoben:** Mit ElvUI wurden Tasten teils falsch oder gar nicht angezeigt. Hekili kannte nur die Blizzard-Leisten; ElvUI-Leiste 6 nutzt eine eigene Belegung (`ELVUIBAR6BUTTON`) und Leisten können andere Seiten haben. HekiliTauri liest jetzt die ElvUI-Knöpfe direkt aus (Belegung + aktueller Aktionsplatz).
- **Behoben (auch im Original):** Der 12. Knopf der Gestaltwandel-Leisten (Katze, Bär, Mondkin, Schleichen) wurde nie ausgelesen.

### 0.2.3 (26.11.2026) – aus Kampflogs und Simulation mit dem echten Charakter
- **Behoben (Verstärker, auch im Original):** Hekili rechnete während Doom Winds mit 15 statt 5 Mahlstrom pro Nahkampfschlag. Folge: Sturmschlag wurde mit Wartezeit empfohlen, obwohl Felsbeißer sofort ging. Laut Log (37/37 Schläge) und SimC-Daten gibt es in 7.3.5 nur 5.
- **Ele (Eisfuror-Build):** Sturmhüter-Ladungen werden genutzt, bevor sie verfallen (Blitzschlag, wenn Sturmhüter noch < 4 GCDs läuft). Im Log verfielen beide Sturmhüter ungenutzt. Simulation: +0,3–0,7 % mit dem echten Charakter, +0,4 % mit Standardprofil.
- **Gleichgewicht:** Die Tastenbelegung wird jetzt für Neu-, Halb- und Vollmond angezeigt (alle drei liegen auf demselben Knopf).
- Kampflog-Abgleich Ele und Verstärker gegen SimC: Schaden pro Treffer stimmt bei allen Zaubern innerhalb der Streuung (±4 % Ele, ±8 % Verstärker) → kein Hinweis auf eigenes Tauri-Balancing.

### 0.2.2 (26.11.2026) – Startfehler behoben
- **Behoben (kritisch):** Das Addon startete nicht (`Utils.lua:33: attempt to index local 'Hekili'`), `/hekili` reagierte nicht, kein Minimap-Knopf. Ursache: Alle Dateien suchen das Addon über den Ordnernamen; seit der Umbenennung in `HekiliTauri` fand sie es nicht. Das Addon ist jetzt zusätzlich unter dem Ordnernamen registriert.
- Testumgebung verschärft: lädt jetzt mit dem echten Ordnernamen und durchläuft den echten Start (OnInitialize/OnEnable) mit den echten Bibliotheken.

### 0.2.1 (26.11.2026) – Fehlerbehebungen aus dem Testlauf
- **Behoben (kritisch, Gleichgewicht):** Astralmacht wurde nicht zuverlässig ausgelesen, weil Hekili Ressourcen über eine Namenstabelle sucht und `astral_power` dort fehlte.
- **Behoben (Gleichgewicht, Wächter):** Variablen, die SimC nur vor dem Kampf setzt (Seele des Waldes/Sternenfackel bzw. Jagged Claws/Luffa), waren im Kampf leer. Sie werden jetzt zusätzlich am Anfang der Standardliste gesetzt.
- **Behoben:** Symbole (Pause, Zielwechsel, Abbruch, Klassensymbole in den Optionen) wurden aus dem Ordner `Hekili` geladen und fehlten ohne das Original.
- **Behoben (aus dem Original):** Feral mit Luffa Wrappings nutzte nie Hauen (Tippfehler `luffa_wrapping`); Havoc-AoE-Anzeige verwies auf eine nicht vorhandene Liste; Jäger BM/Krieger: Legendary „Convergence of Fates“ wurde nicht erkannt; Jäger Überleben: T21-Bonus „Exposed Flank“ wurde nicht erkannt.
- Inkarnation-Talent wird nach einem Spec-Wechsel sofort korrekt neu eingelesen.
- Neu: Warnung im Chat, wenn das Original-Hekili gleichzeitig aktiv ist.

### 0.2 (26.11.2026)
- **Druide – Gleichgewicht: neu** (fehlte im Original komplett, Status Beta, im Spiel noch ungetestet)
  - Astralmacht als Ressource, alle Fähigkeiten, Talente, Auren und Legendaries für 7.3.5 (Werte aus der SimC-Spelldatenbank)
  - Mondphasen (Neu-/Halb-/Vollmond) werden über die gewirkten Zauber verfolgt; teilen sich die Aufladungen
  - Sternenregen wird als Bodeneffekt über den letzten Cast erkannt
  - Aktionslisten: finale SimC 7.3.5 (Einzelziel, AoE, Fury of Elune, Emerald Dreamcatcher)
  - Eigene Anzeigen „Balance Primary“ und „Balance AOE“
- **Druide – Wächter:** auf die finale 7.3.5-Liste mit getrennter Einzelziel-/AoE-Logik umgestellt; Mondstrahl, Galaktischer Wächter, „Lady and the Child“ und „Fury of Nature“ ergänzt
- **Schamane – Elementar (Eisfuror-Build):** Lavaeruption vor Sturmhüter, solange Mahlstrom < 110 (+0,25 % DPS in der Simulation)
- Geprüft, unverändert (bereits finale 7.3.5-Listen mit Handanpassungen des Hekili-Autors): Jäger BM/MM/SV, Verstärker, Feral

### Simulationen (SimC Legion 7.3.5, Itemlevel 880, Patchwerk 5 min)
- Ele, Talentreihe 100: Einzelziel Eisfuror vorn (+2 %), ab 3 Zielen Blitzableiter vorn (+10 %)
- Gleichgewicht (ohne T20/T21-Bonus, mit T19): getestete Abweichungen waren alle gleich oder schlechter → Liste bleibt
- BM und Verstärker: getestete Abweichungen gleich oder schlechter → Listen bleiben

### 0.1 (26.11.2026)
- Fork angelegt: eigener Addon-Ordner, eigene SavedVariables (`HekiliTauriDB`), Titel „Hekili (Tauri)“.
- **Schamane – Elementar:** alle Aktionslisten (default, precombat, AOE, single asc, single if, single lr) auf die finale SimC-Liste für 7.3.5 (T21) aktualisiert. Vorher Stand 7.3.0 (Nov. 2017).
  - Erdbeben/Erdschock-Logik für das Legendary „Echoes of the Great Sundering“ und den T21-Bonus „Earthen Strength“
  - Aszendenz erst ab Kampfsekunde 60 oder unter Kampfrausch/Heldentum
  - Sturmhüter nicht während Aszendenz, Lavastrahl in der AoE-Liste
  - Vorkampf: Totem-Meisterschaft, Feuerelementar, Trank, Elementarschlag
  - Kampfrausch/Heldentum bleibt standardmäßig **aus** (Raid-Entscheidung)
- `raid_event`-Bedingungen entfernt (gibt es im Spiel nicht), `spell_targets.X` korrekt in `active_enemies` umgewandelt (Bugfix gegenüber dem eingebauten Importer).

## Bekannte Lücken (noch nicht enthalten)
- Magier, Priester: komplett
- Schurke Meucheln/Gesetzlosigkeit, Todesritter Blut
- Heiler (Hekili unterstützt grundsätzlich keine Heilspecs)
