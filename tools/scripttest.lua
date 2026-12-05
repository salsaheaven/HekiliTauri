_G.GetUnitSpeed=function() return 0 end
local st=ns.state
local SPEC=tonumber(os.getenv('SPEC')) or 102
local out={}
local ok,e=pcall(ns.restoreDefaults,'actionLists') out[#out+1]="restoreDefaults: "..tostring(ok).." "..tostring(e)
local n=0 for _ in ipairs(Hekili.DB.profile.actionLists) do n=n+1 end out[#out+1]="Listen geladen: "..n
ok,e=pcall(ns.loadScripts) out[#out+1]="loadScripts: "..tostring(ok).." "..tostring(e)
for k in pairs(st.spec) do st.spec[k]=nil end
local keys={[250]="blood",[251]="frost",[252]="unholy",[577]="havoc",[581]="vengeance",[102]="balance",[103]="feral",[104]="guardian",[105]="restoration",[253]="beast_mastery",[254]="marksmanship",[255]="survival",[268]="brewmaster",[269]="windwalker",[270]="mistweaver",[65]="holy",[66]="protection",[70]="retribution",[259]="assassination",[260]="outlaw",[261]="subtlety",[262]="elemental",[263]="enhancement",[264]="restoration",[62]="arcane",[63]="fire",[64]="frost",[256]="discipline",[257]="holy",[258]="shadow",[265]="affliction",[266]="demonology",[267]="destruction",[71]="arms",[72]="fury",[73]="protection"}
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
local tested,cerr,rerr=0,0,0
for i,list in ipairs(Hekili.DB.profile.actionLists) do
  if list.Specialization==SPEC then
    for a,action in ipairs(list.Actions) do
      local key=i..":"..a
      local sc=S[key]
      tested=tested+1
      if sc and sc.Error then cerr=cerr+1 out[#out+1]="COMPILE "..list.Name.." #"..a.." "..action.Ability..": "..tostring(sc.Error) end
      if sc and sc.Conditions then
        st.this_action=action.Ability
        local ok2,v=pcall(sc.Conditions)
        if not ok2 then rerr=rerr+1 out[#out+1]="RUNTIME "..list.Name.." #"..a.." "..action.Ability..": "..tostring(v) end
      end
    end
  end
end
out[#out+1]=string.format("Spec %d: %d Aktionen geprüft, %d Kompilierfehler, %d Laufzeitfehler",SPEC,tested,cerr,rerr)
print(table.concat(out,"\n"))
