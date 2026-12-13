-- Frost Death Knight scenarios (HekiliTauri 0.3.6): final SimC 7.3.5 Frost list with the real engine, plus mechanics.
INFO_RES={"runic_power","runes"}
Hekili.DB.profile.Artifact=true
SETSPEC("frost",251,"Frost Primary")
CHK("display Frost Primary found",DISP~=nil,DISP)
local RP=POW.runic_power
_G.GetRuneCooldown=function(i)
  local n=S.runes or 6
  if i<=n then return 0,10,true end
  local rem=(S.runerem and S.runerem[i-n]) or 5
  return NOW-(10-rem),10,false
end
local function P(r) return {[RP]=r} end
local MAX={[RP]=100}
-- Pillar, ERW, Obliteration, BoS, HRW, Horn, RW, Glacial, racials on cooldown unless a test frees them
local function C(t)
  local c={[51271]={40,60},[47568]={100,180},[207256]={60,90},[152279]={60,120},[207127]={100,180},[57330]={30,45},
           [196770]={10,20},[194913]={10,15},[26297]={100,180},[20572]={100,120},[28730]={100,120},[190778]={200,300}}
  for k,v in pairs(t or {}) do if v==false then c[k]=nil else c[k]=v end end
  return c
end
local function base(t)
  local c={ptype=RP,pow=P(30),powmax=MAX,runes=4,talents={"icy_talons"},buffs={{id=194879,rem=5,stack=3,dur=6}},cd=C()}
  for k,v in pairs(t) do c[k]=v end
  if c.charges==nil then
    -- ERW/HRW have charges: 0 charges while on cooldown
    c.charges={[47568]={0,1,(c.cd[47568] or {0,180})[1],180},[207127]={0,1,(c.cd[207127] or {0,180})[1],180}}
    if not c.cd[47568] then c.charges[47568]={1,1,0,180} end
    if not c.cd[207127] then c.charges[207127]={1,1,0,180} end
  end
  return c
end
local IT=function(rem) return {id=194879,rem=rem,stack=3,dur=6} end

RUN("F01 Icy Talons runs out -> frost_strike",base{pow=P(40),buffs={IT(1)}},"frost_strike")
RUN("F02 RP deficit < 10 -> frost_strike",base{pow=P(95)},"frost_strike")
RUN("F03 Rime -> howling_blast",base{buffs={IT(5),{id=59052,rem=10,dur=15}}},"howling_blast")
RUN("F04 runes 5+ soon -> obliterate",base{runes=5,runerem={0.5}},"obliterate")
RUN("F05 Killing Machine -> obliterate",base{runes=2,buffs={IT(5),{id=51124,rem=8,dur=10}}},"obliterate")
RUN("F06 Gathering Storm, Remorseless Winter ready -> remorseless_winter",base{talents={"icy_talons","gathering_storm"},cd=C{[196770]=false}},"remorseless_winter")
RUN("F07 RP 85 (deficit < 20) -> frost_strike",base{pow=P(85),runes=2},"frost_strike")
RUN("F08 Obliteration up, Killing Machine -> obliterate",base{talents={"icy_talons","obliteration"},runes=2,buffs={IT(5),{id=207256,rem=8,dur=10},{id=51124,rem=8,dur=10}}},"obliterate")
RUN("F09 Obliteration up, no KM/Rime -> frost_strike",base{talents={"icy_talons","obliteration"},pow=P(50),runes=2,buffs={IT(5),{id=207256,rem=8,dur=10}}},"frost_strike")
RUN("F10 Hungering Rune Weapon talent, Pillar ready -> pillar_of_frost",base{talents={"icy_talons","hungering_rune_weapon"},cd=C{[51271]=false}},"pillar_of_frost")
RUN("F11 BoS in 10 s, Rime and runes soon -> howling_blast (bos pooling)",base{talents={"icy_talons","breath_of_sindragosa"},runes=3,runerem={1},cd=C{[152279]={10,120}},buffs={IT(5),{id=59052,rem=10,dur=15}}},"howling_blast")
RUN("F12 Pillar up, BoS ready, 80 RP -> breath_of_sindragosa",base{talents={"icy_talons","breath_of_sindragosa"},pow=P(80),cd=C{[152279]=false},buffs={IT(5),{id=51271,rem=15,dur=20}}},"breath_of_sindragosa")

local st=ns.state
RESET(base{talents={"obliteration"}})
ns.class.abilities.obliteration.handler()
CHK("Obliteration lasts 10 s",math.abs(st.buff.obliteration.remains-10)<0.01,st.buff.obliteration.remains)
CHK("Obliterate costs 1 rune during Obliteration",st.action.obliterate.cost==1,st.action.obliterate.cost)
RESET(base{talents={"gathering_storm"},buffs={IT(5),{id=196770,rem=6,dur=8},{id=211805,rem=6,stack=9,dur=8}}})
st.spend(2,"runes")
CHK("Gathering Storm caps at 10 stacks",st.buff.gathering_storm.stack==10,st.buff.gathering_storm.stack)
CHK("Gathering Storm: Remorseless Winter +0.5 s per rune",math.abs(st.buff.remorseless_winter.remains-7)<0.01,st.buff.remorseless_winter.remains)
CHK("Empower Rune Weapon is off the GCD",ns.class.abilities.empower_rune_weapon.gcdType=="off",ns.class.abilities.empower_rune_weapon.gcdType)
CHK("Razorice lasts 20 s",ns.class.auras.razorice.duration==20,ns.class.auras.razorice.duration)
-- HRW: 5 RP every 1.5 s from application. Cast 1 s ago -> ticks in 0.5 s and 2 s -> 10 RP within 2.6 s
-- (the old 1 s phase put the ticks at 1.5 s and 3 s -> only 5 RP)
RESET(base{talents={"hungering_rune_weapon"},pow=P(20),reforecast=true,buffs={IT(5),{id=207127,rem=11,dur=12}}})
local r0=st.runic_power.current
st.advance(2.6)
CHK("Hungering Rune Weapon: 2 RP ticks in 2.6 s after a cast 1 s ago",math.abs(st.runic_power.current-r0-10)<0.01,st.runic_power.current-r0)

-- the class reset hook must survive (0.3.5 overwrote it by accident): RP has no passive regen, pets are tracked
RESET(base{regen=10})
CHK("reset hook: runic_power.regen = 0",st.runic_power.regen==0,st.runic_power.regen)
SETSPEC("unholy",252,"Unholy Primary")
RESET(base{pet=true})
CHK("reset hook: ghoul tracked for Unholy",st.pet.ghoul.up==true,tostring(st.pet.ghoul.up))
SETSPEC("frost",251,"Frost Primary")

for _,l in ipairs(OUT) do print(l) end
