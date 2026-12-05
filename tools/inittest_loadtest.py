import os as _po  # HekiliTauri-Tools: Pfade relativ zum Repo (siehe docs/WERKZEUGE.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))
# Mock-load HekiliTauri in Lua 5.1 with stubbed WoW API, then run class module init.
import sys,re,lupa.lua51 as L
cls=sys.argv[1]  # e.g. DRUID
import os
H=os.environ.get("HROOT",HROOT_DEF+"")
lua=L.LuaRuntime(unpack_returned_tuples=True)
import os as _os
lua.globals().ADDONNAME=_os.path.basename(_os.environ.get('HROOT',HROOT_DEF+'').rstrip('/')) # ADDONNAME0
lua.execute(r'''
local dummy
local dmt = {}
dmt.__index=function(t,k) return dummy end
dmt.__call=function() return dummy end
dmt.__concat=function(a,b) return tostring(a)..tostring(b) end
dmt.__tostring=function() return "dummy" end
dummy=setmetatable({},dmt)
_G.__dummy=dummy
local stubnames={}
setmetatable(_G,{__index=function(t,k)
  if type(k)=="string" and (k:match("^SPELL_POWER_") or k:match("^NUM_") or k:match("^MAX_")) then return 3 end
  if type(k)=="string" and (k:match("^[A-Z][A-Za-z]+$") or k:match("^C_")) and k~="LibStub" and k~="Hekili" and k~="LIBSTUB_MAJOR" and k~=ADDONNAME and not k:match("^Hekili") then stubnames[k]=true return dummy end
  return nil end})
function __stubs() local r={} for k in pairs(stubnames) do r[#r+1]=k end table.sort(r) return table.concat(r," ") end
CLASS=nil
function UnitClass() return "Druid", CLASS end
function GetSpellInfo(id) if type(id)=="number" then return "Spell"..id, nil, "tex"..id else return id end end
function GetSpellTexture(id) return "tex"..tostring(id) end
function GetItemInfo(id) return "Item"..tostring(id) end
function GetAddOnMetadata() return "x" end
function UnitFactionGroup() return "Horde" end
function UnitRace() return "Tauren","Tauren" end
function UnitLevel() return 110 end
function GetTime() return 100 end
function GetNumClasses() return 12 end
function GetCurrentRegion() return 3 end
function GetRealmName() return "Evermoon" end
function UnitName() return "Tester","Evermoon" end
function GetNumSpecializationsForClassID() return 3 end
FOREIGN_SERVER_LABEL=" (*)"
function InterfaceOptions_AddCategory() end
SlashCmdList={} hash_SlashCmdList={}
function GetSpellBookItemInfo() return nil end
function GetNumSpellTabs() return 0 end
INTERACTIVE_SERVER_LABEL=" (#)"
LE_REALM_RELATION_COALESCED=2
CR_HASTE_SPELL=20 CR_MULTISTRIKE=12
function GetSpecializationInfoForClassID(c,i) return 260+i,"Spec"..i end
time=os.time
date=os.date
local cls={"WARRIOR","PALADIN","HUNTER","ROGUE","PRIEST","DEATHKNIGHT","SHAMAN","MAGE","WARLOCK","MONK","DRUID","DEMONHUNTER"}
function GetClassInfo(i) return cls[i], cls[i], i end
function UnitAttackSpeed() return 2.6, 2.6 end
function UnitHealth() return 1000 end
function UnitHealthMax() return 1000 end
function UnitPower() return 0 end
function UnitPowerMax() return 100 end
function GetHaste() return 10 end
function UnitSpellHaste() return 10 end
function GetMeleeHaste() return 10 end
function UnitRangedDamage() return 2.6 end
function GetCombatRatingBonus() return 0 end
function GetMasteryEffect() return 10 end
function GetCritChance() return 10 end
function GetNumSpecializations() return 4 end
function GetSpecializationInfoForClassID(c,i) return 100+i, "Spec"..i end
function GetSpecializationInfoByID(id) return id, "Spec", "", "", "DAMAGER", "DRUID" end
function UnitGUID() return "Player-1" end
function GetNumGroupMembers() return 0 end
function GetLocale() return "deDE" end
function GetBuildInfo() return "7.3.5","26365","","70300" end
function UnitExists() return false end
function GetSpellCharges() return nil end
function GetSpellCooldown() return 0,0 end
function IsUsableSpell() return true end
function GetInventoryItemID() return nil end
function GetTalentInfo() return nil end
function EJ_GetCurrentTier() return 1 end
function EJ_SelectTier() end
function EJ_GetNumTiers() return 0 end
function GetNetStats() return 0,0,50,50 end
function UnitPowerType() return 0,"MANA" end
function GetManaRegen() return 100,100 end
function GetPowerRegen() return 0,0 end
function GetSpellBonusDamage() return 1000 end
function UnitStat() return 1000,1000 end
function UnitAttackPower() return 1000,0,0 end
function UnitArmor() return 1000,1000 end
function GetMastery() return 10 end
function GetMasteryEffect() return 10 end
function GetVersatilityBonus() return 0 end
function GetCombatRating() return 0 end
function UnitLevel() return 110 end
function UnitCastingInfo() return nil end
function UnitChannelInfo() return nil end
function GetShapeshiftForm() return 0 end
function GetTotemInfo() return nil end
function UnitBuff() return nil end
function UnitDebuff() return nil end
function IsMounted() return false end
function UnitIsDead() return false end
function UnitCanAttack() return false end
function UnitInRange() return true end
function IsSpellInRange() return 1 end
function GetSpellCount() return 0 end
function GetItemCount() return 0 end
function GetItemCooldown() return 0,0 end
function GetInventoryItemCooldown() return 0,0 end
function UnitHealthMax() return 1000 end
function EJ_GetInstanceByIndex() return nil end
function EJ_GetEncounterInfoByIndex() return nil end
function IsPlayerSpell() return true end
function IsSpellKnown() return true end
function GetSpecialization() return 1 end
function GetSpecializationInfo() return 102,"Balance" end
string.trim=function(s) return (s:gsub("^%s+",""):gsub("%s+$","")) end
strtrim=string.trim
format=string.format
wipe=function(t) for k in pairs(t) do t[k]=nil end return t end
table.wipe=wipe
tinsert=table.insert tremove=table.remove
strsplit=function(d,s) local r={} for p in (s..d):gmatch("(.-)"..d:gsub("%p","%%%0")) do r[#r+1]=p end return unpack(r) end
bit={}
function bit.band(a,b) local r,m=0,1 for i=0,31 do local x,y=a%2,b%2 if x==1 and y==1 then r=r+m end a=(a-x)/2 b=(b-y)/2 m=m*2 end return r end
function bit.bor(a,b) local r,m=0,1 for i=0,31 do local x,y=a%2,b%2 if x==1 or y==1 then r=r+m end a=(a-x)/2 b=(b-y)/2 m=m*2 end return r end
function bit.bxor(a,b) local r,m=0,1 for i=0,31 do local x,y=a%2,b%2 if x~=y then r=r+m end a=(a-x)/2 b=(b-y)/2 m=m*2 end return r end
function bit.lshift(a,n) return (a*2^n)%4294967296 end
function bit.rshift(a,n) return math.floor((a%4294967296)/2^n) end
function bit.bnot(a) return 4294967295-(a%4294967296) end
strmatch=string.match strfind=string.find strsub=string.sub strlower=string.lower strupper=string.upper strlen=string.len gsub=string.gsub strrep=string.rep strbyte=string.byte strchar=string.char
floor=math.floor ceil=math.ceil min=math.min max=math.max abs=math.abs sort=table.sort tconcat=table.concat
geterrorhandler=function() return print end
hooksecurefunc=function() end
debugstack=function() return '' end
issecurevariable=function() return false end
securecall=pcall

''')
G=lua.globals()
G.CLASS=cls
toc=[l.strip() for l in open(H+("HekiliTauri.toc" if os.path.exists(H+"HekiliTauri.toc") else "Hekili.toc"),encoding='utf-8').read().splitlines() if l.strip() and not l.startswith("#")]
lua.execute("ns={}")
lua.globals().ADDONNAME=os.path.basename(H.rstrip("/"))
# Minimal LibStub/Ace: load LibStub + AceAddon really
LIBS=["Libs/LibStub/LibStub.lua","Libs/CallbackHandler-1.0/CallbackHandler-1.0.lua","Libs/AceAddon-3.0/AceAddon-3.0.lua","Libs/AceConsole-3.0/AceConsole-3.0.lua","Libs/AceSerializer-3.0/AceSerializer-3.0.lua","Libs/LibCompress/LibCompress.lua"]
if os.environ.get("REALLIBS"): LIBS=[l.replace(H,"") for l in open("/tmp/libs.txt").read().split("\n") if l]
for lib in LIBS:
    try: lua.execute(open(H+lib,encoding='utf-8',errors='replace').read())
    except Exception as e: print("libfail",lib,str(e)[:100])
