import os as _po  # HekiliTauri tools: paths relative to the repo (see docs/TOOLS.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
import sys,re,json,subprocess,glob,os,lupa.lua51 as L
root,keydir,out=sys.argv[1:4]
SPECS={"DeathKnight":{250,251,252},"DemonHunter":{577,581},"Druid":{102,103,104,105},"Hunter":{253,254,255},"Monk":{268,269,270},"Paladin":{65,66,70},"Rogue":{259,260,261},"Shaman":{262,263,264},"Warlock":{265,266,267},"Warrior":{71,72,73}}
CLS={"DeathKnight":"DEATHKNIGHT","DemonHunter":"DEMONHUNTER","Druid":"DRUID","Hunter":"HUNTER","Mage":"MAGE","Monk":"MONK","Paladin":"PALADIN","Priest":"PRIEST","Rogue":"ROGUE","Shaman":"SHAMAN","Warlock":"WARLOCK","Warrior":"WARRIOR"}
lua=L.LuaRuntime()
src=open(root+"Scripts.lua",encoding='utf-8',errors='replace').read().split("\n")
lua.execute("function string.trim(s) return (s:gsub('^%s+',''):gsub('%s+$','')) end ns={class={},scripts={},state={}} Hekili={} format=string.format\nlocal ns=ns\n"+"\n".join(src[10:151])+"\n__S=SimToLua")
S=lua.globals().__S
comp=lua.eval("function(c) local f,e=loadstring('return '..c) return e end")
RESKW={"current","deficit","max","pct","percent","regen","time_to_max","max_nonproc","deficit_pct","time_to_20","time_to_40","time_to_50","active_regen"}
issues=[]
def add(cls,lst,idx,kind,msg): issues.append(f"{cls} | {lst} | {idx} | {kind} | {msg}")
for cname in SPECS:
    f=f"{root}Classes/{cname}.lua"
    K=json.load(open(f"{keydir}/keys_{CLS[cname]}.json"))
    ab=set(K["abilities"]); au=set(K["auras"]); ta=set(K["talents"]); tr=set(K["traits"]); ge=set(K["gear"]); rs=set(K["resources"]); st=set(K["settings"])
    data=json.loads(subprocess.check_output(["python3",TOOLS+"/decode.py",f,""]))
    lists={}; disp=[]
    names=[d["name"] for d in data]
    for n in set(names):
        if names.count(n)>1: add(cname,n,"-","DUPLIKAT","Name mehrfach definiert")
    for d in data:
        if isinstance(d["data"],str): add(cname,d["name"],"-","DEKODIERFEHLER",d["data"]); continue
        if d["cat"]=="actionLists": lists[d["name"]]=d["data"]
        else: disp.append(d)
    for n,l in lists.items():
        sp=l.get("Specialization")
        if sp not in SPECS[cname] and sp!=0: add(cname,n,"-","SPEC",f"Specialization={sp}")
    varsdef={}
    for n,l in lists.items():
        for k,a in (l.get("Actions") or {}).items():
            if a.get("Ability")=="variable": varsdef.setdefault(l.get("Specialization"),set()).add(a.get("ModVarName") or a.get("ModName"))
    for n,l in lists.items():
        sp=l.get("Specialization")
        for k,a in sorted((l.get("Actions") or {}).items(),key=lambda x:int(x[0])):
            A=a.get("Ability")
            if A not in ab: add(cname,n,k,"FÄHIGKEIT",f"'{A}' unbekannt")
            if A in ("call_action_list","run_action_list"):
                t=a.get("ModName")
                if t not in lists: add(cname,n,k,"LISTENVERWEIS",f"Ziel '{t}' existiert nicht")
                elif lists[t].get("Specialization") not in (sp,0): add(cname,n,k,"LISTENVERWEIS",f"Ziel '{t}' andere Spec")
            s=a.get("Script") or ""
            if s:
                try: code=S(s)
                except Exception as e: add(cname,n,k,"KONVERTIERUNG",str(e)[:100]); continue
                e=comp(code)
                if e: add(cname,n,k,"SYNTAX",f"{A}: {e}")
                for kind,x in re.findall(r"\b(buff|debuff|dot|talent|artifact|equipped|cooldown|action|variable|settings|set_bonus)\.([A-Za-z0-9_]+)",s):
                    if x.isdigit(): continue
                    ok=True
                    if kind in("buff","debuff","dot"): ok = x in au
                    elif kind=="talent": ok = x in ta
                    elif kind=="artifact": ok = x in tr
                    elif kind=="equipped": ok = x in ge
                    elif kind in("cooldown","action"): ok = x in ab or x=="buff"
                    elif kind=="variable": ok = x in varsdef.get(sp,set())
                    elif kind=="settings": ok = x in st
                    elif kind=="set_bonus": ok = re.match(r"tier(19|20|21)_[24]pc$",x) is not None or x in ge  # Gear-Set-Namen zählen angelegte Teile
                    if not ok: add(cname,n,k,"REFERENZ",f"{kind}.{x}")
                for r,kw in re.findall(r"\b([a-z_]+)\.(current|deficit|max|regen|time_to_max|pct)\b",s):
                    if r in ("target","health","buff","debuff","dot","cooldown","action","player","pet","variable","settings","talent","artifact","equipped","active_dot","prev","prev_gcd","gcd","set_bonus","spell","stat","time"): continue
                    if r not in rs and r!="health": add(cname,n,k,"RESSOURCE",f"{r}.{kw}")
    for d in disp:
        t=d["data"]; sp=t.get("Specialization")
        if sp not in SPECS[cname]: add(cname,d["name"],"-","ANZEIGE-SPEC",str(sp))
        for key in ("defaultAPL","precombatAPL"):
            v=t.get(key)
            if v in (0,None,""): continue
            if v not in lists: add(cname,d["name"],"-","ANZEIGE-LISTE",f"{key}='{v}' fehlt")
            elif lists[v].get("Specialization") not in (sp,0): add(cname,d["name"],"-","ANZEIGE-LISTE",f"{key}='{v}' andere Spec")
open(out,"w").write("\n".join(sorted(set(issues))))
print(len(set(issues)),"Befunde ->",out)
