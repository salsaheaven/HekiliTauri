-- HealerCDs.lua (HekiliTauri 0.3.8)
-- Cooldown hints for Restoration Shaman and Restoration Druid. Hekili has no healer lists (SimC does not simulate
-- healers), so this is a small rule list of its own: it reads the health of the group or raid, incoming heals and
-- the damage the group took in the last seconds, and shows ONE icon with the cooldown that helps most right now,
-- plus a short reason. All thresholds are options: /hekili -> General -> Healer Cooldowns.
-- Spell IDs, cooldowns and durations: SimC 7.3.5 spell data (legion-dev), see docs/SPEC-NOTES.md.

local addon, ns = ...

local H = {}
ns.HealerCDs = H

local WINDOW = 5 -- seconds of group damage for "damage per second"

-- defaults; the live values are in the Hekili profile (Options.lua defaults), these are only the fallback
H.defaults = {
    ['Healer Enabled'] = true,
    ['Healer Injured Pct'] = 85,   -- "injured": below this health (incl. incoming heals)
    ['Healer Low Pct'] = 60,       -- "low": below this health
    ['Healer Critical Pct'] = 35,  -- single emergency
    ['Healer Low Count'] = 3,      -- party: this many low players = group in trouble
    ['Healer Low Share'] = 30,     -- raid: this share (%) of the raid low = group in trouble
    ['Healer Heavy DTPS'] = 4,     -- heavy damage: group loses this % of its total health per second
    ['Healer Out Of Combat'] = false,
    ['Healer Scale'] = 1,
}

local function profile()
    local Hekili = _G[ addon ] -- looked up late: this file is loaded before Hekili.lua
    return Hekili and Hekili.DB and Hekili.DB.profile
end

function H.Setting( key )
    local p = profile()
    local v = p and p[ key ]
    if v == nil then v = H.defaults[ key ] end
    return v
end

------------------------------------------------------------------------
-- Spells (SimC 7.3.5 spell data)
------------------------------------------------------------------------
H.spells = {
    -- Restoration Shaman
    healing_tide_totem   = 108280, -- 180 s, 10 s
    spirit_link_totem    = 98008,  -- 180 s, 6 s
    ascendance           = 114052, -- 180 s, 15 s (talent)
    ancestral_guidance   = 108281, -- 120 s, 10 s (talent)
    gift_of_the_queen    = 207778, -- 45 s, 2 s cast (artifact)
    healing_rain         = 73920,  -- 10 s cooldown, 10 s duration, 2 s cast
    cloudburst_totem     = 157153, -- 30 s, 15 s (talent)
    healing_stream_totem = 5394,   -- 30 s, 15 s
    riptide              = 61295,  -- 6 s, 15 s HoT
    -- Restoration Druid
    tranquility          = 740,    -- 180 s, 8 s channel
    ironbark             = 102342, -- 90 s, 12 s
    incarnation          = 33891,  -- Incarnation: Tree of Life, 180 s (talent)
    essence_of_ghanir    = 208253, -- 90 s, 8 s (artifact)
    flourish             = 197721, -- 60 s (talent)
    wild_growth          = 48438,  -- 10 s, 7 s HoT, 1.5 s cast
    swiftmend            = 18562,  -- 30 s charge
    cenarion_ward        = 102351, -- 30 s (talent)
    lifebloom            = 33763,  -- 15 s HoT
}

local SPEC_RSHAM, SPEC_RDRUID = 264, 105

------------------------------------------------------------------------
-- Group damage taken (combat log). 7.3.5 passes the combat log fields as event arguments.
------------------------------------------------------------------------
local dmg = {} -- { time, amount }
local GROUP_MASK = 0x00000007 -- COMBATLOG_OBJECT_AFFILIATION_MINE | PARTY | RAID
local TYPE_PLAYER = 0x00000400

