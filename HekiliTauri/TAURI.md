# HekiliTauri

Fork of Hekili 7.3.5.24 for the Legion private server Tauri (patch 7.3.5).

## Installation
1. Copy the `HekiliTauri` folder to `World of Warcraft/Interface/AddOns/`.
2. Disable the original **Hekili** addon in the addon menu (both use the same internal name and must not run at the same time).
3. Settings are stored separately in `HekiliTauriDB` – your old Hekili settings stay untouched.
4. Open the options with `/hekili` as usual.

## Changes

### 0.2.8 (2026-12-05) – Unified displays
- All damage specializations (plus Protection Paladin and Vengeance) now share one layout: main row with 4 icons (first one large, 50 px) at the bottom centre, AOE display as a single icon (40 px) to its left. Before, every spec had its own inconsistent defaults from the original (e.g. Marksmanship showed two equally sized rows of four).
- The layout is applied once to already saved displays on the first login after the update (position, size, icon count, font). Your own changes afterwards are kept. Guardian and Brewmaster (which have a defensives display) are unchanged.
- Hunter: Volley no longer triggers the global cooldown (off-GCD according to spell data), and its 1.5 s cooldown no longer wrongly scales with haste.

### 0.2.7 (2026-12-04) – Warlock complete
**New: Demonology and Destruction** (final SimC 7.3.5 lists, all values checked against the spell database).
- Destruction: soul shard fragments (Incinerate +0.2, Conflagrate/Shadowburn +0.5, Dimensional Rift +0.3, Fire and Brimstone per target), Backdraft (2 stacks, max. 4, −30 % cast time), Roaring Blaze, Eradication, Havoc including "Havoc active on a second target" (icon shows a target switch), Lord of Flames, Fire and the Flames, T19 4-piece (3 Conflagrate charges), Shadowburn replaces Conflagrate.
- Demonology: own demon tracking via the combat log (Wild Imps, Dreadstalkers, Darkglare, Doomguard/Infernal, Grimoire) including Demonic Empowerment – count, shortest remaining duration and "without Empowerment" like SimC; Hand of Gul'dan spends up to 4 shards and summons the imps after the travel time; Shadowy Inspiration, Demonic Calling, Impending Doom, Improved Dreadstalkers, Implosion, Thal'kiel's Consumption.
- Demonwrath "only while moving" now really only fires while moving (Hekili otherwise never evaluates `moving=1`).

**Affliction – bugs from the original fixed:**
- Unstable Affliction: the prediction filled all free slots at once on the 2nd cast; aura 5 had a typo.
- Grimoire: Felhunter was never suggested (the list referred to "Summon Felhunter").
- Soul Harvest: two lines could never fire (arithmetic on true/false); potion lines used a wrong expression.
- Added Soul Harvest aura ID, Absolute Corruption (permanent), Death's Embrace, Concordance, Tormented Agony, Lord of Flames.

### 0.2.6 (2026-12-02) – Balance fully re-verified
Checked: every list line by line against SimC 7.3.5, every value (Astral Power, cooldowns, charges, cast times, durations, item/talent IDs) against the spell database, 47 scenarios with the real recommendation engine.
- Warrior of Elune: was suggested again while the buff was still active. Now only after the last charge; the cooldown starts then, as in the game.
- Moons: New, Half and Full Moon now share their charges in the prediction too (icons 2–4). Before, Half and Full Moon could show up after a New Moon although no charges were left.
- Moons: the current phase is additionally read from the spellbook (like Ovale). After /reload or login the phase is correct immediately, not only after the first moon.
- Blessing of An'she: +2 Astral Power every 3 s is now part of the prediction.
- Fury of Elune: the drain of 12 Astral Power/s is predicted; the duration depends on the available Astral Power.

### 0.2.5 (2026-11-27)
- Elemental (Icefury): Stormkeeper charges expired because Elemental Blast, Lava Burst and Icefury pushed the empowered Lightning Bolt aside. The Lightning Bolt now comes right after Flame Shock as soon as the remaining time only covers the remaining charges plus one GCD (`buff.stormkeeper.remains < gcd * (buff.stormkeeper.stack + 1)`). Simulated with a real tester character: +0.4–0.6 %.

### 0.2.4 (2026-11-26) – Keybindings with ElvUI
- **Fixed:** With ElvUI, keybindings were partly shown wrong or not at all. Hekili only knew the Blizzard bars; ElvUI bar 6 uses its own binding (`ELVUIBAR6BUTTON`) and bars can be on other pages. HekiliTauri now reads the ElvUI buttons directly (binding + current action slot).
- **Fixed (also in the original):** the 12th button of the shapeshift bars (cat, bear, moonkin, prowl) was never read.

