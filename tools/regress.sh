#!/usr/bin/env bash
# HekiliTauri – full regression run. Run it after EVERY change to the addon.
# Run from the repository root:  bash tools/regress.sh
# Requires python3 + lupa (pip install lupa). Expected results are given for each check.
set -u
cd "$(dirname "$0")"
K=${KEYDIR:-/tmp/hekilitauri_keys}; mkdir -p "$K"
ok=0; bad=0
step(){ printf '\n== %s\n' "$1"; }
expect(){ if [ "$1" = "$2" ]; then echo "OK   $3 ($1)"; ok=$((ok+1)); else echo "FAIL $3: expected $2, got $1"; bad=$((bad+1)); fi; }

step "1. Syntax (Lua 5.1 like the WoW client)"
r=$(python3 syntaxcheck.py | tail -1); echo "$r"; expect "$(echo "$r" | grep -o 'Fehler: [0-9]*')" "Fehler: 0" "Syntax"

step "2. Real startup (OnInitialize/OnEnable with real Ace libraries)"
python3 inittest.py >/dev/null 2>&1
r=$(REALLIBS=1 python3 inittest_loadtest.py SHAMAN oninit.lua 2>&1 | grep -E 'OnInitialize')
expect "$(echo "$r" | grep -c true)" "1" "OnInitialize"

step "3. Load all class modules + export runtime keys"
for c in DEATHKNIGHT DEMONHUNTER DRUID HUNTER MAGE MONK PALADIN PRIEST ROGUE SHAMAN WARLOCK WARRIOR; do
  r=$(KEYOUT=$K/keys_$c.json python3 loadtest.py $c noop.lua export 2>&1 | grep -c "INIT OK"); expect "$r" "1" "Init $c"
done

step "4. All lists/displays against runtime keys (only NEW findings vs. the original count)"
python3 listcheck.py "$(python3 -c 'import os;print(os.path.abspath("../HekiliTauri"))')/" "$K" /tmp/hekilitauri_issues.txt >/dev/null 2>&1
n=$(comm -13 <(sort baseline_issues_original.txt) <(sort /tmp/hekilitauri_issues.txt) | wc -l)
comm -13 <(sort baseline_issues_original.txt) <(sort /tmp/hekilitauri_issues.txt)
expect "$n" "0" "New list findings"

step "5a. Class hooks registered twice (addHook replaces the earlier one)"
expect "$(python3 hookcheck.py | wc -l)" "0" "hookcheck"

step "5. Variables that are only set in precombat"
expect "$(python3 varcheck.py "$(python3 -c 'import os;print(os.path.abspath("../HekiliTauri"))')/" | wc -l)" "0" "varcheck"

step "6. Unit-Tests"
expect "$(python3 loadtest.py DRUID baltest2.lua 2>&1 | grep -c ^PASS)" "35" "Balance baltest2"
expect "$(python3 loadtest.py DRUID baltest3.lua 2>&1 | grep -c ^PASS)" "16" "Feral/Guardian baltest3"
expect "$(python3 loadtest.py DRUID baltest4.lua 2>&1 | grep -c ^PASS)" "9"  "Druid baltest4"
expect "$(python3 loadtest.py HUNTER layouttest.lua 2>&1 | grep -c ^PASS)" "15" "Display layout + Volley + AOE preview"
for t in "SHAMAN dwtest 4" "SHAMAN elvkey_sham 5" "DRUID elvkey 5" "DRUID moonkey 5"; do
  set -- $t; expect "$(python3 loadtest.py $1 $2.lua 2>&1 | grep -c ^PASS)" "$3" "$2"
done
expect "$(SPEC=262 python3 loadtest.py SHAMAN sktest.lua 2>&1 | grep -c ^PASS)" "10" "Elemental Stormkeeper sktest"
expect "$(python3 loadtest.py WARRIOR autologtest.lua 2>&1 | grep -c ^PASS)" "16" "Automatic combat log + fight journal"
expect "$(python3 loadtest.py SHAMAN healertest.lua 2>&1 | grep -c ^PASS)" "49" "Healer cooldowns (Resto Shaman/Druid)"
rm -rf /tmp/hekilitauri_split
expect "$(python3 logs/split.py logs/sample/WoWCombatLog.txt logs/sample/HekiliTauri.lua /tmp/hekilitauri_split | grep -c 'lines$')" "2" "split.py with fight journal"
expect "$(ls /tmp/hekilitauri_split | grep -c 'Beast-Mastery_Nythendra')" "1" "split.py file name char/spec/target"

step "7. Scenarios with the real recommendation engine"
expect "$(python3 loadtest.py DRUID scen/balance_all.lua 2>&1 | grep -c ^PASS)" "47" "Balance scenarios"
for x in "destro 23" "destro_mech 26" "demo 53" "affli 12"; do
  set -- $x; cat scen/wl_harness.lua scen/$1.lua > /tmp/hekilitauri_wl.lua
  expect "$(python3 loadtest.py WARLOCK /tmp/hekilitauri_wl.lua 2>&1 | grep -c ^PASS)" "$2" "Warlock $1"
done

for x in "ROGUE assa 21" "ROGUE outlaw 24" "PRIEST shadow 21" "MAGE mage 40" "HUNTER bm 10" "SHAMAN ele 14" "DEATHKNIGHT blood 24" "DEATHKNIGHT frost_dk 22"; do
  set -- $x; cat scen/gen_harness.lua scen/$2.lua > /tmp/hekilitauri_gen.lua
  expect "$(python3 loadtest.py $1 /tmp/hekilitauri_gen.lua 2>&1 | grep -c ^PASS)" "$3" "$2 scenarios"
done

step "8. Evaluate every condition of every checked spec in the mock (0 errors expected)"
for p in DEATHKNIGHT:250 DEATHKNIGHT:251 DRUID:102 DRUID:103 DRUID:104 SHAMAN:262 SHAMAN:263 HUNTER:253 HUNTER:254 HUNTER:255 WARLOCK:265 WARLOCK:266 WARLOCK:267 ROGUE:259 ROGUE:260 ROGUE:261 PRIEST:258 MAGE:62 MAGE:63 MAGE:64; do
  r=$(SPEC=${p##*:} python3 loadtest.py ${p%%:*} scripttest.lua 2>&1 | grep ^Spec); echo "  $r"
  expect "$(echo "$r" | grep -c ' 0 Kompilierfehler, 0 Laufzeitfehler')" "1" "scripttest ${p}"
done

printf '\n== Result: %d OK, %d FAIL\n' "$ok" "$bad"
[ "$bad" = 0 ]
