local st=ns.state
local SPEC=tonumber(os.getenv('SPEC')) or 102
local out={}
local ok,e=pcall(ns.restoreDefaults,'actionLists') out[#out+1]="restoreDefaults: "..tostring(ok).." "..tostring(e)
local n=0 for _ in ipairs(Hekili.DB.profile.actionLists) do n=n+1 end out[#out+1]="Listen geladen: "..n
ok,e=pcall(ns.loadScripts) out[#out+1]="loadScripts: "..tostring(ok).." "..tostring(e)
for k in pairs(st.spec) do st.spec[k]=nil end
local keys={[250]="blood",[251]="frost",[252]="unholy",[577]="havoc",[581]="vengeance",[102]="balance",[103]="feral",[104]="guardian",[105]="restoration",[253]="beast_mastery",[254]="marksmanship",[255]="survival",[268]="brewmaster",[269]="windwalker",[270]="mistweaver",[65]="holy",[66]="protection",[70]="retribution",[259]="assassination",[260]="outlaw",[261]="subtlety",[262]="elemental",[263]="enhancement",[264]="restoration",[265]="affliction",[266]="demonology",[267]="destruction",[71]="arms",[72]="fury",[73]="protection"}
st.spec.id=SPEC st.spec.key=keys[SPEC] st.spec[keys[SPEC]]=true
pcall(ns.callHook,'specializationChanged')
ok,e=pcall(st.reset) out[#out+1]="state.reset: "..tostring(ok).." "..tostring(e)
local S=ns.scripts.A
-- Wie Core.lua: variable-Aktionen registrieren ihren Skript-Schlüssel, bevor andere Aktionen sie lesen.
for i,list in ipairs(Hekili.DB.profile.actionLists) do
  if list.Specialization==SPEC then
    for a,action in ipairs(list.Actions) do
      if action.Ability=="variable" and action.ModVarName then st.variable["_"..action.ModVarName]=i..":"..a end
    end
  end
end
local R={}
local function chk(l,c,i) R[#R+1]=(c and "PASS " or "FAIL ")..l..(i~=nil and (" ["..tostring(i).."]") or "") end
local li,lst
for i,list in ipairs(Hekili.DB.profile.actionLists) do if list.Name=="SimC Elemental: single if" then li,lst=i,list end end
chk("Liste gefunden, Version 20261210.1",lst and lst.Release==20261210.1,lst and lst.Release)
chk("Aktion 2 = Blitzschlag (ele_sk_dump), Aktion 3 = Frostschock (ele_if_dump)",lst.Actions[2].Ability=="lightning_bolt" and lst.Actions[2].Script=="ele_sk_dump" and lst.Actions[3].Ability=="frost_shock" and lst.Actions[3].Script=="ele_if_dump")
local sc=S[li..":2"]; chk("Skript kompiliert",sc and not sc.Error and sc.Conditions,sc and sc.Error)
local realbuff=st.buff
local function eval(stack,rem)
  local fb={up=rem>0,remains=rem,stack=stack,count=stack,stacks=stack,expires=st.query_time+rem}
  st.buff=setmetatable({stormkeeper=fb},{__index=realbuff})
  local ok,v=pcall(sc.Conditions); st.buff=realbuff; return ok and v,v
end
local g=st.gcd
chk("gcd plausibel",type(g)=="number" and g>0.7 and g<=1.5,g)
-- 0.3.3: spend when remains - stacks x (GCD + 0.25 s) < 2 s x haste + 0.25 s (no Icefury buff here)
local h=st.spell_haste
local function need(n) return n*(g+0.25)+2*h+0.25 end
chk("2 Ladungen, 2,0 s Rest -> Blitz",eval(2,2.0)==true)
chk("2 Ladungen, knapp unter der Grenze -> Blitz",eval(2,need(2)-0.05)==true)
chk("2 Ladungen, 10 s Rest -> noch warten",eval(2,10)==false)
chk("3 Ladungen, knapp unter der Grenze -> Blitz",eval(3,need(3)-0.05)==true)
chk("1 Ladung, knapp über der Grenze -> noch warten",eval(1,need(1)+0.1)==false)
chk("kein Sturmhüter -> nein",eval(0,0)==false)
print(table.concat(R,"\n"))
