# Kopiert variable-Aktionen aus der Vorkampf-Liste an den Anfang der Standardliste (Hekili setzt Variablen pro Empfehlung zurück).
import sys,re
src,dst=sys.argv[1:3]
lines=open(src).read().splitlines()
pre=[re.sub(r"^actions\.precombat\+?=/?","",l) for l in lines if re.match(r"^actions\.precombat\+?=/?variable,",l)]
out=[];done=False
for l in lines:
    if not done and re.match(r"^actions=",l):
        first=l[len("actions="):]
        out.append("actions="+pre[0]); out+= ["actions+=/"+p for p in pre[1:]]; out.append("actions+=/"+first); done=True
    else: out.append(l)
assert done and pre
open(dst,"w").write("\n".join(out)+"\n")
print("übernommen:",pre)
