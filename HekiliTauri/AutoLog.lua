-- AutoLog.lua (HekiliTauri 0.3.4)
-- Turns the combat log on automatically in dungeons, raids and when you attack a training dummy, and off again
-- afterwards (only if HekiliTauri turned it on). The logs are meant for checking the rotation afterwards.
-- Settings: /hekili -> General -> Automatic Combat Log.

local addon, ns = ...

local AutoLog = {}
ns.AutoLog = AutoLog

-- Training dummies of Legion/7.3.5 by NPC ID (cities, class halls, garrison) plus a name check for all others.
local dummyIDs = {
    [31144] = true, [31146] = true, [32541] = true, [32542] = true, [32543] = true, [32545] = true, [32546] = true,
    [32666] = true, [32667] = true, [44171] = true, [44389] = true, [44548] = true, [44614] = true, [44703] = true,
    [44794] = true, [44820] = true, [44848] = true, [44937] = true, [46647] = true, [48304] = true, [60197] = true,
    [64446] = true, [67127] = true, [70245] = true, [79414] = true, [79987] = true, [87317] = true, [87318] = true,
    [87320] = true, [87321] = true, [87322] = true, [87329] = true, [87760] = true, [87761] = true, [87762] = true,
    [88288] = true, [88289] = true, [88314] = true, [88316] = true, [88835] = true, [88836] = true, [88837] = true,
    [88967] = true, [89078] = true, [92164] = true, [92165] = true, [92166] = true, [92167] = true, [92168] = true,
    [92169] = true, [96442] = true, [97668] = true, [98581] = true, [100440] = true, [100441] = true, [102045] = true,
    [102048] = true, [102052] = true, [103397] = true, [103402] = true, [103404] = true, [107104] = true, [107202] = true,
    [107483] = true, [107555] = true, [107557] = true, [108420] = true, [109595] = true, [111824] = true, [113674] = true,
    [113676] = true, [113687] = true, [113858] = true, [113859] = true, [113860] = true, [113862] = true, [113863] = true,
    [113864] = true, [113871] = true, [113963] = true, [113964] = true, [113966] = true, [113967] = true, [114832] = true,
    [114840] = true,
}

local dummyNames = { "dummy", "attrappe", "mannequin", "muñeco", "манекен" }

function AutoLog.IsDummy( unit )
    unit = unit or "target"
    if not UnitExists( unit ) then return false end

    local guid = UnitGUID( unit )
    local npcID = guid and tonumber( guid:match( "^Creature%-%d+%-%d+%-%d+%-%d+%-(%d+)" ) or "" )
    if npcID and dummyIDs[ npcID ] then return true end

    local name = UnitName( unit )
    if name and not UnitIsPlayer( unit ) then
        name = name:lower()
        for _, part in ipairs( dummyNames ) do
            if name:find( part, 1, true ) then return true end
        end
    end
    return false
end

local startedBy -- "instance" / "dummy" while HekiliTauri turned the log on, otherwise nil

local function profile()
    local Hekili = _G[ addon ] -- looked up late: AutoLog.lua is loaded before Hekili.lua
    return Hekili and Hekili.DB and Hekili.DB.profile
end

local function say( text )
    print( "|cFF00CCFFHekiliTauri:|r " .. text )
end

local function start( reason )
    if LoggingCombat() then return end
    -- Advanced logging adds resources and positions to every line (needed to check Focus/Maelstrom etc.).
    if GetCVar( "advancedCombatLogging" ) ~= "1" then SetCVar( "advancedCombatLogging", 1 ) end
    LoggingCombat( true )
    startedBy = reason
    say( "Combat log |cFF00FF00on|r (" .. ( reason == "dummy" and "training dummy" or "instance" ) .. ") – Logs/WoWCombatLog.txt" )
end

local function stop( reason )
    if startedBy ~= reason then return end
    startedBy = nil
    if LoggingCombat() then
        LoggingCombat( false )
        say( "Combat log |cFFFF0000off|r." )
    end
end

