import os as _po  # HekiliTauri tools: paths relative to the repo (see docs/TOOLS.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
# build.py <ClassFile.lua> <simc> <specID> '<namemap json>' '<alias json>' '<disabled abilities json>' <version>
import sys,re,json,subprocess,lupa.lua54 as L
cf,simc,spec,nmap,alias,disabled,ver=sys.argv[1:8]
nmap=json.loads(nmap); disabled=set(json.loads(disabled))
# pre-fix spell_targets.X -> active_enemies (Hekili's importer bug)
txt=re.sub(r"spell_targets\.[a-z0-9_]+","active_enemies",open(simc).read())
open("/tmp/simc_fixed.simc","w").write(txt)
conv=json.loads(subprocess.check_output(["python3",TOOLS+"/importer.py",cf,"/tmp/simc_fixed.simc","x",alias]))
lua=L.LuaRuntime(unpack_returned_tuples=True)
exec(open(TOOLS+"/decode_env.py").read())
H=HROOT_DEF+""
run(H+"Libs/LibStub/LibStub.lua"); run(H+"Libs/LibCompress/LibCompress.lua"); run(H+"Libs/AceSerializer-3.0/AceSerializer-3.0.lua")
lua.execute(open(TOOLS+"/b64tables.lua").read())
G=lua.globals()
def lstr(s): return '"'+s.replace('\\','\\\\').replace('"','\\"')+'"'
_raw=open(cf,'rb').read().decode('utf-8'); _crlf='\r\n' in _raw; src=_raw.replace('\r\n','\n')
report=[]
for key,full in nmap.items():
    if key not in conv: report.append(f"MISSING list {key}"); continue
    acts=[]
    for a in conv[key]["actions"]:
        ab=a["Ability"]; e={"Ability":ab,"Name":ab.replace("_"," ").title(),"Enabled": ab not in disabled,
           "Indicator":"none","Release":201810,"ModName":"","ModVarName":"","CheckMovement":False,"Resources":{}}
        for k in ("Script","Args","CheckMovement","Moving","CycleTargets","MaximumTargets","PoolTime","PoolForNext","PoolExtra","WaitSeconds"):
            if k in a: e[k]=a[k]
        if ab in ("run_action_list","call_action_list"):
            tgt=nmap.get(a["ModName"],a["ModName"]); e["ModName"]=tgt; e["ModVarName"]=tgt; e["Args"]=f'name="{tgt}"'
        elif a.get("ModName"): e["ModName"]=a["ModName"]; e["ModVarName"]=a.get("ModVarName","")
        acts.append(e)
    def tolua(v):
        if isinstance(v,bool): return "true" if v else "false"
        if isinstance(v,(int,float)): return repr(v)
        if isinstance(v,str): return lstr(v)
        if isinstance(v,dict): return "{"+",".join(f"[{lstr(k)}]={tolua(x)}" for k,x in v.items())+"}"
        if isinstance(v,list): return "{"+",".join(tolua(x) for x in v)+"}"
    tbl={"Name":full,"Release":float(ver),"Specialization":int(spec),"Default":True,"Actions":acts}
    lua.execute("__T="+tolua(tbl))
    enc=G.TableToString(G.__T,True)
    back=G.StringToTable(enc,True); assert back.Actions[len(acts)].Ability==acts[-1]["Ability"]
    pat=re.compile(r"(storeDefault\(\s*\[\["+re.escape(full)+r"\]\],\s*'actionLists',\s*)[0-9.]+(,\s*\[\[).*?(\]\]\s*\))",re.S)
    src,n=pat.subn(lambda m:m.group(1)+ver+m.group(2)+enc+m.group(3),src)
    if n==0:
        # append new list after last storeDefault actionLists for this file
        idx=src.rfind("storeDefault( [[")
        if idx<0:
            # brand-new class module: insert after the marker line "-- HekiliTauri: action lists"
            idx=src.find("-- HekiliTauri: action lists"); assert idx>=0, "marker '-- HekiliTauri: action lists' missing"
            end=src.find("\n",idx)
        else:
            end=src.find("\n",src.find("]] )",idx))
        src=src[:end+1]+f"\n    storeDefault( [[{full}]], 'actionLists', {ver}, [[{enc}]] )\n"+src[end+1:]
        report.append(f"ADDED {full} ({len(acts)} actions)")
    else: report.append(f"UPDATED {full} ({len(acts)} actions)")
    for w in conv[key]["warnings"]:
        if "Unsupported action" in w: report.append("  "+w)
open(cf,'wb').write((src.replace('\n','\r\n') if _crlf else src).encode('utf-8'))
print("\n".join(report))
