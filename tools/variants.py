import re,sys,os,tempfile
from run import sim
def mk(base, subs):
    t=open(base).read()
    for a,b in subs:
        n=len(re.findall(a,t,flags=re.M))
        if n==0: raise SystemExit(f"pattern not found: {a}")
        t=re.sub(a,b,t,flags=re.M)
    fd,p=tempfile.mkstemp(suffix=".simc",dir="/tmp"); os.write(fd,t.encode()); os.close(fd); return p
def run_variants(base, variants, extra=(), targets=(1,), iters=8000):
    res={}
    for t in targets:
        b,be=sim(base,extra,iters=iters,targets=t)
        print(f"--- {t} Ziel(e): Basis {b:.0f} ±{be:.0f}")
        for name,subs in variants:
            p=mk(base,subs); d,e=sim(p,extra,iters=iters,targets=t); os.remove(p)
            print(f"{name:60s} {d:10.0f} ({(d/b-1)*100:+.2f}%) ±{e:.0f}")