function AutoLog.CheckZone()
    local p = profile()
    if not p then return end
    local _, itype = IsInInstance()
    local want = ( itype == "party" and p[ 'AutoLog Dungeons' ] ) or ( itype == "raid" and p[ 'AutoLog Raids' ] )

    if want then
        if startedBy == "dummy" then startedBy = "instance" end
        start( "instance" )
    else
        stop( "instance" )
    end
end

-- Fight journal: WoW writes every fight into one WoWCombatLog.txt and addons cannot create files or write into the
-- log. So every logged fight gets an entry in the SavedVariables (HekiliTauriDB.global.fightJournal) with time,
-- character, spec, talents, item level, zone and target. tools/logs/split.py uses it to cut the log into one file per
-- fight. Saved on logout or /reload.
local JOURNAL_MAX = 500
local current

local function talentString()
    local t = {}
    for tier = 1, 7 do
        local pick = 0
        for col = 1, 3 do
            local ok, _, _, _, selected = pcall( GetTalentInfo, tier, col, GetActiveSpecGroup and GetActiveSpecGroup() or 1 )
            if ok and selected then pick = col end
        end
        t[ tier ] = pick
    end
    return table.concat( t )
end

function AutoLog.Journal()
    local Hekili = _G[ addon ]
    local g = Hekili and Hekili.DB and Hekili.DB.global
    if not g then return nil end
    g.fightJournal = g.fightJournal or {}
    return g.fightJournal
end

local function journalStart()
    local j = AutoLog.Journal()
    if not j then return end
    local specID, specName = 0, "?"
    local si = GetSpecialization and GetSpecialization()
    if si then specID, specName = GetSpecializationInfo( si ) end
    local zone, _, _, difficulty = GetInstanceInfo()
    local _, ilvl = GetAverageItemLevel()
    current = {
        start = date( "%Y-%m-%d %H:%M:%S" ),
        logTime = date( "%m/%d %H:%M:%S" ), -- same format as the timestamps in WoWCombatLog.txt
        char = UnitName( "player" ), realm = GetRealmName(), class = select( 2, UnitClass( "player" ) ),
        specID = specID, spec = specName, talents = talentString(), ilvl = ilvl and floor( ilvl + 0.5 ) or 0,
        zone = zone, difficulty = difficulty, target = UnitName( "target" ), dummy = AutoLog.IsDummy( "target" ) or nil,
        version = _G[ addon ] and _G[ addon ].Version,
    }
    j[ #j + 1 ] = current
    while #j > JOURNAL_MAX do table.remove( j, 1 ) end
end

local function journalStop()
    if current then
        current.stop = date( "%Y-%m-%d %H:%M:%S" )
        current.logTimeEnd = date( "%m/%d %H:%M:%S" )
        current = nil
    end
end

function AutoLog.OnEnterCombat()
    local p = profile()
    if p and p[ 'AutoLog Dummies' ] and AutoLog.IsDummy( "target" ) then start( "dummy" ) end
    if LoggingCombat() then journalStart() end
end

function AutoLog.OnLeaveCombat()
    journalStop()
    if startedBy ~= "dummy" then return end
    -- Short pause, so that hitting the dummy again right away keeps one continuous log.
    local stopIt = function ()
        if startedBy == "dummy" and not UnitAffectingCombat( "player" ) then stop( "dummy" ) end
    end
    if C_Timer and C_Timer.After then C_Timer.After( 15, stopIt ) else stopIt() end
end

function AutoLog.StartedBy() return startedBy end
function AutoLog.Reset() startedBy = nil end

local f = CreateFrame( "Frame" )
f:RegisterEvent( "PLAYER_ENTERING_WORLD" )
f:RegisterEvent( "ZONE_CHANGED_NEW_AREA" )
f:RegisterEvent( "PLAYER_REGEN_DISABLED" )
f:RegisterEvent( "PLAYER_REGEN_ENABLED" )
f:SetScript( "OnEvent", function( self, event )
    if event == "PLAYER_REGEN_DISABLED" then AutoLog.OnEnterCombat()
    elseif event == "PLAYER_REGEN_ENABLED" then AutoLog.OnLeaveCombat()
    else AutoLog.CheckZone() end
end )
