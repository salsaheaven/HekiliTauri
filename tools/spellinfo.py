#!/usr/bin/env python3
"""Compact SimC spell data lookup (Legion 7.3.5 spell database of the SimC legion-dev branch).

Usage:
  python3 spellinfo.py 1856 185763            # by spell ID
  python3 spellinfo.py -n "Roll the Bones"    # by name, tokenized like SimC (all matching IDs)
  python3 spellinfo.py -t rogue               # all talents of a class with row/column/spell/spec
  add -v for descriptions
Environment: SIMC = path to the simc binary (default ../../simc/engine/simc relative to tools/).
"""
import os, re, subprocess, sys

TOOLS = os.path.dirname(os.path.abspath(__file__))
SIMC = os.environ.get("SIMC", os.path.join(os.path.dirname(TOOLS), "..", "simc", "engine", "simc"))
VERBOSE = "-v" in sys.argv
args = [a for a in sys.argv[1:] if a != "-v"]


def query(q):
    return subprocess.run([SIMC, "spell_query=" + q], capture_output=True, text=True).stdout


def blocks(out):
    return [b for b in re.split(r"\n(?=Name\s+:)", out) if b.startswith("Name")]


def show_spell(b):
    name = re.search(r"Name\s+: (.*?) \(id=(\d+)\)", b)
    info = []
    for k in ("Class", "Spec", "Cast Time", "Cooldown", "Charges", "Duration", "Resource", "Max Stacks", "GCD", "Range", "Category Cooldown", "Internal Cooldown"):
        m = re.search(rf"^{k}\s+: (.*)$", b, re.M)
        if m:
            info.append(f"{k}={m.group(1).strip()}")
    effs = re.findall(r"^#(\d+) \(id=\d+\)\s+: (.*?)\n\s+Base Value: (-?[\d.]+)[^\n]*", b, re.M)
    e = [f"#{n} {t.split('|')[-1].strip()[:50]}={v}" for n, t, v in effs[:8]]
    print(f"{name.group(2)} {name.group(1)}: " + "; ".join(info))
    if e:
        print("    " + " | ".join(e))
    d = re.search(r"^Description\s+: (.*)$", b, re.M)
    if d and VERBOSE:
        print("    " + d.group(1)[:400])


if not args:
    print(__doc__)
elif args[0] == "-t":
    out = query(f"talent.class={args[1]}")
    rows = []
    for b in blocks(out):
        n = re.search(r"Name\s+: (.*?) \(id=(\d+)\)", b)
        g = lambda k: (re.search(rf"^{k}\s+: (.*)$", b, re.M) or [None, "?"])[1].strip()
        rows.append((int(g("Row")) if g("Row").isdigit() else 99, g("Column"), n.group(1), g("Spell"), g("Spec"), n.group(2)))
    for r in sorted(rows):
        print(f"row {r[0]} col {r[1]}  {r[2]:<28} spell {r[3]:<7} spec {r[4]:<14} talent {r[5]}")
elif args[0] == "-n":
    tok = re.sub(r"[^a-z0-9_]", "", args[1].lower().replace(" ", "_"))
    for b in blocks(query(f"spell.name={tok}")):
        show_spell(b)
else:
    for i in args:
        for b in blocks(query(f"spell.id={i}")):
            show_spell(b)
