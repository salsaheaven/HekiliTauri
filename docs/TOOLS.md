# Tools (`tools/`)

All scripts run with Python 3 + [`lupa`](https://pypi.org/project/lupa/) (Lua in Python). Paths are resolved relative to the repository and can be overridden with environment variables:

| Variable | Default | Meaning |
|---|---|---|
| `HROOT` | `<repo>/HekiliTauri/` | addon root that is tested (e.g. the original for comparison) |
| `HEKILI_ORIG` | `<repo>/../Hekili-7.3.5.24/Hekili/` | original Hekili as reference (optional, `setup.sh --orig`) |
| `SIMC` | `<repo>/../simc/engine/simc` | SimulationCraft binary (optional, `setup.sh --simc`) |
| `SPEC` | – | spec ID for `scripttest.lua` |
| `KEYOUT` | `/tmp/keys_<CLASS>.json` | target for exported runtime keys |
| `PLAYER` | – | player name as in the combat log (`Name-realm`) for `logs/*.py` |

## Test environment: mock WoW

`loadtest.py <CLASS> <test.lua> [export]` builds a WoW environment in **Lua 5.1** (like the client), loads all files listed in the TOC, initializes the class module and then runs `<test.lua>`. Inside the test, `ns`, `Hekili`, `ns.state` and stubbed WoW API functions are available and can be overridden (`UnitBuff`, `UnitPower`, `GetSpellCooldown`, `GetTime` …).

Limits: auras/talents are empty by default, `UnitPower` is 0; all `SPELL_POWER_*` constants are 3 in the mock. Errors like "compare table with dummy" are usually mock artefacts → cross-check against the original (`HROOT=…`). The environment only returns placeholders for unknown globals with WoW-like names, never for `Hekili*` – otherwise real startup errors would be hidden (exactly what happened with 0.2.1).

## Scripts

| Script | Purpose | Usage (from `tools/`) |
|---|---|---|
| `regress.sh` | **Full regression run** – after every change | `bash regress.sh` → 63 OK, 0 FAIL |
| `setup.sh` | dependencies, optionally original + SimC | `bash setup.sh [--orig Hekili.zip] [--simc]` |
| `spellinfo.py` | compact SimC spell data: by ID, by name, or all talents of a class | `python3 spellinfo.py 1856`, `-n "Roll the Bones"`, `-t rogue`, `-v` for descriptions |
| `syntaxcheck.py` | compile all Lua files with Lua 5.1 | `python3 syntaxcheck.py [<root>]` |
| `inittest.py` + `inittest_loadtest.py` + `oninit.lua` | real startup with real Ace libs (`OnInitialize`/`OnEnable`, slash commands, minimap) | `python3 inittest.py && REALLIBS=1 python3 inittest_loadtest.py SHAMAN oninit.lua` |
| `loadtest.py` | mock WoW, see above | `python3 loadtest.py DRUID baltest2.lua` |
| `decode.py` / `show.py` | decode default lists/displays → JSON / readable | `python3 decode.py ../HekiliTauri/Classes/Druid.lua "Balance" \| python3 show.py` |
| `listcheck.py` | full check of all lists/displays against exported runtime keys (abilities, auras, talents, traits, variables, list references) | `python3 listcheck.py ../HekiliTauri/ /tmp out.txt` |
| `baseline_issues_original.txt` | findings of the unmodified original – only deviations from it count | |
| `hookcheck.py` | class hooks registered twice (`addHook` replaces the earlier hook) | `python3 hookcheck.py` → no output |
| `varcheck.py` | variables that are only set in precombat | `python3 varcheck.py ../HekiliTauri/` |
| `refcheck.py`, `tokcheck.py`, `check.py` | quick reference/token/compile checks | |
| `apldiff.py` | compare the lists of two files | `python3 apldiff.py old.lua new.lua "<filter>"` |
| `importer.py` | Hekili's SimC importer, offline | used by `build.py` |
| `build.py` | SimC file → replace/append default lists | `python3 build.py <Class.lua> <simc> <specID> '<{"simclist":"Hekili name"}>' '<{"alias":"ability"}>' '<["disabled"]>' <version>` |
| `hoistvars.py` | copy precombat `variable` lines to the top of the default list | `python3 hoistvars.py in.simc out.simc` |
| `patchdefault.py` | change a single default (a Python snippet receives the table `t`) | `python3 patchdefault.py <Class.lua> "<name>" actionLists\|displays <version> <snippet.py>` |
| `clonedisplay.py` | clone a display for a new spec (`SRC=<other class file>` to copy from another module) | `python3 clonedisplay.py <Class.lua> "<source>" "<new>" <spec> "<defaultAPL>" "<precombatAPL>" <version>` |
| `unifylayout.py` | unify the layout of all displays | `python3 unifylayout.py <version>` |
| `run.py`, `variants.py`, `skvar.py` | SimC runs and APL variants (regex replacements) | needs SimC |
| `logs/split.py` | cut `WoWCombatLog.txt` into one file per fight (with the fight journal from the SavedVariables: named by date/character/spec/target) | `python3 logs/split.py WoWCombatLog.txt WTF/Account/<ACCOUNT>/SavedVariables/HekiliTauri.lua fights/` |
| `autologtest.lua` | automatic combat log + fight journal (mock) | `python3 loadtest.py WARRIOR autologtest.lua` → 16 PASS |
| `logs/bmcheck.py` | Beast Mastery check per fight file: idle gaps classified (pooling for Kill Command / KC ready / focus for Cobra), KC delays, focus cap | `python3 logs/bmcheck.py fights/*.txt` |
| `logs/elecheck.py` | Elemental check: idle, Stormkeeper charges / Icefury stacks that expired (counted from the casts, Tauri logs no stack changes), Lava Surge, Flame Shock uptime, Maelstrom cap | `PLAYER=Name-realm python3 logs/elecheck.py WoWCombatLog.txt 21:44-21:49` |
| `logs/parse.py`, `logs/timeline.py` | analyse a combat log (DPS, average hit, timeline, uptimes) | `PLAYER=Name-realm python3 logs/parse.py WoWCombatLog.txt` |
| `logs/myvar.py` | APL variants with your own character profile | needs SimC + `/tmp/prof.simc` |

## Tests

| File | Content | Expected |
|---|---|---|
| `baltest2/3/4.lua` | Balance, Feral/Guardian regression | 35 / 16 / 9 PASS |
| `scen/balance_all.lua` | Balance with the real recommendation engine | 47 PASS |
| `scen/wl_harness.lua` + `destro/destro_mech/demo/affli.lua` | Warlock (concatenate: `cat scen/wl_harness.lua scen/demo.lua > /tmp/x.lua`) | 23 / 26 / 53 / 12 |
| `sktest.lua` | Elemental Stormkeeper (`SPEC=262`) | 10 |
| `healertest.lua` | healer cooldown hints, Restoration Shaman/Druid (`HealerCDs.lua`, own WoW API mocks) | 49 |
| `dwtest.lua` | Doom Winds | 4 |
| `elvkey.lua`, `elvkey_sham.lua`, `moonkey.lua` | ElvUI/moon keybindings | 5 / 5 / 5 |
| `layouttest.lua` | display layout migration + Volley + AOE preview in Automatic mode | 15 |
| `scen/gen_harness.lua` + `assa/outlaw/shadow/mage.lua` | generic scenario harness (any class: power types, buffs, debuffs, cooldowns, charges, combat log) + Assassination, Outlaw, Shadow, Mage, Beast Mastery, Elemental, Blood, Frost DK | 21 / 24 / 21 / 40 / 10 / 14 / 24 / 22 |
| `scripttest.lua` | evaluate every condition of a spec in the mock (`SPEC=<id>`) | 0 compile, 0 runtime errors |

## SimulationCraft

- Source: `github.com/simulationcraft/simc`, branch **`legion-dev`** (last update July 2018 = final 7.3.5 lists). Profiles in `profiles/Tier19|20|21/`.
- Build: `bash tools/setup.sh --simc` (gcc 13 needs extra includes, they are in the script).
- Usual settings: `scale_to_itemlevel=880`, Patchwerk 300 s, `optimal_raid=1`.
- Look up spell data: `simc spell_query=spell.id=<id>` or `talent.name=<name>`. **Every number in the addon should be backed by this.**
- `tools/simc/`: profiles used, partly Tauri versions (`balance2.simc`, `guardian2.simc`, `T21_Warlock_Demonology_tauri.simc`, `T21_ele_tauri.simc`).
