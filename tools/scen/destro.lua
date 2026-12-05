SETSPEC("destruction",267,"Destruction Primary")
CHK("Anzeige Destruction Primary gefunden",DISP~=nil,DISP)
CHK("summon_pet = Wichtel",ns.class.abilities.summon_pet.key=="summon_imp",ns.class.abilities.summon_pet.key)
CHK("service_pet = Grimoire: Wichtel",ns.class.abilities.service_pet.key=="grimoire_imp",ns.class.abilities.service_pet.key)
local T={"backdraft","eradication","soul_harvest","grimoire_of_supremacy","channel_demonfire"}
local RAC={[26297]={100,180},[33702]={100,120},[33697]={100,120},[20572]={100,120}}
local function cds(x) local t={[196098]={100,120},[196447]={20,25},[80240]={30,45}} for k,v in pairs(RAC) do t[k]=v end for k,v in pairs(x or {}) do t[k]=v end return t end
local function imm(r) return {{id=157736,rem=r or 15,dur=18}} end
local function ch(conf,rift) return {[17962]={conf[1],2,conf[2] or 10,11},[196586]={rift or 0,3,30,45}} end
-- Riss ohne Ladung braucht auch eine Abklingzeit im Mock
local _cds=cds
cds=function(x) local t=_cds(x) if not (x and x[196586]~=nil) then t[196586]={30,45} end return t end
local function g(x) local t={scepter_of_sargeras=1} for k,v in pairs(x or {}) do t[k]=v end return t end
RUN("D01 Feuersbrunst 2 Ladungen -> Feuersbrunst",{shards=2,dots=imm(),cd=cds({[196447]=false}),charges=ch({2}),talents=T,gear=g()},"conflagrate")
RUN("D02 Feuersbrunst 1 Ladung (10 s) -> Dämonenfeuer kanalisieren",{shards=2,dots=imm(),cd=cds({[196447]=false}),charges=ch({1,10}),talents=T,gear=g()},"channel_demonfire")
RUN("D03 Dämonenfeuer auf CD, Riss 1 Ladung -> Dimensionsriss",{shards=2,dots=imm(),cd=cds({[196586]=false}),charges=ch({1,10},1),talents=T,gear=g()},"dimensional_rift")
RUN("D04 Riss leer, 2 Splitter -> Chaosblitz",{shards=2,dots=imm(),cd=cds(),charges=ch({1,10},0),talents=T,gear=g()},"chaos_bolt")
RUN("D05 1,6 Splitter -> Feuersbrunst (letzte Ladung)",{shards=1.6,dots=imm(),cd=cds(),charges=ch({1,10},0),talents=T,gear=g()},"conflagrate")
RUN("D06 1,6 Splitter, Feuersbrunst leer -> Verbrennen",{shards=1.6,buffs={{id=117828,stack=2,rem=8}},dots=imm(),cd=cds({[17962]={10,11}}),charges=ch({0,10},0),talents=T,gear=g()},"incinerate")
RUN("D07 Feuerbrand 2 s Rest -> Feuerbrand",{shards=1.6,dots=imm(2),cd=cds(),charges=ch({1,10},0),talents=T,gear=g()},"immolate")
RUN("D09 2 Ziele, Chaos bereit -> Chaos",{shards=1.6,dots=imm(),cd=cds({[80240]=false}),charges=ch({1,10},0),talents=T,gear=g(),enemies=2},"havoc")
RUN("D11 4 Ziele, 3,5 Splitter -> Feuerregen",{shards=3.5,dots=imm(),cd=cds(),charges=ch({1,10},0),talents=T,gear=g(),enemies=4},"rain_of_fire")
local T2={"backdraft","eradication","soul_harvest","grimoire_of_service","channel_demonfire"}
RUN("D12 Herr der Flammen, ohne Lord-Buff -> Höllenbestie",{shards=2,dots=imm(),cd=cds({[111859]={50,90}}),charges=ch({1,10},0),talents=T2,gear=g(),art={lord_of_flames=1}},"summon_infernal")
RUN("D13 Lord-Buff aktiv -> Verdammniswache",{shards=2,buffs={{id=226802,rem=500,dur=600}},dots=imm(),cd=cds({[111859]={50,90}}),charges=ch({1,10},0),talents=T2,gear=g(),art={lord_of_flames=1}},"summon_doomguard")
RUN("D14 Grimoire bereit -> Grimoire: Wichtel",{shards=2,dots=imm(),cd=cds({[1122]={100,180},[18540]={100,180}}),charges=ch({1,10},0),talents=T2,gear=g()},"grimoire_imp")
RUN("P01 Vorkampf ohne Diener -> Wichtel",{shards=3,pet=false,precombat=true,dots={},cd=cds(),charges=ch({2},0),talents={"backdraft","eradication","soul_harvest","grimoire_of_service","channel_demonfire"},gear=g()},"summon_imp")
RUN("P02 Vorkampf mit Diener -> Chaosblitz",{shards=3,precombat=true,dots={},cd=cds(),charges=ch({2},0),talents=T2,gear=g()},"chaos_bolt")
-- Bruchstücke
RESET({shards=3.7,dots=imm(),talents=T,gear=g()})
CHK("Bruchstücke gelesen (3,7)",math.abs(ns.state.soul_shards.current-3.7)<1e-9,ns.state.soul_shards.current)
RESET({shards=3.7,frac_api=false,dots=imm(),talents=T,gear=g()})
CHK("Client ohne Bruchstücke -> ganzzahlig (3)",ns.state.soul_shards.current==3,ns.state.soul_shards.current)
-- Chaos-Pseudobuff über das Kampflog
local me=ns.state.GUID or "Player-1-0000"
ns.state.GUID=me
NOW=97; FIRE("COMBAT_LOG_EVENT_UNFILTERED",0,"SPELL_CAST_SUCCESS",false,me,"Ich",0,0,"Creature-0-1-1-1-1-1","Mob",0,0,80240,"Havoc",1); NOW=100
RUN("D10 Chaos auf Zweitziel (vor 3 s) -> Chaosblitz",{shards=2.5,dots=imm(),cd=cds(),charges=ch({1,10},0),talents=T,gear=g(),enemies=2},"chaos_bolt")
CHK("active_havoc 7 s Rest",math.abs(ns.state.buff.active_havoc.remains-7)<0.01,ns.state.buff.active_havoc.remains)
NOW=120; RESET({shards=2,dots=imm(),talents=T,gear=g()}); CHK("active_havoc nach 23 s abgelaufen",ns.state.buff.active_havoc.down); NOW=100
-- Vorhersage über 4 Symbole
QUEUE("Q1 1,5 Splitter, 2 Feuersbrunst",{shards=1.5,dots=imm(),cd=cds(),charges=ch({2},0),talents=T,gear=g()},"conflagrate, chaos_bolt, conflagrate, incinerate")
print(table.concat(OUT,"\n"))
