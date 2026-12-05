SETSPEC("demonology",266,"Demonology Primary")
local st=ns.state
CHK("Anzeige Demonology Primary gefunden",DISP~=nil,DISP)
CHK("summon_pet = Teufelswache",ns.class.abilities.summon_pet.key=="summon_felguard",ns.class.abilities.summon_pet.key)
local T={"shadowy_inspiration","improved_dreadstalkers","power_trip","grimoire_of_service","soul_conduit"}
local RAC={[26297]={100,180},[33702]={100,120},[33697]={100,120},[20572]={100,120}}
local function cds(x) local t={[111898]={50,90},[18540]={100,180},[1122]={100,180},[104316]={10,15},[211714]={30,45}} for k,v in pairs(RAC) do t[k]=v end for k,v in pairs(x or {}) do t[k]=v end return t end
local DOOM={id=603,rem=15,dur=18.2}
local function g(x) local t={skull_of_the_manari=1} for k,v in pairs(x or {}) do t[k]=v end return t end
local function C(x) local c={shards=1,dots={DOOM},cd=cds(),talents=T,gear=g()} for k,v in pairs(x or {}) do c[k]=v end return c end
RUN("M01 1 Splitter, alles auf CD -> Schattenblitz",C(),"shadow_bolt")
RUN("M02 2 Splitter, Pirscher bereit -> Schreckenspirscher",C({shards=2,cd=cds({[104316]=false})}),"call_dreadstalkers")
RUN("M03 5 Splitter + Dämonischer Ruf -> Hand von Gul'dan",C({shards=5,buffs={{id=205146,rem=15}},cd=cds({[104316]=false})}),"hand_of_guldan")
RUN("M04 Verdammnis fehlt -> Verdammnis",C({dots={}}),"doom")
RUN("M05 2 Pirscher ohne Ermächtigung -> Dämonische Ermächtigung (Verdammnis gesperrt)",C({dots={},demons={{"dreadstalker",10},{"dreadstalker",10}}}),"demonic_empowerment")
RUN("M06 Nach Hand: 4 Wichtel ohne Ermächtigung -> Ermächtigung",C({prev="hand_of_guldan",demons={{"wild_imp",11},{"wild_imp",11},{"wild_imp",11},{"wild_imp",11}}}),"demonic_empowerment")
RUN("M07 Schattenhafte Inspiration -> Schattenblitz",C({shards=2,buffs={{id=196606,rem=10}}}),"shadow_bolt")
RESET(C({shards=2,buffs={{id=196606,rem=10}}})); CHK("Schattenblitz sofort mit Inspiration",ns.class.abilities.shadow_bolt.cast==0,ns.class.abilities.shadow_bolt.cast)
RUN("M08 Alle Dämonen ermächtigt -> Schattenblitz",C({demons={{"wild_imp",8,6},{"wild_imp",8,6},{"dreadstalker",9,7},{"dreadstalker",9,7}}}),"shadow_bolt")
RUN("M09 Implosion: 3 Wichtel mit 1 s Rest -> Implosion",C({talents={"shadowy_inspiration","implosion","power_trip","grimoire_of_service","soul_conduit"},demons={{"wild_imp",1,5},{"wild_imp",1,5},{"wild_imp",1,5}}}),"implosion")
RUN("M10 Thal'kiels Verzehrung bei 4 Wichteln + 2 Pirschern",C({cd=cds({[211714]=false}),demons={{"wild_imp",6,6},{"wild_imp",6,6},{"wild_imp",6,6},{"wild_imp",6,6},{"dreadstalker",8,8},{"dreadstalker",8,8}}}),"thalkiels_consumption")
RUN("M14 3 Ziele -> Dämonenzorn",C({enemies=3}),"demonwrath")
RUN("P01 Vorkampf ohne Diener -> Teufelswache",C({precombat=true,pet=false,dots={}}),"summon_felguard")
RUN("P02 Vorkampf mit Diener -> Dämonische Ermächtigung",C({precombat=true,dots={}}),"demonic_empowerment")
-- Ausdrücke
RESET(C({demons={{"wild_imp",5},{"wild_imp",3,2},{"dreadstalker",9},{"darkglare",4,4},{"service",20,1,"service_felguard"},{"doomguard",15}}}))
CHK("wild_imp_count = 2",st.wild_imp_count==2,st.wild_imp_count)
CHK("wild_imp_remaining_duration = 3",math.abs(st.wild_imp_remaining_duration-3)<1e-9,st.wild_imp_remaining_duration)
CHK("wild_imp_no_de = 1",st.wild_imp_no_de==1,st.wild_imp_no_de)
CHK("dreadstalker_no_de = 1",st.dreadstalker_no_de==1,st.dreadstalker_no_de)
CHK("darkglare_no_de = 0",st.darkglare_no_de==0,st.darkglare_no_de)
CHK("service_no_de = 0",st.service_no_de==0,st.service_no_de)
CHK("doomguard_no_de = 1",st.doomguard_no_de==1,st.doomguard_no_de)
CHK("pet_count = 6 + Hauptdiener = 7",st.pet_count==7,st.pet_count)
RESET(C({})); CHK("keine Wichtel: remaining = -1",st.wild_imp_remaining_duration==-1,st.wild_imp_remaining_duration)
CHK("dreadstalker_remaining_duration = -1",st.dreadstalker_remaining_duration==-1,st.dreadstalker_remaining_duration)
-- Vorhersage-Handler
RESET(C({shards=3}))
ns.runHandler("hand_of_guldan")
CHK("Hand mit 3 Splittern: 0 Wichtel sofort (Flugzeit)",st.wild_imp_count==0,st.wild_imp_count)
CHK("3 Wichtel nach 0,7 s",st.countWarlockDemons("wild_imp")==0 and (function() local n=0 for _,d in ipairs(st.warlock_demons) do if d.t=="wild_imp" and math.abs(d.spawn-(st.query_time+0.7))<1e-9 and math.abs(d.expires-d.spawn-12)<1e-9 then n=n+1 end end return n end)()==3)
RESET(C({shards=2})); ns.runHandler("call_dreadstalkers")
CHK("Pirscher: 2 Pirscher + 2 Wichtel (Verbessert)",st.dreadstalker_count==2 and st.wild_imp_count==2,tostring(st.dreadstalker_count).."/"..tostring(st.wild_imp_count))
ns.runHandler("demonic_empowerment")
CHK("Ermächtigung: keine Dämonen mehr ohne DE",st.dreadstalker_no_de==0 and st.wild_imp_no_de==0)
CHK("Ermächtigung gibt Schattenhafte Inspiration",st.buff.shadowy_inspiration.up)
ns.runHandler("implosion"); CHK("Implosion entfernt Wichtel",st.wild_imp_count==0,st.wild_imp_count)
RESET(C({shards=4})); CHK("Hand-Kosten = 4 bei 4 Splittern",ns.class.abilities.hand_of_guldan.spend==4,ns.class.abilities.hand_of_guldan.spend)
RESET(C({shards=5})); CHK("Hand-Kosten max. 4",ns.class.abilities.hand_of_guldan.spend==4,ns.class.abilities.hand_of_guldan.spend)
RESET(C({shards=1})); CHK("Hand-Kosten = 1 bei 1 Splitter",ns.class.abilities.hand_of_guldan.spend==1,ns.class.abilities.hand_of_guldan.spend)
RESET(C({shards=0})); CHK("Hand nicht nutzbar ohne Splitter",ns.class.abilities.hand_of_guldan.usable()==false)
RESET(C({shards=1,buffs={{id=205146,rem=15}}})); CHK("Dämonischer Ruf: Pirscher kostenlos",ns.class.abilities.call_dreadstalkers.spend==0,ns.class.abilities.call_dreadstalkers.spend)
RESET(C({})); CHK("Verdammnis 20 s x Tempo",math.abs(ns.class.auras.doom.duration-20*st.haste)<1e-9,ns.class.auras.doom.duration)
RESET(C({talents={"impending_doom"}})); CHK("Verdammnis mit Drohendem Untergang 17 s x Tempo",math.abs(ns.class.auras.doom.duration-17*st.haste)<1e-9,ns.class.auras.doom.duration)
RESET(C({talents={"demonbolt"}})); CHK("Dämonenblitz ersetzt Schattenblitz",ns.isKnown("demonbolt") and not ns.isKnown("shadow_bolt"))
-- Kampflog-Verfolgung
local me="Player-1-0000"; st.GUID=me
local function summon(npc,guidn,spell) FIRE("COMBAT_LOG_EVENT_UNFILTERED",0,"SPELL_SUMMON",false,me,"Ich",0,0,"Creature-0-3767-1220-17233-"..npc.."-0000"..guidn,"x",0,0,spell or 104317,"s",1) end
NOW=100
summon(55659,"A1"); summon(55659,"A2"); summon(98035,"B1"); summon(17252,"C1",111898)
RESET(C({}))
CHK("Kampflog: 2 Wichtel",st.wild_imp_count==2,st.wild_imp_count)
CHK("Kampflog: 1 Pirscher",st.dreadstalker_count==1,st.dreadstalker_count)
CHK("Kampflog: Grimoire-Teufelswache",st.service_count==1 and st.pet.service_felguard.active,st.service_count)
CHK("Kampflog: Wichtel ohne DE = 2",st.wild_imp_no_de==2,st.wild_imp_no_de)
FIRE("COMBAT_LOG_EVENT_UNFILTERED",0,"SPELL_AURA_APPLIED",false,me,"Ich",0,0,"Creature-0-3767-1220-17233-55659-0000A1","x",0,0,193396,"DE",1)
RESET(C({})); CHK("Kampflog: DE auf Wichtel A1 -> 1 ohne DE",st.wild_imp_no_de==1,st.wild_imp_no_de)
FIRE("COMBAT_LOG_EVENT_UNFILTERED",0,"UNIT_DIED",false,"","",0,0,"Creature-0-3767-1220-17233-55659-0000A2","x",0,0,0,"",1)
RESET(C({})); CHK("Kampflog: Wichtel A2 gestorben -> 1 Wichtel",st.wild_imp_count==1,st.wild_imp_count)
NOW=105; RESET(C({})); CHK("Restdauer Wichtel nach 5 s = 7",math.abs(st.wild_imp_remaining_duration-7)<1e-9,st.wild_imp_remaining_duration)
FIRE("COMBAT_LOG_EVENT_UNFILTERED",0,"SPELL_CAST_SUCCESS",false,me,"Ich",0,0,"","",0,0,196277,"Implosion",1)
RESET(C({})); CHK("Kampflog: Implosion entfernt alle Wichtel",st.wild_imp_count==0,st.wild_imp_count)
NOW=113; RESET(C({})); CHK("Pirscher nach 13 s abgelaufen",st.dreadstalker_count==0,st.dreadstalker_count)
CHK("Grimoire nach 13 s noch aktiv (27 s)",st.service_count==1,st.service_count)
-- Verbesserte Pirscher: unbekannte NPC-ID direkt nach Pirscher-Zauber zählt als Wichtel
NOW=200
FIRE("COMBAT_LOG_EVENT_UNFILTERED",0,"SPELL_CAST_SUCCESS",false,me,"Ich",0,0,"","",0,0,104316,"CD",1)
RESET(C({}))  -- Talent setzen (post) vor dem Ereignis
FIRE("COMBAT_LOG_EVENT_UNFILTERED",0,"SPELL_SUMMON",false,me,"Ich",0,0,"Creature-0-3767-1220-17233-123456-0000D1","x",0,0,196271,"s",1)
RESET(C({})); CHK("Unbekannter Wichtel aus Verbesserte Pirscher erkannt",st.wild_imp_count==1,st.wild_imp_count)
NOW=100
-- Vorhersage über 4 Symbole
QUEUE("Q1 4 Splitter, keine Dämonen",C({shards=4}),"hand_of_guldan, demonic_empowerment, shadow_bolt, shadow_bolt")
RUN("M15 In Bewegung -> Dämonenzorn",C({speed=7}),"demonwrath")
print(table.concat(OUT,"\n"))
