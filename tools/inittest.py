import os as _po  # HekiliTauri-Tools: Pfade relativ zum Repo (siehe docs/WERKZEUGE.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
# Lädt Libs wie embeds.xml, dann Addon-Dateien, dann Hekili:OnInitialize() und OnEnable()
import os,re,sys,subprocess
src=open(TOOLS+'/loadtest.py').read()
# Libs-Ladeblock ersetzen: echte Libs in embeds-Reihenfolge laden
H=os.environ.get("HROOT",HROOT_DEF+"")
def scripts_from_xml(path):
    out=[]; base=os.path.dirname(path)
    for kind,f in re.findall(r'<(Script|Include) file="([^"]+)"',re.sub(r"<!--.*?-->","",open(path,encoding='utf-8',errors='replace').read(),flags=re.S)):
        p=os.path.join(base,f.replace("\\","/"))
        if kind=="Include": out+=scripts_from_xml(p)
        elif p.endswith(".lua"): out.append(p)
    return out
libs=scripts_from_xml(H+"embeds.xml")
open("/tmp/libs.txt","w").write("\n".join(libs))
