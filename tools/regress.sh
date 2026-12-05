#!/usr/bin/env bash
# HekiliTauri – kompletter Regressionslauf. Nach JEDER Änderung am Addon ausführen.
# Aufruf aus dem Repo-Wurzelordner:  bash tools/regress.sh
# Voraussetzung: python3 + lupa (pip install lupa). Erwartete Ergebnisse stehen jeweils dahinter.
set -u
cd "$(dirname "$0")"
K=${KEYDIR:-/tmp/hekilitauri_keys}; mkdir -p "$K"
ok=0; bad=0
step(){ printf '\n== %s\n' "$1"; }
expect(){ if [ "$1" = "$2" ]; then echo "OK   $3 ($1)"; ok=$((ok+1)); else echo "FAIL $3: erwartet $2, bekommen $1"; bad=$((bad+1)); fi; }

step "1. Syntax (Lua 5.1 wie der WoW-Client)"
r=$(python3 syntaxcheck.py | tail -1); echo "$r"; expect "$(echo "$r" | grep -o 'Fehler: [0-9]*')" "Fehler: 0" "Syntax"

step "2. Echter Start (OnInitialize/OnEnable mit echten Ace-Bibliotheken)"
python3 inittest.py >/dev/null 2>&1
r=$(REALLIBS=1 python3 inittest_loadtest.py SHAMAN oninit.lua 2>&1 | grep -E 'OnInitialize')
expect "$(echo "$r" | grep -c true)" "1" "OnInitialize"

step "3. Alle Klassenmodule laden + Laufzeit-Schlüssel exportieren"
for c in DEATHKNIGHT DEMONHUNTER DRUID HUNTER MONK PALADIN ROGUE SHAMAN WARLOCK WARRIOR; do
  r=$(KEYOUT=$K/keys_$c.json python3 loadtest.py $c noop.lua export 2>&1 | grep -c "INIT OK"); expect "$r" "1" "Init $c"
done

step "4. Alle Listen/Anzeigen gegen Laufzeit-Schlüssel (nur NEUE Befunde ggü. Original zählen)"
python3 listcheck.py "$(python3 -c 'import os;print(os.path.abspath("../HekiliTauri"))')/" "$K" /tmp/hekilitauri_issues.txt >/dev/null 2>&1
n=$(comm -13 <(sort baseline_issues_original.txt) <(sort /tmp/hekilitauri_issues.txt) | wc -l)
comm -13 <(sort baseline_issues_original.txt) <(sort /tmp/hekilitauri_issues.txt)
expect "$n" "0" "Neue Listen-Befunde"

step "5. Variablen, die nur im Vorkampf gesetzt werden"
expect "$(python3 varcheck.py "$(python3 -c 'import os;print(os.path.abspath("../HekiliTauri"))')/" | wc -l)" "0" "varcheck"

step "6. Unit-Tests"
expect "$(python3 loadtest.py DRUID baltest2.lua 2>&1 | grep -c ^PASS)" "35" "Gleichgewicht baltest2"
expect "$(python3 loadtest.py DRUID baltest3.lua 2>&1 | grep -c ^PASS)" "16" "Feral/Wächter baltest3"
expect "$(python3 loadtest.py DRUID baltest4.lua 2>&1 | grep -c ^PASS)" "9"  "Druide baltest4"
expect "$(python3 loadtest.py HUNTER layouttest.lua 2>&1 | grep -c ^PASS)" "12" "Anzeigen-Layout + Salve"
for t in "SHAMAN dwtest 4" "SHAMAN elvkey_sham 5" "DRUID elvkey 5" "DRUID moonkey 5"; do
  set -- $t; expect "$(python3 loadtest.py $1 $2.lua 2>&1 | grep -c ^PASS)" "$3" "$2"
done
expect "$(SPEC=262 python3 loadtest.py SHAMAN sktest.lua 2>&1 | grep -c ^PASS)" "10" "Ele Sturmhüter sktest"

step "7. Szenarien mit echter Empfehlungs-Engine"
expect "$(python3 loadtest.py DRUID scen/balance_all.lua 2>&1 | grep -c ^PASS)" "47" "Gleichgewicht-Szenarien"
for x in "destro 23" "destro_mech 26" "demo 53" "affli 12"; do
  set -- $x; cat scen/wl_harness.lua scen/$1.lua > /tmp/hekilitauri_wl.lua
  expect "$(python3 loadtest.py WARLOCK /tmp/hekilitauri_wl.lua 2>&1 | grep -c ^PASS)" "$2" "Hexer $1"
done

step "8. Jede Bedingung jeder geprüften Spec im Mock auswerten (0 Fehler erwartet)"
for p in DRUID:102 DRUID:103 DRUID:104 SHAMAN:262 SHAMAN:263 HUNTER:253 HUNTER:254 HUNTER:255 WARLOCK:265 WARLOCK:266 WARLOCK:267; do
  r=$(SPEC=${p##*:} python3 loadtest.py ${p%%:*} scripttest.lua 2>&1 | grep ^Spec); echo "  $r"
  expect "$(echo "$r" | grep -c ' 0 Kompilierfehler, 0 Laufzeitfehler')" "1" "scripttest ${p}"
done

printf '\n== Ergebnis: %d OK, %d FAIL\n' "$ok" "$bad"
[ "$bad" = 0 ]
