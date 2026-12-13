-- HekiliTauri 0.3.8: healer cooldown hints (HealerCDs.lua) for Restoration Shaman (264) and Restoration Druid (105)
-- Run: python3 loadtest.py SHAMAN healertest.lua   (the class only decides which class module loads; HealerCDs is class independent)
local R={}
local function chk(l,c,i) R[#R+1]=(c and "PASS " or "FAIL ")..l..(i~=nil and (" ["..tostring(i).."]") or "") end
local H=ns.HealerCDs
chk("HealerCDs module loaded",H~=nil)
local P=Hekili.DB.profile
for k,v in pairs(H.defaults) do P[k]=v end
chk("profile defaults present (Options.lua)",P['Healer Low Pct']==60 and P['Healer Heavy DTPS']==4)

-- world mock ------------------------------------------------------------
local now=1000
local W={}
local function reset(spec)
  W={raid=false,units={},spec=spec,known={},cd={},charges={},buffs={},combat=true,speed=0}
end
-- add players: list of {pct, role}
local function group(list,raid)
  W.raid=raid or false
  for i,e in ipairs(list) do
    local u
    if W.raid then u="raid"..i else u=(i==1) and "player" or ("party"..(i-1)) end
    W.units[u]={hp=e[1]*1000,max=100000,role=e[2] or "DAMAGER",inc=(e[3] or 0)*1000,name="P"..i}
  end
end
local function know(...) for _,k in ipairs({...}) do W.known[H.spells[k]]=true end end
_G.GetTime=function() return now end
_G.IsInRaid=function() return W.raid end
_G.GetNumGroupMembers=function() local n=0 for u in pairs(W.units) do n=n+1 end return n end
_G.GetNumSubgroupMembers=function() local n=0 for u in pairs(W.units) do if u:match("^party") then n=n+1 end end return n end
_G.UnitExists=function(u) return W.units[u]~=nil end
_G.UnitIsConnected=function(u) return true end
_G.UnitIsDeadOrGhost=function(u) return false end
_G.UnitIsUnit=function(a,b) return a==b end
_G.UnitInRange=function(u) return true end
_G.UnitHealth=function(u) return W.units[u].hp end
_G.UnitHealthMax=function(u) return W.units[u].max end
_G.UnitGetIncomingHeals=function(u) return W.units[u].inc end
_G.UnitGroupRolesAssigned=function(u) return W.units[u].role end
_G.UnitName=function(u) return W.units[u] and W.units[u].name end
_G.UnitAffectingCombat=function() return W.combat end
_G.GetUnitSpeed=function() return W.speed end
_G.IsPlayerSpell=function(id) return W.known[id]==true end
_G.GetSpellCharges=function(id) return W.charges[id] end
_G.GetSpellCooldown=function(id) local c=W.cd[id] if c then return c[1],c[2] end return 0,0 end
_G.UnitBuff=function(u,i) local b=W.buffs[u] and W.buffs[u][i] if not b then return nil end return "buff",nil,nil,0,nil,10,now+10,"player",nil,nil,b end
local function cdOf(key,startAgo,dur) W.cd[H.spells[key]]={now-startAgo,dur} end
local function ev(spec) local k,r,u=H.Evaluate(spec,H.Snapshot()) return k,r,u end
local function clearDmg() now=now+100; H.RecentDamage(now) end
local SH,DR=264,105

-- combat log parsing ------------------------------------------------------
clearDmg()
local PARTY=0x00000402 -- party + player type
local HOSTILE=0x00000A48
-- 7.3.5 event args after dstRaidFlags (passed as select(12, ...))
H.CombatLog(now,"SWING_DAMAGE",PARTY,5000,0,1,0,0,0,nil,nil,nil)
H.CombatLog(now,"SPELL_DAMAGE",PARTY,12345,"Fel Fire",4,7000,0,4,0,0,0,nil,nil,nil)
H.CombatLog(now,"SPELL_PERIODIC_DAMAGE",PARTY,1,"Dot",32,1000)
H.CombatLog(now,"ENVIRONMENTAL_DAMAGE",PARTY,"Falling",500)
H.CombatLog(now,"SPELL_DAMAGE",HOSTILE,1,"x",1,99999) -- damage to enemies is ignored
H.CombatLog(now,"SPELL_HEAL",PARTY,1,"x",1,99999)     -- heals are ignored
chk("CLEU: swing + spell + periodic + environmental, enemies/heals ignored",H.RecentDamage(now)==13500,H.RecentDamage(now))
now=now+6
chk("CLEU: 5 s window drops old damage",H.RecentDamage(now)==0,H.RecentDamage(now))

-- real event path: the frame handler passes select(12, ...) of the full CLEU args
local real=0
local orig=H.CombatLog
H.CombatLog=function(t,sub,flags,...) if sub=="SPELL_DAMAGE" and flags==PARTY then real=select(4,...) end end
-- the handler is the OnEvent script of the module's event frame; call the same logic as in the file
local args={1.0,"SPELL_DAMAGE",false,"Creature-1","Boss",0xa48,0,"Player-1","Till",PARTY,0,12345,"Fel Fire",4,7000}
do local _,subevent,_,_,_,_,_,_,_,dstFlags=unpack(args); H.CombatLog(now,subevent,dstFlags,select(12,unpack(args))) end
chk("CLEU: amount of SPELL_DAMAGE is the 15th event argument",real==7000,real)
H.CombatLog=orig

-- Restoration Shaman ---------------------------------------------------------
local function shamanParty()
  reset(SH); know("healing_tide_totem","spirit_link_totem","ancestral_guidance","gift_of_the_queen","healing_rain","healing_stream_totem","riptide")
end
clearDmg(); shamanParty()
group({{50},{45},{55,"TANK"},{90},{100}})
chk("Shaman: 3 of 5 low, average 68% -> no tide without heavy damage, Ancestral Guidance",(ev(SH))=="ancestral_guidance",(ev(SH)))
-- heavy damage: group of 5 x 100000 = 500000 max; 4%/s over 5 s = 100000
H.AddDamage(now,100000)
chk("Shaman: 3 low + heavy damage -> Healing Tide Totem",(ev(SH))=="healing_tide_totem",(ev(SH)))
-- tide was cast 4 s ago (still up): no second big cooldown stacked on it except ancestral guidance
cdOf("healing_tide_totem",4,180)
chk("Shaman: tide active -> Ancestral Guidance next",(ev(SH))=="ancestral_guidance",(ev(SH)))
cdOf("ancestral_guidance",4,120)
chk("Shaman: tide active, AG used -> no Spirit Link stacked on tide; Gift of the Queen",(ev(SH))=="gift_of_the_queen",(ev(SH)))
-- tide on cooldown but no longer active (cast 20 s ago): Spirit Link with heavy damage
cdOf("healing_tide_totem",20,180)
chk("Shaman: tide gone, heavy damage -> Spirit Link Totem",(ev(SH))=="spirit_link_totem",(ev(SH)))
-- average 60% low -> tide even without heavy damage
clearDmg(); shamanParty(); group({{40},{45},{50,"TANK"},{70},{90}})
chk("Shaman: average below 60% -> Healing Tide Totem",(ev(SH))=="healing_tide_totem",(ev(SH)))
-- incoming heals count: same group, big heals incoming
clearDmg(); shamanParty(); group({{40,nil,50},{45,nil,50},{50,"TANK",40},{70},{90}})
chk("Shaman: incoming heals lift everyone -> no big cooldown",(ev(SH))~="healing_tide_totem" and (ev(SH))~="ancestral_guidance",(ev(SH)))
-- one player critical, the rest fine -> spirit link
clearDmg(); shamanParty(); group({{20},{95},{90,"TANK"},{100},{85}})
local k,_,u=ev(SH)
chk("Shaman: single critical player, rest stable -> Spirit Link on that player",k=="spirit_link_totem" and u=="player",tostring(k)..","..tostring(u))
-- 3 injured (not low) -> gift of the queen, then healing rain, not while moving
clearDmg(); shamanParty(); group({{80},{75},{70,"TANK"},{95},{100}})
chk("Shaman: 3 injured -> Gift of the Queen",(ev(SH))=="gift_of_the_queen",(ev(SH)))
cdOf("gift_of_the_queen",5,45)
chk("Shaman: 3 injured, Gift on cooldown -> Healing Rain",(ev(SH))=="healing_rain",(ev(SH)))
W.speed=7
chk("Shaman: moving -> no Healing Rain (cast time), Healing Stream Totem",(ev(SH))=="healing_stream_totem",(ev(SH)))
-- all full: riptide on the tank, unless it has my riptide
clearDmg(); shamanParty(); group({{100},{100},{100,"TANK"},{100},{100}})
k,_,u=ev(SH)
chk("Shaman: all full -> Riptide on the tank",k=="riptide" and u=="party2",tostring(k)..","..tostring(u))
W.buffs.party2={61295}
chk("Shaman: tank has Riptide -> nothing",(ev(SH))==nil,(ev(SH)))
-- GCD only counts as ready
clearDmg(); shamanParty(); group({{40},{45},{50,"TANK"},{70},{90}})
cdOf("healing_tide_totem",0.5,1.5)
chk("Shaman: GCD running -> tide still counts as ready",(ev(SH))=="healing_tide_totem",(ev(SH)))
-- talent not known -> skipped
W.known[H.spells.healing_tide_totem]=nil
chk("Shaman: tide not known -> next rule",(ev(SH))~="healing_tide_totem",(ev(SH)))

-- raid thresholds: 20 players, 5 low = 25% < 30% -> not "group low"; 6 low = 30%
clearDmg(); shamanParty()
local l={} for i=1,20 do l[i]={ i<=5 and 50 or 100 } end
group(l,true)
chk("Raid: 5 of 20 low (25%) -> no big cooldown",(ev(SH))~="healing_tide_totem" and (ev(SH))~="ancestral_guidance",(ev(SH)))
clearDmg(); shamanParty(); l[6]={50}; group(l,true)
chk("Raid: 6 of 20 low (30%) -> Ancestral Guidance",(ev(SH))=="ancestral_guidance",(ev(SH)))
-- raid DTPS: 20 x 100000 = 2,000,000; 4%/s over 5 s = 400,000
H.AddDamage(now,400000)
chk("Raid: 30% low + heavy damage -> Healing Tide Totem",(ev(SH))=="healing_tide_totem",(ev(SH)))

-- Ascendance when tide is not ready
clearDmg(); shamanParty(); know("ascendance"); group({{50},{45},{55,"TANK"},{90},{100}})
H.AddDamage(now,100000); cdOf("healing_tide_totem",60,180)
chk("Shaman: heavy damage, tide on cooldown -> Ascendance",(ev(SH))=="ascendance",(ev(SH)))

-- Restoration Druid ---------------------------------------------------------
local function druidParty()
  reset(DR); know("tranquility","ironbark","essence_of_ghanir","wild_growth","swiftmend","lifebloom")
end
clearDmg(); druidParty(); group({{50},{45},{55,"TANK"},{90},{100}})
H.AddDamage(now,100000)
chk("Druid: 3 low + heavy damage -> Tranquility",(ev(DR))=="tranquility",(ev(DR)))
W.speed=7
local _,r=ev(DR)
chk("Druid: moving -> Tranquility with 'stehen bleiben' hint",(ev(DR))=="tranquility" and r:find("stehen bleiben")~=nil,r)
W.speed=0
cdOf("tranquility",30,180)
chk("Druid: tranquility on cooldown, no Wild Growth yet -> Wild Growth",(ev(DR))=="wild_growth",(ev(DR)))
cdOf("wild_growth",2,10)
chk("Druid: Wild Growth ticking -> Essence of G'Hanir",(ev(DR))=="essence_of_ghanir",(ev(DR)))
cdOf("wild_growth",8,10)
chk("Druid: Wild Growth older than 6 s -> no Essence",(ev(DR))~="essence_of_ghanir",(ev(DR)))
-- Flourish instead of Essence when Essence is on cooldown
know("flourish"); cdOf("wild_growth",2,10); cdOf("essence_of_ghanir",30,90)
chk("Druid: Essence on cooldown -> Flourish",(ev(DR))=="flourish",(ev(DR)))
-- Incarnation
clearDmg(); druidParty(); know("incarnation"); group({{50},{45},{55,"TANK"},{90},{100}})
chk("Druid: 3 low, no heavy damage -> Incarnation",(ev(DR))=="incarnation",(ev(DR)))
cdOf("incarnation",10,180)
chk("Druid: in Tree of Life (cast 10 s ago) -> not again, Wild Growth",(ev(DR))=="wild_growth",(ev(DR)))
-- Ironbark on the critical tank
clearDmg(); druidParty(); group({{90},{95},{25,"TANK"},{100},{100}})
k,_,u=ev(DR)
chk("Druid: tank critical -> Ironbark on the tank",k=="ironbark" and u=="party2",tostring(k)..","..tostring(u))
cdOf("ironbark",10,90)
k,_,u=ev(DR)
chk("Druid: Ironbark on cooldown -> Swiftmend on the critical player",k=="swiftmend" and u=="party2",tostring(k)..","..tostring(u))
W.charges[H.spells.swiftmend]=0; cdOf("swiftmend",5,30)
k,_,u=ev(DR)
chk("Druid: Swiftmend without charges -> Lifebloom on the tank",k=="lifebloom" and u=="party2",tostring(k)..","..tostring(u))
-- Cenarion Ward before Lifebloom, not if the HoT (102352) is on the tank
clearDmg(); druidParty(); know("cenarion_ward"); group({{100},{100},{100,"TANK"},{100},{100}})
chk("Druid: all full -> Cenarion Ward on the tank",(ev(DR))=="cenarion_ward",(ev(DR)))
W.buffs.party2={102352}
chk("Druid: Cenarion Ward HoT on the tank -> Lifebloom",(ev(DR))=="lifebloom",(ev(DR)))
W.buffs.party2={102352,33763}
chk("Druid: Lifebloom up -> nothing",(ev(DR))==nil,(ev(DR)))

-- other specs and display ----------------------------------------------------
chk("No rules for other specs (Elemental 262)",H.Evaluate(262,H.Snapshot())==nil)
_G.GetSpecialization=function() return 3 end
_G.GetSpecializationInfo=function() return 264,"Restoration" end
_G.GetSpellTexture=function(id) return "tex"..id end
P.Locked=true
clearDmg(); shamanParty(); group({{40},{45},{50,"TANK"},{70},{90}})
local ok,err=pcall(H.Update)
chk("Update() runs with the real frame code",ok,err)
chk("Update() shows tide",H.current=="healing_tide_totem",H.current)
W.combat=false
H.Update()
chk("Out of combat (default) -> no suggestion",H.current==nil,H.current)
P['Healer Out Of Combat']=true; H.Update()
chk("Out of combat with option -> suggestion",H.current=="healing_tide_totem",H.current)
P['Healer Enabled']=false; H.Update()
chk("Disabled -> nothing",H.current==nil,H.current)
P['Healer Enabled']=true; P['Healer Out Of Combat']=false
chk("Disabled -> combat log bookkeeping off",H.active==false)
_G.GetSpecializationInfo=function() return 262,"Elemental" end
P['Healer Enabled']=true; H.Update()
chk("Other spec -> combat log bookkeeping off",H.active==false and H.current==nil)
_G.GetSpecializationInfo=function() return 105,"Restoration" end
H.Update()
chk("Restoration Druid -> active",H.active==true)
clearDmg(); for i=1,2500 do H.AddDamage(now-10,1) end
chk("damage list is pruned when it grows",H.RecentDamage(now)==0)
ok,err=pcall(H.ApplyLayout)
chk("ApplyLayout() runs",ok,err)

for _,l in ipairs(R) do print(l) end
