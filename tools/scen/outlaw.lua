-- Outlaw scenarios (SimC T21 talents 3310022: Quick Draw, Hit and Run, Deeper Stratagem, Alacrity, Marked for Death)
INFO_RES={"energy","combo_points"}
SETSPEC("outlaw",260,"Outlaw Primary")
CHK("display Outlaw Primary found",DISP~=nil,DISP)
local T={"quick_draw","hit_and_run","deeper_stratagem","alacrity","marked_for_death"}
local function P(e,cp) return {[3]=e,[4]=cp} end
local MAX={[3]=100,[4]=6}
local function cds(x) local t={[20572]={100,120},[26297]={100,180},[25046]={100,120},[255647]={100,150},[1856]={100,120},[58984]={100,120},[137619]={50,60},[13750]={100,180}} for k,v in pairs(x or {}) do t[k]=v or nil end return t end
local function rtb(...) local t={} for _,id in ipairs({...}) do t[#t+1]={id=id,rem=20,dur=36} end return t end
local BS,TB,GM,JR,LD,OPP=193356,193359,193358,199603,240837,195627

RUN("O01 AR ready, energy 80 -> adrenaline_rush",{pow=P(80,0),powmax=MAX,regen=10,cd=cds({[13750]=false}),talents=T},"adrenaline_rush")
RUN("O02 0 CP, no RtB -> saber_slash",{pow=P(80,0),powmax=MAX,regen=10,cd=cds(),talents=T},"saber_slash")
RUN("O03 5 CP, no RtB -> roll_the_bones",{pow=P(80,5),powmax=MAX,regen=10,cd=cds(),talents=T},"roll_the_bones")
RUN("O04 5 CP, RtB 20 s -> run_through",{pow=P(80,5),powmax=MAX,regen=10,buffs=rtb(BS),cd=cds(),talents=T},"run_through")
local b5=rtb(BS); b5[#b5+1]={id=OPP,rem=8,dur=10}
RUN("O05 Opportunity, 2 CP, energy 50 -> pistol_shot",{pow=P(50,2),powmax=MAX,regen=10,buffs=b5,cd=cds(),talents=T},"pistol_shot")
RUN("O06 Opportunity but energy almost capped -> saber_slash",{pow=P(95,2),powmax=MAX,regen=10,buffs=b5,cd=cds(),talents=T},"saber_slash")
RUN("O07 2 targets, Blade Flurry off -> blade_flurry",{pow=P(80,2),powmax=MAX,regen=10,buffs=rtb(BS),cd=cds(),talents=T,enemies=2},"blade_flurry")
local b8=rtb(BS); b8[#b8+1]={id=13877,rem=3600}
RUN("O08 1 target, Blade Flurry on -> blade_flurry (cancel)",{pow=P(80,2),powmax=MAX,regen=10,buffs=b8,cd=cds(),talents=T},"blade_flurry")
local b9=rtb(GM); b9[#b9+1]={id=LD,rem=30,dur=45}
RUN("O09 Loaded Dice, 1 RtB buff, 5 CP -> roll_the_bones (reroll)",{pow=P(80,5),powmax=MAX,regen=10,buffs=b9,cd=cds(),talents=T},"roll_the_bones")
local b10=rtb(TB,BS); b10[#b10+1]={id=LD,rem=30,dur=45}
RUN("O10 Loaded Dice, True Bearing + Broadsides, 5 CP -> run_through",{pow=P(80,5),powmax=MAX,regen=10,buffs=b10,cd=cds(),talents=T},"run_through")
local b11=rtb(BS); b11[#b11+1]={id=1784,rem=3600}
RUN("O11 stealthed, 0 CP, energy 80 -> ambush",{pow=P(80,0),powmax=MAX,regen=10,buffs=b11,cd=cds(),talents=T},"ambush")
RUN("O12 2 CP, Broadsides: Saber Slash builds",{pow=P(80,2),powmax=MAX,regen=10,buffs=rtb(BS),cd=cds(),talents=T},"saber_slash")

-- Mechanics
local st=ns.state
local b13=rtb(BS); b13[#b13+1]={id=13750,rem=15,dur=20}
RESET({pow=P(80,2),powmax=MAX,regen=10,buffs=b13,cd=cds(),talents=T})
CHK("GCD 0.8 s under Adrenaline Rush",math.abs(st.gcd-0.8)<1e-9,st.gcd)
RESET({pow=P(80,2),powmax=MAX,regen=10,buffs=rtb(BS),cd=cds(),talents=T})
CHK("GCD 1.0 s without Adrenaline Rush",math.abs(st.gcd-1.0)<1e-9,st.gcd)
CHK("rtb_buffs = 1",st.rtb_buffs==1,st.rtb_buffs)
CHK("Roll the Bones pseudo aura 20 s",math.abs(st.buff.roll_the_bones.remains-20)<0.01,st.buff.roll_the_bones.remains)
-- Restless Blades: 5 CP Run Through = −2.5 s, with True Bearing −7.5 s
RESET({pow=P(80,5),powmax=MAX,regen=10,buffs=rtb(BS),cd=cds({[13750]={100,180}}),talents=T})
local before=st.cooldown.adrenaline_rush.remains
ns.class.abilities.run_through.handler()
CHK("Restless Blades: AR −2.5 s after 5 CP",math.abs((before-st.cooldown.adrenaline_rush.remains)-2.5)<0.01,before-st.cooldown.adrenaline_rush.remains)
RESET({pow=P(80,5),powmax=MAX,regen=10,buffs=rtb(TB),cd=cds({[13750]={100,180}}),talents=T})
before=st.cooldown.adrenaline_rush.remains
ns.class.abilities.run_through.handler()
CHK("True Bearing: AR −7.5 s after 5 CP",math.abs((before-st.cooldown.adrenaline_rush.remains)-7.5)<0.01,before-st.cooldown.adrenaline_rush.remains)
-- Broadsides: +1 CP on Saber Slash
RESET({pow=P(80,1),powmax=MAX,regen=10,buffs=rtb(BS),cd=cds(),talents=T})
ns.class.abilities.saber_slash.handler()
CHK("Broadsides: Saber Slash 1 -> 3 CP",st.combo_points.current==3,st.combo_points.current)
-- Opportunity: Pistol Shot free, Quick Draw +1
RESET({pow=P(80,1),powmax=MAX,regen=10,buffs=b5,cd=cds(),talents=T})
CHK("Opportunity: Pistol Shot costs 0",ns.class.abilities.pistol_shot.spend==0,ns.class.abilities.pistol_shot.spend)
ns.class.abilities.pistol_shot.handler()
CHK("Pistol Shot with Quick Draw + Broadsides: 1 -> 4 CP",st.combo_points.current==4,st.combo_points.current)
-- Roll the Bones duration (5 CP = 36 s)
RESET({pow=P(80,5),powmax=MAX,regen=10,cd=cds(),talents=T})
ns.class.abilities.roll_the_bones.handler()
CHK("Roll the Bones 5 CP = 36 s",math.abs(st.buff.roll_the_bones.remains-36)<0.01,st.buff.roll_the_bones.remains)

QUEUE("Q1 4 CP, RtB 20 s (4th icon beyond the 5 s energy forecast)",{pow=P(100,4),powmax=MAX,regen=10,buffs=rtb(BS),cd=cds(),talents=T},"saber_slash, run_through, saber_slash, ?")
print(table.concat(OUT,"\n"))
