-- Szenario-Harness Hexenmeister: echte Hekili-Engine im Mock mit kontrolliertem Spielzustand
local st=ns.state
OUT={}
local function log(s) OUT[#OUT+1]=s end
function CHK(l,c,i) OUT[#OUT+1]=(c and "PASS " or "FAIL ")..l..(i~=nil and (" ["..tostring(i).."]") or "") end
pcall(ns.restoreDefaults,'actionLists'); pcall(ns.restoreDefaults,'displays')
local ok,e=pcall(ns.loadScripts); if not ok then log("loadScripts FEHLER "..tostring(e)) end
Hekili.DB.profile.Enabled=true
Hekili.DB.profile.Cooldowns=true
Hekili.DB.profile.Clash=0
Hekili.DB.profile.clashes=Hekili.DB.profile.clashes or {}
_G.SPELL_POWER_SOUL_SHARDS=7
do local orig=ns.getResourceID; ns.getResourceID=function(k) if k=='soul_shards' then return 7 end return orig(k) end end

S={}
NOW=100
_G.GetTime=function() return NOW end
_G.UnitExists=function(u) if u=="pet" then return S.pet~=false end return u=="player" or u=="target" end
_G.UnitIsDead=function() return false end
_G.GetUnitSpeed=function(u) if u=="player" then return S.speed or 0 end return 0 end
_G.UnitCanAttack=function() return true end
_G.UnitPower=function(u,t,unmod)
  if t==7 then
    local v=S.shards or 0
    if unmod then return (S.frac_api==false) and math.floor(v) or math.floor(v*10+0.5) end
    return math.floor(v)
  end
  return S.mana or 1000000
end
_G.UnitPowerMax=function(u,t) if t==7 then return 5 end return 1000000 end
_G.GetManaRegen=function() return 0,0 end
_G.GetPowerRegen=function() return 0,0 end
_G.UnitHealth=function(u) if u=="target" then return S.thp or 100 end return 100 end
_G.UnitHealthMax=function(u) return 100 end
_G.UnitBuff=function(unit,i,filter)
  if unit~="player" then return nil end
  local b=S.buffs and S.buffs[i]; if not b then return nil end
  local exp=b.rem and (NOW+b.rem) or 0
  return "B"..b.id,nil,nil,b.stack or 1,nil,b.dur or (b.rem or 0),exp,"player",nil,nil,b.id
end
_G.UnitDebuff=function(unit,i,filter)
  if unit~="target" then return nil end
  local b=S.dots and S.dots[i]; if not b then return nil end
  return "D"..b.id,nil,nil,b.stack or 1,nil,b.dur,NOW+b.rem,"player",nil,nil,b.id
end
_G.GetSpellCooldown=function(id) local c=S.cd and S.cd[id]; if c then return NOW-(c[2]-c[1]),c[2],1 end return 0,0,1 end
_G.GetSpellCharges=function(id) local c=S.charges and S.charges[id]; if c then return c[1],c[2],NOW-(c[4]-c[3]),c[4] end return nil end
_G.IsPlayerSpell=function(id) return true end
_G.IsSpellKnown=function(id) return true end
_G.IsUsableSpell=function() return true,false end
_G.UnitCastingInfo=function() return nil end
_G.UnitChannelInfo=function() return nil end

-- Kampflog-Handler (für die Dämonen-Verfolgung) aus dem lokalen Event-Register holen
EVH=nil
do local i=1 while true do local n,v=debug.getupvalue(ns.RegisterEvent,i) if not n then break end if n=="handlers" then EVH=v end i=i+1 end end
_G.COMBATLOG_OBJECT_REACTION_FRIENDLY=0x10
function FIRE(event,...)
  for i,h in ipairs((EVH and EVH[event]) or {}) do
    local ok,e=pcall(h,event,...)
    if not ok then OUT[#OUT+1]="  (Handler "..i.." "..event..": "..tostring(e)..")" end
  end
end

local ALLTAL={}
for k in pairs(ns.class.talents) do if type(k)=="string" then ALLTAL[#ALLTAL+1]=k end end
local ARTKEYS={"lord_of_flames","thalkiels_ascendance","fire_and_the_flames","dimensional_rift","thalkiels_consumption","conflagration_of_chaos"}
local GEARKEYS={"lessons_of_spacetime",144369,"sindorei_spite",132379,"wilfreds_sigil_of_superior_summoning",132369,"tier19",
  "scepter_of_sargeras","skull_of_the_manari","ulthalesh_the_deadwind_harvester","reap_and_sow"}

function SETSPEC(key,id,dispName)
  for k in pairs(st.spec) do st.spec[k]=nil end
  st.spec.id=id; st.spec.key=key; st.spec[key]=true
  pcall(ns.callHook,'specializationChanged')
  for i,d in ipairs(Hekili.DB.profile.displays) do if d.Name==dispName then DISP=i end end
  pcall(Hekili.UpdateDisplayVisibility,Hekili)
  return DISP
end

local function prep(cfg)
  S=cfg
  st.target.updated=true; st.player.updated=true
end

local function post(cfg)
  for _,k in ipairs(ALLTAL) do st.talent[k]={enabled=false,i_enabled=0} end
  for _,k in ipairs(cfg.talents or {}) do st.talent[k]={enabled=true,i_enabled=1} end
  for _,k in ipairs(ARTKEYS) do rawset(st.artifact,k,{rank=0}) end
  for k,v in pairs(cfg.art or {}) do rawset(st.artifact,k,{rank=v}) end
  for _,k in ipairs(GEARKEYS) do rawset(st.set_bonus,k,0) end
  for k,v in pairs(cfg.gear or {}) do rawset(st.set_bonus,k,v) end
  st.combat = cfg.precombat and 0 or (NOW-30)
  st.false_start = 0
  rawset(st,"active_enemies",cfg.enemies or 1)
  rawset(st,"my_enemies",cfg.enemies or 1)
  st.target.time_to_die=cfg.ttd or 300
  for k in pairs(st.variable) do st.variable[k]=nil end
  ns.castsOn[1]=cfg.prev; ns.castsOn[2]=nil
  if cfg.demons then
    for _,d in ipairs(cfg.demons) do st.addWarlockDemon(d[1], d[4] or d[1], 0, NOW+d[2], d[3] and (NOW+d[3]) or 0) end
  end
  if cfg.activedots then for k,v in pairs(cfg.activedots) do st.active_dot[k]=v end end
end

function RUN(name,cfg,expect)
  prep(cfg)
  local ok,e=pcall(st.reset,DISP)
  if not ok then log("FAIL "..name.." reset: "..tostring(e)) return end
  post(cfg)
  local ok2,a,w=pcall(Hekili.GetNextPrediction,Hekili,DISP,{})
  if not ok2 then log("FAIL "..name.." Engine-Fehler: "..tostring(a)) return end
  local info=string.format("SS=%.1f",st.soul_shards.current or -1)
  if expect==nil then log("INFO "..name.." -> "..tostring(a).." @+"..string.format("%.2f",w or -1).."  ("..info..")") return a end
  log(((a==expect) and "PASS " or "FAIL ")..name.." -> "..tostring(a).." (erwartet "..expect..") @+"..string.format("%.2f",w or -1).."  ["..info.."]")
  return a
end

function QUEUE(name,cfg,expect)
  prep(cfg)
  ns.UI.Displays[DISP]=ns.UI.Displays[DISP] or {}
  local UI=ns.UI.Displays[DISP]; UI.Recommendations=UI.Recommendations or {}
  local origReset=st.reset
  st.reset=function(...) local r={origReset(...)} post(cfg) return unpack(r) end
  Hekili.DB.profile.displays[DISP].numIcons=4
  local ok,e=pcall(Hekili.ProcessHooks,Hekili,DISP)
  st.reset=origReset
  if not ok then log("FAIL "..name.." ProcessHooks: "..tostring(e)) return end
  local got={}
  for i=1,4 do local q=UI.Recommendations[i]; got[i]=q and (q.actionName or "?") or "-" end
  local gs=table.concat(got,", ")
  log(((expect==nil and "INFO ") or (gs==expect and "PASS ") or "FAIL ")..name..": "..gs..(expect and (" (erwartet "..expect..")") or ""))
end

-- nur Reset (für Zustands-Checks)
function RESET(cfg) prep(cfg); local ok,e=pcall(st.reset,DISP); post(cfg); return ok,e end
