#!/usr/bin/env python3
"""Find hooks that a class module registers twice. ns.addHook REPLACES the hook (class.hooks[hook] = func), so a
second addHook( 'reset_precast', ... ) silently drops the first one (that happened in 0.3.5: the Blood block removed
the Death Knight reset hook). Prints one line per duplicate; no output = fine.
Usage: python3 hookcheck.py [<addon root>]"""
import glob, os, re, sys
root = sys.argv[1] if len(sys.argv) > 1 else os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "HekiliTauri")
for path in sorted(glob.glob(os.path.join(root, "Classes", "*.lua"))):
    src = open(path, encoding="utf-8", errors="replace").read()
    src = re.sub(r"--\[(=*)\[.*?\]\1\]", "", src, flags=re.S)   # block comments
    src = re.sub(r"--[^\n]*", "", src)                          # line comments
    seen = {}
    for m in re.finditer(r"addHook\(\s*['\"]([A-Za-z_]+)['\"]", src):
        line = src.count("\n", 0, m.start()) + 1
        seen.setdefault(m.group(1), []).append(line)
    for hook, lines in seen.items():
        if len(lines) > 1:
            print(f"{os.path.basename(path)}: hook '{hook}' registered {len(lines)}x (lines after comment removal {lines})")
