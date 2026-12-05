local C=ns.class
local function keys(t) local r={} for k,v in pairs(t or {}) do if type(k)=="string" then r[#r+1]=k end end table.sort(r) return table.concat(r,",") end
__EXPORT={abilities=keys(C.abilities),auras=keys(C.auras),talents=keys(C.talents),traits=keys(C.traits),gear=keys(C.gearsets),resources=keys(C.resources),settings=""}
local s={} for _,v in ipairs(C.settings or {}) do s[#s+1]=v.name end __EXPORT.settings=table.concat(s,",")
