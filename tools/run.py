import os as _po  # HekiliTauri-Tools: Pfade relativ zum Repo (siehe docs/WERKZEUGE.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
import subprocess,sys,re,itertools,json
SIMC=SIMC_BIN
def sim(profile, extra=(), iters=5000, targets=1, time=300, label=""):
    args=[SIMC,profile,f"iterations={iters}","threads=2",f"max_time={time}","vary_combat_length=0.2",f"desired_targets={targets}","scale_to_itemlevel=880","optimal_raid=1"]+list(extra)
    out=subprocess.run(args,capture_output=True,text=True).stdout
    m=re.search(r"DPS: ([0-9.]+)\s+DPS-Error=([0-9.]+)",out)
    if not m: return None, out[-800:]
    return float(m.group(1)), float(m.group(2))
if __name__=="__main__":
    print(sim(sys.argv[1], sys.argv[2:]))
