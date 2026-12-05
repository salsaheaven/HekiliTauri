-- Mage scenarios (SimC T21 talents: Arcane 1022021, Fire 2023031, Frost 2033021)
INFO_RES={"mana","arcane_charges"}
local MAXM=1100000
local function P(pct,ac) return {[0]=MAXM*pct/100,[16]=ac or 0} end
local MAX={[0]=MAXM,[16]=4}
local function cds(x) local t={[20572]={100,120},[26297]={100,180},[25046]={100,120},[255647]={100,150},[55342]={100,120}} for k,v in pairs(x or {}) do t[k]=v or nil end return t end

-- ============================ Frost
SETSPEC("frost",64,"Frost Primary")
CHK("display Frost Primary found",DISP~=nil,DISP)
local TF={"lonely_winter","incanters_flow","splitting_ice","unstable_magic","thermal_void"}
local EF={"ebonchill"}
local cf=function(x) local t=cds({[12472]={100,180},[214634]={30,45},[84714]={40,60}}) for k,v in pairs(x or {}) do t[k]=v or nil end return t end
RUN("F01 precombat -> frostbolt",{ptype=0,pow=P(100),powmax=MAX,talents=TF,equip=EF,precombat=true,cd=cf()},"frostbolt")
RUN("F02 Fingers of Frost -> ice_lance",{ptype=0,pow=P(100),powmax=MAX,buffs={{id=44544,rem=10,stack=1}},talents=TF,equip=EF,cd=cf()},"ice_lance")
RUN("F03 Brain Freeze after Frostbolt -> flurry",{ptype=0,pow=P(100),powmax=MAX,buffs={{id=190446,rem=10}},talents=TF,equip=EF,cd=cf(),prev="frostbolt"},"flurry")
RUN("F04 after Flurry, no Fingers -> ice_lance",{ptype=0,pow=P(100),powmax=MAX,talents=TF,equip=EF,cd=cf(),prev="flurry"},"ice_lance")
RUN("F05 Ebonbolt ready -> ebonbolt",{ptype=0,pow=P(100),powmax=MAX,talents=TF,equip=EF,cd=cf({[214634]=false})},"ebonbolt")
RUN("F06 Ebonbolt cd, Frozen Orb ready -> frozen_orb",{ptype=0,pow=P(100),powmax=MAX,talents=TF,equip=EF,cd=cf({[84714]=false})},"frozen_orb")
RUN("F07 everything on cd -> frostbolt",{ptype=0,pow=P(100),powmax=MAX,talents=TF,equip=EF,cd=cf()},"frostbolt")
RUN("F08 3 targets, Orb cd -> blizzard",{ptype=0,pow=P(100),powmax=MAX,talents=TF,equip=EF,cd=cf(),enemies=3},"blizzard")
RUN("F09 Icy Veins ready -> icy_veins",{ptype=0,pow=P(100),powmax=MAX,talents=TF,equip=EF,cd=cf({[12472]=false})},"icy_veins")
local st=ns.state
RESET({ptype=0,pow=P(100),powmax=MAX,talents=TF,equip=EF,cd=cf()})
ns.class.abilities.frostbolt.handler(); ns.class.abilities.frostbolt.handler()
CHK("Frostbolt adds Icicles (2)",st.buff.icicles.stack==2,st.buff.icicles.stack)
st.applyBuff("brain_freeze")
ns.class.abilities.flurry.handler()
CHK("Flurry with Brain Freeze -> Winter's Chill",st.debuff.winters_chill.up and st.buff.brain_freeze.down)
QUEUE("FQ Brain Freeze after Frostbolt",{ptype=0,pow=P(100),powmax=MAX,buffs={{id=190446,rem=10}},talents=TF,equip=EF,cd=cf(),prev="frostbolt"},"flurry, ice_lance, frostbolt, frostbolt")

