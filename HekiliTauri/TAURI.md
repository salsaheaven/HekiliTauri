# HekiliTauri

Fork of Hekili 7.3.5.24 for the Legion private server Tauri (patch 7.3.5).

## Installation
1. Copy the `HekiliTauri` folder to `World of Warcraft/Interface/AddOns/`.
2. Disable the original **Hekili** addon in the addon menu (both use the same internal name and must not run at the same time).
3. Settings are stored separately in `HekiliTauriDB` – your old Hekili settings stay untouched.
4. Open the options with `/hekili` as usual.

## Changes

### 0.3.8 (2026-12-13) – Healer cooldown hints for Restoration Shaman and Restoration Druid
Requested in game: "the group is losing a lot of health, should I use Tranquility now?" SimC does not simulate healers, so Hekili has no healer lists. New module `HealerCDs.lua` with its own small rule list: one icon (separate from the Hekili displays) that shows the healing cooldown that helps most right now, a short reason (German) and the target name.
- **Input:** health of every party/raid member in range, **including incoming heals**; damage the group took in the last 5 seconds from the combat log, as a share of the group's total health per second; tank by assigned role; your own cooldowns, charges and HoTs.
- **Restoration Shaman:** Spirit Link Totem (single players critical, rest stable) → Healing Tide Totem (group low and heavy damage, or average below 60 %) → Ascendance (heavy damage, Tide not ready) → Ancestral Guidance → Spirit Link (heavy damage, nothing else active) → Gift of the Queen / Healing Rain (many injured; no Healing Rain while moving) → Cloudburst / Healing Stream Totem → Riptide on the tank. Big cooldowns are not stacked: no Ascendance or Spirit Link while Healing Tide is active and vice versa.
- **Restoration Druid:** Ironbark (tank or player critical) → Tranquility (group low and heavy damage, or average below 50 %; "stehen bleiben" when you move) → Incarnation: Tree of Life → Essence of G'Hanir / Flourish while Wild Growth is ticking → Wild Growth (many injured, not while moving) → Swiftmend (critical player) → Cenarion Ward / Lifebloom on the tank.
- **Thresholds are options** (`/hekili` → General → Healer Cooldowns): injured 85 %, low 60 %, critical 35 %, party: 3 low players, raid: 30 % of the raid low, heavy damage 4 % of group health per second. The 4 % default is from a Restoration Druid log (42 dungeon fights): the group lost 4 %/s or more in about 15 % of the fight time.
- Shown only in combat (option: also out of combat); unlock Hekili to move the icon, scale is an option. Spell IDs, cooldowns and durations from the SimC 7.3.5 spell data.
- New test `tools/healertest.lua` (49 checks: combat log parsing, every rule, party and raid thresholds, incoming heals, GCD, missing talents, display); regress.sh 63 OK.