### 0.2.3 (2026-11-26) – from combat logs and simulation with a real tester character
- **Fixed (Enhancement, also in the original):** during Doom Winds Hekili assumed 15 instead of 5 Maelstrom per melee swing. As a result, Stormstrike was suggested with a wait although Rockbiter was available immediately. According to the log (37/37 swings) and SimC data there are only 5 in 7.3.5.
- **Elemental (Icefury build):** Stormkeeper charges are used before they expire (Lightning Bolt when Stormkeeper has < 4 GCDs left). In the log both Stormkeepers expired unused. Simulation: +0.3–0.7 % with the tester character, +0.4 % with the default profile.
- **Balance:** the keybinding is now shown for New, Half and Full Moon (all three sit on the same button).
- Combat log comparison Elemental and Enhancement vs. SimC: damage per hit matches for every spell within the spread (±4 % Elemental, ±8 % Enhancement) → no sign of custom Tauri balancing.

### 0.2.2 (2026-11-26) – Startup error fixed
- **Fixed (critical):** the addon did not start (`Utils.lua:33: attempt to index local 'Hekili'`), `/hekili` did nothing, no minimap button. Cause: every file looks up the addon by its folder name; after renaming it to `HekiliTauri` the lookup failed. The addon is now additionally registered under its folder name.
- Test environment hardened: it now loads with the real folder name and runs the real startup (OnInitialize/OnEnable) with the real libraries.

### 0.2.1 (2026-11-26) – Fixes from the test run
- **Fixed (critical, Balance):** Astral Power was not read reliably because Hekili looks resources up in a name table and `astral_power` was missing there.
- **Fixed (Balance, Guardian):** variables that SimC only sets before combat (Soul of the Forest/Starlord resp. Jagged Claws/Luffa) were empty in combat. They are now also set at the start of the default list.
- **Fixed:** icons (pause, target switch, cancel, class icons in the options) were loaded from the `Hekili` folder and were missing without the original.
- **Fixed (from the original):** Feral with Luffa Wrappings never used Thrash (typo `luffa_wrapping`); the Havoc AOE display referred to a non-existent list; Hunter BM/Warrior: legendary "Convergence of Fates" was not detected; Hunter Survival: T21 bonus "Exposed Flank" was not detected.
- The Incarnation talent is re-read correctly right after a spec change.
- New: chat warning when the original Hekili is active at the same time.

### 0.2 (2026-11-26)
- **Druid – Balance: new** (missing in the original entirely; beta status, untested in game at the time)
  - Astral Power as a resource, all abilities, talents, auras and legendaries for 7.3.5 (values from the SimC spell database)
  - Moon phases (New/Half/Full Moon) are tracked via the cast spells and share their charges
  - Starfall is detected as a ground effect via the last cast
  - Action lists: final SimC 7.3.5 (single target, AoE, Fury of Elune, Emerald Dreamcatcher)
  - Own displays "Balance Primary" and "Balance AOE"
- **Druid – Guardian:** switched to the final 7.3.5 list with separate single-target/AoE logic; added Moonfire handling, Galactic Guardian, "Lady and the Child" and "Fury of Nature"
- **Shaman – Elemental (Icefury build):** Lava Burst before Stormkeeper while Maelstrom < 110 (+0.25 % DPS in simulation)
- Checked, unchanged (already final 7.3.5 lists with hand adjustments by the Hekili author): Hunter BM/MM/SV, Enhancement, Feral

### Simulations (SimC Legion 7.3.5, item level 880, Patchwerk 5 min)
- Elemental, talent row 100: single target Icefury ahead (+2 %), from 3 targets Lightning Rod ahead (+10 %)
- Balance (without T20/T21 bonus, with T19): every tested deviation was equal or worse → list unchanged
- BM and Enhancement: tested deviations equal or worse → lists unchanged

### 0.1 (2026-11-26)
- Fork created: own addon folder, own SavedVariables (`HekiliTauriDB`), title "Hekili (Tauri)".
- **Shaman – Elemental:** all action lists (default, precombat, AOE, single asc, single if, single lr) updated to the final SimC list for 7.3.5 (T21). Previously 7.3.0 (Nov 2017).
  - Earthquake/Earth Shock logic for the legendary "Echoes of the Great Sundering" and the T21 bonus "Earthen Strength"
  - Ascendance only from combat second 60 or under Bloodlust/Heroism
  - No Stormkeeper during Ascendance, Lava Beam in the AoE list
  - Precombat: Totem Mastery, Fire Elemental, potion, Elemental Blast
  - Bloodlust/Heroism stays **off** by default (raid decision)
- `raid_event` conditions removed (they don't exist in game), `spell_targets.X` correctly converted to `active_enemies` (bug fix compared to the built-in importer).

## Known gaps (not included yet)
- Mage, Priest: entirely
- Rogue Assassination/Outlaw, Death Knight Blood
- Healers (Hekili does not support healing specs at all)
