import os as _po  # HekiliTauri-Tools: Pfade relativ zum Repo (siehe docs/WERKZEUGE.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
import subprocess,re,os,tempfile,sys
S=SIMC_BIN
base=open("/tmp/prof_ele2.simc").read()
LVB110="actions.single_if+=/lava_burst,if=dot.flame_shock.remains>cast_time&cooldown_react&maelstrom<110"
LBEXP="actions.single_if+=/lightning_bolt,if=buff.stormkeeper.up&buff.stormkeeper.remains<gcd*4"
SKL="actions.single_if+=/stormkeeper,if=(raid_event.adds.count<3|raid_event.adds.in>50)&!buff.ascendance.up"
LVB="actions.single_if+=/lava_burst,if=dot.flame_shock.remains>cast_time&cooldown_react\n"
EB="actions.single_if+=/elemental_blast"
assert SKL in base and LVB in base and EB in base
def tauri(b):
    b=b.replace(SKL,LVB110+"\n"+SKL,1)
    return b.replace(LVB,LBEXP+"\n"+LVB,1)
T=tauri(base)
V={
 "SimC original":base,
 "Addon 0.2.4 (aktuell)":T,
 "A: Ablauf-Blitz ganz oben":T.replace(LBEXP+"\n","").replace(EB,LBEXP+"\n"+EB,1),
 "B: SK-Blitze direkt nach Sturmhüter":T.replace(SKL,SKL+"\nactions.single_if+=/lightning_bolt,if=buff.stormkeeper.up",1),
 "C: SK-Blitze vor Elementarschlag":T.replace(EB,"actions.single_if+=/lightning_bolt,if=buff.stormkeeper.up\n"+EB,1),
 "D: A ohne Lava<110-Zeile":T.replace(LVB110+"\n","").replace(LBEXP+"\n","").replace(EB,LBEXP+"\n"+EB,1),
 "E: Ablauf-Blitz oben, <gcd*3":T.replace(LBEXP+"\n","").replace(EB,LBEXP.replace("gcd*4","gcd*3")+"\n"+EB,1),
 "F: Ablauf-Blitz oben, <gcd*5":T.replace(LBEXP+"\n","").replace(EB,LBEXP.replace("gcd*4","gcd*5")+"\n"+EB,1),
}
def sim(text,t):
    fd,p=tempfile.mkstemp(suffix=".simc"); os.write(fd,text.encode()); os.close(fd)
    j=p+".json"
    o=subprocess.run([S,p,"iterations=8000","threads=4",f"max_time={t}","vary_combat_length=0.2","optimal_raid=0",f"json2={j}"],capture_output=True,text=True).stdout
    import json
    pl=json.load(open(j))["sim"]["players"][0]; os.remove(p); os.remove(j)
    b=next(x for x in pl["buffs"] if x["name"]=="stormkeeper")
    m=re.search(r"DPS: ([0-9.]+)\s+DPS-Error=([0-9.]+)",o); return float(m.group(1)),float(m.group(2)),b["benefit"]
for t in (164,300):
    print(f"--- {t} s")
    r0=None
    for k,v in V.items():
        d,e,ben=sim(v,t); r0=r0 or d
        print(f"{k:38s} {d:9,.0f} ±{e:5,.0f}  {100*(d/r0-1):+5.2f}%")
