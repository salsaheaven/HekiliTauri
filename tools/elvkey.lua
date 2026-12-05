local R={}
local function chk(l,c,i) R[#R+1]=(c and "PASS " or "FAIL ")..l..(i~=nil and (" ["..tostring(i).."]") or "") end
local binds={ACTIONBUTTON1="1",ACTIONBUTTON3="3",ACTIONBUTTON12="=",ELVUIBAR6BUTTON3="SHIFT-3",MULTIACTIONBAR2BUTTON5="CTRL-5",MULTIACTIONBAR1BUTTON5="F5"}
GetBindingKey=function(n) return binds[n] end
GetBindingText=function(k) return k end
local slots={[1]=78674,[15]=190984,[65]=194153,[120]=191034}
GetActionInfo=function(s) if slots[s] then return "spell",slots[s] end return nil end
local function mk(name,target,slot) local b={keyBoundTarget=target,_state_action=slot} function b:GetName() return name end _G[name]=b end
mk("ElvUI_Bar1Button1","ACTIONBUTTON1",1)
mk("ElvUI_Bar6Button3","ELVUIBAR6BUTTON3",15)
mk("ElvUI_Bar2Button5","MULTIACTIONBAR2BUTTON5",65)
local ok,e=pcall(ns.ReadKeybindings) chk("ReadKeybindings ohne Fehler",ok,e)
local function key(a) local r=Hekili:GetBindingForAction(a,true) return r end
local st=ns.state
chk("Leiste 1: Sternensog = 1",key("starsurge")=="1",key("starsurge"))
chk("ElvUI-Leiste 6: Sonnenzorn = Shift-3 (nicht 3)",key("solar_wrath")~="3" and key("solar_wrath")~="",key("solar_wrath"))
chk("ElvUI-Leiste 2 mit geänderter Seite: Mondschlag = Strg-5 (nicht F5)",key("lunar_strike")~="F5" and key("lunar_strike")~="",key("lunar_strike"))
chk("12. Knopf der Mondkin-Leiste: Sternenregen = '='",key("starfall")=="=",key("starfall"))
print(table.concat(R,"\n"))
