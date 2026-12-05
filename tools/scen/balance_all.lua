-- Szenario-Harness: echte Hekili-Empfehlungsengine im Mock mit kontrolliertem Spielzustand
local st=ns.state
local OUT={}
local function log(s) OUT[#OUT+1]=s end
pcall(ns.restoreDefaults,'actionLists'); pcall(ns.restoreDefaults,'displays')
local ok,e=pcall(ns.loadScripts); if not ok then log("loadScripts FEHLER "..tostring(e)) end
local function setspec(key,id) for k in pairs(st.spec) do st.spec[k]=nil end st.spec.id=id st.spec.key=key st.spec[key]=true end
setspec("balance",102); pcall(ns.callHook,'specializationChanged')
Hekili.DB.profile.Enabled=true
Hekili.DB.profile.Cooldowns=true
Hekili.DB.profile.Clash=0
Hekili.DB.profile.clashes=Hekili.DB.profile.clashes or {}
local okv,ev=pcall(Hekili.UpdateDisplayVisibility,Hekili); if not okv then log("UpdateDisplayVisibility: "..tostring(ev)) end
log("Liste aktiv: "..tostring(Hekili:IsListActive(16)))
local disp
for i,d in ipairs(Hekili.DB.profile.displays) do if d.Name=="Balance Primary" then disp=i end end
log("Display Balance Primary = "..tostring(disp).." defaultAPL="..tostring(Hekili.DB.profile.displays[disp].defaultAPL).." precombat="..tostring(Hekili.DB.profile.displays[disp].precombatAPL))
-- Spielzustand
local S={}
local NOW=100
_G.GetTime=function() return NOW end
_G.UnitExists=function(u) return u=="player" or u=="target" end
_G.UnitCanAttack=function() return true end
_G.UnitIsDead=function() return false end
_G.UnitPower=function(u,t) return S.ap or 0 end
_G.UnitPowerMax=function(u,t) return 100 end
_G.UnitBuff=function(unit,i,filter)
  if unit~="player" then return nil end
  local b=S.buffs and S.buffs[i]; if not b then return nil end
  local exp=b.rem and (NOW+b.rem) or 0
  return "B"..b.id,nil,nil,b.stack or 1,nil,b.dur or (b.rem or 0),exp,"player",nil,nil,b.id
end
_G.UnitDebuff=function(unit,i,filter)
  if unit~="target" then return nil end
  local b=S.dots and S.dots[i]; if not b then return nil end
  return "D"..b.id,nil,nil,1,nil,b.dur,NOW+b.rem,"player",nil,nil,b.id
end
_G.GetSpellCooldown=function(id) local c=S.cd and S.cd[id]; if c then return NOW-(c[2]-c[1]),c[2],1 end return 0,0,1 end
_G.GetSpellCharges=function(id) local c=S.charges and S.charges[id]; if c then return c[1],c[2],NOW-(15-c[3]),15 end return nil end
_G.IsPlayerSpell=function(id) return true end
_G.GetManaRegen=function() return 0,0 end
_G.GetPowerRegen=function() return 0,0 end
_G.IsSpellKnown=function(id) return true end
_G.IsUsableSpell=function() return true,false end
_G.UnitCastingInfo=function() return nil end
_G.UnitChannelInfo=function() return nil end
local TAL={"force_of_nature","warrior_of_elune","starlord","soul_of_the_forest","incarnation","stellar_flare","shooting_stars","astral_communion","blessing_of_the_ancients","fury_of_elune","stellar_drift","natures_balance"}
function RUN(name,cfg,expect)
  S=cfg
  st.target.updated=true; st.player.updated=true
  local ok,e=pcall(st.reset,disp)
  if not ok then log("FAIL "..name.." reset: "..tostring(e)) return end
  for _,k in ipairs(TAL) do st.talent[k]={enabled=false,i_enabled=0} end
  for _,k in ipairs(cfg.talents or {}) do st.talent[k]={enabled=true,i_enabled=1} end
  st.combat = cfg.precombat and 0 or (NOW-30)
  st.false_start = 0
  if cfg.moon then st.moon_stage=cfg.moon end
  rawset(st,"active_enemies",cfg.enemies or 1)
  rawset(st,"my_enemies",cfg.enemies or 1)
  if cfg.ttd then st.target.time_to_die=cfg.ttd end
  for k in pairs(st.variable) do st.variable[k]=nil end
  local ok2,a,w=pcall(Hekili.GetNextPrediction,Hekili,disp,{})
  if not ok2 then log("FAIL "..name.." Engine-Fehler: "..tostring(a)) return end
  local info=string.format("AP=%s ttd=%s gcd=%.2f haste=%.3f",tostring(st.astral_power.current),tostring(st.target.time_to_die),st.gcd,st.haste)
  if expect==nil then log("INFO "..name.." -> "..tostring(a).." @+"..tostring(w).."  ("..info..")") return end
  log(((a==expect) and "PASS " or "FAIL ")..name.." -> "..tostring(a).." (erwartet "..expect..") @+"..string.format("%.2f",w or -1).."  ["..info.."]")
end
function QUEUE(name,cfg,expect)
  S=cfg
  ns.UI.Displays[disp]=ns.UI.Displays[disp] or {}
  local UI=ns.UI.Displays[disp]; UI.Recommendations=UI.Recommendations or {}
  st.target.updated=true; st.player.updated=true
  local TALS={"force_of_nature","warrior_of_elune","starlord","soul_of_the_forest","incarnation","stellar_flare","shooting_stars","astral_communion","blessing_of_the_ancients","fury_of_elune","stellar_drift","natures_balance"}
  -- reset in ProcessHooks; Talente/Kampf vorher setzen, Hook nachziehen
  for _,k in ipairs(TALS) do st.talent[k]={enabled=false,i_enabled=0} end
  for _,k in ipairs(cfg.talents or {}) do st.talent[k]={enabled=true,i_enabled=1} end
  st.combat=NOW-30; st.false_start=0
  local origReset=st.reset
  st.reset=function(...) local r={origReset(...)} if cfg.moon then st.moon_stage=cfg.moon end rawset(st,"active_enemies",cfg.enemies or 1) rawset(st,"my_enemies",cfg.enemies or 1) st.target.time_to_die=cfg.ttd or 300 return unpack(r) end
  Hekili.DB.profile.displays[disp].numIcons=4
  local ok,e=pcall(Hekili.ProcessHooks,Hekili,disp)
  st.reset=origReset
  if not ok then OUT[#OUT+1]="FAIL "..name.." ProcessHooks: "..tostring(e) return end
  local got={}
  for i=1,4 do local q=UI.Recommendations[i]; got[i]=q and (q.actionName or q.action or "?") or "-" end
  local gs=table.concat(got,", ")
  OUT[#OUT+1]=((expect==nil and "INFO ") or (gs==expect and "PASS ") or "FAIL ")..name..": "..gs..(expect and (" (erwartet "..expect..")") or "")
end
local MK={id=24858}; local BOE={id=202737}
local function dots() return {{id=164812,rem=20,dur=22},{id=164815,rem=16,dur=18}} end
local CDS={[194223]={100,180},[102560]={100,180}}
local MK={id=24858}            -- Mondkingestalt
local BOE={id=202737}          -- Segen von Elune
local function dots(mf,sf) return {{id=164812,rem=mf or 20,dur=22},{id=164815,rem=sf or 16,dur=18}} end
local CDS={[194223]={100,180},[102560]={100,180}}  -- Ausrichtung/Inkarnation auf CD
local function cds(extra) local t={} for k,v in pairs(CDS) do t[k]=v end for k,v in pairs(extra or {}) do t[k]=v end return t end
local function ch(n,rem) return {[202767]={n,3,rem or 10}} end
local function moonscd(n,rem) local t=cds() if n==0 then t[202767]={rem or 10,15} end return t end
local T={"starlord","incarnation","blessing_of_the_ancients","natures_balance"}
local B={MK,BOE}
local function with(...) local t={MK,BOE} for _,b in ipairs({...}) do t[#t+1]=b end return t end
RUN("S01 AP 20, Neumond bereit",{ap=20,buffs=B,dots=dots(),cd=cds(),charges=ch(3),moon=1,talents=T,ttd=300},"new_moon")
RUN("S02 AP 70 (Defizit 30) -> Sternensog",{ap=70,buffs=B,dots=dots(),cd=cds(),charges=ch(3),moon=1,talents=T,ttd=300},"starsurge")
RUN("S03 AP 30, Phase Halbmond",{ap=30,buffs=B,dots=dots(),cd=cds(),charges=ch(2),moon=2,talents=T,ttd=300},"half_moon")
RUN("S04 AP 50, Phase Vollmond",{ap=50,buffs=B,dots=dots(),cd=cds(),charges=ch(1),moon=3,talents=T,ttd=300},"full_moon")
RUN("S05 AP 65 (Defizit 35) -> Sternensog",{ap=65,buffs=B,dots=dots(),cd=cds(),charges=ch(1),moon=3,talents=T,ttd=300},"starsurge")
RUN("S06 AP 20, Monde leer, keine Ermächtigung",{ap=20,buffs=B,dots=dots(),cd=moonscd(0),charges=ch(0),moon=1,talents=T,ttd=300},"solar_wrath")
RUN("S07 AP 20, Monde leer, Mond-Ermächtigung",{ap=20,buffs=with({id=164547,stack=1,rem=30}),dots=dots(),cd=moonscd(0),charges=ch(0),moon=1,talents=T,ttd=300},"lunar_strike")
RUN("S08 3x Sonnen-Ermächtigung",{ap=20,buffs=with({id=164545,stack=3,rem=30}),dots=dots(),cd=moonscd(0),charges=ch(0),moon=1,talents=T,ttd=300},"solar_wrath")
RUN("S09 Mondfeuer 5 s Rest",{ap=20,buffs=B,dots=dots(5,16),cd=cds(),charges=ch(3),moon=1,talents=T,ttd=300},"moonfire")
RUN("S10 Sonnenfeuer 4 s Rest",{ap=20,buffs=B,dots=dots(20,4),cd=cds(),charges=ch(3),moon=1,talents=T,ttd=300},"sunfire")
RUN("S11 Mondfeuer 7 s Rest -> nicht erneuern",{ap=20,buffs=B,dots=dots(7,16),cd=cds(),charges=ch(3),moon=1,talents=T,ttd=300},"new_moon")
RUN("S12 Inkarnation bereit, AP 45",{ap=45,buffs=B,dots=dots(),cd={[194223]={100,180}},charges=ch(3),moon=1,talents=T,ttd=300},"incarnation")
RUN("S13 Inkarnation aktiv, AP 50, 1 Ladung",{ap=50,buffs=with({id=102560,rem=20,dur=30}),dots=dots(),cd=cds(),charges=ch(1),moon=1,talents=T,ttd=300},"starsurge")
RUN("S14 Inkarnation aktiv, AP 20, 3 Ladungen",{ap=20,buffs=with({id=102560,rem=20,dur=30}),dots=dots(),cd=cds(),charges=ch(3),moon=1,talents=T,ttd=300},"new_moon")
RUN("S15 Inkarnation aktiv, AP 20, 1 Ladung -> kein Mond",{ap=20,buffs=with({id=102560,rem=20,dur=30}),dots=dots(),cd=cds(),charges=ch(1,10),moon=1,talents=T,ttd=300},"solar_wrath")
RUN("S16 Oneths Übermut, AP 70",{ap=70,buffs=with({id=209407}),dots=dots(),cd=cds(),charges=ch(3),moon=1,talents=T,ttd=300},"starfall")
RUN("S17 Oneths Intuition, AP 10",{ap=10,buffs=with({id=209406}),dots=dots(),cd=cds(),charges=ch(3),moon=1,talents=T,ttd=300},"starsurge")
RUN("S18 3 Ziele, AP 70 -> Sternenregen",{ap=70,buffs={MK,{id=202739}},dots=dots(),cd=cds(),charges=ch(3),moon=1,talents=T,ttd=300,enemies=3},"starfall")
RUN("S19 4 Ziele, Monde leer -> Mondschlag",{ap=20,buffs={MK,{id=202739}},dots=dots(),cd=moonscd(0),charges=ch(0),moon=1,talents=T,ttd=300,enemies=4},"lunar_strike")
RUN("S20 Segen fehlt -> Segen von Elune",{ap=20,buffs={MK},dots=dots(),cd=cds(),charges=ch(3),moon=1,talents=T,ttd=300},"blessing_of_elune")
RUN("S21 3 Ziele, Segen von Elune aktiv -> An'she",{ap=20,buffs=B,dots=dots(),cd=cds(),charges=ch(3),moon=1,talents=T,ttd=300,enemies=3},"blessing_of_anshe")
RUN("S22 Krieger von Elune aktiv (CD bereit) -> Mondschlag",{ap=20,buffs=with({id=202425,stack=3},{id=164547,stack=1,rem=30}),dots=dots(),cd=moonscd(0),charges=ch(0),moon=1,talents={"warrior_of_elune","incarnation","blessing_of_the_ancients","natures_balance"},ttd=300},"lunar_strike")
RUN("S23 Furor von Elune, AP 96",{ap=96,buffs=B,dots=dots(),cd=cds(),charges=ch(1),moon=1,talents={"starlord","incarnation","blessing_of_the_ancients","fury_of_elune"},ttd=300},"fury_of_elune")
RUN("S24 Vorkampf ohne Mondkingestalt",{ap=0,precombat=true,buffs={},dots={},cd=cds(),charges=ch(3),moon=1,talents=T,ttd=300},"moonkin_form")
RUN("S25 Vorkampf mit Gestalt+Segen -> Neumond",{ap=0,precombat=true,buffs=B,dots={},cd=cds(),charges=ch(3),moon=1,talents=T,ttd=300},"new_moon")
local function chk(l,c,i) OUT[#OUT+1]=(c and "PASS " or "FAIL ")..l..(i~=nil and (" ["..tostring(i).."]") or "") end
local MK={id=24858}; local BOE={id=202737}
local function dots() return {{id=164812,rem=20,dur=22},{id=164815,rem=16,dur=18}} end
local T={"starlord","incarnation","blessing_of_the_ancients","natures_balance"}
-- a) Ladungen in der Vorhersage geteilt
QUEUE("Q4 1 Mondladung: nach Neumond kein Halbmond",{ap=20,buffs={MK,BOE},dots=dots(),cd={[194223]={100,180},[102560]={100,180}},charges={[202767]={1,3,10}},moon=1,talents=T},"new_moon, solar_wrath, starsurge, solar_wrath")
QUEUE("Q1 Regression 3 Ladungen",{ap=30,buffs={MK,BOE},dots=dots(),cd={[194223]={100,180},[102560]={100,180}},charges={[202767]={3,3,10}},moon=1,talents=T},"new_moon, half_moon, solar_wrath, starsurge")
local function chk(l,c,i) OUT[#OUT+1]=(c and "PASS " or "FAIL ")..l..(i~=nil and (" ["..tostring(i).."]") or "") end
local MK={id=24858}
local T={"warrior_of_elune","incarnation","blessing_of_the_ancients","fury_of_elune"}
-- Krieger von Elune
RUN("W1",{ap=20,buffs={MK,{id=202425,stack=1}},dots={},cd={},charges={},talents=T},nil)
chk("WoE nicht nutzbar während Buff",(ns.class.abilities.warrior_of_elune.usable~=nil and ns.class.abilities.warrior_of_elune.usable()==false))
local A=ns.class.abilities
ns.runHandler("lunar_strike")
chk("WoE-Buff nach letztem Mondschlag weg",st.buff.warrior_of_elune.down)
chk("WoE-CD startet nach letzter Ladung (45 s)",math.abs(st.cooldown.warrior_of_elune.remains-45)<0.01,st.cooldown.warrior_of_elune.remains)
RUN("W2",{ap=20,buffs={MK,{id=202425,stack=3}},dots={},cd={},charges={},talents=T},nil)
ns.runHandler("lunar_strike")
chk("WoE 3->2: Buff bleibt, kein CD",st.buff.warrior_of_elune.stack==2 and st.cooldown.warrior_of_elune.remains==0,st.buff.warrior_of_elune.stack)
RUN("W3",{ap=20,buffs={MK},dots={},cd={},charges={},talents=T},nil)
chk("WoE nutzbar ohne Buff",(ns.class.abilities.warrior_of_elune.usable==nil or ns.class.abilities.warrior_of_elune.usable()==true))
-- Segen von An'she: +2 AP alle 3 s
RUN("A1",{ap=20,buffs={MK,{id=202739}},dots={},cd={},charges={},talents=T},nil)
ns.forecastResources("astral_power")
local r=st.astral_power
local vals={} for i=1,r.fcount do vals[#vals+1]=string.format("%.1f@%.1f",r.forecast[i].v,r.forecast[i].t-NOW) end
OUT[#OUT+1]="  An'she-Prognose: "..table.concat(vals," ")
local last=r.forecast[r.fcount].v
chk("An'she: Prognose steigt (+2 je 3 s, ~5 s Horizont)",last>=21.9 and last<=24.1,last)
-- Furor von Elune: -6 AP alle 0,5 s bis 0
RUN("F1",{ap=30,buffs={MK,{id=202770}},dots={},cd={},charges={},talents=T},nil)
ns.forecastResources("astral_power")
vals={} for i=1,r.fcount do vals[#vals+1]=string.format("%.0f@%.1f",r.forecast[i].v,r.forecast[i].t-NOW) end
OUT[#OUT+1]="  Furor-Prognose: "..table.concat(vals," ")
chk("Furor: Prognose fällt auf 0 und bleibt",r.forecast[r.fcount].v==0,r.forecast[r.fcount].v)
-- Ohne Buffs: keine Veränderung
RUN("N1",{ap=30,buffs={MK},dots={},cd={},charges={},talents=T},nil)
ns.forecastResources("astral_power")
chk("Ohne An'she/Furor: Prognose konstant",r.forecast[r.fcount].v==30,r.forecast[r.fcount].v)
-- Furor-Handler: Dauer aus AP
RUN("F2",{ap=60,buffs={MK},dots={},cd={},charges={},talents=T},nil)
ns.spendResources("fury_of_elune"); ns.runHandler("fury_of_elune")
chk("Furor-Buff-Dauer ≈ (60-6)/12 = 4,5 s",math.abs(st.buff.fury_of_elune.remains-4.5)<0.01,st.buff.fury_of_elune.remains)
local function chk(l,c,i) OUT[#OUT+1]=(c and "PASS " or "FAIL ")..l..(i~=nil and (" ["..tostring(i).."]") or "") end
local MK={id=24858}; local BOE={id=202737}
local function dots() return {{id=164812,rem=20,dur=22},{id=164815,rem=16,dur=18}} end
local T={"starlord","incarnation","blessing_of_the_ancients","natures_balance"}
-- Client ohne Override-Info (liefert immer Neumond): Ereignis-Zählung bleibt maßgeblich
local LINK=202767
_G.GetSpellBookItemInfo=function(i,bt) if i<=4 then return "SPELL",1000+i elseif i==5 then return "SPELL",202767 end return nil end
_G.GetSpellLink=function(i,bt) if i==5 then return "|cff71d5ff|Hspell:"..LINK.."|h[Mond]|h|r" end return nil end
RUN("B0 Zauberbuch nur Neumond",{ap=20,buffs={MK,BOE},dots=dots(),cd={},charges={[202767]={3,3,5}},talents=T},nil)
chk("ohne Nachweis: Phase 1, ID 202767",st.moon_stage==1 and ns.class.abilities.half_moon.id==202767,st.moon_stage)
LINK=202768
RUN("B1 Zauberbuch Halbmond",{ap=20,buffs={MK,BOE},dots=dots(),cd={[194223]={100,180},[102560]={100,180}},charges={[202768]={2,3,5}},talents=T},nil)
chk("Phase aus Zauberbuch = 2",st.moon_stage==2,st.moon_stage)
chk("Aufladungen über Halbmond-ID",ns.class.abilities.half_moon.id==202768,ns.class.abilities.half_moon.id)
chk("Halbmond nutzbar, Neumond nicht",ns.class.abilities.half_moon.usable()==true and ns.class.abilities.new_moon.usable()==false)
local c1=st.cooldown.half_moon.charges; local c2=st.cooldown.half_moon.charges; local k1=st.cooldown.moon_cd.charges
OUT[#OUT+1]="  half_moon.charges erst="..tostring(c1).." dann="..tostring(c2).." moon_cd="..tostring(k1).." known="..tostring(ns.isKnown("half_moon"))
chk("Ladungen gelesen (2)",c2==2,c2)
chk("Empfehlung Halbmond (AP 20)",true)
RUN("B1b Empfehlung",{ap=20,buffs={MK,BOE},dots=dots(),cd={[194223]={100,180},[102560]={100,180}},charges={[202768]={2,3,5}},talents=T},"half_moon")
LINK=202771
RUN("B2 Zauberbuch Vollmond",{ap=20,buffs={MK,BOE},dots=dots(),cd={[194223]={100,180},[102560]={100,180}},charges={[202771]={1,3,5}},talents=T},"full_moon")
chk("Phase aus Zauberbuch = 3",st.moon_stage==3,st.moon_stage)
LINK=202767
RUN("B3 Zauberbuch Neumond",{ap=20,buffs={MK,BOE},dots=dots(),cd={[194223]={100,180},[102560]={100,180}},charges={[202767]={3,3,5}},talents=T},"new_moon")
chk("Phase = 1 nach Nachweis, ID 202767",st.moon_stage==1 and ns.class.abilities.new_moon.id==202767,st.moon_stage)
print(table.concat(OUT,"\n"))
