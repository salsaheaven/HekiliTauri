local st=ns.state
local R={}
local function chk(label,cond,info) R[#R+1]=(cond and "PASS " or "FAIL ")..label..(info and (" ["..tostring(info).."]") or "") end
for k in pairs(st.spec) do st.spec[k]=nil end st.spec.id=102 st.spec.key="balance" st.spec.balance=true
-- Event-Handler über ns.RegisterUnitEvent abgreifen: Wrapper erneut registrieren ist nicht nötig; wir rufen die Handlerliste per Upvalue-Suche
local handlers
local i=1
while true do local n,v=debug.getupvalue(ns.RegisterUnitEvent,i) if not n then break end if n=="unitHandlers" then handlers=v end i=i+1 end
chk("Handlertabelle gefunden",handlers~=nil)
local fire=function(spellID) for _,h in ipairs(handlers["UNIT_SPELLCAST_SUCCEEDED"] or {}) do h("UNIT_SPELLCAST_SUCCEEDED","player","x","",0,spellID) end end
local ok,e=pcall(function()
  fire(202767) ns.balanceResetPrecast() chk("Event Neumond -> Phase 2",st.moon_stage==2,st.moon_stage)
  fire(202768) ns.balanceResetPrecast() chk("Event Halbmond -> Phase 3",st.moon_stage==3,st.moon_stage)
  fire(202771) ns.balanceResetPrecast() chk("Event Vollmond -> Phase 1",st.moon_stage==1,st.moon_stage)
  fire(999) ns.balanceResetPrecast() chk("Fremder Zauber ändert Phase nicht",st.moon_stage==1,st.moon_stage)
  st.now=100 st.query_time=100
  fire(191034)
  chk("Event Sternenregen speichert Zeit",st.last_starfall==100,st.last_starfall)
  st.now=104 st.query_time=104
  ns.balanceResetPrecast()
  chk("Sternenregen 4s nach Cast als aktiv erkannt",st.buff.starfall.up,st.buff.starfall.remains)
  chk("Sternenregen-Restzeit ca. 4s",math.abs(st.buff.starfall.remains-4)<0.01,st.buff.starfall.remains)
end)
chk("ohne Laufzeitfehler",ok,e)
print(table.concat(R,"\n"))
