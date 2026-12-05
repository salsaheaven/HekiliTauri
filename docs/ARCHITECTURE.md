# Architecture: how Hekili 7.3.5 works

This document is the "brain" of the project. Anyone (human or AI) working on the addon should read it once in full. Section 4 (pitfalls) is the most valuable part: every line in it cost at least one bug.

## 1. Load order and files

According to `HekiliTauri.toc`: `embeds.xml` (libs) → `TauriCheck.lua` → `Hekili.lua` → `Utils` → `Formatting` → `MultilineEditor` → `Constants` → `State` → `Events` → `Classes` → `Classes\*.lua` → `Targets` → `Options` → `UI` → `Scripts` → `Core`.

| File | Content / important |
|---|---|
| `Hekili.lua` | AceAddon with the internal name `Hekili` (keep it!) **plus `_G[addon] = Hekili`** – every file fetches the addon via `_G[<folder name>]`. Version via `GetAddOnMetadata("HekiliTauri")` |
| `Constants.lua` | `Resources` table name → power type (`ns.getResourceID`). **Every new resource must be listed here** (e.g. `astral_power`). Spec IDs/names |
| `State.lua` | Prediction state `ns.state`: buffs (`mt_buffs`; unknown aura → `unknown_buff` = inactive), cooldowns (`mt_cooldowns`, charges via `GetSpellCharges(ability.id)`), resource reset (`UnitPower('player', getResourceID(k))`), `isKnown`, `isUsable`, variables (`mt_variable`), `spell_haste` = 1/(1+haste) like SimC |
| `Events.lua` | `updateTalents` (talents matched by **name**), keybindings, event registration (`ns.RegisterEvent` supports multiple handlers per event), artifact traits via LibArtifactData |
| `Classes.lua` | API: `addAbility`, `modifyAbility`, `addHandler`, `addAura`, `modifyAura`, `addTalent`, `addTrait`, `addGearSet`, `addResource`, `addHook`, `addMetaFunction`, `setRegenModel`, `storeDefault`, `restoreDefaults`. Generic abilities (potions, racials, Bloodlust …) |
| `Classes/<Class>.lua` | `ns.initializeClassModule`: talents, artifact traits, auras, abilities, hooks; at the end `storeDefault(...)` for action lists and displays |
| `Scripts.lua` | `SimToLua` translates SimC expressions (`!`→not, `&`→and, `|`→or, `=`→`==`, `%`→`/`), `ns.checkScript` (pcall – a runtime error ⇒ condition = false, no crash) |
| `Core.lua` | Recommendation loop. Variables are **reset per recommendation** and registered while walking through `variable` actions; the precombat list only runs at `time == 0` |
| `Options.lua` | Options dialog, built-in SimC importer, `TableToString`/`StringToTable` |
| `UI.lua` | Display buttons |
| `TauriCheck.lua` | Fork: chat warning if the original Hekili is active |

## 2. How a recommendation is made

1. `reset` reads the real game state (resources, auras, cooldowns) into `ns.state`. The hooks `reset_precast`/`reset_postcast` let class modules apply their own corrections (e.g. pseudo auras for effects without a player buff).
2. The display's action list is evaluated top to bottom. For every line: is the ability known (`known`), usable (`usable`), affordable, and is the condition (`Script`) true?
3. The first matching ability is recommended. For the following icons it is **simulated**: costs are deducted (`spend`), the handler runs (apply buffs, set cooldown), time is advanced (regeneration via `setRegenModel`), then the list is evaluated again.
4. Class modules define via `addHandler` what an ability changes in the state. **The quality of the prediction from icon 2 onwards depends entirely on these handlers.**

## 3. Data format of default lists and displays

