import os as _po  # HekiliTauri-Tools: Pfade relativ zum Repo (siehe docs/WERKZEUGE.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
import sys,re,json,subprocess,glob
def tokens(root,filt=None):
    T={}
    for f in glob.glob(root+"Classes/*.lua"):
        data=json.loads(subprocess.check_output(["python3",TOOLS+"/decode.py",f,""]))
        for d in data:
            if d["cat"]!="actionLists": continue
            if filt and not any(x in d["name"] for x in filt): continue
            for k,a in (d["data"].get("Actions") or {}).items():
                s=a.get("Script") or ""
                for m in re.finditer(r"(?<![\w.])([a-z_][a-z0-9_]*)((?:\.[a-z_][a-z0-9_]*)*)",s):
                    base,rest=m.group(1),m.group(2)
                    parts=rest.split(".")[1:]
                    if base in("buff","debuff","dot","cooldown","action","talent","artifact","equipped","variable","set_bonus","settings","prev","prev_gcd","active_dot","pet") and parts:
                        key=base+".*"+("."+".".join(parts[1:]) if len(parts)>1 else "")
                    else:
                        key=base+rest
                    T.setdefault(key,set()).add(d["name"])
    return T
orig=tokens(ORIG+"")
new=tokens(HROOT_DEF+"",["Elemental","Balance","Guardian","Feral: default"])
for k in sorted(new):
    if k not in orig: print(f"NEU: {k:45s} in {sorted(new[k])[:3]}")
