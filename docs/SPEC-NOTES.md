# Technical notes on the fork's specs

## Druid – Balance (new since 0.2, fully verified in 0.2.6)

- Block "HekiliTauri: Gleichgewicht" in `Classes/Druid.lua` before `-- Abilities`.
- Resource `astral_power` (SPELL_POWER_LUNAR_POWER). Multiplier `state.ap_mult()`: ×1.5 under Celestial Alignment/Incarnation, ×1.25 with Blessing of Elune (Solar Wrath/Lunar Strike only).
- Values from the SimC spell database: Solar Wrath +8, Lunar Strike +12, Starsurge 40, Starfall 60 (−20 with Soul of the Forest), Stellar Flare 10, Moonfire/Sunfire +3, moons +10/20/40 (1/2/3 s cast time, 3 charges of 15 s).
- **Moon phase:** all three moons use `id = 202767` (shared charges). The phase is read from the spellbook link of the New Moon slot, but only trusted after an override ID (202768/202771) has been seen once; otherwise it is counted via `UNIT_SPELLCAST_SUCCEEDED`.
- Moon handlers sync the charge fields of all moon keys via `rawget`/`rawset` (see ARCHITECTURE pitfall 9).
- Starfall has no player buff → pseudo buff of 8 s from the last cast (`reset_precast`).
- Warrior of Elune: only usable without an active buff, the cooldown starts after the last charge.
- Regen models: Blessing of An'she (+2 every 3 s), Fury of Elune (−6 every 0.5 s down to 0).
- Tests: `tools/baltest2.lua` (35), `tools/scen/balance_all.lua` (47 scenarios with the real engine).

## Warlock (0.2.7)

### Destruction
- Soul shard fragments: `UnitPower(p, 7, true) / 10`, only if plausible compared with the integer value (otherwise integer). Gains via `state.gain`: Incinerate +0.2 (× targets with Fire and Brimstone), Conflagrate/Shadowburn +0.5, Dimensional Rift +0.3.
- Backdraft: 2 stacks per Conflagrate, max. 4. `active_havoc` as a pseudo aura (ID −80240) from the combat log, 10 s, action with indicator `cycle`.
- Shadowburn replaces Conflagrate (`known` only without Shadowburn).

### Demonology
- **Demon tracking** via the combat log (own CLEU handler). NPC IDs from the summon effects: Wild Imp 55659/99737, Dreadstalker 98035, Darkglare 103673, Doomguard 11859, Infernal 89; Grimoire by spell 111859/95/96/97/98 (27 s).
- Durations like SimC: imps 12 s, Dreadstalkers 12 s (+2.5 with T19 4-piece), Darkglare 12 s, Doomguard/Infernal 25 s.
- Demonic Empowerment (193396) per GUID; Implosion and `UNIT_DIED` remove demons. An unknown NPC < 1 s after a Dreadstalker cast with "Improved Dreadstalkers" counts as an imp.
- Prediction list `state.warlock_demons`, rebuilt from real data on reset. Expressions as meta functions: `wild_imp_count`, `*_no_de`, `*_remaining_duration` (−1 if none), `pet_count`.
- Hand of Gul'dan spends up to 4 shards, imps appear after 0.7 s travel time.
- Demonwrath line "only while moving": script `moving` (pitfall 11).

### Affliction – bugs from the original fixed
- Unstable Affliction: slot loop without `break` filled all slots at once; aura `unstable_affliction_6` → `_5`.
- Soul Harvest 106098 → 196098; Absolute Corruption 3600 s.
- Grimoire line `summon_felhunter` → `grimoire_felhunter`; `equipped.reap_and_sow` in arithmetic → `set_bonus.reap_and_sow`; `trinket.stack_proc` → `stacking_proc`.

Tests: `tools/scen/wl_harness.lua` + `destro.lua` (23), `destro_mech.lua` (26), `demo.lua` (53), `affli.lua` (12).

## Mage (0.3.0) – `Classes/Mage.lua` (new module)

