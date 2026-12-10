-- HekiliTauri 0.3.4: automatic combat log (AutoLog.lua)
local print_orig=print
local R={}
local function chk(l,c,i) R[#R+1]=(c and "PASS " or "FAIL ")..l..(i~=nil and (" ["..tostring(i).."]") or "") end
local A=ns.AutoLog
chk("AutoLog module loaded",A~=nil)
local P=Hekili.DB.profile
P['AutoLog Dungeons']=true P['AutoLog Raids']=true P['AutoLog Dummies']=true
local logging,inst,cvar=false,"none","0"
local tgt={exists=true,guid="Creature-0-3110-1220-21012-87318-0000",name="Training Dummy",player=false}
local combat=false
_G.LoggingCombat=function(v) if v~=nil then logging=v end return logging end
_G.IsInInstance=function() return inst~="none",inst end
_G.GetCVar=function(k) return cvar end
_G.SetCVar=function(k,v) cvar=tostring(v) end
_G.UnitExists=function(u) return tgt.exists end
_G.UnitGUID=function(u) return tgt.guid end
_G.UnitName=function(u) return tgt.name end
_G.UnitIsPlayer=function(u) return tgt.player end
_G.UnitAffectingCombat=function() return combat end
_G.C_Timer={After=function(t,f) f() end}
_G.print=function() end
A.Reset()
-- Dungeon
inst="party"; A.CheckZone()
chk("dungeon -> logging on",logging==true)
chk("advanced logging switched on",cvar=="1",cvar)
inst="none"; A.CheckZone()
chk("leave dungeon -> logging off",logging==false)
-- Raid off by option
P['AutoLog Raids']=false; inst="raid"; A.CheckZone()
chk("raid with option off -> no logging",logging==false)
P['AutoLog Raids']=true; A.CheckZone()
chk("raid with option on -> logging",logging==true)
inst="none"; A.CheckZone()
-- Log started by the player stays on
logging=true; A.Reset(); inst="none"; A.CheckZone()
chk("log started by the player is not turned off",logging==true)
logging=false
-- Dummy by NPC ID
tgt.name="Something"; A.OnEnterCombat()
chk("dummy (NPC ID 87318) -> logging on",logging==true and A.StartedBy()=="dummy")
combat=false; A.OnLeaveCombat()
chk("dummy combat over -> logging off",logging==false)
-- Dummy by name (German client), no ID
tgt.guid="Creature-0-3110-1220-21012-999999-0000"; tgt.name="Trainingsattrappe des Schlachtzugs"; A.OnEnterCombat()
chk("dummy by German name -> logging",logging==true)
combat=false; A.OnLeaveCombat()
-- Normal mob
tgt.name="Fel Imp"; A.OnEnterCombat()
chk("normal mob -> no logging",logging==false)
-- Dummy, then entering a dungeon keeps it on
tgt.name="Training Dummy"; A.OnEnterCombat(); inst="party"; A.CheckZone(); A.OnLeaveCombat()
chk("dummy log becomes dungeon log",logging==true and A.StartedBy()=="instance",A.StartedBy())
-- Fight journal
_G.GetSpecialization=function() return 1 end
_G.GetSpecializationInfo=function() return 262,"Elemental" end
_G.GetInstanceInfo=function() return "The Emerald Nightmare","raid",16,"Mythic" end
_G.GetAverageItemLevel=function() return 935,930.4 end
_G.UnitName=function(u) if u=="player" then return "Till" end return tgt.name end
_G.GetRealmName=function() return "Tauri" end
_G.UnitClass=function() return "Shaman","SHAMAN" end
_G.GetActiveSpecGroup=function() return 1 end
_G.GetTalentInfo=function(tier,col) local pick={3,1,1,1,3,3,1} return 1,"T",nil,pick[tier]==col end
Hekili.DB.global=Hekili.DB.global or {}
Hekili.DB.global.fightJournal=nil
logging=true; tgt.name="Xavius"; A.OnEnterCombat(); A.OnLeaveCombat()
local j=A.Journal()
local e=j and j[1]
chk("journal entry written",e~=nil and #j==1)
chk("journal: char, spec, talents, ilvl, zone, target",e and e.char=="Till" and e.spec=="Elemental" and e.specID==262 and e.talents=="3111331" and e.ilvl==930 and e.zone=="The Emerald Nightmare" and e.difficulty=="Mythic" and e.target=="Xavius",e and (e.talents.." "..e.ilvl))
chk("journal: start/stop time in log format",e and e.logTime:match("^%d%d/%d%d %d%d:%d%d:%d%d$") and e.logTimeEnd~=nil,e and e.logTime)
logging=false; A.OnEnterCombat()
chk("no journal entry without combat log",#j==1,#j)
for _,l in ipairs(R) do print_orig(l) end
