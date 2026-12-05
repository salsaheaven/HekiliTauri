import os as _po  # HekiliTauri-Tools: Pfade relativ zum Repo (siehe docs/WERKZEUGE.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
import sys,re,json,subprocess
cf,filt=sys.argv[1],sys.argv[2]
src=open(cf,encoding='utf-8',errors='replace').read()+open(HROOT_DEF+"Classes.lua",encoding='utf-8',errors='replace').read()
def names(fn): return set(re.findall(fn+r"\(\s*['\"]([a-z0-9_]+)['\"]",src))
auras=names("addAura"); tal=names("addTalent"); tr=names("addTrait"); gear=names("addGearSet"); ab=names("addAbility")
gear|=set(re.findall(r"addGearSet\(\s*['\"]([a-z0-9_]+)['\"]",src))
data=json.loads(subprocess.check_output(["python3",TOOLS+"/decode.py",cf,filt]))
miss={}
for l in data:
  for k,a in (l["data"].get("Actions") or {}).items():
    s=a.get("Script","") or ""
    for kind,n in re.findall(r"\b(buff|debuff|dot|talent|artifact|equipped|cooldown|action|set_bonus)\.([a-z0-9_]+)",s):
      ok={"buff":auras,"debuff":auras,"dot":auras,"talent":tal,"artifact":tr,"equipped":gear,"cooldown":ab,"action":ab}.get(kind)
      if kind=="set_bonus": ok=gear; n=re.sub(r"_[24]pc$","",n)
      if ok is not None and n not in ok and not n.isdigit(): miss.setdefault(f"{kind}.{n}",set()).add(l["name"].split(": ")[-1])
for k,v in sorted(miss.items()): print("MISSING",k,"in",", ".join(sorted(v)))
print("refcheck done", sum(1 for _ in [0]))