- Resources `mana` and `arcane_charges`. Mana costs are fractions (Hekili treats 0 < cost < 1 as % of max mana).
- **Arcane:** Arcane Blast cost = base × (1 + 1.25 × charges) (spell 36032 effect 5), base read live via `GetSpellPowerCost(30451)` and divided by the live charge factor; Arcane Power −30 % cost (12042 effect 2). Arcane Orb grants 1 charge + 1 per target, Charged Up 4, Barrage consumes all.
- **Burn phase:** SimC controls it with `start_burn_phase`/`stop_burn_phase` actions, which Hekili cannot execute. HekiliTauri derives it: the burn starts with Rune of Power, Mark of Aluneth (only if Arcane Power is ready, ≤ 1.5 s) or Arcane Power, and ends with Evocation (combat log + prediction handlers). `burn_phase`, `burn_phase_duration`, `average_burn_length` (measured) and `arcane_time_until_burn` (SimC `variables` list with op=max/op=reset) are state expressions.
- **Fire:** `fire_crit(guaranteed)` advances Heating Up → Hot Streak for guaranteed crits (Fire Blast, Phoenix's Flames, Dragon's Breath with Darckli's/Alexstrasza's Fury, Scorch with Koralon's below 30 %) and for everything during Combustion. Normal crits are random and not predicted. `firestarter.active` = talent and target health > 90 % (205026 effect 1).
- **Frost:** Frostbolt adds an Icicle, Glacial Spike needs 5, Flurry with Brain Freeze applies Winter's Chill, Ebonbolt grants Brain Freeze, Frozen Orb grants at least one Fingers of Frost stack. Water Elemental/Water Jet only without Lonely Winter.
- List adjustments (documented in the header of `tools/simc/T21_Mage_*_tauri.simc`): `strict_sequence` and `cancel_buff` lines removed (unsupported), `buff.arcane_charge.*` → `arcane_charges.*`, `variable.arcane_missiles_procs` compared with `> 0` (Lua: 0 is true), Ice Floes only `moving`. Counterspell, Time Warp and Blink are disabled in the lists (interrupt/raid decisions).
- Tests: `tools/scen/mage.lua` (40).

## Shadow Priest (0.3.0) – `Classes/Priest.lua` (new module)

- Resource `insanity`. Gains: Mind Blast 15, Mind Flay 3 per 0.75 s tick (predicted as 2 ticks per GCD because the channel is re-evaluated), SW:P 4, VT 6, Void Bolt 16, SW:Death 15 (30 with Reaper of Souls), SW:Void 25, Shadow Crash 20; Fortress of the Mind +20 % on Mind Blast/Flay, Surrender to Madness +100 %.
- **Voidform drain** (sc_priest.cpp `insanity_drain_per_second`): `6 + (drain_stacks − 1) × 2/3` per second; drain stacks rise by 1 per second and pause during Dispersion/Void Torrent (tracked via the combat log). Regen model `voidform_drain` (−drain every 0.5 s, stops at 0). Expressions: `insanity_drain_stacks`, `current_insanity_drain`.
- Void Eruption is usable at max insanity (100) or 65 with Legacy of the Void and does not consume insanity; afterwards Void Bolt is ready after 1.5 s × haste (4.5 s cooldown − 3 s). Void Bolt extends SW:P and VT by 3 s.
- SimC precombat variables with `op=max`/`op=min` and the `check` list are not supported by Hekili: `haste_eval` and `s2mcheck` are computed in Lua (`priest_haste_eval`, `priest_s2mcheck`, with `raw_haste_pct`, `actors_fight_time_mod`, `nonexecute_actors_pct`); the other precombat variables are hoisted into the default list. Sephuz lines (Silence/Mind Bomb) are disabled, the movement term of the Mindbender line was removed.
- Tests: `tools/scen/shadow.lua` (21).

## Rogue – Assassination and Outlaw (0.3.0) – block at the end of `Classes/Rogue.lua`

- GCD 1 s for all rogues, 0.8 s under Adrenaline Rush (13750 effect 3). The shared `comboSpender` hook now calls `ns.rogueFinisherEffects` for non-Subtlety specs.
- **Assassination:** Rupture duration 4 × (1 + CP) (also used for `refreshable`), Envenom 1 + CP s, Garrote has no cooldown during Subterfuge. Snapshots via the combat log: Rupture from stealth with Nightstalker ×1.5, Garrote with Subterfuge ×2.25 (115192 effect 2). Exsanguinate: remaining bleed duration × 0.4 (200806: 150 % faster) and marks the bleeds as `exsanguinated` until reapplied. Venomous Wounds as regen models (7 energy per bleed tick on a poisoned target), Urge to Kill (+60 energy, then 15 per 0.5 s).
- **Outlaw:** `roll_the_bones` is a pseudo aura (ID −193316) = longest of the six RtB buffs; `rtb_buffs` counts them (0 with Slice and Dice, like SimC). A predicted roll removes the old buffs (the new ones are random). `buff.slice_and_dice.improved` = SnD applied right after Loaded Dice was consumed. Restless Blades: finishers reduce Adrenaline Rush, Between the Eyes, Sprint, Vanish, Grappling Hook, Cannonball Barrage, Killing Spree, Marked for Death and Death from Above by 0.5 s per CP (+1 s with True Bearing). Blade Flurry is a toggle (`cancel_buff` lines became `blade_flurry`).
- SimC boolean arithmetic (`1+(mantle_duration>=0.2)`, `3+!talent.x.enabled`, `2*(cooldown.x.remains<2)` …) was rewritten into equivalent logic in `tools/simc/T21_Rogue_*_tauri.simc` because Lua cannot add booleans.
- Tests: `tools/scen/assa.lua` (21), `tools/scen/outlaw.lua` (24).

## Shaman

- **Elemental:** final SimC 7.3.5 lists (T21). Tauri adjustments from simulation and combat logs:
  - Icefury build: Lava Burst before Stormkeeper while Maelstrom < 110 (+0.25 %).
  - Stormkeeper Lightning Bolts right after Flame Shock as soon as `buff.stormkeeper.remains < gcd * (buff.stormkeeper.stack + 1)` – before, charges expired (+0.4–0.6 %).
  - 0.3.3: replaced by `ele_sk_dump` / `ele_if_dump` (Shaman.lua, `eleDump()`): Stormkeeper and Icefury planned together, earliest deadline first, with a reaction time per GCD (setting `ele_reaction_time`, 0.25 s) and room for one 2 s cast. Used in "single if" (lines 2–3), "single lr" (line 2) and "single asc" (line 4).
- **Enhancement:** in the original, Doom Winds wrongly granted 15 Maelstrom per swing (7.3.5: no extra Maelstrom). Regen model corrected. Test `tools/dwtest.lua`.

- Log check 2026-12-11 (Icefury build, log of 2026-11-27 = version 0.2.5, before the 0.3.3 fix): dummy 3 min + Cenarius heroic: 5 Stormkeeper charges and 12 Icefury stacks expired, almost always when both buffs overlapped – the case 0.3.3 plans for. Flame Shock uptime 92–100 %, Lava Surge fine. Note: Tauri logs no `SPELL_AURA_REMOVED_DOSE`, stacks have to be counted from the casts.

### Elemental Maelstrom at 2 targets (0.3.7, log 2026-12-13)
- Without Swelling Maelstrom and T21 2pc nothing spent Maelstrom at exactly 2 targets. Added `|!artifact.swelling_maelstrom.enabled&maelstrom>=79` to the 2-target Earthquake line of single if/lr/asc. SimC 2 targets (no trait, no T21, 4000 it.): base 804k, 72: 1,044k, **79: 1,043k**, 86: 1,039k, 92: 1,030k. With T21 or with the trait: no difference (within ±3k).
- `artifact.swelling_maelstrom` is set from `UnitPowerMax(maelstrom) > 100` in the Shaman reset hook.
- Icefury charges still expire when a fight turns into AOE (the AOE list has no Frost Shock); not changed without a simulation that covers target switches.

## Hunter
- The lists are the final 7.3.5 lists of the original author (verified, unchanged).
- Volley (194386): off-GCD according to spell data, cooldown 1.5 s without haste scaling (0.2.8).
- "Call Pet" is recommended when no pet is out and Lone Wolf is not talented – that is intended.

### Beast Mastery focus forecast (0.3.2)
- The SimC list pools focus for Kill Command (`cobra_shot` only if KC is further away than `focus.time_to_max`), so the forecast must include every focus source, otherwise the addon waits too long.
- Regen models: Aspect of the Wild (10/s, aura `aspect_of_the_wild`), Dire Beast (`dire_beast_1..3`, feign auras that scan the player for spell 120694 sorted by expiration, 3 per 2 s, +3 Dire Stable), Dire Frenzy (`dire_frenzy_1..5`, 6 per 2 s, +3 Dire Stable). Ticks every 2 s from application.
- Not modeled: Aspect of the Wild also lowers the GCD of KC/Cobra/Multi-Shot/Dire Beast by 0.2 s (spell 193530 effect 3), and the SimC note that the KC GCD is reduced twice by haste.

### Beast Mastery idle time (log check 2026-12-10)
- 33 dungeon fights (ilvl 824, Dire Frenzy build, 0.3.4): 25 % idle; 2/3 of it is pooling for Kill Command at low focus, the rest mostly 0.5–1 s reaction delays before Kill Command.
- SimC itself waits 17 % (ilvl 830) to 19 % (T21). Casting Cobra Shot whenever Kill Command would still be affordable (`focus+focus.regen*cooldown.kill_command.remains>=70`) simulates 1.6–3.5 % worse, so the SimC pooling stays.

## Death Knight – Frost (checked in 0.3.6)
- Lists = final `T21_Death_Knight_Frost.simc` (identical to `_RA`; `_BoS` differs only in talents), built with `tools/build.py`. `!cooldown.x.remains>0` (horn_of_valor line) is safe: Hekili's script converter turns `! a > b` into `not ( a > b )`, which gives the SimC result.
- Values checked with `simc spell_query`: see CHANGELOG 0.3.6. Seal of Necrofantasia recharge stays `/1.10` (SimC uses ×0.9); the game reports the real recharge through GetSpellCharges anyway.
- Hungering Rune Weapon (207127): +1 rune and 5 RP on cast and every 1.5 s, 20 % haste, 12 s.

## Death Knight – Blood (0.3.5) – block at the end of the class module in `Classes/DeathKnight.lua`
- List: `tools/simc/T21_Death_Knight_Blood_tauri.simc` = SimC legion-dev T21 profile; only change: `vampiric_blood` without the trinket condition (`cooldown.trinket` unsupported), the Archimonde's Hatred Reborn `use_item` line removed.
- Runic power: the shared rune spend hook gives 10 RP per rune (matches the spell data of Marrowrend 20, Death and Decay/Blooddrinker/Death's Caress/Rune Tap 10). Heart Strike adds 5 (15 in total), Heartbreaker 2 per target hit (210738: 20 = 2 RP); Heart Strike hits 2 targets, 5 in Death and Decay (`n_targets` in sc_death_knight.cpp).
- Death and Decay: base 30 s, Blood Death Knight (137008) #5 −50 % → 15 s. Crimson Scourge (81141) makes it free (the cooldown reset happens in the game when it procs).
- Death Strike: Ossuary (219788) −5 RP at ≥ 5 Bone Shield; T20 4pc Gravewarden (242010) −5 RP. Red Thirst (205723): 1 s off Vampiric Blood per 6 RP spent (SimC: effect 1 × cost / effect 2).
- Marrowrend: 3 Bone Shield; during Dancing Rune Weapon 3 × 3, or always 10 with Mouth of Hell. Tombstone consumes up to 5 charges for 6 RP each.
- Not modelled: Rapid Decomposition RP ticks, Bone Shield charges lost to hits (read from the game on every update).
- Scenario test `scen/blood.lua` (24 checks); the mock needs `GetRuneCooldown` (defined in the scenario file).

## Healer cooldown hints (0.3.8) – `HealerCDs.lua`
Not a Hekili list: SimC has no healer model, so the rules are a hand-written priority in `H.rules[264]` (Restoration Shaman) and `H.rules[105]` (Restoration Druid). First match wins; each rule returns the ability key, a short German reason and optionally a target unit.
- **Group state** (`H.Snapshot`): party or raid units in range, health + `UnitGetIncomingHeals`, counts below injured/low/critical, average and lowest health, lowest tank. "Group low" = low players ≥ *Low Count* (party) or ≥ *Low Share* % (raid).
- **Damage per second** (`H.CombatLog`): `COMBAT_LOG_EVENT_UNFILTERED` damage to group players (affiliation mine/party/raid and type player). In 7.3.5 the fields are event arguments; the suffix starts at argument 12, so the amount is suffix 1 for SWING, 4 for SPELL/RANGE/PERIODIC, 2 for ENVIRONMENTAL. Summed over 5 s and divided by the group's total maximum health.
- **Active totems/forms** from the cooldown start (`H.CastWithin`): Healing Tide 10 s (108280), Ascendance 15 s (114052), Tree of Life 30 s (117679), Wild Growth HoTs 7 s (48438, checked as cast within 6 s). Totems leave no buff on the player, so the cooldown is the reliable signal.
- **Heavy damage default (4 %/s):** Restoration Druid log 2026-12-13, 42 dungeon fights, 5 s windows: median 1.6 %/s, 75th percentile 3.1, 90th 5.0, 95th 6.9; at least 4 %/s in about 15 % of the time.

## Displays (0.2.8)
- `tools/unifylayout.py <version>` sets the layout fields of all Primary/AOE defaults (except Guardian/Brewmaster) from "Balance Primary/AOE": main row x 0 / y −230, 4 icons (first 50 px); AOE x −135 / y −230, 1 icon 40 px. Logic fields stay unchanged.
- Because `restoreDefaults` only fills `nil` fields (ARCHITECTURE §3), `Classes.lua` overwrites the fields in `ns.tauriLayoutKeys` once if `saved.Release < ns.tauriLayoutVersion` and the display has `Default = true`. Test: `tools/layouttest.lua` (12).

## Keybindings
- ElvUI bars are read directly via `ElvUI_Bar<b>Button<i>`; off-by-one of the original for slots 73–120 fixed. The moon keybinding is shared between the three moons. Tests: `tools/elvkey.lua`, `tools/elvkey_sham.lua`, `tools/moonkey.lua`.

## Simulation results (SimC legion-dev, item level 880, Patchwerk 300 s)
- Elemental talent row 100: single target Icefury ahead (+2 %), from 3 targets Lightning Rod ahead (+10 %).
- Balance, Beast Mastery, Enhancement: tested deviations from the SimC list were equal or worse → lists unchanged.
- Enhancement: Rockbiter before Stormstrike is worse (−0.9 %).
