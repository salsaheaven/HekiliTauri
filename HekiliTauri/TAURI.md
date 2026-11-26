# HekiliTauri

Fork von Hekili 7.3.5.24 für den Legion-Privatserver Tauri (Patch 7.3.5).

## Installation
1. Ordner `HekiliTauri` nach `World of Warcraft/Interface/AddOns/` kopieren.
2. Das Original-Addon **Hekili** im Addon-Menü deaktivieren (beide nutzen intern denselben Namen und dürfen nicht gleichzeitig laufen).
3. Einstellungen liegen getrennt in `HekiliTauriDB` – deine alten Hekili-Einstellungen bleiben unangetastet.
4. Aufruf wie gewohnt mit `/hekili`.

## Änderungen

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
- Druide Gleichgewicht, Schurke Meucheln/Gesetzlosigkeit, Hexenmeister Dämonologie/Zerstörung, Todesritter Blut