- `storeDefault( [[Name]], 'actionLists'|'displays', <version float>, [[<b64>]] )`
- b64 = Hekili's own alphabet `a-zA-Z0-9()` over LibCompress Huffman over AceSerializer. Tools: `tools/decode.py`, `tools/patchdefault.py`.
- Action list: `{Name, Release, Specialization, Default=true, Actions={[1]={Ability, Name, Enabled, Script, Args, ModName, ModVarName, Indicator, Release, …}, …}}`
- `call_action_list`/`run_action_list`: `ModName` = `ModVarName` = target list name, `Args='name="<target>"'`. `variable`: `ModVarName` = variable name, `Script` = value.
- Display: among others `Name, Specialization, defaultAPL, precombatAPL` (lists **by name**), layout fields (`x, y, numIcons, primaryIconSize …`), logic fields (`displayType, minAuto, maxAuto, visibilityType …`).
- `restoreDefaults` only reloads a default if `saved.Release < version`, and then only overwrites fields that are `nil`. Important: because of the AceDB template `'**'` almost no display field is ever `nil` → layout changes do not reach existing installations without extra code (solved in 0.2.8, see SPEC-NOTES).
- Spec IDs: DK 250/251/252, DH 577/581, Druid 102 Balance/103 Feral/104 Guardian/105, Hunter 253 BM/254 MM/255 SV, Mage 62 Arcane/63 Fire/64 Frost, Monk 268/269/270, Paladin 65/66/70, Priest 256/257/258 Shadow, Rogue 259 Assassination/260 Outlaw/261 Subtlety, Shaman 262 Elemental/263 Enhancement/264, Warlock 265 Affliction/266 Demonology/267 Destruction, Warrior 71/72/73.

## 4. Pitfalls (learned the hard way)

### Engine
1. **Resources:** `addResource` is not enough – the name must be in `Constants.lua` `Resources`, otherwise `UnitPower(..., nil)`.
2. **Variables:** in combat only variables from lists that are currently being walked exist. Copy SimC precombat variables into the default list with `tools/hoistvars.py`.
3. **Hooks:** `addHook` allows **one** hook per name and overwrites. Extend existing hooks (`specializationChanged`, `reset_precast`), don't create new ones.
4. **`setfenv(state)`:** ability/aura functions, handlers and modifiers run in the environment `state`. WoW globals are not reachable there → capture them as upvalues beforehand or use `local G = _G` and `G.UnitExists(...)`. Do **not** capture `GetTime` locally (tests set the time via the global).
5. **`known` via `modifyAbility`** does not work → `class.abilities.X.elem.known = setfenv(function … end, state)`.
6. **Talents** are matched by name (`GetSpellInfo(id)`). Talents with spec-dependent names (Incarnation) need a hook that sets the ID and calls `ns.updateTalents()` again.
7. **Artifact traits** are found via `class.traits[id]` or the localized name → always register IDs, otherwise non-English clients break.
8. **Costs:** `spendResources` treats `0 < cost < 1` as a percentage of the maximum. `spend()` with negative values does **not** cap at the maximum, `state.gain()` does → always use `gain` for gains.
9. **Cooldown metatable:** if one of the fields `duration/expires/next_charge/charge/recharge_began` is missing, `mt_default_cooldown` recomputes from the API **on read** and overwrites predicted values. Handle fields you want to copy with `rawget`/`rawset`.
10. **Combat log:** the core CLEU handler returns early on `SPELL_SUMMON` → modules need their own `ns.RegisterEvent("COMBAT_LOG_EVENT_UNFILTERED", …)`.
11. **`moving=1`** from SimC is imported by Hekili 7.3.5 but **never evaluated** → write `moving` directly into the script (`state.moving` = `GetUnitSpeed('player') > 0`).
12. **Pets:** `state.summonPet(name, duration)`; `state.pet.*.expires` is reset to 0 on every reset → rebuild from real data in `reset_precast`.
13. **Meta functions** (`addMetaFunction('state', name, fn)`) are recomputed on every access – ideal for derived values like `wild_imp_count`.
14. **Indicator `cycle`** on an action shows a target-switch icon (e.g. Havoc on a second target).