### 0.3.7 (2026-12-13) – Elemental: Maelstrom no longer caps at two targets; Death Knight reset fix
From the combat log of 2026-12-13 (43 Elemental fights in Eye of Azshara, addon 0.3.4+):
- **Stormkeeper fix confirmed:** 22 Stormkeepers, 1 charge expired (before 0.3.3: 5 in 2 fights).
- **Maelstrom capped at two targets.** Without the Swelling Maelstrom trait (max 100 Maelstrom) and without the T21 2-piece (Earthen Strength), the single-target lists had nothing that spends Maelstrom at exactly 2 targets: Earth Shock needs 1 target, the 2-target Earthquake line needs 104 Maelstrom. In the log about 20 % of the casts ended at 97+ Maelstrom and Earth Shock was mostly cast at 100. New: the 2-target Earthquake line also fires at 79 Maelstrom without Swelling Maelstrom (104 − 25, the same offset SimC uses for every other threshold of this trait). SimC, 2 targets, no Swelling Maelstrom, no T21: **+29.7 % DPS** (804k → 1,043k, error ±2k); with T21 or with the trait nothing changes.
- **Swelling Maelstrom from the real maximum:** the lists switch their thresholds on this trait (117/111 with it, 92/86 without). It is now taken from the actual maximum Maelstrom instead of the artifact data, so a wrong artifact reading can no longer hold Earth Shock back.
- Icefury: 14 Frost Shock charges expired in 4 fights, all in fights that turned into AOE with movement (Ghost Wolf, Hex, interrupts); the AOE list has no Frost Shock. Left as SimC has it.
- **Death Knight (0.3.5/0.3.6 regression):** the Blood block replaced the Death Knight reset hook instead of extending it (`addHook` replaces). Frost and Unholy lost pet tracking (ghoul, Val'kyr, Army) and the runic power regen reset. Fixed; new check `tools/hookcheck.py` in regress.sh finds hooks that a class registers twice.
- Tests: `scen/ele.lua` +5 checks (14), `scen/frost_dk.lua` +2 (22), hookcheck; regress.sh 62 OK.

### 0.3.6 (2026-12-13) – Frost Death Knight checked against SimC
Frost was taken over unchecked from the original Hekili. Now every list line is compared with the final SimC 7.3.5 list and every value with the SimC spell data.
- **List:** rebuilt from the final `T21_Death_Knight_Frost.simc` (legion-dev, July 2018). The original was from January 2018 and missed one line: `sindragosas_fury` early in *standard* (Shattering Strikes builds without Gathering Storm, when 3 runes are not due within a GCD). A duplicate `use_items` in *cooldowns* is gone.
- **Obliteration** lasted 8 s in the prediction, the spell lasts 10 s (207256). The last two seconds of Obliteration were planned without it.
- **Hungering Rune Weapon:** rune and RP ticks every 1.5 s from the cast. The forecast used a 1 s phase, so ticks could be predicted up to 1 s late.
- **Gathering Storm** stacks capped at 10 (was 20), **Razorice** lasts 20 s (was 15), **Temptation** stacks up to 10.
- **Empower Rune Weapon** is off the global cooldown (47568 has no GCD).
- Checked and correct: costs, cooldowns and charges of Obliterate, Frost Strike, Howling Blast (free with Rime), Remorseless Winter, Frostscythe, Glacial Advance, Horn of Winter, Pillar of Frost, Breath of Sindragosa (15 RP per second), Sindragosa's Fury (Consort's Cold Core −50 %), Chains of Ice (Cold Heart); all Frost talents.
- New scenario test `scen/frost_dk.lua` (20 checks), scripttest for spec 251; regress.sh 61 OK.

