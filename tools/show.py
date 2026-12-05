import json,sys
for l in json.load(sys.stdin):
    print("### "+l["name"], l["ver"])
    acts=l["data"].get("Actions",{})
    for k in sorted(acts,key=int):
        a=acts[k]; s=a.get("Script","")
        extra=""
        if a.get("Args"): extra+=" args="+str(a["Args"])
        if a.get("ModName"): extra+=" list="+a["ModName"]
        print(f'{k:>2} {"" if a.get("Enabled") else "[off] "}{a["Ability"]}{extra}  | {s}')
