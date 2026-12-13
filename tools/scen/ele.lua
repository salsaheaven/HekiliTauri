-- Elemental scenarios (HekiliTauri 0.3.3): Stormkeeper charges and Icefury Frost Shocks must not expire.
-- Icefury build (Totem Mastery, Elemental Blast, Icefury), Fist of Ra-den equipped.
INFO_RES={"maelstrom"}
_G.SPELL_POWER_MAELSTROM=11
for k in pairs(ns.class.resources) do if k=="maelstrom" then ns.class.resources[k]=11 end end
SETSPEC("elemental",262,"Elemental Primary")
CHK("display Elemental Primary found",DISP~=nil,DISP)
local st=ns.state
local M=11
local function P(m) return {[0]=1000000,[M]=m} end
local MAX={[0]=1000000,[M]=125}
local T={"totem_mastery","elemental_blast","icefury"}
local EQ={"fist_of_raden"}
local RT={id=202192,rem=100,dur=120}
local FS={id=188389,rem=20,dur=24}
local function cds(x) local t={[198067]={100,300},[205495]={50,60},[210714]={20,30},[117014]={0,12},[51505]={5,8}} for k,v in pairs(x or {}) do t[k]=v or nil end return t end
local function SK(n,rem) return {id=205495,rem=rem,dur=15,stack=n} end
local function IF(n,rem) return {id=210714,rem=rem,dur=15,stack=n} end
local function base(x) local c={ptype=0,pow=P(30),powmax=MAX,talents=T,equip=EQ,reforecast=true,dots={FS},cd=cds(),buffs={RT}} for k,v in pairs(x) do c[k]=v end return c end

-- 3 SK + 2 FS = 5 instant GCDs in 9 s: an Elemental Blast first (before: recommended) would leave no room for reaction time
QUEUE("E01 SK 3 / IF 2, both 9 s, EB ready -> spend all instants first",base{buffs={RT,SK(3,9),IF(2,9)}},"lightning_bolt, lightning_bolt, lightning_bolt, frost_shock, frost_shock",5)
-- Icefury expires first -> Frost Shocks first (earliest deadline)
QUEUE("E02 IF 2 @5 s before SK 3 @12 s -> frost shocks first",base{buffs={RT,SK(3,12),IF(2,5)}},"frost_shock, frost_shock",2)
-- Plenty of time: no forced spending, normal SimC priority
RESET(base{buffs={RT,SK(3,15),IF(4,15)},cd=cds({[117014]={8,12}})})
CHK("E03 SK 3 / IF 4 at 15 s: no forced spending yet",not st.ele_sk_dump and not st.ele_if_dump)
RESET(base{buffs={RT,SK(1,3.5)}})
CHK("E04 SK 1 @3.5 s -> spend now",st.ele_sk_dump==true)
RESET(base{buffs={RT,SK(3,6.5)}})
CHK("E05 SK 3 @6.5 s -> spend now (3 x (GCD + 0.25) + one cast > 6.5 s)",st.ele_sk_dump==true)
RESET(base{talents={"totem_mastery","elemental_blast","lightning_rod"},buffs={RT,IF(2,2)}})
CHK("E06 Icefury buff without the talent is ignored",st.ele_if_dump==false)
RESET(base{buffs={RT}})
CHK("E07 no buffs -> nothing to spend",not st.ele_sk_dump and not st.ele_if_dump)
-- Lightning Rod build uses the same Stormkeeper rule (list "single lr", line 2)
RESET(base{talents={"totem_mastery","elemental_blast","lightning_rod"},buffs={RT,SK(2,4)}})
CHK("E08 Lightning Rod build, SK 2 @4 s -> spend now",st.ele_sk_dump==true)


-- HekiliTauri 0.3.7: without Swelling Maelstrom (max 100) and without T21 (Earthen Strength) nothing spent Maelstrom at
-- exactly 2 targets (Earthquake line needed 104, Earth Shock needs 1 target) -> Maelstrom capped in dungeons.
local MAX100={[0]=1000000,[M]=100}
local function noburst(x) local c=base(x) c.cd=cds({[117014]={8,12},[51505]={5,8},[210714]={20,30}}) c.powmax=MAX100 return c end
RUN("E10 max 100, 2 targets, 85 Maelstrom -> earthquake",noburst{enemies=2,pow=P(85)},"earthquake")
RUN("E11 max 100, 2 targets, 70 Maelstrom -> no earthquake yet",noburst{enemies=2,pow=P(70)},"chain_lightning")
-- stale artifact data (Swelling Maelstrom reported, real max 100): Earth Shock must still come at 92+
-- (the artifact data is set before the reset, like ARTIFACT_UPDATE in the game)
local function staleTrait() rawset(st.artifact,"swelling_maelstrom",setmetatable({rank=1},getmetatable(st.artifact.no_trait))) end
staleTrait()
RUN("E12 max 100, trait reported but missing, 1 target, 94 Maelstrom -> earth_shock",noburst{pow=P(94)},"earth_shock")
RESET(base{powmax=MAX})
CHK("E13 max 125 -> Swelling Maelstrom on",st.artifact.swelling_maelstrom.enabled==true)
staleTrait()
RESET(noburst{})
CHK("E14 max 100 -> Swelling Maelstrom off",st.artifact.swelling_maelstrom.enabled==false)

for _,l in ipairs(OUT) do print(l) end
