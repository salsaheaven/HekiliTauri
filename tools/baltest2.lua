local st=ns.state
local R={}
local function chk(label,cond,info) R[#R+1]=(cond and "PASS " or "FAIL ")..label..(info and (" ["..tostring(info).."]") or "") end
local function setspec(key,id) for k in pairs(st.spec) do st.spec[k]=nil end st.spec.id=id st.spec.key=key st.spec[key]=true end
local A=ns.class.abilities
-- Spec-Hook
for _,s in ipairs({{"balance",102,102560},{"feral",103,102543},{"guardian",104,102558}}) do
  setspec(s[1],s[2]); local ok,e=pcall(ns.callHook,'specializationChanged')
  chk("Hook "..s[1].." läuft",ok,e)
  chk("Inkarnation-Talent-ID "..s[1],ns.class.talents.incarnation.id==s[3],ns.class.talents.incarnation.id)
  chk("Inkarnation-Fähigkeits-ID "..s[1],A.incarnation.id==s[3],A.incarnation.id)
end
-- Gleichgewicht
setspec("balance",102)
st.moon_stage=1
chk("Neumond nutzbar bei Phase 1",A.new_moon.usable()==true)
chk("Halbmond nicht nutzbar bei Phase 1",A.half_moon.usable()==false)
A.new_moon.handler(); chk("Phase nach Neumond = 2",st.moon_stage==2,st.moon_stage)
A.half_moon.handler(); chk("Phase nach Halbmond = 3",st.moon_stage==3,st.moon_stage)
chk("Vollmond nutzbar bei Phase 3",A.full_moon.usable()==true)
A.full_moon.handler(); chk("Phase nach Vollmond = 1",st.moon_stage==1,st.moon_stage)
chk("Monde teilen Spell-ID für Aufladungen",A.new_moon.id==202767 and A.half_moon.id==202767 and A.full_moon.id==202767)
chk("ID-Zuordnung 202768 -> half_moon",ns.class.abilities[202768].key=="half_moon",ns.class.abilities[202768].key)
chk("ID-Zuordnung 202767 -> new_moon",ns.class.abilities[202767].key=="new_moon",ns.class.abilities[202767].key)
chk("Astralmacht-Gewinn Vollmond 40",A.full_moon.spend==-40,A.full_moon.spend)
chk("Sternensog kostet 40",A.starsurge.spend==40,A.starsurge.spend)
chk("Sternenregen kostet 60",A.starfall.spend==60,A.starfall.spend)
chk("Sonnenzorn +8 AP",A.solar_wrath.spend==-8,A.solar_wrath.spend)
chk("Mondfeuer +3 AP",select(1,A.moonfire.spend())==-3 and select(2,A.moonfire.spend())=="astral_power")
chk("Sonnenfeuer bekannt (Balance)",A.sunfire.known()==true)
chk("Ressource astral_power registriert",ns.class.resources.astral_power~=nil)
-- Ausrichtung/Inkarnation-Notalent
chk("Himmlische Ausrichtung notalent=incarnation",A.celestial_alignment.notalent=="incarnation")
-- Regression Feral/Wächter
setspec("feral",103)
chk("Feral: Zorn-ID unverändert 197629",A.solar_wrath.id==197629,A.solar_wrath.id)
chk("Feral: Zorn kostet Mana",A.solar_wrath.spend_type=="mana" and A.solar_wrath.spend==0.02,tostring(A.solar_wrath.spend_type).." "..tostring(A.solar_wrath.spend))
chk("Feral: Sternensog-ID 197626",A.starsurge.id==197626,A.starsurge.id)
chk("Feral: Sternensog-CD 10",A.starsurge.cooldown==10,A.starsurge.cooldown)
chk("Feral: Sonnenfeuer-ID 197630",A.sunfire.id==197630,A.sunfire.id)
chk("Feral: Mondkingestalt-ID 197625",A.moonkin_form.id==197625,A.moonkin_form.id)
local s1,s2=A.moonfire.spend(); chk("Feral: Mondfeuer ohne Talente kostet Mana 0",s1==0 and s2=="mana",tostring(s1).." "..tostring(s2))
setspec("guardian",104)
chk("Wächter: Inkarnation 102558",A.incarnation.id==102558,A.incarnation.id)
chk("Wächter: Mondstrahl vorhanden",A.lunar_beam~=nil and A.lunar_beam.talent=="lunar_beam")
print(table.concat(R,"\n"))
