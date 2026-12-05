-- Shadow Priest scenarios (SimC T21 talents 2211231: Fortress of the Mind, Body and Soul, Mind Bomb, Lingering Insanity,
-- Auspicious Spirits, Mindbender, Legacy of the Void)
INFO_RES={"insanity"}
SETSPEC("shadow",258,"Shadow Primary")
CHK("display Shadow Primary found",DISP~=nil,DISP)
local T={"fortress_of_the_mind","body_and_soul","mind_bomb","lingering_insanity","auspicious_spirits","mindbender","legacy_of_the_void"}
local function P(ins) return {[0]=1000000,[13]=ins} end
local MAX={[0]=1000000,[13]=100}
local EQ={"xalatath_blade_of_the_black_empire"}
local function cds(x) local t={[20572]={100,120},[26297]={100,180},[25046]={100,120},[255647]={100,150},[47585]={100,120}} for k,v in pairs(x or {}) do t[k]=v or nil end return t end
local SF={id=232698,rem=3600}
local function VF(stack,age) return {id=194249,rem=3600,dur=3600+(age or stack),stack=stack} end
local SWP={id=589,rem=15,dur=18}
local VT={id=34914,rem=20,dur=24}
local SWD2={[32379]={2,2,0,9}}

RUN("S01 precombat without Shadowform -> shadowform",{ptype=0,pow=P(0),powmax=MAX,talents=T,equip=EQ,precombat=true,cd=cds()},"shadowform")
RUN("S02 precombat with Shadowform -> mind_blast",{ptype=0,pow=P(0),powmax=MAX,buffs={SF},talents=T,equip=EQ,precombat=true,cd=cds()},"mind_blast")
RUN("S03 no DoTs -> shadow_word_pain",{ptype=0,pow=P(10),powmax=MAX,buffs={SF},talents=T,equip=EQ,cd=cds(),charges=SWD2},"shadow_word_pain")
RUN("S04 SW:P up, no VT -> vampiric_touch",{ptype=0,pow=P(14),powmax=MAX,buffs={SF},dots={SWP},talents=T,equip=EQ,cd=cds(),charges=SWD2},"vampiric_touch")
RUN("S05 DoTs up, 70 insanity (LotV), Mindbender ready -> void_eruption",{ptype=0,pow=P(70),powmax=MAX,buffs={SF},dots={SWP,VT},talents=T,equip=EQ,cd=cds(),charges=SWD2},"void_eruption")
RUN("S06 DoTs up, 40 insanity -> mind_blast",{ptype=0,pow=P(40),powmax=MAX,buffs={SF},dots={SWP,VT},talents=T,equip=EQ,cd=cds(),charges=SWD2},"mind_blast")
RUN("S07 Mind Blast on cd -> mind_flay",{ptype=0,pow=P(40),powmax=MAX,buffs={SF},dots={SWP,VT},talents=T,equip=EQ,cd=cds({[8092]={6,9}}),charges=SWD2},"mind_flay")
RUN("S08 Voidform, Void Bolt ready -> void_bolt",{ptype=0,pow=P(60),powmax=MAX,buffs={VF(5)},dots={SWP,VT},talents=T,equip=EQ,cd=cds(),charges=SWD2},"void_bolt")
RUN("S09 Voidform, Void Bolt cd, DoTs > 5.5 s -> void_torrent",{ptype=0,pow=P(60),powmax=MAX,buffs={VF(5)},dots={SWP,VT},talents=T,equip=EQ,cd=cds({[205448]={2,4.5}}),charges=SWD2},"void_torrent")
RUN("S10 Voidform 5 s, VB/Torrent cd -> mind_blast",{ptype=0,pow=P(60),powmax=MAX,buffs={VF(5)},dots={SWP,VT},talents=T,equip=EQ,cd=cds({[205448]={2,4.5},[205065]={40,60}}),charges=SWD2},"mind_blast")
RUN("S11 Voidform 20 s (drain stacks >= cd_time 12) -> mindbender",{ptype=0,pow=P(60),powmax=MAX,buffs={VF(20)},dots={SWP,VT},talents=T,equip=EQ,cd=cds({[205448]={2,4.5},[205065]={40,60}}),charges=SWD2},"mindbender")
RUN("S12 execute (15 %), 2 SW:D charges, 50 insanity -> shadow_word_death",{ptype=0,pow=P(50),powmax=MAX,buffs={SF},dots={SWP,VT},talents=T,equip=EQ,thp=15,cd=cds({[8092]={6,9}}),charges=SWD2},"shadow_word_death")
RUN("S13 target 50 %: SW:D not usable -> mind_flay",{ptype=0,pow=P(50),powmax=MAX,buffs={SF},dots={SWP,VT},talents=T,equip=EQ,thp=50,cd=cds({[8092]={6,9}}),charges=SWD2},"mind_flay")
RUN("S14 without LotV 70 insanity: no eruption -> mind_blast",{ptype=0,pow=P(70),powmax=MAX,buffs={SF},dots={SWP,VT},talents={"fortress_of_the_mind","auspicious_spirits","mindbender"},equip=EQ,cd=cds(),charges=SWD2},"mind_blast")

-- Mechanics
local st=ns.state
RESET({ptype=0,pow=P(60),powmax=MAX,buffs={VF(20)},dots={SWP,VT},talents=T,equip=EQ,cd=cds(),charges=SWD2})
CHK("insanity_drain_stacks after 20 s = 21",st.insanity_drain_stacks==21,st.insanity_drain_stacks)
CHK("current_insanity_drain = 6 + 20*2/3",math.abs(st.current_insanity_drain-(6+20*2/3))<1e-6,st.current_insanity_drain)
RESET({ptype=0,pow=P(40),powmax=MAX,buffs={SF},dots={SWP,VT},talents=T,equip=EQ,cd=cds(),charges=SWD2})
CHK("no drain outside Voidform",st.current_insanity_drain==0,st.current_insanity_drain)
ns.class.abilities.mind_blast.handler()
CHK("Mind Blast +15 x1.2 (Fortress of the Mind) = 58",math.abs(st.insanity.current-58)<1e-6,st.insanity.current)
RESET({ptype=0,pow=P(70),powmax=MAX,buffs={SF},dots={SWP,VT},talents=T,equip=EQ,cd=cds(),charges=SWD2})
ns.class.abilities.void_eruption.handler()
CHK("Void Eruption -> Voidform, Shadowform removed",st.buff.voidform.up and st.buff.shadowform.down)

QUEUE("Q1 DoTs up, 70 insanity",{ptype=0,pow=P(70),powmax=MAX,buffs={SF},dots={SWP,VT},talents=T,equip=EQ,cd=cds(),charges=SWD2},"void_eruption, void_torrent, void_bolt, mind_blast")
print(table.concat(OUT,"\n"))
