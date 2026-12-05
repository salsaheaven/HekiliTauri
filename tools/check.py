import os as _po  # HekiliTauri-Tools: Pfade relativ zum Repo (siehe docs/WERKZEUGE.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
import sys,json,subprocess,lupa.lua54 as L
lua=L.LuaRuntime()
src=open(HROOT_DEF+"Scripts.lua").read().split("\n")
lua.execute("function string.trim(s) return (s:gsub('^%s+',''):gsub('%s+$','')) end ns={class={},scripts={},state={}} Hekili={} format=string.format\n"
            "local ns=ns\n"+"\n".join(src[10:151])+"\n__S=SimToLua")
S=lua.globals().__S
data=json.loads(subprocess.check_output(["python3",TOOLS+"/decode.py",sys.argv[1],sys.argv[2]]))
bad=0;n=0
for l in data:
    for k,a in (l["data"].get("Actions") or {}).items():
        s=a.get("Script")
        if not s: continue
        n+=1
        code=S(s)
        ok=lua.eval(f"(load({json.dumps('return '+code)}) ~= nil)")
        if not ok: bad+=1; print("FAIL",l["name"],k,a["Ability"],"->",code)
print(f"{n} scripts checked, {bad} syntax errors")
