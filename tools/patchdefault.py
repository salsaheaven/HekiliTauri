import os as _po  # HekiliTauri-Tools: Pfade relativ zum Repo (siehe docs/WERKZEUGE.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
# patchdefault.py <ClassFile> <name> <category> <newversion> <python-expr-file>
import sys,re,lupa.lua54 as L
cf,name,cat,ver,pyf=sys.argv[1:6]
lua=L.LuaRuntime(unpack_returned_tuples=True)
exec(open(TOOLS+"/decode_env.py").read())
H=HROOT_DEF+""
run(H+"Libs/LibStub/LibStub.lua"); run(H+"Libs/LibCompress/LibCompress.lua"); run(H+"Libs/AceSerializer-3.0/AceSerializer-3.0.lua")
lua.execute(open(TOOLS+"/b64tables.lua").read())
G=lua.globals()
s=open(cf,'rb').read().decode('utf-8')
pat=re.compile(r"(storeDefault\(\s*\[\["+re.escape(name)+r"\]\],\s*'"+cat+r"',\s*)[0-9.]+(,\s*\[\[)(.*?)(\]\]\s*\))",re.S)
m=pat.search(s); assert m, "not found"
t=G.StringToTable(m.group(3),True)
exec(open(pyf).read())   # gets t, lua
if cat=="actionLists" or True: t.Release=float(ver)
enc=G.TableToString(t,True)
back=G.StringToTable(enc,True)
s=s[:m.start()]+m.group(1)+ver+m.group(2)+enc+m.group(4)+s[m.end():]
open(cf,'wb').write(s.encode('utf-8'))
print("patched",name)
