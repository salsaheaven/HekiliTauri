local R={}
local function chk(l,c,i) R[#R+1]=(c and "PASS " or "FAIL ")..l..(i~=nil and (" ["..tostring(i).."]") or "") end
local P=Hekili.DB.profile
P.displays={} P.actionLists={}
-- 1) frische Installation
ns.restoreDefaults()
local function find(n) for i,d in ipairs(P.displays) do if d.Name==n then return d,i end end end
local mp,ma=find("Marksmanship Primary"),find("Marksmanship AOE")
chk("neu: MM Primary vorhanden",mp~=nil)
chk("neu: MM Primary x/y",mp and mp.x==0 and mp.y==-230,mp and (mp.x..","..mp.y))
chk("neu: MM AOE 1 Symbol links",ma and ma.numIcons==1 and ma.x==-135,ma and (ma.numIcons..","..ma.x))
chk("neu: APL gesetzt",mp and type(mp.defaultAPL)=="number" and mp.defaultAPL>0,mp and mp.defaultAPL)
-- 2) altes gespeichertes Display (0.2.7-Stand, vom Spieler verschoben)
ma.Release=20180317.224416; ma.numIcons=4; ma.x=12; ma.y=-170; ma.primaryIconSize=nil; ma.Enabled=true; ma.minAuto=0
mp.Release=20180317.224416; mp.x=33; mp.y=-225
ns.restoreDefaults('displays')
chk("update: AOE x/y/Symbole übernommen",ma.x==-135 and ma.y==-230 and ma.numIcons==1,ma.x..","..ma.y..","..ma.numIcons)
chk("update: Primary x/y übernommen",mp.x==0 and mp.y==-230,mp.x..","..mp.y)
chk("update: Release gesetzt",ma.Release==20261205.1,ma.Release)
chk("update: Logik unverändert (displayType c)",ma.displayType=="c",ma.displayType)
-- 3) danach eigene Änderung bleibt
ma.x=77
ns.restoreDefaults('displays')
chk("danach: eigene Position bleibt",ma.x==77,ma.x)
-- 4) nicht als Default markiert -> unangetastet
mp.Default=false; mp.Release=20180317; mp.x=5
ns.restoreDefaults('displays')
chk("Default=false bleibt unangetastet",mp.x==5,mp.x)
-- 0.3.1: AOE-Vorschau auch im Automatik-Modus
ma.showAuto=false; ma.tauriAutoAOE=nil; ma.quickVisStyle='b'
local mb=find("Beast Mastery AOE"); mb.showAuto=false; mb.tauriAutoAOE=nil; mb.quickVisStyle='z'
ns.convertDisplays()
chk("0.3.1: AOE in Automatik sichtbar",ma.showAuto==true,tostring(ma.showAuto))
chk("0.3.1: eigene Sichtbarkeit (z) bleibt",mb.showAuto==false,tostring(mb.showAuto))
ma.showAuto=false; ns.convertDisplays()
chk("0.3.1: nur einmalig (eigenes Abschalten bleibt)",ma.showAuto==false,tostring(ma.showAuto))
-- Volley
local v=ns.class.abilities.volley
chk("Salve off-GCD",v.gcdType=="off",v.gcdType)
chk("Salve CD 1,5 fix",v.cooldown==1.5,v.cooldown)
for _,l in ipairs(R) do print(l) end
