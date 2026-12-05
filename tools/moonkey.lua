local R={}
local function chk(l,c,i) R[#R+1]=(c and "PASS " or "FAIL ")..l..(i~=nil and (" ["..tostring(i).."]") or "") end
ns.hotkeys.new_moon={lower={[1]="5"},upper={[1]="5"}}
chk("Neumond hat Taste 5",Hekili:GetBindingForAction("new_moon",true)=="5",Hekili:GetBindingForAction("new_moon",true))
chk("Halbmond erbt Taste 5",Hekili:GetBindingForAction("half_moon",true)=="5",Hekili:GetBindingForAction("half_moon",true))
chk("Vollmond erbt Taste 5",Hekili:GetBindingForAction("full_moon",true)=="5",Hekili:GetBindingForAction("full_moon",true))
ns.hotkeys.starsurge={lower={[1]="2"},upper={[1]="2"}}
chk("Andere Fähigkeiten unverändert (Sternensog 2)",Hekili:GetBindingForAction("starsurge",true)=="2")
chk("Unbelegte Fähigkeit bleibt leer",Hekili:GetBindingForAction("starfall",true)=="")
print(table.concat(R,"\n"))