-- ============================ Fire
SETSPEC("fire",63,"Fire Primary")
CHK("display Fire Primary found",DISP~=nil,DISP)
local TR={"conflagration","rune_of_power","controlled_burn","flame_patch","kindling"}
local ER={"felomelorn"}
local function ch(fb,pf,rop) return {[108853]={fb or 0,2,6,12},[194466]={pf or 0,3,20,45},[116011]={rop or 0,2,20,40}} end
local cr=function(x) local t=cds({[190319]={60,120},[31661]={10,20},[116011]={20,40}}) for k,v in pairs(x or {}) do t[k]=v or nil end return t end
RUN("R01 Hot Streak -> pyroblast",{ptype=0,pow=P(100),powmax=MAX,buffs={{id=48108,rem=10}},talents=TR,equip=ER,cd=cr(),charges=ch(0,1,0)},"pyroblast")
RUN("R02 Heating Up, 2 Fire Blast charges -> fire_blast",{ptype=0,pow=P(100),powmax=MAX,buffs={{id=48107,rem=8}},talents=TR,equip=ER,cd=cr(),charges=ch(2,1,0)},"fire_blast")
RUN("R03 nothing up -> fireball",{ptype=0,pow=P(100),powmax=MAX,talents=TR,equip=ER,cd=cr(),charges=ch(0,1,0)},"fireball")
RUN("R04 Combustion ready, RoP charge -> rune_of_power",{ptype=0,pow=P(100),powmax=MAX,talents=TR,equip=ER,cd=cr({[190319]=false,[116011]=false}),charges=ch(1,1,1)},"rune_of_power")
RUN("R05 Combustion ready, RoP up -> combustion",{ptype=0,pow=P(100),powmax=MAX,buffs={{id=116014,rem=9}},talents=TR,equip=ER,cd=cr({[190319]=false}),charges=ch(1,1,0)},"combustion")
RUN("R06 Combustion up, Hot Streak -> pyroblast",{ptype=0,pow=P(100),powmax=MAX,buffs={{id=190319,rem=8},{id=48108,rem=10},{id=116014,rem=8}},talents=TR,equip=ER,cd=cr({[190319]={110,120}}),charges=ch(1,1,0)},"pyroblast")
RUN("R07 Combustion up, Heating Up -> fire_blast",{ptype=0,pow=P(100),powmax=MAX,buffs={{id=190319,rem=8},{id=48107,rem=8},{id=116014,rem=8}},talents=TR,equip=ER,cd=cr({[190319]={110,120}}),charges=ch(1,1,0)},"fire_blast")
RESET({ptype=0,pow=P(100),powmax=MAX,talents=TR,equip=ER,cd=cr(),charges=ch(2,1,0)})
ns.class.abilities.fire_blast.handler()
CHK("Fire Blast (guaranteed crit) -> Heating Up",st.buff.heating_up.up and st.buff.hot_streak.down)
ns.class.abilities.fire_blast.handler()
CHK("second guaranteed crit -> Hot Streak",st.buff.hot_streak.up and st.buff.heating_up.down)
ns.class.abilities.pyroblast.handler()
CHK("instant Pyroblast consumes Hot Streak",st.buff.hot_streak.down)
RESET({ptype=0,pow=P(100),powmax=MAX,talents=TR,equip=ER,cd=cr(),charges=ch(0,1,0),thp=95})
CHK("firestarter.active at 95 % (talent missing) = false",st.firestarter.active==false,tostring(st.firestarter.active))
QUEUE("RQ Combustion up, Heating Up, 1 Fire Blast",{ptype=0,pow=P(100),powmax=MAX,buffs={{id=190319,rem=8},{id=48107,rem=8},{id=116014,rem=8}},talents=TR,equip=ER,cd=cr({[190319]={110,120}}),charges=ch(1,1,0)},"fire_blast, pyroblast, phoenixs_flames, scorch")

