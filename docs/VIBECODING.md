# Vibecoding guide for HekiliTauri

This addon was built entirely with AI assistance: a human plays and tests, an AI (here Claude) reads code, spell data and combat logs, changes the addon and proves every change with tests. This guide describes how to make that work reliably – even if you barely know Lua yourself.

## 1. Roles

| Human (tester) | AI |
|---|---|
| plays, observes, reports precisely ("icon X shows up although …", screenshot, combat log) | reproduces it in the mock, looks for the cause in the code/spell data |
| decides what gets built | proposes, does the maths (SimC), builds, tests |
| checks in game and reports back | documents (changelog, tests, `docs/`) |

The human's most important contribution is **precise observation**. "The addon is weird" costs rounds; "Marksmanship: the first icon is a whistle, I have Lone Wolf" leads straight to the cause.

## 2. Golden rules

1. **Reproduce first, then fix.** Every bug report is first recreated in the test environment (`tools/loadtest.py`). A fix without a failing test beforehand is a guess.
2. **Every number needs evidence.** Costs, cooldowns, durations, IDs come from the SimC spell database (`simc spell_query=…`), not from memory or retail guides. Legion 7.3.5 ≠ today's WoW.
3. **Run `bash tools/regress.sh` after every change.** Expectation: all OK. New feature → new test, and update the expectation in `regress.sh`.
4. **Compare with the original.** For odd behaviour, run the same check with `HROOT=<original>`: is the bug in the fork or already in the original?
5. **SimC is the reference, not gut feeling.** Only change priority lists if a simulation backs the change (`tools/run.py`, `variants.py`). Don't blindly replace hand-tuned lists of the original author (Hunter, Enhancement, Feral) with SimC.
6. **Research game facts, don't recall them.** An AI also mixes up Legion with later expansions (example from this project: "Tranquilizing Shot" did not exist in 7.3.5 at all). When in doubt, check the spell data.
7. **Work byte-exact.** Keep CRLF line endings, read/write files in binary mode (`docs/ARCHITECTURE.md`, pitfall 19).
8. **Small versions.** Bump the version in `HekiliTauri.toc`, add an entry to `HekiliTauri/TAURI.md` and `CHANGELOG.md`, one commit per version.

## 3. Starting a new AI session

Give the AI this context at the start (prompt template):

```
We are working on HekiliTauri, a fork of Hekili 7.3.5.24 for the Legion private server Tauri.
Please read docs/ARCHITECTURE.md, docs/SPEC-NOTES.md and docs/TOOLS.md first.
Set up the environment (bash tools/setup.sh, optionally --simc) and run bash tools/regress.sh –
it must be fully green before we change anything.
Rules: reproduce bugs in the mock first, back every number with SimC spell data,
run regress.sh after every change, write tests for new features.
Task: <your task>
```

## 4. Recipes

### 4.1 Handling a bug report from the game
1. Make the observation precise: spec, talents, what is shown, what was expected, screenshot. For rotation questions a combat log (`/combatlog`, file `Logs/WoWCombatLog.txt`; a new file is only created after toggling `/combatlog` off and on or a restart).
2. Narrow down the cause: decode the list (`tools/decode.py … | tools/show.py`), find the affected line and condition.
3. Recreate the state in the mock (buffs, resources, cooldowns via the stubbed API functions) – examples in `tools/scen/` and `tools/*test.lua`.
4. Fix, test green, `regress.sh` green, changelog.
5. Not every report is a bug: sometimes the recommendation is correct (e.g. "Call Pet" without Lone Wolf). Then explain instead of changing.

### 4.2 Adding a new specialization (how Balance and Demonology/Destruction were built)
1. Take the final SimC list: `simc/profiles/Tier21/T21_<Class>_<Spec>.simc` (branch `legion-dev`). Hoist precombat variables with `tools/hoistvars.py`.
2. Collect every ability, aura, talent, artifact trait and set bonus of the list and back it with `simc spell_query` (IDs, cost, cooldown, duration, charges, GCD).
3. For a class without a module, create `Classes/<Class>.lua` (see `Classes/Priest.lua` as a compact template, ARCHITECTURE pitfall 31). Add a clearly marked block to the class module (`Classes/<Class>.lua`): `addTalent`, `addTrait` (with ID!), `addAura`, `addAbility` + `addHandler` (what does the ability change in the state?), if needed `addResource` + entry in `Constants.lua`, regen models, extend hooks (don't overwrite them).
4. Import the list: `tools/build.py` (fixes `spell_targets`, aliases, disabled abilities). Clone displays: `tools/clonedisplay.py`.
5. Check: `listcheck.py` (no unknown keys), `varcheck.py`, `scripttest.lua` with `SPEC=<id>` (0 errors).
6. Write scenario tests with the real engine (template `tools/scen/gen_harness.lua` + e.g. `tools/scen/outlaw.lua`): play through typical situations and check that the recommendation follows the SimC priority. Walk the APL by hand for each expectation – a failing test is just as often a wrong expectation as a bug.
7. Optional: simulate variants before deviating from SimC.

### 4.3 Updating or improving a list
1. `tools/apldiff.py` against the SimC version – understand the differences (hand corrections by the author?).
2. Express the variant as a regex in `tools/variants.py`/`skvar.py`, simulate with SimC (enough iterations, watch the error bars).
3. Only adopt it if it is measurably better; record the result in `docs/SPEC-NOTES.md` (negative results too – they save time later).

### 4.4 Changing displays/options
Change defaults with `tools/patchdefault.py` or `tools/unifylayout.py` and raise the **version** of the `storeDefault`. Keep in mind: existing installations do not pick up changed fields automatically (`docs/ARCHITECTURE.md` §3) – add a one-time migration like in 0.2.8 if needed.

## 5. Typical AI mistakes (and how to catch them)

| Mistake | Countermeasure |
|---|---|
| values from retail/later expansions | demand spell data evidence |
| "fix" without reproduction that breaks something else | failing test first, then `regress.sh` |
| hook overwritten instead of extended | pitfall 3; `grep addHook` before every change |
| WoW API used inside `setfenv` functions | pitfall 4 |
| mock artefact taken for a real bug (or vice versa) | cross-check with the original (`HROOT`) |
| mock too lenient (placeholders hide errors) | keep the mock honest; a new bug report ⇒ the mock must show it |
| line endings destroyed | write in binary mode, check `git diff --stat` |

## 6. Limits

- The test environment cannot fully replace the game. Server quirks (Tauri is "blizzlike", but not identical) only show up in game or in combat logs.
- SimC calculates ideal conditions. For Mythic+ and movement-heavy fights the lists are a good, but not a perfect basis.
