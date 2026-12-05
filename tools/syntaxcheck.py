import os as _po  # HekiliTauri-Tools: Pfade relativ zum Repo (siehe docs/WERKZEUGE.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
# Kompiliert alle Lua-Dateien mit Lua 5.1 (wie der WoW-Client). Aufruf: python3 syntaxcheck.py [<root>]
import sys,glob,lupa.lua51 as L
root=sys.argv[1] if len(sys.argv)>1 else HROOT_DEF.rstrip("/")
lua=L.LuaRuntime(); comp=lua.eval("function(s,n) local f,e=loadstring(s,n) return e end"); bad=0;n=0
for f in glob.glob(root+"/**/*.lua",recursive=True):
    n+=1; e=comp(open(f,'rb').read().decode('utf-8','replace'),f)
    if e: bad+=1; print(f,e)
print(n,"Dateien, Fehler:",bad)