### 0.3.5 (2026-12-13) – Blood Death Knight
Reported in game: no recommendations as Blood. The original Hekili never supported Blood (only Frost and Unholy), so there were no Blood abilities and no Blood list.
- **New: Blood** in `Classes/DeathKnight.lua` with the final SimC 7.3.5 list (`T21_Death_Knight_Blood.simc`, legion-dev), displays *Blood Primary* and *Blood AOE*.
- All Blood talents, abilities and auras with values from the SimC spell data: Marrowrend (+3 Bone Shield, 9 or 10 during Dancing Rune Weapon), Heart Strike (15 RP, Heartbreaker +2 RP per target, 2 targets or 5 in Death and Decay), Blood Boil (2 hasted charges, Blood Plague, Skullflower's Haemostasis), Death and Decay (15 s cooldown for Blood, free with Crimson Scourge), Death Strike (Ossuary −5 RP at 5+ Bone Shield, Blood Shield), Dancing Rune Weapon, Vampiric Blood (Red Thirst: 1 s per 6 RP spent), Tombstone, Blooddrinker, Consumption, Bonestorm, Blood Tap, Rune Tap, Mark of Blood, Blood Mirror, Gorefiend's Grasp, Death's Caress.
- List change: `vampiric_blood` without the Archimonde's Hatred Reborn trinket condition (`cooldown.trinket` is not supported). Dancing Rune Weapon and Vampiric Blood follow the *Cooldowns* toggle, Consumption the *Artifact* toggle.
- Tools: `importer.py` now finds the SimC importer in `Options.lua` by its markers instead of fixed line numbers (it broke after 0.3.1). New scenario test `scen/blood.lua` (24 checks), scripttest for spec 250; regress.sh 59 OK.

### 0.3.4 (2026-12-10) – Automatic combat log and fight journal
- **Automatic combat log** (`AutoLog.lua`): turned on in dungeons, raids and when you enter combat with a training dummy as target (by NPC ID or name in any client language), with advanced logging. Turned off again when you leave the instance or 15 s after the dummy fight, but only if HekiliTauri turned it on. Options: `/hekili` → *General* → *Automatic Combat Log* (dungeons, raids, dummies; all on by default).
- **Fight journal:** WoW writes every fight into one `WoWCombatLog.txt`, and addons can neither create files nor write into the log. So every logged fight gets an entry in the SavedVariables (`HekiliTauriDB.global.fightJournal`, last 500): time, character, realm, spec, talents, item level, zone, difficulty, target. Saved on logout or `/reload`.
- **`tools/logs/split.py`:** cuts `WoWCombatLog.txt` into one file per fight using the journal, named `date_character_spec_target.txt`, each with a header line (talents, item level, zone …) plus `index.csv`. Without the journal it cuts at boss encounters and 20 s pauses.
- Tests: `autologtest.lua` (16 checks), split.py on a sample log; regress.sh 57 OK.

### 0.3.3 (2026-12-10) – Elemental: Stormkeeper charges and Icefury Frost Shocks no longer expire
Reported in game: after Stormkeeper not all Lightning Bolts were spent, and Icefury Frost Shocks expired. Cause: the conditions only looked at one buff at a time and assumed zero reaction time. Stormkeeper (3 charges) and Icefury (4 Frost Shocks) often overlap and then need up to 7 instant GCDs; the old Stormkeeper line (`remains < gcd x (stack+1)`) ran ahead of the Icefury line, and an Elemental Blast or Lava Burst right before the deadline left exactly zero room.
- New state expressions `ele_sk_dump` / `ele_if_dump`: both buffs are planned like a deadline schedule (earliest expiration first). Slack = remains − all instant casts due until then × (GCD + reaction time). As soon as the smallest slack is shorter than one normal cast (2 s × haste + reaction time), the buff that expires first is spent now.
- Lists: "single if" line 2 is now `lightning_bolt,if=ele_sk_dump`, new line 3 `frost_shock,if=ele_if_dump`; "single lr" and "single asc" get the same Stormkeeper line right after Flame Shock.
- New option *Elemental: Reaction Time per Cast* (default 0.25 s) in the class options: raise it if charges still expire, lower it if they are spent too early.
- Example (scenario E01): 3 Stormkeeper charges and 2 Icefury stacks with 9 s left, Elemental Blast ready. Before: Elemental Blast first, then the instants with no room for reaction time. Now: all five instants first.
- New scenario test `scen/ele.lua` (9 checks), `sktest.lua` updated; regress.sh 54 OK.

### 0.3.2 (2026-12-09) – Beast Mastery: no more idle time from wrong focus forecast
Reported in game: following the addon as BM, you sometimes stood around doing nothing. Cause: the focus forecast ignored most of BM's extra focus, so `focus.time_to_max` was too long and the SimC line `cobra_shot,if=cooldown.kill_command.remains>focus.time_to_max&…` held Cobra Shot back while waiting for Kill Command.
- **Aspect of the Wild** (+10 focus per second): never forecast because of a typo in the regen model (`spect_of_the_wild`, original bug). Predicted duration is now 10 s (+1 s per Wilderness Expert rank) instead of 14 s.
- **Dire Beast** (3 focus per 2 s, +3 with Dire Stable): there was no aura for the focus buff at all, so it was never forecast. Every beast has its own buff with the same spell ID 120694; up to three are now tracked (`dire_beast_1..3`) and a cast in the prediction adds one.
- **Dire Frenzy:** focus ticks are now forecast every 2 s from application (before, the tick phase could be off by one second).
- Example (scenario B02): 70/120 focus, Kill Command in 4 s, Aspect of the Wild active. Before: wait 4 s for Kill Command. Now: Cobra Shot right away.
- New scenario test `scen/bm.lua` (10 checks); regress.sh 53 OK.

### 0.3.1 (2026-12-06) – AOE preview in Automatic mode, no issue form
- The small AOE display is now also shown in **Automatic** mode. The original only showed it in Single-Target mode, so it seemed to "disappear" on characters switched to Automatic (the mode is stored per character). It stays hidden in AOE mode, where the main row already shows AOE. Applied once to saved displays; if you switch it off afterwards (*Displays* → *Mode Visibility*), that is kept.
- Removed the **Issue Reporting** tab from the options. It pointed to the original Hekili issue tracker on CurseForge, which does not exist anymore and never covered this fork. Report problems in this repository's GitHub issues instead.

### 0.3.0 (2026-12-06) – All missing DPS specs
**New: Mage (Arcane, Fire, Frost), Shadow Priest, Rogue Assassination and Outlaw** – final SimC 7.3.5 lists, every value checked against the SimC spell database, scenario tests with the real recommendation engine.
- **Arcane:** Arcane Charges as a resource (Arcane Blast +125 % cost per charge, read live from the client), Arcane Missiles procs, Presence of Mind, Arcane Power (−30 % cost), Charged Up, Mark of Aluneth. SimC's burn phase (`start_burn_phase`/`stop_burn_phase`) is derived from the game: it starts with Rune of Power/Mark of Aluneth/Arcane Power while Arcane Power is ready and ends with Evocation; the average burn length is measured.
- **Fire:** Heating Up → Hot Streak from guaranteed crits (Fire Blast, Phoenix's Flames, everything during Combustion), instant Pyroblast/Flamestrike with Hot Streak, Fire Blast charges (Flame On), Firestarter (target above 90 %), Combustion and Rune of Power phases.
- **Frost:** Icicles, Fingers of Frost, Brain Freeze → Flurry → Winter's Chill, Ebonbolt, Glacial Spike (5 Icicles), Frozen Orb, Blizzard (Zann'esu Journey), Water Elemental/Water Jet (not with Lonely Winter).
- **Shadow:** Insanity with Voidform drain exactly as SimC (6 + 2/3 per drain stack per second, paused during Dispersion/Void Torrent), Void Eruption at 100 insanity (65 with Legacy of the Void), Void Bolt (extends SW:P/VT by 3 s), Shadow Word: Death (2 charges, 20 %/35 % with Reaper of Souls), Mind Flay as a channel, Surrender to Madness helpers (`s2mcheck`).
- **Assassination:** Envenom/Rupture by combo points, Garrote without cooldown during Subterfuge, Exsanguinate (bleeds run out 150 % faster) including "exsanguinated" bleeds from the combat log, snapshots (`pmultiplier`: Nightstalker Rupture ×1.5, Subterfuge Garrote ×2.25), Venomous Wounds energy, Vendetta with Urge to Kill, Toxic Blade, Kingsbane, Elaborate Planning.
- **Outlaw:** Roll the Bones (pseudo aura = longest of the six buffs, `rtb_buffs`, Loaded Dice reroll), Slice and Dice incl. "improved" (Loaded Dice), Restless Blades (−0.5 s per combo point, −1.5 s with True Bearing), Broadsides/Quick Draw combo points, Opportunity (free Pistol Shot), Blade Flurry as a toggle, Adrenaline Rush (0.8 s GCD), Curse of the Dreadblades, Hidden Blade.

**Engine fixes (affect all classes):**
- Hekili's SimC importer writes `buff.x.i_enabled` for buffs/debuffs used in arithmetic (should be `i_up`), and `artifact.x.i_enabled` was not defined – both now work instead of silently making the line false.
- Unregistered talents in arithmetic (`talent.x.i_enabled`) now return 0 instead of an error.
- Bare `pmultiplier`/`exsanguinated` in action lines and `buff.x.improved` are supported.
- Subtlety (original bug): Shadow Focus checked a misspelled `shadow_deance` buff and never applied during Shadow Dance.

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
- Death Knight Blood (tank)
- Healers (Hekili does not support healing specs at all)
