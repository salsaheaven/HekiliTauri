local st=ns.state
local R={}
local function chk(l,c,i) R[#R+1]=(c and "PASS " or "FAIL ")..l..(i~=nil and (" ["..tostring(i).."]") or "") end
local rm=ns.class.regenModel
chk("Regenmodell vorhanden",rm~=nil and rm.mainhand~=nil)
local fakebuff={expires=200}
local realbuff=st.buff
st.buff=setmetatable({doom_winds=fakebuff},{__index=realbuff})
local ok,v=pcall(rm.mainhand.value,103) chk("Haupthand-Schlag während Doom Winds",ok and v==5,v)
ok,v=pcall(rm.offhand.value,103) chk("Nebenhand-Schlag während Doom Winds",ok and v==5,v)
fakebuff.expires=0
ok,v=pcall(rm.mainhand.value,103) chk("Haupthand-Schlag ohne Doom Winds",ok and v==5,v)
st.buff=realbuff
print(table.concat(R,"\n"))
