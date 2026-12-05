import os as _po  # HekiliTauri-Tools: Pfade relativ zum Repo (siehe docs/WERKZEUGE.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
# HekiliTauri 0.2.8: Layout aller Primary/AOE-Displays auf das Balance-Layout vereinheitlichen.
import sys,re,glob,lupa.lua54 as L
lua=L.LuaRuntime(unpack_returned_tuples=True)
exec(open(TOOLS+"/decode_env.py").read())
H=HROOT_DEF+""
run(H+"Libs/LibStub/LibStub.lua"); run(H+"Libs/LibCompress/LibCompress.lua"); run(H+"Libs/AceSerializer-3.0/AceSerializer-3.0.lua")
lua.execute(open(TOOLS+"/b64tables.lua").read())
G=lua.globals()
VER=sys.argv[1]
KEYS=["x","y","rel","numIcons","primaryIconSize","queuedIconSize","iconSpacing","iconZoom","queueDirection","queueAlignment",
 "font","primaryFontSize","queuedFontSize","kbFont","kbFontSize","kbFontStyle","kbAnchor","xOffsetKBs","yOffsetKBs",
 "targetFont","targetFontSize","targetFontStyle","targetAnchor","xOffsetTargets","yOffsetTargets",
 "captionFont","captionFontSize","captionFontStyle","captionAnchor","captionAlign","xOffsetCaptions","yOffsetCaptions",
 "indicatorAnchor","xOffsetIndicators","yOffsetIndicators","showKeybindings","queuedKBs","showIndicators","queuedIndicators",
 "showTargets","showCaptions","queuedCaptions"]
EXCL={"Guardian","Brewmaster"}
PAT=r"storeDefault\(\s*\[\[([^\]]+)\]\],\s*'displays',\s*([0-9.]+),\s*\[\[(.*?)\]\]\s*\)"
src=open(H+"Classes/Druid.lua",encoding='utf-8').read()
tmpl={}
for m in re.finditer(PAT,src,re.S):
    if m.group(1) in ("Balance Primary","Balance AOE"):
        t=G.StringToTable(m.group(3),True)
        tmpl[m.group(1).split()[-1]]={k:t[k] for k in KEYS}
assert set(tmpl)=={"Primary","AOE"}, tmpl.keys()
for f in sorted(glob.glob(H+"Classes/*.lua")):
    raw=open(f,'rb').read().decode('utf-8'); crlf='\r\n' in raw; s=raw.replace('\r\n','\n')
    changed=[]
    def rep(m):
        name=m.group(1); kind=name.split()[-1]
        if kind not in tmpl or name.split()[0] in EXCL: return m.group(0)
        t=G.StringToTable(m.group(3),True)
        for k,v in tmpl[kind].items(): t[k]=v
        t["Copy To"]=None
        t.Release=float(VER)
        changed.append(name)
        return f"storeDefault( [[{name}]], 'displays', {VER}, [[{G.TableToString(t,True)}]] )"
    s2=re.sub(PAT,rep,s,flags=re.S)
    if changed:
        open(f,'wb').write((s2.replace('\n','\r\n') if crlf else s2).encode('utf-8'))
        print(f.split('/')[-1], changed)
