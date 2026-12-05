import os as _po  # HekiliTauri-Tools: Pfade relativ zum Repo (siehe docs/WERKZEUGE.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
import sys,json,subprocess,re,difflib
a,b,filt=sys.argv[1:4]
def load(f):
    d=json.loads(subprocess.check_output(["python3",TOOLS+"/decode.py",f,filt]))
    out={}
    for l in d:
        if l["cat"]!="actionLists": continue
        acts=l["data"].get("Actions") or {}
        out[l["name"]]=[f'{acts[k]["Ability"]} | {re.sub(r"\s+","",acts[k].get("Script","") or "")}' for k in sorted(acts,key=int)]
    return out
A,B=load(a),load(b)
for n in sorted(set(A)|set(B)):
    if A.get(n)==B.get(n): print("SAME",n); continue
    print("DIFF",n)
    for line in difflib.unified_diff(A.get(n,[]),B.get(n,[]),lineterm="",n=0):
        if line.startswith(("---","+++")): continue
        print("   ",line[:260])
