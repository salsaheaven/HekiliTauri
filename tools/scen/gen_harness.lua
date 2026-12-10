-- Generic scenario harness (HekiliTauri 0.3.0): real Hekili engine in the mock with a controlled game state.
-- Usage: cat scen/gen_harness.lua scen/<spec>.lua > /tmp/x.lua && python3 loadtest.py <CLASS> /tmp/x.lua
-- In the scenario file: SETSPEC(key, id, "Display Name"), then RUN/QUEUE/RESET with a state table (QUEUE(name, cfg, expect, n) shows n icons, default 4):
--   pow = { [SPELL_POWER_X] = value }, powmax = {...}, regen = energy regen/s, buffs = {{id=,rem=,stack=,dur=}},
--   dots = {...} (on target), cd = { [spellID] = {remaining, duration} }, charges = { [id] = {cur,max,rem,dur} },
--   talents = {"key",...}, art = {trait=rank}, gear = {set=count}, equip = {"key",...}, enemies = n, ttd = s,
--   thp = target health %, prev = "ability", precombat = true, moving = true, reforecast = true (forecast resources again after talents are set)
local st=ns.state
OUT={}
local function log(s) OUT[#OUT+1]=s end
function CHK(l,c,i) OUT[#OUT+1]=(c and "PASS " or "FAIL ")..l..(i~=nil and (" ["..tostring(i).."]") or "") end
pcall(ns.restoreDefaults,'actionLists'); pcall(ns.restoreDefaults,'displays')
local ok,e=pcall(ns.loadScripts); if not ok then log("loadScripts ERROR "..tostring(e)) end
Hekili.DB.profile.Enabled=true
Hekili.DB.profile.Cooldowns=true
Hekili.DB.profile.Clash=0
Hekili.DB.profile.clashes=Hekili.DB.profile.clashes or {}

-- Real 7.3.5 power type IDs (the mock defines every SPELL_POWER_* as 3)
POW={mana=0,rage=1,focus=2,energy=3,combo_points=4,runes=5,runic_power=6,soul_shards=7,lunar_power=8,astral_power=8,holy_power=9,
     maelstrom=11,chi=12,insanity=13,arcane_charges=16,fury=17,pain=18}
_G.SPELL_POWER_MANA=0; _G.SPELL_POWER_ENERGY=3; _G.SPELL_POWER_COMBO_POINTS=4; _G.SPELL_POWER_SOUL_SHARDS=7
_G.SPELL_POWER_INSANITY=13; _G.SPELL_POWER_ARCANE_CHARGES=16
do local orig=ns.getResourceID; ns.getResourceID=function(k) if POW[k] then return POW[k] end return orig(k) end end

S={}
NOW=100
_G.GetTime=function() return NOW end
_G.UnitExists=function(u) if u=="pet" then return S.pet==true end return u=="player" or u=="target" end
_G.UnitGUID=function(u) if u=="target" then return S.tguid or "Creature-0-1-1-1-1-1" end if u=="player" then return st.GUID end return nil end
_G.UnitIsDead=function() return false end
_G.GetUnitSpeed=function(u) if u=="player" then return S.moving and 7 or 0 end return 0 end
_G.UnitCanAttack=function() return true end
_G.UnitPower=function(u,t) local p=S.pow or {}; return p[t or 0] or 0 end
_G.UnitPowerMax=function(u,t) local p=S.powmax or {}; return p[t or 0] or 100 end
_G.GetManaRegen=function() return S.manaregen or 0, S.manaregen or 0 end
_G.GetPowerRegen=function() return S.regen or 0, S.regen or 0 end
_G.UnitPowerType=function() return S.ptype or 3 end -- primary power (energy by default; Mage/Priest set ptype)
-- the class module captured the mock SPELL_POWER_* values (all 3) at load: map them to the real IDs
for k in pairs(ns.class.resources) do if POW[k] then ns.class.resources[k]=POW[k] end end
_G.UnitHealth=function(u) if u=="target" then return S.thp or 100 end return 100 end
_G.UnitHealthMax=function(u) return 100 end
_G.UnitBuff=function(unit,i,filter)
  if unit~="player" then return nil end
  local b
  if type(i)=="number" then b=S.buffs and S.buffs[i] else
    for _,x in ipairs(S.buffs or {}) do if ("B"..x.id)==i then b=x end end
  end
  if not b then return nil end
  local exp=b.rem and (NOW+b.rem) or 0
  return "B"..b.id,nil,nil,b.stack or 1,nil,b.dur or (b.rem or 0),exp,"player",nil,nil,b.id
end
_G.UnitDebuff=function(unit,i,filter)
  if unit~="target" then return nil end
  local b=S.dots and S.dots[i]; if not b then return nil end
  return "D"..b.id,nil,nil,b.stack or 1,nil,b.dur or b.rem,NOW+b.rem,"player",nil,nil,b.id
end
_G.GetSpellCooldown=function(id) local c=S.cd and S.cd[id]; if c then return NOW-(c[2]-c[1]),c[2],1 end return 0,0,1 end
_G.GetSpellCharges=function(id) local c=S.charges and S.charges[id]; if c then return c[1],c[2],NOW-(c[4]-c[3]),c[4] end return nil end
_G.IsPlayerSpell=function(id) if S.unknown and S.unknown[id] then return false end return true end
_G.IsSpellKnown=function(id) return true end
_G.IsUsableSpell=function() return true,false end
_G.UnitCastingInfo=function() return nil end
_G.UnitChannelInfo=function() return nil end

EVH=nil
do local i=1 while true do local n,v=debug.getupvalue(ns.RegisterEvent,i) if not n then break end if n=="handlers" then EVH=v end i=i+1 end end
_G.COMBATLOG_OBJECT_REACTION_FRIENDLY=0x10
function FIRE(event,...)
  for i,h in ipairs((EVH and EVH[event]) or {}) do
    local ok,e=pcall(h,event,...)
    if not ok then OUT[#OUT+1]="  (handler "..i.." "..event..": "..tostring(e)..")" end
  end
end
st.GUID=st.GUID or "Player-1-00000001"

local ALLTAL={}
for k in pairs(ns.class.talents) do if type(k)=="string" then ALLTAL[#ALLTAL+1]=k end end
ARTKEYS=ARTKEYS or {}
GEARKEYS=GEARKEYS or {}

function SETSPEC(key,id,dispName)
  for k in pairs(st.spec) do st.spec[k]=nil end
  st.spec.id=id; st.spec.key=key; st.spec[key]=true
  pcall(ns.callHook,'specializationChanged')
  DISP=nil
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
  for k in pairs(ns.class.traits or {}) do if type(k)=="string" and rawget(st.artifact,k)==nil then rawset(st.artifact,k,{rank=0}) end end
  for _,a in pairs(st.artifact) do if type(a)=="table" and a.rank and not getmetatable(a) then setmetatable(a,ns.metatables.mt_default_trait or getmetatable(st.artifact.no_trait)) end end
  for _,k in ipairs(GEARKEYS) do rawset(st.set_bonus,k,0) end
  for k,v in pairs(cfg.gear or {}) do rawset(st.set_bonus,k,v) end
  for _,k in ipairs(GEARKEYS) do rawset(st.equipped,k,false) end
  for _,k in ipairs(cfg.equip or {}) do rawset(st.equipped,k,true); rawset(st.set_bonus,k,1) end
  st.combat = cfg.precombat and 0 or (NOW-30)
  st.false_start = 0
  rawset(st,"active_enemies",cfg.enemies or 1)
  rawset(st,"my_enemies",cfg.enemies or 1)
  st.target.time_to_die=cfg.ttd or 300
  for k in pairs(st.variable) do st.variable[k]=nil end
  ns.castsOn[1]=cfg.prev; ns.castsOn[2]=nil
  if cfg.post then cfg.post() end
  -- talents/gear are only known after post(): forecast resources again like the client would (0.3.2)
  if cfg.reforecast then pcall(ns.forecastResources) end
end

local function info()
  local t={}
  for _,r in ipairs(INFO_RES or {}) do local v=st[r] and st[r].current; t[#t+1]=r.."="..(v and string.format("%.1f",v) or "?") end
  return table.concat(t," ")
end

function RUN(name,cfg,expect)
  prep(cfg)
  local ok,e=pcall(st.reset,DISP)
  if not ok then log("FAIL "..name.." reset: "..tostring(e)) return end
  post(cfg)
  local ok2,a,w=pcall(Hekili.GetNextPrediction,Hekili,DISP,{})
  if not ok2 then log("FAIL "..name.." engine error: "..tostring(a)) return end
  if expect==nil then log("INFO "..name.." -> "..tostring(a).." @+"..string.format("%.2f",w or -1).."  ("..info()..")") return a end
  log(((a==expect) and "PASS " or "FAIL ")..name.." -> "..tostring(a).." (expected "..expect..") @+"..string.format("%.2f",w or -1).."  ["..info().."]")
  return a
end

function QUEUE(name,cfg,expect,n)
  prep(cfg)
  ns.UI.Displays[DISP]=ns.UI.Displays[DISP] or {}
  local UI=ns.UI.Displays[DISP]; UI.Recommendations=UI.Recommendations or {}
  local origReset=st.reset
  st.reset=function(...) local r={origReset(...)} post(cfg) return unpack(r) end
  n=n or 4
  Hekili.DB.profile.displays[DISP].numIcons=n
  local ok,e=pcall(Hekili.ProcessHooks,Hekili,DISP)
  st.reset=origReset
  if not ok then log("FAIL "..name.." ProcessHooks: "..tostring(e)) return end
  local got={}
  for i=1,n do local q=UI.Recommendations[i]; got[i]=q and (q.actionName or "?") or "-" end
  local gs=table.concat(got,", ")
  log(((expect==nil and "INFO ") or (gs==expect and "PASS ") or "FAIL ")..name..": "..gs..(expect and (" (expected "..expect..")") or ""))
end

function RESET(cfg) prep(cfg); local ok,e=pcall(st.reset,DISP); post(cfg); return ok,e end
