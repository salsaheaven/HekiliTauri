-- Assassination scenarios (SimC T21 talents 1130111: Master Poisoner, Nightstalker, Vigor, Thuggee, Toxic Blade, Venom Rush)
INFO_RES={"energy","combo_points"}
SETSPEC("assassination",259,"Assassination Primary")
CHK("display Assassination Primary found",DISP~=nil,DISP)
local T={"master_poisoner","nightstalker","vigor","thuggee","toxic_blade","venom_rush"}
local TX={"elaborate_planning","nightstalker","deeper_stratagem","thuggee","exsanguinate","venom_rush"}
local function P(e,cp) return {[3]=e,[4]=cp} end
local MAX={[3]=150,[4]=5}
local MAXDS={[3]=100,[4]=6}
-- racials and potion on cooldown so they do not interfere
local function cds(x) local t={[20572]={100,120},[26297]={100,180},[25046]={100,120},[255647]={100,150},[1856]={100,120}} for k,v in pairs(x or {}) do t[k]=v or nil end return t end
local DP={id=2818,rem=10,dur=12}
local function dots(...) local t={DP} for _,d in ipairs({...}) do t[#t+1]=d end return t end
local RUP={id=1943,rem=20,dur=24}
local GAR={id=703,rem=15,dur=18}
local VEN={id=79140,rem=15,dur=20}
local EQ={"the_kingslayers"}
local function boss() ns.state.boss=true end

RUN("A01 opener: Vendetta ready -> vendetta",{pow=P(140,0),powmax=MAX,regen=10,dots=dots(),cd=cds(),talents=T,equip=EQ},"vendetta")
RUN("A02 no Garrote -> garrote",{pow=P(140,0),powmax=MAX,regen=10,dots=dots(),cd=cds({[79140]={100,120}}),talents=T,equip=EQ},"garrote")
RUN("A03 Garrote up, 2 CP, no Rupture -> mutilate",{pow=P(140,2),powmax=MAX,regen=10,dots=dots(GAR),cd=cds({[79140]={100,120},[703]={10,15}}),talents=T,equip=EQ},"mutilate")
RUN("A04 4 CP, no Rupture -> rupture",{pow=P(140,4),powmax=MAX,regen=10,dots=dots(GAR),cd=cds({[79140]={100,120},[703]={10,15}}),talents=T,equip=EQ},"rupture")
RUN("A05 5 CP, Vendetta up -> envenom",{pow=P(140,5),powmax=MAX,regen=10,dots=dots(GAR,RUP,VEN),cd=cds({[79140]={100,120},[703]={10,15},[245388]={10,25},[192759]={20,45}}),talents=T,equip=EQ},"envenom")
RUN("A06 3 CP, Rupture 20 s, Vendetta cd 30 -> toxic_blade",{pow=P(140,3),powmax=MAX,regen=10,dots=dots(GAR,RUP),cd=cds({[79140]={30,120},[703]={10,15}}),talents=T,equip=EQ},"toxic_blade")
RUN("A07 Toxic Blade on cd, 2 CP -> kingsbane",{pow=P(140,2),powmax=MAX,regen=10,dots=dots(GAR,RUP),cd=cds({[79140]={30,120},[703]={10,15},[245388]={10,25}}),talents=T,equip=EQ},"kingsbane")
RUN("A08 3 targets, 5 CP, no Envenom buff -> envenom",{pow=P(140,5),powmax=MAX,regen=10,dots=dots(GAR,RUP),cd=cds({[79140]={30,120},[703]={10,15},[245388]={10,25},[192759]={20,45}}),talents=T,equip=EQ,enemies=3},"envenom")
RUN("A09 3 targets, 2 CP -> fan_of_knives",{pow=P(140,2),powmax=MAX,regen=10,dots=dots(GAR,RUP),cd=cds({[79140]={30,120},[703]={10,15},[245388]={10,25},[192759]={20,45}}),talents=T,equip=EQ,enemies=3},"fan_of_knives")
RUN("A10 Nightstalker: 5 CP, Vendetta up, Vanish ready (boss) -> vanish",{pow=P(140,5),powmax=MAX,regen=10,dots=dots(GAR,RUP,VEN),cd=cds({[1856]=false,[79140]={100,120},[703]={10,15},[245388]={10,25},[192759]={20,45}}),talents=T,equip=EQ,post=boss},"vanish")
RUN("A11 stealthed, 5 CP, Rupture fresh -> envenom",{pow=P(140,5),powmax=MAX,regen=10,buffs={{id=11327,rem=2.5,dur=3},{id=1784,rem=3600}},dots=dots(GAR,RUP,VEN),cd=cds({[79140]={100,120},[703]={10,15},[245388]={10,25},[192759]={20,45}}),talents=T,equip=EQ},"envenom")
RUN("A12 stealthed, 5 CP, Rupture 4 s -> rupture",{pow=P(140,5),powmax=MAX,regen=10,buffs={{id=11327,rem=2.5,dur=3},{id=1784,rem=3600}},dots=dots(GAR,{id=1943,rem=4,dur=24},VEN),cd=cds({[79140]={100,120},[703]={10,15},[245388]={10,25},[192759]={20,45}}),talents=T,equip=EQ},"rupture")

-- Snapshot (pmultiplier) via combat log: Rupture applied from stealth with Nightstalker = 1.5
local me=ns.state.GUID
local tg="Creature-0-1-1-1-1-1"
_G.UnitBuff_backup=_G.UnitBuff
S={buffs={{id=1784,rem=3600}}}
local ub=_G.UnitBuff
_G.UnitBuff=function(u,i,...) if u=="player" and type(i)=="string" and i==ns.class.auras.stealth.name then return i end return ub(u,i,...) end
ns.state.talent.nightstalker={enabled=true,i_enabled=1}
FIRE("COMBAT_LOG_EVENT_UNFILTERED",0,"SPELL_AURA_APPLIED",false,me,"Me",0,0,tg,"Mob",0,0,1943,"Rupture",1)
_G.UnitBuff=ub
local cfg13={pow=P(140,5),powmax=MAX,regen=10,dots=dots(GAR,{id=1943,rem=6,dur=24},VEN),cd=cds({[79140]={100,120},[703]={10,15},[245388]={10,25},[192759]={20,45}}),talents=T,equip=EQ}
RESET(cfg13)
CHK("Rupture pmultiplier from combat log = 1.5",ns.state.debuff.rupture.pmultiplier==1.5,ns.state.debuff.rupture.pmultiplier)
RUN("A13 Rupture refreshable but snapshotted (1.5) -> envenom",cfg13,"envenom")
FIRE("COMBAT_LOG_EVENT_UNFILTERED",0,"SPELL_AURA_REMOVED",false,me,"Me",0,0,tg,"Mob",0,0,1943,"Rupture",1)
RUN("A14 same without snapshot -> rupture",cfg13,"rupture")

-- Exsanguinate build
local cdx=cds({[79140]={100,120},[703]={10,15}})
RUN("X01 Exsanguinate: Rupture just refreshed with pandemic (33 s) -> exsanguinate",{pow=P(100,0),powmax=MAXDS,regen=10,dots=dots({id=703,rem=15,dur=18},{id=1943,rem=33,dur=36}),cd=cdx,talents=TX,equip=EQ,prev="rupture"},"exsanguinate")
FIRE("COMBAT_LOG_EVENT_UNFILTERED",0,"SPELL_CAST_SUCCESS",false,me,"Me",0,0,tg,"Mob",0,0,200806,"Exsanguinate",1)
local cfgx={pow=P(100,6),powmax=MAXDS,regen=10,dots=dots({id=703,rem=5,dur=18},{id=1943,rem=6,dur=28}),cd=cds({[79140]={100,120},[703]={10,15},[200806]={40,45}}),talents=TX,equip=EQ}
RESET(cfgx)
CHK("Rupture marked exsanguinated",ns.state.debuff.rupture.exsanguinated==true,tostring(ns.state.debuff.rupture.exsanguinated))
RUN("X02 exsanguinated Rupture 6 s (> 2 ticks) is not refreshed -> envenom",cfgx,"envenom")

-- Prediction over 4 icons
QUEUE("Q1 3 CP, Vendetta up, cds busy",{pow=P(150,3),powmax=MAX,regen=10,dots=dots(GAR,RUP,VEN),cd=cds({[79140]={100,120},[703]={10,15},[245388]={10,25},[192759]={20,45}}),talents=T,equip=EQ},"mutilate, envenom, mutilate, mutilate")

-- Mechanics
RESET({pow=P(100,3),powmax=MAX,regen=10,dots=dots(GAR),talents=T,equip=EQ})
local st=ns.state
st.applyBuff("stealth",3600)
CHK("Shadow Focus off: Mutilate costs 55",ns.class.abilities.mutilate.spend==55,ns.class.abilities.mutilate.spend)
print(table.concat(OUT,"\n"))
