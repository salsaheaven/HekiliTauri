import csv,collections,datetime,sys,json
import os
# Spielername wie im Kampflog, z. B. "Name-realm" (Umgebungsvariable PLAYER oder 2. Argument)
P=os.environ.get("PLAYER") or (sys.argv[2] if len(sys.argv)>2 else sys.exit("Spielername fehlt: PLAYER=Name-realm python3 parse.py <log>"))
def t(ts): return datetime.datetime.strptime("2026/"+ts,"%Y/%m/%d %H:%M:%S.%f").timestamp()
rows=[]
for l in open(sys.argv[1],encoding='utf-8',errors='replace').read().splitlines()[1:]:
    ts,rest=l.split("  ",1); f=next(csv.reader([rest])); rows.append((t(ts),f))
pets={f[5] for x,f in rows if f[0]=="SPELL_SUMMON" and f[2]==P}
mine=lambda f: f[2]==P or f[1] in pets or (f[2] in("Greater Fire Elemental","Primal Fire Elemental","Greater Storm Elemental"))
dmg=[(x,f) for x,f in rows if f[0] in("SPELL_DAMAGE","SPELL_PERIODIC_DAMAGE","RANGE_DAMAGE","SWING_DAMAGE") and mine(f)]
t0=min(x for x,f in dmg); t1=max(x for x,f in dmg); dur=t1-t0
tot=collections.defaultdict(lambda:{"dmg":0,"n":0,"crit":0,"hits":[],"crits":[]})
for x,f in dmg:
    if f[0]=="SWING_DAMAGE": key="Nahkampf ("+f[2]+")"; amt=int(f[22]); crit=f[28]=="1"
    else:
        key=f[10]+((" ("+f[2]+")") if f[2]!=P else "")+(" [DoT]" if f[0]=="SPELL_PERIODIC_DAMAGE" else "")
        amt=int(f[25]); crit=f[31]=="1"
    d=tot[key]; d["dmg"]+=amt; d["n"]+=1
    (d["crits"] if crit else d["hits"]).append(amt)
    if crit: d["crit"]+=1
total=sum(d["dmg"] for d in tot.values())
print(f"Kampfdauer {dur:.1f}s, Schaden {total:,}, DPS {total/dur:,.0f}")
for k,d in sorted(tot.items(),key=lambda x:-x[1]["dmg"]):
    h=d["hits"]; c=d["crits"]
    print(f"{k:42s} {d['dmg']/total*100:5.1f}%  n={d['n']:3d}  krit={d['crit']/d['n']*100:4.0f}%  Ø-Treffer={sum(h)/len(h) if h else 0:9,.0f}  Ø-Krit={sum(c)/len(c) if c else 0:9,.0f}")
# Casts
casts=[(x,f[10],int(f[19]) if f[18]=="11" else None) for x,f in rows if f[0]=="SPELL_CAST_SUCCESS" and f[2]==P]
cc=collections.Counter(c[1] for c in casts)
print("\nZauber:",dict(cc))
json.dump({"t0":t0,"t1":t1,"dur":dur,"total":total,"spells":{k:{"dmg":d["dmg"],"n":d["n"],"crit":d["crit"],"avg_hit":(sum(d["hits"])/len(d["hits"]) if d["hits"] else 0),"min_hit":(min(d["hits"]) if d["hits"] else 0),"max_hit":(max(d["hits"]) if d["hits"] else 0)} for k,d in tot.items()}},open("log.json","w"),indent=1)
