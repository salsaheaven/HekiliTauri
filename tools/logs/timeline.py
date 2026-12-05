import csv,datetime,sys,collections
import os
# Spielername wie im Kampflog, z. B. "Name-realm" (Umgebungsvariable PLAYER oder 2. Argument)
P=os.environ.get("PLAYER") or (sys.argv[2] if len(sys.argv)>2 else sys.exit("Spielername fehlt: PLAYER=Name-realm python3 timeline.py <log>"))
def t(ts): return datetime.datetime.strptime("2026/"+ts,"%Y/%m/%d %H:%M:%S.%f").timestamp()
rows=[]
for l in open(sys.argv[1],encoding='utf-8').read().splitlines()[1:]:
    ts,rest=l.split("  ",1); f=next(csv.reader([rest])); rows.append((t(ts),f))
dmgt=[x for x,f in rows if f[0].endswith("DAMAGE") and f[2]==P]; T0=min(dmgt); T1=max(x for x,f in rows if f[0].endswith("DAMAGE"))
fs_up=0; fs_on=None; ev=[]
over=0; gained=0
lsurge_gain=[];lsurge_used=0
for x,f in rows:
    e=f[0]
    if e in("SPELL_AURA_APPLIED","SPELL_AURA_REFRESH","SPELL_AURA_REMOVED") and f[10]=="Flame Shock" and f[2]==P:
        if e=="SPELL_AURA_APPLIED": fs_on=x
        if e=="SPELL_AURA_REMOVED" and fs_on: fs_up+=x-fs_on; fs_on=None
    if e=="SPELL_ENERGIZE" and f[2] in (P,) and f[27]=="11":
        gained+=int(f[25]); over+=int(f[26])
    if e=="SPELL_PERIODIC_ENERGIZE" and f[6]==P and f[27]=="11":
        gained+=int(f[25]); over+=int(f[26])
    if e=="SPELL_AURA_APPLIED" and f[10]=="Lava Surge" and f[6]==P: lsurge_gain.append(x)
    if e=="SPELL_CAST_SUCCESS" and f[2]==P:
        ev.append((x-T0,f[10],int(f[19]) if f[18]=="11" else -1))
    if e=="SPELL_CAST_START" and f[2]==P: pass
if fs_on: fs_up+=T1-fs_on
print(f"Flammenschock-Uptime: {fs_up/(T1-T0)*100:.1f}%")
print(f"Mahlstrom gewonnen {gained}, davon verschwendet (Überlauf) {over} ({over/max(1,gained+over)*100:.1f}%)")
print("Lavawoge-Procs:",len(lsurge_gain))
print("\nAblauf (Sekunde, Zauber, Mahlstrom nach Cast):")
skip={"Elemental Focus","Volatile Ichor","Lava Surge","Lava Burst Overload","Lightning Bolt Overload","Elemental Blast Overload","Icefury Overload"}
line=[]
for s,n,m in ev:
    if n in skip: continue
    line.append(f"{s:5.1f} {n} [{m}]")
print("\n".join(line))
