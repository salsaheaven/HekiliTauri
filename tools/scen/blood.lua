-- Blood Death Knight scenarios (HekiliTauri 0.3.5): SimC 7.3.5 list "standard"/"default" with the real engine.
-- Talents like the SimC T21 profile (3112033): Blooddrinker, Rapid Decomposition, Ossuary, Red Thirst.
INFO_RES={"runic_power","runes"}
Hekili.DB.profile.Artifact=true
SETSPEC("blood",250,"Blood Primary")
CHK("display Blood Primary found",DISP~=nil,DISP)
local RP=POW.runic_power
-- runes: cfg.runes = ready runes, the others recharge (cfg.runerem = remaining seconds, default 5 s each)
_G.GetRuneCooldown=function(i)
  local n=S.runes or 6
  if i<=n then return 0,10,true end
  local rem=(S.runerem and S.runerem[i-n]) or 5
  return NOW-(10-rem),10,false
end
local function P(r) return {[RP]=r} end
local MAX={[RP]=125}
local TAL={"blooddrinker","rapid_decomposition","ossuary","red_thirst","foul_bulwark","purgatory"}
local TAL_NORD={"blooddrinker","ossuary","red_thirst","foul_bulwark","purgatory"}
-- default: DRW, Vampiric Blood, racials on cooldown; DnD, Blooddrinker, Consumption on cooldown unless a test frees them
local function C(t)
  local c={[49028]={100,180},[55233]={60,90},[26297]={100,180},[20572]={100,120},[28730]={100,120},
           [43265]={10,15},[206931]={20,30},[205223]={30,45}}
  for k,v in pairs(t or {}) do if v==false then c[k]=nil else c[k]=v end end
  return c
end
local BB0={[50842]={0,2,5,7.5}}
local BB1={[50842]={1,2,5,7.5}}
local BB2={[50842]={2,2,0,7.5}}
local function BS(stack,rem) return {id=195181,stack=stack,rem=rem or 25,dur=30} end
local function base(t)
  local c={ptype=RP,pow=P(40),powmax=MAX,runes=6,talents=TAL,buffs={BS(8)},cd=C(),charges=BB0}
  for k,v in pairs(t) do c[k]=v end
  -- like the client: with 0 charges GetSpellCooldown returns the recharge
  local bb=c.charges and c.charges[50842]
  if bb and bb[1]==0 then c.cd[50842]={bb[3],bb[4]} end
  return c
end

RUN("L01 RP deficit < 10 -> death_strike",base{pow=P(118)},"death_strike")
RUN("L02 Rapid Decomposition, DnD ready -> death_and_decay",base{cd=C{[43265]=false}},"death_and_decay")
RUN("L03 Blooddrinker ready -> blooddrinker",base{cd=C{[206931]=false}},"blooddrinker")
RUN("L04 Bone Shield runs out in 2 s -> marrowrend",base{buffs={BS(8,2)}},"marrowrend")
RUN("L05 Blood Boil 2 charges -> blood_boil",base{charges=BB2},"blood_boil")
RUN("L06 Ossuary, Bone Shield 3 stacks -> marrowrend",base{buffs={BS(3)},charges=BB1},"marrowrend")
RUN("L07 Blood Shield up, 50 RP -> death_strike",base{pow=P(50),buffs={BS(8),{id=77535,rem=6,dur=10}}},"death_strike")
RUN("L08 Consumption ready (artifact) -> consumption",base{equip={"maw_of_the_damned"},cd=C{[205223]=false}},"consumption")
RUN("L09 Dancing Rune Weapon up -> heart_strike",base{buffs={BS(8),{id=81256,rem=6,dur=8}},charges=BB1},"heart_strike")
RUN("L10 Crimson Scourge (no Rapid Decomposition) -> death_and_decay",base{talents=TAL_NORD,buffs={BS(8),{id=81141,rem=10,dur=15}},cd=C{[43265]=false}},"death_and_decay")
RUN("L11 Blood Boil 1 charge, nothing else -> blood_boil",base{charges=BB1},"blood_boil")
RUN("L12 Bone Shield 8 -> heart_strike",base{},"heart_strike")
RUN("L13 DRW ready, DnD and Blooddrinker on cooldown -> dancing_rune_weapon",base{cd=C{[49028]=false}},"dancing_rune_weapon")
RUN("L14 Vampiric Blood ready -> vampiric_blood",base{cd=C{[55233]=false}},"vampiric_blood")

-- Mechanics
local st=ns.state
RESET(base{buffs={BS(5)}})
CHK("Ossuary: Death Strike costs 40 with 5 Bone Shield",st.action.death_strike.cost==40,st.action.death_strike.cost)
RESET(base{buffs={BS(4)}})
CHK("Ossuary: Death Strike costs 45 with 4 Bone Shield",st.action.death_strike.cost==45,st.action.death_strike.cost)
RESET(base{buffs={BS(2)}})
ns.class.abilities.marrowrend.handler()
CHK("Marrowrend: +3 Bone Shield",st.buff.bone_shield.stack==5,st.buff.bone_shield.stack)
RESET(base{buffs={BS(2),{id=81256,rem=6,dur=8}}})
ns.class.abilities.marrowrend.handler()
CHK("Marrowrend during DRW: +9 Bone Shield (max 10)",st.buff.bone_shield.stack==10,st.buff.bone_shield.stack)
RESET(base{pow=P(40),cd=C{[55233]={60,90}}})
local vb=st.cooldown.vampiric_blood.remains
st.spend(45,"runic_power")
CHK("Red Thirst: 45 RP spent -> Vampiric Blood 7.5 s sooner",math.abs((vb-st.cooldown.vampiric_blood.remains)-7.5)<0.05,vb-st.cooldown.vampiric_blood.remains)
RESET(base{pow=P(40),talents={"heartbreaker"},enemies=3})
local rp=st.runic_power.current
st.spend(1,"runes"); ns.class.abilities.heart_strike.handler()
CHK("Heart Strike: 10 + 5 + Heartbreaker 2x2 RP (3 enemies, no DnD)",st.runic_power.current-rp==19,st.runic_power.current-rp)
RESET(base{cd=C{[43265]=false}})
CHK("Blood: Death and Decay cooldown 15 s",ns.class.abilities.death_and_decay.cooldown==15 or st.action.death_and_decay.cooldown==15,st.action.death_and_decay.cooldown)
RESET(base{buffs={BS(8),{id=81141,rem=10,dur=15}},cd=C{[43265]=false}})
CHK("Crimson Scourge: Death and Decay costs no rune",st.action.death_and_decay.cost==0,st.action.death_and_decay.cost)
RESET(base{pow=P(80),buffs={BS(7)}})
ns.class.abilities.tombstone.handler()
CHK("Tombstone: 5 Bone Shield -> 30 RP, 2 left",st.runic_power.current==110 and st.buff.bone_shield.stack==2,st.runic_power.current.." "..st.buff.bone_shield.stack)

for _,l in ipairs(OUT) do print(l) end
