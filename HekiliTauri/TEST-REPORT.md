# Test report HekiliTauri 0.2.4

As of 2026-11-26. Checked against the original Hekili 7.3.5.24 as reference. For later versions see `tools/regress.sh` in the repository (full regression run, 39 checks as of 0.2.8).

## What was tested

| # | Check | Scope | Result |
|---|-------|-------|--------|
| 1 | Syntax with Lua 5.1 (like the WoW client) | 102 Lua files incl. libraries | 0 errors |
| 2 | TOC, XML references, textures, line endings | all files | 1 error found and fixed (texture paths) |
| 3 | Regression comparison with the original | all files | only intended changes |
| 4 | Loading all 10 class modules in a mock WoW environment | 10 classes | all load without errors |
| 5 | All default lists and displays: decoding, list references, spec IDs, abilities, auras, talents, artifact, gear, variables | all classes | 0 new findings, 14 old bugs of the original fixed |
| 6 | Variables only set in precombat | all classes | 3 errors found and fixed (Balance, Guardian) |
| 7 | Resource mapping | Balance | 1 critical error found and fixed |
| 8 | Unit tests Balance + Feral/Guardian regression | 60 tests | 60/60 passed |
| 9 | Evaluating every condition in a simulated game state | 583 actions (Druid, Shaman, Hunter) | 0 compile, 0 runtime errors |
| 10 | Simulation with SimulationCraft (Legion 7.3.5) | Elemental, Balance, BM, Enhancement | Elemental improvement adopted, rest confirmed |
| 11 | Real startup (OnInitialize/OnEnable, real Ace libraries, real folder name) | Shaman, compared with original | 1 critical error found and fixed (addon name); afterwards identical to the original: `/hekili`, `/hek`, options, minimap button |
| 12 | Unit tests 0.2.3: Doom Winds prediction (original 15 → fork 5), moon keybinding | 9 tests | 9/9 passed |
| 13 | ElvUI keybindings (bar 6, changed page, 12th shapeshift button) – fork vs. original | 10 tests | fork 10/10; original shows exactly the reported bug |

## Unit tests in detail (selection)
- Incarnation: correct spell ID and talent for Balance, Feral and Guardian
- Moon phases: New → Half → Full → New, both in the prediction and via real spell events; other spells change nothing
- Astral Power: Solar Wrath +8, Lunar Strike +12, moons +10/20/40, Moonfire/Sunfire +3; ×1.5 under Celestial Alignment/Incarnation, ×1.25 with Blessing of Elune
- Costs: Starsurge 40 (free with Oneth's Intuition, −5 per Dreamcatcher stack), Starfall 60 (free with Oneth's Overconfidence)
- Empowerments: Starsurge grants 1 stack each (max. 3), spells consume 1
- Warrior of Elune: Lunar Strike instant, stack decreases
- Starfall is detected as active for 8 seconds after the cast
- Feral/Guardian unchanged: Wrath, Starsurge, Sunfire, Moonkin Form and Moonfire keep their old IDs and costs

## Known legacy issues of the original (not fixed)
- Warlock Affliction (13, fixed later in 0.2.7), Paladin Protection (8), Monk Brewmaster (7), Warrior (3), Demon Hunter Havoc (2): references to undefined auras/variables. Affected actions are never recommended, there are no crashes.
- Demon Hunter: class icon missing in the options (texture not included in the original).

## Lesson from 0.2.1
In 0.2.1 the test environment hid the startup error: it passed the old name "Hekili" internally and returned placeholders instead of errors for unknown global names. Both are fixed; the test environment now demonstrably reproduces the reported error.

## Limits of the tests
The WoW client cannot be started in the test environment. Testing happened in a mock environment with the real addon code but simulated game functions. Not covered:
- the on-screen display (position, icons, keybindings)
- whether Tauri delivers auras, spell IDs and combat log events exactly like Blizzard 7.3.5
- whether the charges of Half and Full Moon are reported correctly via the New Moon ID (likely, but only verifiable in game)

## Recommended in-game tests
1. Disable the original Hekili, log in: no Lua errors (`/console scriptErrors 1`)
2. Elemental at a dummy: recommendations follow Flame Shock → Lava Burst → Earth Shock at high Maelstrom
3. Balance at a dummy: Astral Power matches, moons cycle correctly, Starsurge at high Astral Power
4. Spec switch Balance ↔ Feral: Incarnation is shown in each spec when talented
