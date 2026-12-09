-- Beast Mastery scenarios (HekiliTauri 0.3.2): focus forecast with Aspect of the Wild / Dire Beast / Dire Frenzy.
-- Dire Beast build: Way of the Cobra, Dire Stable, no Dire Frenzy.
INFO_RES={"focus"}
SETSPEC("beast_mastery",253,"Beast Mastery Primary")
CHK("display Beast Mastery Primary found",DISP~=nil,DISP)
local F=2
local function P(f) return {[F]=f} end
local MAX={[F]=120}
local TDB={"way_of_the_cobra","dire_stable"}
local TDF={"way_of_the_cobra","dire_frenzy","dire_stable"}
local function cds(x) local t={[19574]={50,90},[193530]={80,120},[207068]={40,60},[26297]={100,180},[20572]={100,120}} for k,v in pairs(x or {}) do t[k]=v or nil end return t end
local KC4={[34026]={4,7.5}}
local function C(t) local c=cds({[34026]={4,7.5},[120679]={10,12},[217200]={10,12}}) for k,v in pairs(t or {}) do c[k]=v end return c end
local DB0={[120679]={0,2,10,12}}  -- Dire Beast: 0 charges, next in 10 s
local DF0={[217200]={0,2,10,12}}
local AOTW={id=193530,rem=8,dur=10}
local function DBB(rem) return {id=120694,rem=rem,dur=8} end
local function DFB(id,rem) return {id=id,rem=rem,dur=8} end

-- Reference: no extra focus -> pool for Kill Command (50 focus missing at 12/s = 4.2 s > KC 4 s)
RUN("B01 70 focus, KC in 4 s, nothing active -> pool (no cobra_shot now)",{ptype=F,pet=true,reforecast=true,pow=P(70),powmax=MAX,regen=12,talents=TDB,cd=C(),charges=DB0},"kill_command")
-- Aspect of the Wild: +10 focus/s -> time_to_max 2.3 s < 4 s -> Cobra Shot
RUN("B02 same, Aspect of the Wild active -> cobra_shot",{ptype=F,pet=true,reforecast=true,pow=P(70),powmax=MAX,regen=12,buffs={AOTW},talents=TDB,cd=C(),charges=DB0},"cobra_shot")
-- Two Dire Beasts (3 + 3 Dire Stable per 2 s each = +6 focus/s)
RUN("B03 same, two Dire Beasts active -> cobra_shot",{ptype=F,pet=true,reforecast=true,pow=P(70),powmax=MAX,regen=12,buffs={DBB(7),DBB(5)},talents=TDB,cd=C(),charges=DB0},"cobra_shot")
-- Dire Frenzy focus buffs (6 + 3 per 2 s each)
RUN("B04 Dire Frenzy build, two frenzy buffs -> cobra_shot",{ptype=F,pet=true,reforecast=true,pow=P(70),powmax=MAX,regen=12,buffs={DFB(246152,7),DFB(246851,5)},talents=TDF,cd=C(),charges=DF0},"cobra_shot")

-- Mechanics
local st=ns.state
RESET({ptype=F,pet=true,reforecast=true,pow=P(70),powmax=MAX,regen=12,buffs={AOTW},talents=TDB,cd=C(),charges=DB0})
CHK("AotW: focus.time_to_max < 3 s",st.focus.time_to_max<3,st.focus.time_to_max)
RESET({ptype=F,pet=true,reforecast=true,pow=P(70),powmax=MAX,regen=12,talents=TDB,cd=C(),charges=DB0})
CHK("no buffs: focus.time_to_max ~ 4.2 s",math.abs(st.focus.time_to_max-50/12)<0.3,st.focus.time_to_max)
RESET({ptype=F,pet=true,reforecast=true,pow=P(70),powmax=MAX,regen=12,buffs={DBB(7),DBB(5)},talents=TDB,cd=C(),charges=DB0})
CHK("two Dire Beasts: focus.time_to_max < 3.5 s",st.focus.time_to_max<3.5,st.focus.time_to_max)
RESET({ptype=F,pet=true,reforecast=true,pow=P(70),powmax=MAX,regen=12,talents=TDB,cd=C(),charges={[120679]={2,2,0,12}}})
ns.class.abilities.dire_beast.handler()
CHK("Dire Beast cast applies a focus buff",st.buff.dire_beast_1.up,st.buff.dire_beast_1.remains)
ns.class.abilities.aspect_of_the_wild.handler()
CHK("AotW predicted duration 10 s",math.abs(st.buff.aspect_of_the_wild.remains-10)<0.01,st.buff.aspect_of_the_wild.remains)

for _,l in ipairs(OUT) do print(l) end
