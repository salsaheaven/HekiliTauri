import os as _po  # HekiliTauri-Tools: Pfade relativ zum Repo (siehe docs/WERKZEUGE.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
# Usage: importer.py <ClassFile.lua> <simc_file> <listprefix>   -> prints JSON of converted lists
import sys, re, json, lupa.lua54 as L
H=HROOT_DEF+""
lua = L.LuaRuntime(unpack_returned_tuples=True)
exec(open(TOOLS+"/decode_env.py").read())
cls=open(sys.argv[1],encoding='utf-8',errors='replace').read()
abil=set(re.findall(r"addAbility\(\s*['\"]([a-z0-9_]+)['\"]",cls))
abil|=set(re.findall(r"addMoon\(\s*['\"]([a-z0-9_]+)",cls))
abil|=set(re.findall(r"class\.abilities\.([a-z0-9_]+) = class\.abilities",cls))
abil|=set(re.findall(r"addAbility\(\s*['\"]([a-z0-9_]+)['\"]",open(H+"Classes.lua").read()))
res=set(re.findall(r"addResource\(\s*['\"]?(?:SPELL_POWER_)?([A-Za-z_]+)",cls))
lua.execute("ns={} class={abilities={},resources={}} Hekili={}")
G=lua.globals()
for a in abil: lua.execute(f"class.abilities['{a}']={{key='{a}'}}")
for r in ['mana','maelstrom','rage','energy','focus','runic_power','fury','pain','insanity','astral_power','holy_power','chi','combo_points','soul_shards','runes','arcane_charges']:
    lua.execute(f"class.resources['{r}']=true")
lua.execute(r'''
function string.trim(s) return (s:gsub("^%s+",""):gsub("%s+$","")) end
ns.escapeMagic=function(s) return s:gsub("([%(%)%.%%%+%-%*%?%[%^%$])","%%%1") end
ns.SpaceOutSim=function(str) str=str:gsub("([!<>=|&()*%-%+%%])"," %1 "):gsub("%s+"," ") str=str:gsub("([<>~!|]) ([|=])","%1%2") return str:trim() end
format=string.format
function GetItemInfo() return nil end
function formatKey(s) return s and s:lower():gsub("[^a-z0-9_ ]",""):gsub(" ","_") or "" end
''')
opt=open(H+"Options.lua",encoding='utf-8',errors='replace').read().split("\n")
chunk="local class=class local ns=ns local format=string.format\n"+"\n".join(opt[7343:8264])
lua.execute(chunk)
simc=open(sys.argv[2]).read()
aliases=json.loads(sys.argv[4]) if len(sys.argv)>4 else {}
lists={}
for line in simc.splitlines():
    m=re.match(r"actions(?:\.([a-z0-9_]+))?\+?=/?(.*)",line)
    if not m: continue
    name=m.group(1) or "default"; act=m.group(2)
    for k,v in aliases.items(): act=re.sub(r"^"+k+r"\b",v,act)
    lists.setdefault(name,[]).append(act)
out={}
for name,acts in lists.items():
    txt="\n".join("actions+=/"+a for a in acts)
    o,w=G.Hekili.ImportSimulationCraftActionList(G.Hekili,txt,"active_enemies")
    conv=lambda t:{k:(conv(v) if L.lua_type(v)=='table' else v) for k,v in t.items()} if t else None
    out[name]={"actions":[conv(o[i]) for i in range(1,len(o)+1)] if o else [],"warnings":list(conv(w).values()) if w else []}
json.dump(out,sys.stdout,indent=1)
