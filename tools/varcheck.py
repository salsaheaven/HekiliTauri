import os as _po  # HekiliTauri-Tools: Pfade relativ zum Repo (siehe docs/WERKZEUGE.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
import sys,re,json,subprocess,glob
root=sys.argv[1]
for f in sorted(glob.glob(root+"Classes/*.lua")):
    data=json.loads(subprocess.check_output(["python3",TOOLS+"/decode.py",f,""]))
    lists={d["name"]:d["data"] for d in data if d["cat"]=="actionLists"}
    disps=[d["data"] for d in data if d["cat"]=="displays"]
    pre={d.get("precombatAPL") for d in disps}
    for sp in {l.get("Specialization") for l in lists.values()}:
        L={n:l for n,l in lists.items() if l.get("Specialization")==sp}
        defd={};used={}
        for n,l in L.items():
            for k,a in (l.get("Actions") or {}).items():
                if a.get("Ability")=="variable": defd.setdefault(a.get("ModVarName") or a.get("ModName"),set()).add(n)
                for v in re.findall(r"variable\.([A-Za-z0-9_]+)",a.get("Script") or ""): used.setdefault(v,set()).add(n)
        for v,ns_ in used.items():
            inc=[n for n in ns_ if n not in pre]
            d=defd.get(v,set())
            if inc and d and all(n in pre for n in d):
                print(f"{f.split('/')[-1]} spec {sp}: variable.{v} nur in Vorkampf definiert, genutzt in {sorted(inc)}")
