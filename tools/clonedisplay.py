import os as _po  # HekiliTauri tools: paths relative to the repo (see docs/TOOLS.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
import sys,re,json,lupa.lua54 as L
cf,src_name,new_name,spec,defapl,preapl,ver=sys.argv[1:8]  # env SRC=<other class file> to copy from another module
lua=L.LuaRuntime(unpack_returned_tuples=True)
exec(open(TOOLS+"/decode_env.py").read())
H=HROOT_DEF+""
run(H+"Libs/LibStub/LibStub.lua"); run(H+"Libs/LibCompress/LibCompress.lua"); run(H+"Libs/AceSerializer-3.0/AceSerializer-3.0.lua")
lua.execute(open(TOOLS+"/b64tables.lua").read())
G=lua.globals()
_raw=open(cf,'rb').read().decode('utf-8'); _crlf='\r\n' in _raw; s=_raw.replace('\r\n','\n')
# optional: take the source display from another class file (env SRC), e.g. for a brand-new class module
_srctxt=open(_po.environ["SRC"],encoding='utf-8').read().replace('\r\n','\n') if _po.environ.get("SRC") else s
m=re.search(r"storeDefault\(\s*\[\["+re.escape(src_name)+r"\]\],\s*'displays',\s*[0-9.]+,\s*\[\[(.*?)\]\]\s*\)",_srctxt,re.S)
t=G.StringToTable(m.group(1),True)
t.Name=new_name; t.Specialization=int(spec); t.defaultAPL=defapl; t.precombatAPL=preapl; t.Release=float(ver)
enc=G.TableToString(t,True)
line=f"\n    storeDefault( [[{new_name}]], 'displays', {ver}, [[{enc}]] )\n"
if f"[[{new_name}]], 'displays'" in s:
    s=re.sub(r"\n    storeDefault\(\s*\[\["+re.escape(new_name)+r"\]\], 'displays'.*?\]\]\s*\)\n",line,s,flags=re.S)
elif _po.environ.get("SRC"):
    # new class module: insert before the marker line "-- HekiliTauri: displays" (must exist in the target file)
    k=s.find("-- HekiliTauri: displays")
    assert k>=0, "marker '-- HekiliTauri: displays' missing in target file"
    end=s.find("\n",k)
    s=s[:end+1]+line+s[end+1:]
else:
    end=s.find("\n",m.end())
    s=s[:end+1]+line+s[end+1:]
open(cf,'wb').write((s.replace('\n','\r\n') if _crlf else s).encode('utf-8'))
print("display",new_name,"ok; keys:",sorted(k for k in t.keys())[:12])
