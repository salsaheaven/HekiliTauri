SETSPEC("affliction",265,"Affliction Primary")
local st=ns.state
Hekili.DB.profile.Artifact=true
CHK("summon_pet = Teufelsjäger",ns.class.abilities.summon_pet.key=="summon_felhunter",ns.class.abilities.summon_pet.key)
CHK("Aura unstable_affliction_5 = 233499",ns.class.auras.unstable_affliction_5 and ns.class.auras.unstable_affliction_5.id==233499)
CHK("Aura 196098 = Seelenernte",ns.class.auras[196098] and ns.class.auras[196098].key=="soul_harvest")
CHK("Talent deaths_embrace vorhanden",ns.class.talents.deaths_embrace~=nil)
CHK("Trait lord_of_flames zugeordnet",ns.class.traits[224103]=="lord_of_flames")
local RAC={[26297]={100,180},[33702]={100,120},[33697]={100,120},[20572]={100,120}}
local function cds(x) local t={[48181]={10,25},[196098]={100,120},[205179]={20,40},[18540]={100,180},[1122]={100,180},[216698]={0,0}} for k,v in pairs(RAC) do t[k]=v end for k,v in pairs(x or {}) do t[k]=v end return t end
local DOTS={{id=980,rem=15,dur=18},{id=146739,rem=12,dur=14},{id=63106,rem=12,dur=15}}
RESET({shards=3,dots={},talents={"haunt"}})
ns.runHandler("unstable_affliction"); CHK("Instabiles Gebrechen: 1 Slot pro Zauber",st.unstable_afflictions==1 or st.unstable_afflictions.stack==1, tostring(rawget(st,"unstable_afflictions")))
local n1=(st.dot.unstable_affliction.up and 1 or 0)+(st.dot.unstable_affliction_2.up and 1 or 0)+(st.dot.unstable_affliction_3.up and 1 or 0)+(st.dot.unstable_affliction_4.up and 1 or 0)+(st.dot.unstable_affliction_5.up and 1 or 0)
CHK("nach 1. Zauber genau 1 UA",n1==1,n1)
ns.runHandler("unstable_affliction")
local n2=(st.dot.unstable_affliction.up and 1 or 0)+(st.dot.unstable_affliction_2.up and 1 or 0)+(st.dot.unstable_affliction_3.up and 1 or 0)+(st.dot.unstable_affliction_4.up and 1 or 0)+(st.dot.unstable_affliction_5.up and 1 or 0)
CHK("nach 2. Zauber genau 2 UA",n2==2,n2)
RESET({shards=3,dots={},talents={"absolute_corruption"}}); ns.runHandler("corruption"); CHK("Absolute Verderbnis: dauerhaft",st.debuff.corruption.remains>3000,st.debuff.corruption.remains)
RESET({shards=3,dots={},talents={}}); ns.runHandler("corruption"); CHK("Verderbnis ohne Talent 14 s",math.abs(st.debuff.corruption.remains-14)<1e-9,st.debuff.corruption.remains)
-- Grimoire wird jetzt vorgeschlagen (vorher Teufelsjäger beschwören = nie nutzbar)
RUN("A04 Haunt-Liste: Grimoire: Teufelsjäger",{shards=2,dots=DOTS,cd=cds(),talents={"haunt","contagion","soul_harvest","grimoire_of_service","siphon_life"}},"grimoire_felhunter")
-- Seelen ernten (Zeile 18) rechnet jetzt numerisch
RUN("A05 Seelen ernten: 12 Seelen, Ernte noch 10 s",{shards=2,buffs={{id=216695,stack=12},{id=216708,rem=10}},dots=DOTS,cd=cds({[111897]={50,90}}),talents={"haunt","contagion","soul_harvest","grimoire_of_service","siphon_life"},gear={ulthalesh_the_deadwind_harvester=1}},"reap_souls")
print(table.concat(OUT,"\n"))
