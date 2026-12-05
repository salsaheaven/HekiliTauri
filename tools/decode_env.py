import os as _po  # HekiliTauri-Tools: Pfade relativ zum Repo (siehe docs/WERKZEUGE.md)
TOOLS=_po.path.dirname(_po.path.abspath(__file__))
_REPO=_po.path.dirname(TOOLS)
HROOT_DEF=_po.environ.get("HROOT",_po.path.join(_REPO,"HekiliTauri")).rstrip("/")+"/"
ORIG=_po.environ.get("HEKILI_ORIG",_po.path.join(_REPO,"..","Hekili-7.3.5.24","Hekili")).rstrip("/")+"/"
SIMC_BIN=_po.environ.get("SIMC",_po.path.join(_REPO,"..","simc","engine","simc"))

H=HROOT_DEF+""
lua.execute(r'''
bit = { band=function(a,b) return a & b end, bor=function(a,b) return a | b end,
 bxor=function(a,b) return a ~ b end, lshift=function(a,b) return (a << b) & 0xFFFFFFFF end,
 rshift=function(a,b) return (a & 0xFFFFFFFF) >> b end, bnot=function(a) return (~a) & 0xFFFFFFFF end }
string.gfind = string.gmatch
table.getn = function(t) return #t end
function strsub(...) return string.sub(...) end
function strbyte(...) return string.byte(...) end
function strchar(...) return string.char(...) end
function strlen(...) return string.len(...) end
function tinsert(...) return table.insert(...) end
function wipe(t) for k in pairs(t) do t[k]=nil end return t end
function strmatch(...) return string.match(...) end
function gsub(...) return string.gsub(...) end
function strsplit(d,s) local r={} for p in (s..d):gmatch("(.-)"..d:gsub("%p","%%%0")) do r[#r+1]=p end return table.unpack(r) end
unpack = table.unpack
sort=table.sort tremove=table.remove tconcat=table.concat floor=math.floor ceil=math.ceil min=math.min max=math.max mod=math.fmod abs=math.abs
function CreateFrame() local f={} setmetatable(f,{__index=function() return function() end end}) return f end
function GetTime() return 0 end
strrep=string.rep strfind=string.find format=string.format
loadstring=load
''')

def run(path):
    lua.execute(open(path,encoding='utf-8',errors='replace').read())