lua.execute("""for _,n in ipairs({"SpellRange-1.0","LibArtifactData-1.0","LibNameplateRegistry-1.0","LibRangeCheck-2.0","LibDualSpec-1.0","AceDB-3.0","AceConfig-3.0","AceConfigDialog-3.0","AceGUI-3.0","LibDataBroker-1.1","LibDBIcon-1.0","AceGUI-3.0-SharedMediaWidgets","LibSharedMedia-3.0","LibItemBuffs-1.0","AceConfigCmd-3.0","AceConfigRegistry-3.0","AceTimer-3.0","AceEvent-3.0","AceHook-3.0","AceBucket-3.0","AceComm-3.0","AceLocale-3.0","LibUIDropDownMenu","Masque","AceDBOptions-3.0","AceTab-3.0"}) do local l=LibStub:NewLibrary(n,1) if l then setmetatable(l,{__index=function() return __dummy end}) end end""")
errs=0
for f in toc:
    if not f.endswith(".lua"): continue
    path=H+f.replace("\\","/")
    if f in ("Options.lua","UI.lua","Core.lua"): pass
    code=open(path,encoding='utf-8',errors='replace').read()
    fn=lua.eval("function(code,name) local f,e=loadstring(code,name) if not f then return e end local ok,err=pcall(f,ADDONNAME,ns) if not ok then return 'RUNERR '..tostring(err) end return nil end")
    r=fn(code,f); print("loaded",f, lua.eval("ns.metatables ~= nil"))
    if r: errs+=1; print("LOAD",f,str(r)[:300])
lua.execute("Hekili.Print=function() end")
lua.execute("Hekili.DB={profile={toggles={},blacklist={},displays={},actionLists={},clashes={},trinkets={}}}")
init=lua.eval("function() if not ns.initializeClassModule then return 'no init' end local ok,e=pcall(ns.initializeClassModule) if not ok then return tostring(e) end return 'INIT OK' end")
print("init:",init())
# count abilities
print(lua.eval("(function() local n=0 for k,v in pairs(ns.class.abilities) do if type(k)=='string' then n=n+1 end end return n end)()"))
if len(sys.argv)>2:
    lua.execute(open(sys.argv[2]).read())

if len(sys.argv)>3 and sys.argv[3]=="export":
    lua.execute(open(TOOLS+"/export.lua").read())
    E=lua.globals().__EXPORT
    import json
    json.dump({k:(E[k].split(",") if E[k] else []) for k in ["abilities","auras","talents","traits","gear","resources","settings"]},open(os.environ.get("KEYOUT",f"/tmp/keys_{cls}.json"),"w"))
    print("exported")
