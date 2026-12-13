# HekiliTauri

**Rotation helper for World of Warcraft Legion 7.3.5 – adapted for the private server Tauri.**
A fork of [Hekili](https://github.com/Hekili/hekili) 7.3.5.24 (the last Legion release, May 2018) with updated action lists, every DPS specialization of Legion and many bug fixes.

The addon shows you in real time which ability to press next. It is based on the SimulationCraft priority lists, evaluated against your actual game state (resources, buffs, cooldowns, number of enemies).

---

## Contents

- [Installation](#installation)
- [Usage](#usage)
- [Supported specializations](#supported-specializations)
- [What is different from the original?](#what-is-different-from-the-original)
- [For developers and vibecoders](#for-developers-and-vibecoders)
- [Repository layout](#repository-layout)
- [Credits and legal](#credits-and-legal)

---

## Installation

1. Copy the **`HekiliTauri`** folder from this repository to `World of Warcraft/Interface/AddOns/`.
   (On GitHub: *Code → Download ZIP*, unpack, copy only the `HekiliTauri` subfolder. Ready-made packages are available under *Releases*.)
2. If installed: disable the original **Hekili** addon in the addon menu. Both use the same internal name and must not run at the same time. HekiliTauri prints a chat warning if the original is active.
3. Settings are stored separately in `HekiliTauriDB` – old Hekili settings stay untouched.

## Usage

- `/hekili` (or `/hek`) opens the options.
- **Main display ("Primary"):** large icon row. In **Automatic** mode it follows the detected number of enemies; in **Single-Target** mode it stays on the single-target rotation; in **AOE** mode it always shows AOE.
- **AOE display:** small single icon to the left, a preview of the multi-target recommendation. Shown in Single-Target and Automatic mode, hidden in AOE mode (the main row already shows AOE there).
- **Mode switch:** `/hekili` → *Toggles* (can be bound to a key). The mode is stored per character.
- **Moving:** `/hekili` → *General* → untick **Locked**, drag the displays with the mouse, lock again.
- **Only one display:** `/hekili` → *Displays* → select "AOE" → untick **Enabled**.
- The small number at the bottom right of the first icon is the number of detected enemies.
- Bloodlust/Heroism and major cooldowns can be toggled with keybindings (options → *Toggles*).

### Automatic combat log

HekiliTauri turns the combat log on in dungeons, raids and at training dummies and off again afterwards (`/hekili` → *General* → *Automatic Combat Log*). Every logged fight is also noted in a fight journal (character, spec, talents, item level, zone, target) in `WTF/Account/<ACCOUNT>/SavedVariables/HekiliTauri.lua`. To get one file per fight:

```
python3 tools/logs/split.py "World of Warcraft/Logs/WoWCombatLog.txt" "World of Warcraft/WTF/Account/<ACCOUNT>/SavedVariables/HekiliTauri.lua" fights/
```

## Supported specializations

| Class | Specialization | Status | List source |
|---|---|---|---|
| Druid | Balance | **new in the fork**, fully verified | SimC 7.3.5 final |
| Druid | Feral | verified | original (final 7.3.5 list) |
| Druid | Guardian | updated | SimC 7.3.5 final |
| Warlock | Affliction | bugs from the original fixed | original ≈ SimC final |
| Warlock | Demonology | **new in the fork** (incl. demon tracking) | SimC 7.3.5 final |
| Warlock | Destruction | **new in the fork** | SimC 7.3.5 final |
| Hunter | Beast Mastery, Marksmanship, Survival | verified, Volley fix | original (final 7.3.5 lists) |
| Mage | Arcane, Fire, Frost | **new in the fork** | SimC 7.3.5 final |
| Priest | Shadow | **new in the fork** (Voidform insanity drain like SimC) | SimC 7.3.5 final |
| Rogue | Assassination, Outlaw | **new in the fork** | SimC 7.3.5 final |
| Shaman | Elemental | updated + improvements from simulation/combat logs | SimC 7.3.5 final, adjusted |
| Shaman | Enhancement | verified, Doom Winds fix | original (final 7.3.5 list) |
| Death Knight | Blood | **new in the fork** (0.3.5) | SimC 7.3.5 final |
| Death Knight | Frost | verified (0.3.6), Obliteration/Hungering Rune Weapon fixes | SimC 7.3.5 final |
| Death Knight | Unholy | taken over from the original | original |
| Demon Hunter | Havoc, Vengeance | taken over from the original | original |
| Monk | Brewmaster, Windwalker | taken over from the original | original |
| Paladin | Retribution, Protection | taken over from the original | original |
| Rogue | Subtlety | taken over from the original | original |
| Warrior | Arms, Fury, Protection | taken over from the original | original |

All DPS and tank specs are supported. Hekili has no healer rotations (SimC does not simulate healers); since 0.3.8, Restoration Shaman and Restoration Druid get a separate **healer cooldown icon** that suggests the right cooldown for the group's health and incoming damage (Healing Tide Totem, Spirit Link, Tranquility, Ironbark, …), see `/hekili` → General → Healer Cooldowns.

"Verified" means: list compared line by line with the final SimulationCraft list, values checked against the spell database, automated tests in place. Details: [HekiliTauri/TEST-REPORT.md](HekiliTauri/TEST-REPORT.md).

## What is different from the original?

Short version (complete list in [CHANGELOG.md](CHANGELOG.md)):

- **New specs:** Balance, Demonology, Destruction, Arcane, Fire, Frost, Shadow, Assassination, Outlaw.
- **Current lists:** Elemental and Guardian raised to the final SimC 7.3.5 list (the original was partly at 7.3.0).
- **Bug fixes in the original code:** among others, Doom Winds wrongly generated Maelstrom, Unstable Affliction filled all slots at once, wrong aura IDs, the `spell_targets` import bug, keybindings for action slots 73–120 were shifted, ElvUI bars were not detected, Volley (Hunter) wrongly triggered a GCD.
- **Unified displays** for all damage specs.
- **Chat warning** when the original Hekili runs in parallel.

## For developers and vibecoders

This project was built entirely with AI assistance ("vibecoding"): a human plays and reports anything odd, an AI analyses, changes the code and verifies every change in a mock WoW environment. To keep that reproducible, everything needed is included:

| Document | Purpose |
|---|---|
| [docs/VIBECODING.md](docs/VIBECODING.md) | **Start here.** Workflow, golden rules, recipes (new spec, bug report, updating a list), prompt template |
| [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) | How Hekili 7.3.5 works internally, data formats, hard-won pitfalls |
| [docs/SPEC-NOTES.md](docs/SPEC-NOTES.md) | Technical details of new/changed specs (Balance, Warlock, Mage, Shadow, Rogue, Elemental, displays) |
| [docs/TOOLS.md](docs/TOOLS.md) | All scripts in `tools/`, the test environment, SimulationCraft |

Quick start:

```bash
git clone https://github.com/salsaheaven/HekiliTauri.git && cd HekiliTauri
bash tools/setup.sh          # installs lupa (Lua in Python)
bash tools/regress.sh        # full regression run, expected: 63 OK, 0 FAIL
```

## Repository layout

```
HekiliTauri/          ← the addon (exactly this folder goes into Interface/AddOns)
  Classes/<Class>.lua     class modules: abilities, auras, talents, default lists
  State.lua, Core.lua …   prediction engine (from the original)
  TAURI.md                changelog for players
  TEST-REPORT.md          what was tested and how
tools/                ← development tools (Python + Lua), mock WoW, tests, SimC profiles
docs/                 ← developer documentation
CHANGELOG.md
```

The Git history contains every released version as its own commit, starting with the unmodified original. Each commit is titled "HekiliTauri <version>", so `git log` and `git diff <old> <new>` show exactly what a version changed.

Code comments are partly in German (the project started as a German-speaking effort); identifiers and docs are in English.

## Credits and legal

- **Hekili** (original addon) © Hekili – [github.com/Hekili/hekili](https://github.com/Hekili/hekili). Without this work the fork would not exist. Please do **not** report bugs of this fork to the original author.
- **SimulationCraft** – source of the priority lists and spell data ([simulationcraft/simc](https://github.com/simulationcraft/simc), branch `legion-dev`).
- Bundled libraries (Ace3, LibStub, LibCompress and others in `HekiliTauri/Libs`) are subject to their own licenses.
- See [NOTICE.md](NOTICE.md) for the licensing situation.
- World of Warcraft is a trademark of Blizzard Entertainment. This project is not affiliated with Blizzard or the Tauri server.
