import os as _po  # HekiliTauri-Tools: Pfade relativ zum Repo (siehe docs/WERKZEUGE.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
TOOLS=_po.path.dirname(TOOLS)
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
import re,os,subprocess,tempfile,sys
SIMC=SIMC_BIN
BASE=open('/tmp/prof.simc').read()
def mk(subs):
    t=BASE
    for a,b in subs:
        if not re.search(a,t,flags=re.M): raise SystemExit("nicht gefunden: "+a)
        t=re.sub(a,b,t,count=1,flags=re.M)
    fd,p=tempfile.mkstemp(suffix=".simc"); os.write(fd,t.encode()); os.close(fd); return p
def sim(p,time,iters):
    o=subprocess.run([SIMC,p,f"iterations={iters}","threads=2",f"max_time={time}","vary_combat_length=0.1","optimal_raid=0"],capture_output=True,text=True).stdout
    m=re.search(r"DPS: ([0-9.]+)\s+DPS-Error=([0-9.]+)",o); return float(m.group(1)),float(m.group(2))
LVB="actions.single_if+=/lava_burst,if=dot.flame_shock.remains>cast_time&cooldown_react&maelstrom<110"
SK=r"^(actions\.single_if\+=/stormkeeper.*)$"
LVBL=r"^(actions\.single_if\+=/lava_burst,if=dot\.flame_shock\.remains>cast_time&cooldown_react)$"
V=[("A Basis SimC 7.3.5",[]),
("B HekiliTauri 0.2.2 (LvB vor Sturmhüter)",[(SK,LVB+r"\n\1")]),
("C B + Blitzschlag mit Sturmhüter, wenn SK < 4 GCD übrig",[(SK,LVB+r"\n\1"),(LVBL,r"actions.single_if+=/lightning_bolt,if=buff.stormkeeper.up&buff.stormkeeper.remains<gcd*4\n\1")]),
("D B + Blitzschlag sofort, solange Sturmhüter aktiv",[(SK,LVB+r"\n\1"),(LVBL,r"actions.single_if+=/lightning_bolt,if=buff.stormkeeper.up\n\1")]),
("E B + Frostschock vor LvB, wenn Eisfuror < 6 s",[(SK,LVB+r"\n\1"),(LVBL,r"actions.single_if+=/frost_shock,if=buff.icefury.up&buff.icefury.remains<6\n\1")]),
("F B + C + E",[(SK,LVB+r"\n\1"),(LVBL,r"actions.single_if+=/lightning_bolt,if=buff.stormkeeper.up&buff.stormkeeper.remains<gcd*4\nactions.single_if+=/frost_shock,if=buff.icefury.up&buff.icefury.remains<6\n\1")]),
]
for time in (300,122):
    base=None
    print(f"--- Kampf {time}s")
    for n,s in V:
        p=mk(s); d,e=sim(p,time,int(sys.argv[1])); os.remove(p)
        if base is None: base=d
        print(f"{n:58s} {d:9.0f} ({(d/base-1)*100:+.2f}%) ±{e:.0f}")