function H.AddDamage( now, amount )
    dmg[ #dmg + 1 ] = { now, amount }
    if #dmg > 2000 then H.RecentDamage( now ) end -- keep the list short in long raid fights
end

function H.RecentDamage( now )
    local sum, keep = 0, 1
    for i = 1, #dmg do
        local d = dmg[ i ]
        if now - d[ 1 ] <= WINDOW then
            sum = sum + d[ 2 ]
            dmg[ keep ] = d
            keep = keep + 1
        end
    end
    for i = #dmg, keep, -1 do dmg[ i ] = nil end
    return sum
end

function H.CombatLog( now, subevent, destFlags, ... )
    if not destFlags or bit.band( destFlags, GROUP_MASK ) == 0 or bit.band( destFlags, TYPE_PLAYER ) == 0 then return end
    local amount
    if subevent == "SWING_DAMAGE" then
        amount = select( 1, ... )
    elseif subevent == "SPELL_DAMAGE" or subevent == "SPELL_PERIODIC_DAMAGE" or subevent == "RANGE_DAMAGE" or subevent == "DAMAGE_SHIELD" or subevent == "DAMAGE_SPLIT" then
        amount = select( 4, ... )
    elseif subevent == "ENVIRONMENTAL_DAMAGE" then
        amount = select( 2, ... )
    end
    amount = tonumber( amount )
    if amount and amount > 0 then H.AddDamage( now, amount ) end
end

------------------------------------------------------------------------
-- Snapshot of the group
------------------------------------------------------------------------
local function unitList()
    local list = {}
    if IsInRaid() then
        for i = 1, GetNumGroupMembers() do list[ #list + 1 ] = "raid" .. i end
    else
        list[1] = "player"
        for i = 1, GetNumSubgroupMembers() do list[ #list + 1 ] = "party" .. i end
    end
    return list
end

local function hasMyBuff( unit, spellID )
    for i = 1, 40 do
        local name, _, _, _, _, _, expires, caster, _, _, id = UnitBuff( unit, i )
        if not name then return false end
        if id == spellID and caster == "player" then return true, expires end
    end
    return false
end
H.HasMyBuff = hasMyBuff

function H.Snapshot()
    local s = { units = {}, n = 0, maxSum = 0, hpSum = 0 }
    local injuredPct = H.Setting( 'Healer Injured Pct' ) / 100
    local lowPct = H.Setting( 'Healer Low Pct' ) / 100
    local critPct = H.Setting( 'Healer Critical Pct' ) / 100
    s.injured, s.low, s.critical, s.minPct, s.raid = 0, 0, 0, 1, IsInRaid() and true or false

    for _, u in ipairs( unitList() ) do
        if UnitExists( u ) and UnitIsConnected( u ) and not UnitIsDeadOrGhost( u ) and ( UnitIsUnit( u, "player" ) or UnitInRange( u ) ) then
            local maxhp = UnitHealthMax( u )
            if maxhp and maxhp > 0 then
                local hp = UnitHealth( u ) + ( UnitGetIncomingHeals( u ) or 0 )
                local pct = math.min( 1, hp / maxhp )
                local role = UnitGroupRolesAssigned( u )
                s.units[ #s.units + 1 ] = { unit = u, pct = pct, tank = role == "TANK" }
                s.n = s.n + 1
                s.maxSum = s.maxSum + maxhp
                s.hpSum = s.hpSum + math.min( maxhp, hp )
                if pct < injuredPct then s.injured = s.injured + 1 end
                if pct < lowPct then s.low = s.low + 1 end
                if pct < critPct then s.critical = s.critical + 1 end
                if pct < s.minPct then s.minPct, s.minUnit = pct, u end
                if role == "TANK" and ( not s.tankPct or pct < s.tankPct ) then s.tankPct, s.tankUnit = pct, u end
            end
        end
    end
    s.avgPct = s.maxSum > 0 and ( s.hpSum / s.maxSum ) or 1
    s.dtps = s.maxSum > 0 and ( 100 * H.RecentDamage( GetTime() ) / WINDOW / s.maxSum ) or 0 -- % of group health per second
    s.combat = UnitAffectingCombat( "player" ) and true or false
    s.moving = GetUnitSpeed( "player" ) > 0
    return s
end

------------------------------------------------------------------------
-- Spell state
------------------------------------------------------------------------
function H.Known( key )
    local id = H.spells[ key ]
    return id and IsPlayerSpell( id ) or false
end

-- ready within the global cooldown (a cooldown that only shows the GCD counts as ready)
function H.Ready( key )
    if not H.Known( key ) then return false end
    local id = H.spells[ key ]
    local charges = GetSpellCharges( id )
    if charges and charges > 0 then return true end
    local start, duration = GetSpellCooldown( id )
    if not start or start == 0 or duration <= 1.5 then return true end
    return ( start + duration - GetTime() ) <= 0.25
end

-- the spell was cast within the last `seconds` (its cooldown started that recently)
function H.CastWithin( key, seconds )
    local start, duration = GetSpellCooldown( H.spells[ key ] )
    if not start or start == 0 or duration <= 1.5 then return false end
    return GetTime() - start <= seconds
end

local function buffUp( spellID )
    return hasMyBuff( "player", spellID )
end

------------------------------------------------------------------------
-- Rules: first match wins. Each returns key, reason (German, short), unit (optional)
------------------------------------------------------------------------
local function groupLow( s )
    if s.raid then return s.n > 0 and ( 100 * s.low / s.n ) >= H.Setting( 'Healer Low Share' ) end
    return s.low >= math.min( H.Setting( 'Healer Low Count' ), math.max( 1, s.n ) )
end

local function manyInjured( s )
    if s.raid then return s.n > 0 and ( 100 * s.injured / s.n ) >= H.Setting( 'Healer Low Share' ) end
    return s.injured >= math.min( 3, math.max( 1, s.n ) )
end

local function heavy( s ) return s.dtps >= H.Setting( 'Healer Heavy DTPS' ) end

local function pct( x ) return string.format( "%d%%", math.floor( x * 100 + 0.5 ) ) end

H.rules = {}

H.rules[ SPEC_RSHAM ] = function( s, R )
    -- totems and Ascendance: active while their cooldown started less than their duration ago (HTT 10 s, Ascendance 15 s)
    local htt, asc = H.CastWithin( "healing_tide_totem", 10 ), H.CastWithin( "ascendance", 15 )
    -- a few players fall far behind while the rest is fine: share the health
    if s.critical >= 1 and s.avgPct >= 0.6 and R( "spirit_link_totem" ) then
        return "spirit_link_totem", "Einzelne sehr niedrig (" .. pct( s.minPct ) .. "), Rest stabil", s.minUnit
    end
    if groupLow( s ) then
        if not asc and ( heavy( s ) or s.avgPct < 0.6 ) and R( "healing_tide_totem" ) then
            return "healing_tide_totem", s.low .. " Spieler niedrig, Schnitt " .. pct( s.avgPct )
        end
        if not htt and heavy( s ) and R( "ascendance" ) then
            return "ascendance", "Anhaltend hoher Schaden, Heilungsflut nicht bereit"
        end
        if R( "ancestral_guidance" ) then
            return "ancestral_guidance", s.low .. " Spieler niedrig"
        end
        if heavy( s ) and not htt and not asc and R( "spirit_link_totem" ) then
            return "spirit_link_totem", "Gruppe niedrig, hoher Schaden"
        end
    end
    if manyInjured( s ) then
        if R( "gift_of_the_queen" ) then return "gift_of_the_queen", s.injured .. " Spieler verletzt" end
        if R( "healing_rain" ) and not s.moving then return "healing_rain", s.injured .. " Spieler verletzt" end
    end
    if s.combat and R( "cloudburst_totem" ) then
        return "cloudburst_totem", "Totem für kommenden Schaden"
    end
    if s.injured >= 1 and R( "healing_stream_totem" ) then
        return "healing_stream_totem", "Jemand verletzt"
    end
    if s.combat and s.tankUnit and R( "riptide" ) and not hasMyBuff( s.tankUnit, 61295 ) then
        return "riptide", "Springflut auf den Tank", s.tankUnit
    end
end

H.rules[ SPEC_RDRUID ] = function( s, R )
    local crit = H.Setting( 'Healer Critical Pct' ) / 100
    local tree = buffUp( 117679 ) or H.CastWithin( "incarnation", 30 ) -- Tree of Life form lasts 30 s (117679)
    if s.critical >= 1 and R( "ironbark" ) then
        local u = ( s.tankPct and s.tankPct < crit ) and s.tankUnit or s.minUnit
        return "ironbark", "Sehr niedrig (" .. pct( s.minPct ) .. ")", u
    end
    if groupLow( s ) then
        if ( heavy( s ) or s.avgPct < 0.5 ) and R( "tranquility" ) then
            return "tranquility", s.low .. " Spieler niedrig, Schnitt " .. pct( s.avgPct ) .. ( s.moving and " (stehen bleiben)" or "" )
        end
        if not tree and R( "incarnation" ) then
            return "incarnation", s.low .. " Spieler niedrig"
        end
        -- Wild Growth HoTs are ticking (cast within its 7 s duration): Essence of G'Hanir / Flourish
        if H.CastWithin( "wild_growth", 6 ) then
            if R( "essence_of_ghanir" ) then return "essence_of_ghanir", "Wildwuchs läuft, Gruppe niedrig" end
            if R( "flourish" ) then return "flourish", "Wildwuchs läuft, Gruppe niedrig" end
        end
    end
    if manyInjured( s ) and R( "wild_growth" ) and not s.moving then
        return "wild_growth", s.injured .. " Spieler verletzt"
    end
    if s.critical >= 1 and R( "swiftmend" ) then
        return "swiftmend", "Sehr niedrig (" .. pct( s.minPct ) .. ")", s.minUnit
    end
    if s.combat and s.tankUnit then
        if R( "cenarion_ward" ) and not hasMyBuff( s.tankUnit, 102351 ) and not hasMyBuff( s.tankUnit, 102352 ) then
            return "cenarion_ward", "Blutblüte-Ward auf den Tank", s.tankUnit
        end
        if H.Known( "lifebloom" ) and not hasMyBuff( s.tankUnit, 33763 ) then
            return "lifebloom", "Blühendes Leben auf den Tank", s.tankUnit
        end
    end
end

function H.Evaluate( specID, s )
    local rule = H.rules[ specID ]
    if not rule then return nil end
    return rule( s, H.Ready )
end

------------------------------------------------------------------------
-- Display: one icon with the reason underneath; moves with Hekili's lock (/hekili -> Lock)
------------------------------------------------------------------------
local frame

local function currentSpec()
    local i = GetSpecialization()
    return i and GetSpecializationInfo( i ) or nil
end

local function buildFrame()
    if frame then return frame end
    frame = CreateFrame( "Frame", "HekiliTauriHealerCDs", UIParent )
    frame:SetSize( 52, 52 )
    frame:SetMovable( true )
    frame:SetClampedToScreen( true )
    frame:RegisterForDrag( "LeftButton" )
    frame:SetScript( "OnDragStart", function( self ) if self:IsMovable() then self:StartMoving() end end )
    frame:SetScript( "OnDragStop", function( self )
        self:StopMovingOrSizing()
        local p = profile()
        if p then
            local point, _, rel, x, y = self:GetPoint()
            p[ 'Healer Position' ] = { point, rel, x, y }
        end
    end )
    frame.icon = frame:CreateTexture( nil, "ARTWORK" )
    frame.icon:SetAllPoints()
    frame.text = frame:CreateFontString( nil, "OVERLAY", "GameFontHighlightSmall" )
    frame.text:SetPoint( "TOP", frame, "BOTTOM", 0, -2 )
    frame.text:SetWidth( 220 )
    frame.target = frame:CreateFontString( nil, "OVERLAY", "GameFontNormalSmall" )
    frame.target:SetPoint( "BOTTOM", frame, "TOP", 0, 2 )
    frame:Hide()
    return frame
end

function H.ApplyLayout()
    local f = buildFrame()
    local p = profile()
    f:ClearAllPoints()
    local pos = p and p[ 'Healer Position' ]
    if pos then f:SetPoint( pos[1], UIParent, pos[2], pos[3], pos[4] ) else f:SetPoint( "CENTER", UIParent, "CENTER", 0, -180 ) end
    f:SetScale( H.Setting( 'Healer Scale' ) or 1 )
    local locked = p and p.Locked
    f:EnableMouse( not locked )
end

H.current = nil

function H.Update()
    local f = buildFrame()
    local spec = currentSpec()
    H.active = H.Setting( 'Healer Enabled' ) and H.rules[ spec ] and true or false
    if not H.active then
        f:Hide(); H.current = nil
        return
    end
    local s = H.Snapshot()
    local key, reason, unit
    if s.combat or H.Setting( 'Healer Out Of Combat' ) then
        key, reason, unit = H.Evaluate( spec, s )
    end
    H.current = key
    local p = profile()
    if not key then
        if p and not p.Locked then
            -- unlocked: keep a placeholder visible so the frame can be moved
            f.icon:SetTexture( "Interface\\Icons\\INV_Misc_QuestionMark" )
            f.text:SetText( "Heiler-Cooldowns (ziehen zum Verschieben)" )
            f.target:SetText( "" )
            f:Show()
        else
            f:Hide()
        end
        return
    end
    f.icon:SetTexture( GetSpellTexture( H.spells[ key ] ) )
    f.text:SetText( reason or "" )
    f.target:SetText( unit and UnitName( unit ) or "" )
    f:Show()
end

local ev = CreateFrame( "Frame" )
ev:RegisterEvent( "PLAYER_LOGIN" )
ev:RegisterEvent( "PLAYER_SPECIALIZATION_CHANGED" )
ev:RegisterEvent( "COMBAT_LOG_EVENT_UNFILTERED" )
ev:SetScript( "OnEvent", function( self, event, ... )
    if event == "COMBAT_LOG_EVENT_UNFILTERED" then
        if not H.active then return end -- other specs: no damage bookkeeping
        -- timestamp, subevent, hideCaster, srcGUID, srcName, srcFlags, srcRaidFlags, dstGUID, dstName, dstFlags, dstRaidFlags, ...
        local _, subevent, _, _, _, _, _, _, _, dstFlags, _ = ...
        H.CombatLog( GetTime(), subevent, dstFlags, select( 12, ... ) )
    elseif event == "PLAYER_LOGIN" then
        H.ApplyLayout()
    end
end )

local elapsed = 0
ev:SetScript( "OnUpdate", function( self, e )
    elapsed = elapsed + e
    if elapsed < 0.2 then return end
    elapsed = 0
    local ok, err = pcall( H.Update )
    if not ok and not H.errorShown then
        H.errorShown = true
        print( "|cFF00CCFFHekiliTauri|r Healer cooldowns: " .. tostring( err ) )
    end
end )
