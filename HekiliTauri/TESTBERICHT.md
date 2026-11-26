# Testbericht HekiliTauri 0.2.4

Stand: 26.11.2026. Geprüft gegen das Original Hekili 7.3.5.24 als Referenz.

## Was getestet wurde

| # | Prüfung | Umfang | Ergebnis |
|---|---------|--------|----------|
| 1 | Syntax mit Lua 5.1 (wie der WoW-Client) | 102 Lua-Dateien inkl. Bibliotheken | 0 Fehler |
| 2 | TOC, XML-Verweise, Texturen, Zeilenenden | alle Dateien | 1 Fehler gefunden und behoben (Texturpfade) |
| 3 | Regressionsvergleich mit dem Original | alle Dateien | nur beabsichtigte Änderungen |
| 4 | Laden aller 10 Klassenmodule in nachgebauter WoW-Umgebung | 10 Klassen | alle laden fehlerfrei |
| 5 | Alle Standardlisten und Anzeigen: Dekodierung, Listenverweise, Spec-IDs, Fähigkeiten, Auren, Talente, Artefakt, Ausrüstung, Variablen | alle Klassen | 0 neue Befunde, 14 Altfehler des Originals behoben |
| 6 | Variablen nur im Vorkampf gesetzt | alle Klassen | 3 Fehler gefunden und behoben (Gleichgewicht, Wächter) |
| 7 | Ressourcen-Zuordnung | Gleichgewicht | 1 kritischer Fehler gefunden und behoben |
| 8 | Unit-Tests Gleichgewicht + Feral/Wächter-Regression | 60 Einzeltests | 60/60 bestanden |
| 9 | Auswertung jeder Bedingung im simulierten Spielzustand | 583 Aktionen (Druide, Schamane, Jäger) | 0 Kompilier-, 0 Laufzeitfehler |
| 11 | Echter Startablauf (OnInitialize/OnEnable, echte Ace-Bibliotheken, echter Ordnername) | Schamane, Vergleich mit Original | 1 kritischer Fehler gefunden und behoben (Addon-Name); danach identisch zum Original: `/hekili`, `/hek`, Einstellungen, Minimap-Knopf |
| 12 | Unit-Tests 0.2.3: Doom-Winds-Prognose (Original 15 → Fork 5), Mond-Tastenbelegung | 9 Tests | 9/9 bestanden |
| 13 | Tastenbelegung ElvUI (Leiste 6, geänderte Seite, 12. Gestaltknopf) – Fork vs. Original | 10 Tests | Fork 10/10; Original zeigt genau den gemeldeten Fehler |
| 10 | Simulation mit SimulationCraft (Legion 7.3.5) | Ele, Gleichgewicht, BM, Verstärker | Ele-Verbesserung übernommen, Rest bestätigt |

## Unit-Tests im Detail (Auswahl)
- Inkarnation: richtige Spell-ID und Talent für Gleichgewicht, Feral und Wächter
- Mondphasen: Neu → Halb → Voll → Neu, sowohl in der Vorhersage als auch über echte Zauber-Events; fremde Zauber ändern nichts
- Astralmacht: Sonnenzorn +8, Mondschlag +12, Monde +10/20/40, Mond-/Sonnenfeuer +3; ×1,5 unter Ausrichtung/Inkarnation, ×1,25 mit Segen von Elune
- Kosten: Sternensog 40 (kostenlos mit Oneth's Intuition, −5 pro Traumfänger-Stapel), Sternenregen 60 (kostenlos mit Oneth's Overconfidence)
- Ermächtigungen: Sternensog gibt je 1 Stapel (max. 3), Zauber verbrauchen 1
- Krieger von Elune: Mondschlag sofort, Stapel sinkt
- Sternenregen wird nach dem Cast 8 Sekunden lang als aktiv erkannt
- Feral/Wächter unverändert: Zorn, Sternensog, Sonnenfeuer, Mondkingestalt und Mondfeuer behalten ihre alten IDs und Kosten

## Bekannte Altlasten im Original (nicht behoben, nicht deine Klassen)
- Hexenmeister Gebrechen (13), Paladin Schutz (8), Mönch Braumeister (7), Krieger (3), Dämonenjäger Havoc (2): Verweise auf nicht definierte Auren/Variablen. Betroffene Aktionen werden nie empfohlen, es gibt keine Abstürze.
- Dämonenjäger: Klassensymbol in den Optionen fehlt (Textur nicht im Original enthalten).

## Lehre aus 0.2.1
In 0.2.1 hat die Testumgebung den Startfehler verdeckt: Sie übergab intern den alten Namen „Hekili“ und lieferte für unbekannte globale Namen Platzhalter statt Fehler. Beides ist korrigiert; die Testumgebung reproduziert den gemeldeten Fehler jetzt nachweislich.

## Grenzen des Tests
Ich kann den WoW-Client nicht starten. Getestet wurde in einer nachgebauten Umgebung mit dem echten Addon-Code, aber mit simulierten Spielfunktionen. Ungeprüft sind deshalb:
- die Anzeige auf dem Bildschirm (Position, Symbole, Tastenbelegung)
- ob Tauri Auren, Zauber-IDs und Kampflog-Ereignisse exakt wie Blizzard 7.3.5 liefert
- ob die Aufladungen von Halb- und Vollmond über die Neumond-ID korrekt gemeldet werden (wahrscheinlich, aber nur im Spiel prüfbar)

## Empfohlene Tests im Spiel
1. Original-Hekili deaktivieren, einloggen: keine Lua-Fehler (BugSack)
2. Ele am Dummy: Empfehlungen folgen Flammenschock → Lavaeruption → Erdschock bei hohem Mahlstrom
3. Gleichgewicht am Dummy: Astralmacht-Anzeige passt, Monde wechseln richtig, Sternensog bei viel Astralmacht
4. Spec-Wechsel Gleichgewicht ↔ Feral: Inkarnation wird jeweils angezeigt, wenn talentiert
