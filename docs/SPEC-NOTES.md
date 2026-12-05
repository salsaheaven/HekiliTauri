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

## Shaman

- **Elemental:** final SimC 7.3.5 lists (T21). Tauri adjustments from simulation and combat logs:
  - Icefury build: Lava Burst before Stormkeeper while Maelstrom < 110 (+0.25 %).
  - Stormkeeper Lightning Bolts right after Flame Shock as soon as `buff.stormkeeper.remains < gcd * (buff.stormkeeper.stack + 1)` – before, charges expired (+0.4–0.6 %).
- **Enhancement:** in the original, Doom Winds wrongly granted 15 Maelstrom per swing (7.3.5: no extra Maelstrom). Regen model corrected. Test `tools/dwtest.lua`.

## Hunter
- The lists are the final 7.3.5 lists of the original author (verified, unchanged).
- Volley (194386): off-GCD according to spell data, cooldown 1.5 s without haste scaling (0.2.8).
- "Call Pet" is recommended when no pet is out and Lone Wolf is not talented – that is intended.

## Displays (0.2.8)
- `tools/unifylayout.py <version>` sets the layout fields of all Primary/AOE defaults (except Guardian/Brewmaster) from "Balance Primary/AOE": main row x 0 / y −230, 4 icons (first 50 px); AOE x −135 / y −230, 1 icon 40 px. Logic fields stay unchanged.
- Because `restoreDefaults` only fills `nil` fields (ARCHITECTURE §3), `Classes.lua` overwrites the fields in `ns.tauriLayoutKeys` once if `saved.Release < ns.tauriLayoutVersion` and the display has `Default = true`. Test: `tools/layouttest.lua` (12).

## Keybindings
- ElvUI bars are read directly via `ElvUI_Bar<b>Button<i>`; off-by-one of the original for slots 73–120 fixed. The moon keybinding is shared between the three moons. Tests: `tools/elvkey.lua`, `tools/elvkey_sham.lua`, `tools/moonkey.lua`.

## Simulation results (SimC legion-dev, item level 880, Patchwerk 300 s)
- Elemental talent row 100: single target Icefury ahead (+2 %), from 3 targets Lightning Rod ahead (+10 %).
- Balance, Beast Mastery, Enhancement: tested deviations from the SimC list were equal or worse → lists unchanged.
- Enhancement: Rockbiter before Stormstrike is worse (−0.9 %).