-- ============================ Arcane
SETSPEC("arcane",62,"Arcane Primary")
CHK("display Arcane Primary found",DISP~=nil,DISP)
local TA={"arcane_familiar","rune_of_power","charged_up","unstable_magic","overpowered"}
local EA={"aluneth"}
local FAM={id=210126,rem=3600}
local ca=function(x) local t=cds({[12042]={60,90},[12051]={100,180},[205025]={30,60},[224968]={30,60},[205032]={20,40}}) for k,v in pairs(x or {}) do t[k]=v or nil end return t end
local function cha(rop) return {[116011]={rop or 0,2,20,40},[12051]={0,1,100,180}} end
RUN("N01 precombat without familiar -> summon_arcane_familiar",{ptype=0,pow=P(100,0),powmax=MAX,talents=TA,equip=EA,precombat=true,cd=ca(),charges=cha(2)},"summon_arcane_familiar")
RUN("N02 0 charges, Arcane Power cd -> arcane_blast",{ptype=0,pow=P(100,0),powmax=MAX,buffs={FAM},talents=TA,equip=EA,cd=ca(),charges=cha(1)},"arcane_blast")
local chaE={[116011]={1,2,20,40},[12051]={1,1,0,180}}
RUN("N03 4 charges, burn ready -> mark_of_aluneth",{ptype=0,pow=P(100,4),powmax=MAX,buffs={FAM},talents=TA,equip=EA,cd=ca({[12042]=false,[12051]=false,[224968]=false}),charges=chaE},"mark_of_aluneth")
RUN("N04 burn ready, Mark on cd -> rune_of_power",{ptype=0,pow=P(100,4),powmax=MAX,buffs={FAM},talents=TA,equip=EA,cd=ca({[12042]=false,[12051]=false}),charges=chaE},"rune_of_power")
RUN("N05 burn started with Rune of Power (up) -> arcane_power",{ptype=0,pow=P(100,4),powmax=MAX,buffs={FAM,{id=116014,rem=9}},talents=TA,equip=EA,post=function() ns.state.mage_burn.start=NOW-1 end,cd=ca({[12042]=false,[12051]=false,[116011]={20,40}}),charges={[116011]={0,2,20,40},[12051]={1,1,0,180}}},"arcane_power")
RUN("N06 burning (Arcane Power up), 3 Missiles procs -> arcane_missiles",{ptype=0,pow=P(80,4),powmax=MAX,buffs={FAM,{id=12042,rem=8},{id=116014,rem=8},{id=79683,rem=15,stack=3}},talents=TA,equip=EA,cd=ca({[12051]=false,[116011]={20,40}}),charges={[116011]={0,2,20,40},[12051]={1,1,0,180}},post=function() ns.state.mage_burn.start=NOW-2 end},"arcane_missiles")
RUN("N07 conserve, 4 charges, 100 % mana -> arcane_blast",{ptype=0,pow=P(100,4),powmax=MAX,buffs={FAM},talents=TA,equip=EA,cd=ca(),charges=cha(1)},"arcane_blast")
RUN("N08 conserve, 4 charges, 60 % mana -> arcane_barrage",{ptype=0,pow=P(60,4),powmax=MAX,buffs={FAM},talents=TA,equip=EA,cd=ca(),charges=cha(1)},"arcane_barrage")
RESET({ptype=0,pow=P(100,2),powmax=MAX,buffs={FAM},talents=TA,equip=EA,cd=ca(),charges=cha(1)})
local c2=ns.class.abilities.arcane_blast.spend
CHK("Arcane Blast cost with 2 charges = 3 % x 3.5",math.abs(c2-0.03*MAXM*3.5)<1,c2)
ns.class.abilities.arcane_barrage.handler()
CHK("Arcane Barrage consumes all charges",st.arcane_charges.current==0,st.arcane_charges.current)
CHK("arcane_time_until_burn = max(AP cd 60, Evocation cd 100) = 100",math.abs(st.arcane_time_until_burn-100)<0.01,st.arcane_time_until_burn)
QUEUE("NQ burn ready: Mark, Rune, Arcane Power ...",{ptype=0,pow=P(100,4),powmax=MAX,buffs={FAM},talents=TA,equip=EA,cd=ca({[12042]=false,[12051]=false,[224968]=false}),charges=chaE},"mark_of_aluneth, rune_of_power, arcane_power, arcane_blast")
QUEUE("NQ conserve 2 charges",{ptype=0,pow=P(100,2),powmax=MAX,buffs={FAM},talents=TA,equip=EA,cd=ca(),charges=cha(1)},"arcane_blast, arcane_blast, arcane_barrage, arcane_blast")
print(table.concat(OUT,"\n"))