### SimC import
15. Hekili's importer turns `spell_targets.X` into `active_enemies.X` (runtime error) → replace it with a regex beforehand (done by `tools/build.py`). Not supported: `lowest_vuln_within`, `op=setif`, `raid_event` (removed).
16. `thrash_bear/swipe_bear/thrash_cat/swipe_cat/moonfire_cat` don't exist → alias to `thrash/swipe/moonfire`.
17. Lua identifiers must not start with a digit (`variable.3min` → `three_min`).
18. **Don't blindly overwrite hand-tuned lists:** Hunter (all), Enhancement and Feral are already final 7.3.5 lists with corrections by the original author. Run `tools/apldiff.py` against SimC first, then decide.

### Files
19. **Line endings:** the original uses CRLF. Python in text mode writes LF → read/write files in binary mode. In the repository `.gitattributes` (`* -text`) makes sure Git converts nothing.
20. **Folder name = addon name:** every file does `local addon, ns = ...; local Hekili = _G[addon]`. After a rename, `_G[addon] = Hekili` must be in `Hekili.lua` (version 0.2.1 did not start because of this).
21. **Texture paths** are hard-coded (`Interface\\Addons\\HekiliTauri\\Textures`).

### WoW 7.3.5
22. `UNIT_SPELLCAST_SUCCEEDED(event, unit, spellName, rank, lineID, spellID)`.
23. Combat log (ADVANCED): `SPELL_*`: 9 spellId, 10 name, 12–24 advanced block (19 current resource), damage from 25, crit 31. `SWING_DAMAGE` has no spell block: amount 22, crit 28.
24. ElvUI (Legion 10.73) names its action buttons differently (`ElvUI_Bar<b>Button<i>`, current slot in `btn._state_action`); bar 6 uses `ELVUIBAR6BUTTON`. The original only knew the Blizzard names.

### SimC → Lua semantics (0.3.0)
25. **Booleans are not numbers in Lua.** SimC adds booleans (`1+buff.x.up`, `3+!talent.y.enabled`); Lua raises an error, which Hekili turns into "condition false". Rewrite such terms with `i_up`/`i_enabled` or into equivalent logic.
26. **0 is true in Lua.** A bare number as a condition (`if=variable.procs`, `|artifact.x.rank`) is always true. Compare explicitly (`> 0`) or use `.enabled`.
27. **The importer turns `.react` into `.up`** in assignments (`variable,value=buff.x.react` becomes a boolean) – use `.stack`. In arithmetic it writes `buff.x.i_enabled` (supported since 0.3.0 as an alias of `i_up`).
28. **No commas in expressions:** `,` separates SimC options, so `max(a,b)` is cut off. Compute such values in Lua (`addMetaFunction`). `op=max/min/add/reset` for variables is not supported either.
29. **Handlers run in `setfenv(state)`:** besides WoW API functions, Lua globals like `ipairs`/`pairs` are not available there (the state returns the key as a string). Capture them as upvalues at the top of the module.
30. **Charge mocks:** an ability with 0 charges also needs a `GetSpellCooldown` entry in tests, otherwise it looks ready.
31. **New class modules** need an entry in `HekiliTauri.toc`, the markers `-- HekiliTauri: action lists` and `-- HekiliTauri: displays` inside the class block (used by `build.py` and `clonedisplay.py` with `SRC=`), and an entry in `tools/listcheck.py` (`CLS`) and `tools/scripttest.lua` (spec keys).

## 5. Known bugs in the original, deliberately unchanged

- `State.lua` mt_cooldowns: `t[k].charge = charge or 1` (undefined variable) → on the very first read of a charge entry per session there is 1 charge once. A naive fix runs into a nil error at full charges.
- `State.lua` prev_lookup: the branch for `queued_ability` is dead code.
- Legacy findings in lists of Demon Hunter, Monk, Paladin, Warrior (references to undefined auras/variables). Affected lines are never recommended, no crash. List: `tools/baseline_issues_original.txt`.
