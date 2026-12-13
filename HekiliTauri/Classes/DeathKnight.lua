-- Druid.lua
-- May 2017

local addon, ns = ...
local Hekili = _G[ addon ]

local class = ns.class
local state = ns.state

local addHook = ns.addHook

local addAbility = ns.addAbility
local modifyAbility = ns.modifyAbility
local addHandler = ns.addHandler

local addAura = ns.addAura
local modifyAura = ns.modifyAura

local addGearSet = ns.addGearSet
local addGlyph = ns.addGlyph
local addMetaFunction = ns.addMetaFunction
local addResourceMetaFunction = ns.addResourceMetaFunction
local addPet = ns.addPet
local addTalent = ns.addTalent
local addTrait = ns.addTrait
local addResource = ns.addResource
local addStance = ns.addStance

local addSetting = ns.addSetting
local addToggle = ns.addToggle

local registerCustomVariable = ns.registerCustomVariable
local registerInterrupt = ns.registerInterrupt

local removeResource = ns.removeResource

local setArtifact = ns.setArtifact
local setClass = ns.setClass
local setPotion = ns.setPotion
local setRole = ns.setRole
local setRegenModel = ns.setRegenModel
local setTalentLegendary = ns.setTalentLegendary

local setRechecks = ns.setRechecks

local RegisterEvent = ns.RegisterEvent
local RegisterUnitEvent = ns.RegisterUnitEvent

local storeDefault = ns.storeDefault

local PTR = ns.PTR or false


local tinsert, tsort, twipe = table.insert, table.sort, table.wipe


-- This table gets loaded only if there's a supported class/specialization.
if (select(2, UnitClass('player')) == 'DEATHKNIGHT') then

    ns.initializeClassModule = function ()

        setClass( "DEATHKNIGHT" )

        -- Resources
        addResource( "runic_power", SPELL_POWER_RUNIC_POWER, true )
        addResource( "runes", SPELL_POWER_RUNES, true )

        setRegenModel( {
            frost_mh = {
                resource    = 'runic_power',
                spec        = 'frost',
                talent      = 'runic_attenuation',
                setting     = 'forecast_swings',

                last = function ()
                    local t = state.query_time - state.swings.mainhand
                    t = floor( t / state.swings.mainhand_speed )

                    return state.swings.mainhand + ( t * state.swings.mainhand_speed )
                end,

                interval = 'mainhand_speed',
                value = 1
            },

            frost_oh = {
                resource    = 'runic_power',
                spec        = 'frost',
                talent      = 'runic_attenuation',
                setting     = 'forecast_swings',

                last = function ()
                    local t = state.query_time - state.swings.offhand
                    t = ceil( t / state.swings.offhand_speed )

                    return state.swings.offhand + ( t * state.swings.offhand_speed )
                end,
                interval = 'offhand_speed',
                value = 1
            },

            breath = {
                resource    = 'runic_power',
                spec        = 'frost',
                aura        = 'breath_of_sindragosa',
                setting     = 'forecast_breath',

                last = function ()
                    return state.buff.breath_of_sindragosa.applied + floor( state.query_time - state.buff.breath_of_sindragosa.applied )
                end,

                stop = function ( x ) return x < 15 end,

                interval = 1,
                value = -15
            },

            hungering_rp = {
                resource    = 'runic_power',
                spec        = 'frost',
                talent      = 'hungering_rune_weapon',
                aura        = 'hungering_rune_weapon',

                last = function ()
                    -- HekiliTauri 0.3.6: ticks every 1.5 s from application (was a 1 s phase)
                    local a = state.buff.hungering_rune_weapon.applied
                    return a + floor( ( state.query_time - a ) / 1.5 ) * 1.5
                end,

                interval = 1.5,
                value = 5
            },

            hungering_rune = {
                resource    = 'runes',
                spec        = 'frost',
                talent      = 'hungering_rune_weapon',
                aura        = 'hungering_rune_weapon',

                last = function ()
                    -- HekiliTauri 0.3.6: ticks every 1.5 s from application (was a 1 s phase)
                    local a = state.buff.hungering_rune_weapon.applied
                    return a + floor( ( state.query_time - a ) / 1.5 ) * 1.5
                end,

                fire = function ( time, val )
                    local r = state.runes

                    r.expiry[6] = 0
                    table.sort( r.expiry )
                end,

                stop = function ( x )
                    return x == 6
                end,

                interval = 1.5,
                value = 1
            },

            rune_regen = {
                resource = 'runes',

                last = function ()
                    return state.query_time
                end,
    
                interval = function( time, val )
                    local r = state.runes

                    if val == 6 then return -1 end

                    return r.expiry[ val + 1 ] - time
                end,

                fire = function( time, val )
                    local r = state.runes 
                    local v = r.actual

                    if v == 6 then return end

                    r.expiry[ v + 1 ] = 0
                    table.sort( r.expiry )
                end,
    
                stop = function( x )
                    return x == 6
                end,

                value = 1,    
            }
        } )


        registerCustomVariable( 'runes', setmetatable(
            {
                expiry = { 0, 0, 0, 0, 0, 0 },
                cooldown = 10,
                regen = 0,
                max = 6,
                forecast = {},
                fcount = 0,
                times = {},
                values = {},

                reset = function()
                    local t = state.runes

                    for i = 1, 6 do
                        local start, duration, ready = GetRuneCooldown( i )
                        t.expiry[ i ] = ready and 0 or start + duration
                        t.cooldown = duration
                    end

                    table.sort( t.expiry )

                    t.actual = nil
                end,

                gain = function( amount )
                    local t = state.runes

                    for i = 1, amount do
                        t.expiry[ 7 - i ] = 0
                    end
                    table.sort( t.expiry )

                    t.actual = nil
                end,

                spend = function( amount )
                    local t = state.runes

                    for i = 1, amount do
                        t.expiry[ 1 ] = ( t.expiry[ 4 ] > 0 and t.expiry[ 4 ] or state.query_time ) + t.cooldown
                        table.sort( t.expiry )
                    end

                    t.actual = nil
                end,
            },
            {
                __index = function( t, k, v )
                    if k == 'actual' then
                        local amount = 0

                        for i = 1, 6 do
                            amount = amount + ( t.expiry[i] <= state.query_time and 1 or 0 )
                        end

                        return amount

                    elseif k == 'current' then
                        -- If this is a modeled resource, use our lookup system.
                        if t.forecast and t.fcount > 0 then
                            local q = state.query_time
                            local index, slice

                            if t.values[ q ] then return t.values[ q ] end

                            for i = 1, t.fcount do
                                local v = t.forecast[ i ]
                                if v.t <= q then
                                    index = i
                                    slice = v
                                else
                                    break
                                end
                            end

                            -- We have a slice.
                            if index and slice then
                                t.values[ q ] = max( 0, min( t.max, slice.v ) )
                                return t.values[ q ]
                            end
                        end

                        return t.actual

                    elseif k == 'time_to_next' then
                        return t[ 'time_to_' .. t.current + 1 ]

                    elseif k == 'time_to_max' then
                        return t.current == 6 and 0 or max( 0, t.expiry[6] - state.query_time )

                    else
                        local amount = k:match( "time_to_(%d+)" )
                        amount = amount and tonumber( amount )

                        if amount then
                            if amount > 6 then return 3600
                            elseif amount <= t.current then return 0 end

                            if t.forecast and t.fcount > 0 then
                                local q = state.query_time
                                local index, slice

                                if t.times[ amount ] then return max( 0, t.times[ amount ] - q ) end

                                if t.regen == 0 then
                                    for i = 1, t.fcount do
                                        local v = t.forecast[ i ]
                                        if v.v >= amount then
                                            t.times[ amount ] = v.t
                                            return max( 0, t.times[ amount ] - q )
                                        end
                                    end
                                    t.times[ amount ] = q + 3600
                                    return max( 0, t.times[ amount ] - q )
                                end

                                for i = 1, t.fcount do
                                    local slice = t.forecast[ i ]
                                    local after = t.forecast[ i + 1 ]
                                    
                                    if slice.v >= amount then
                                        t.times[ amount ] = slice.t
                                        return max( 0, t.times[ amount ] - q )

                                    elseif after and after.v >= amount then
                                        -- Our next slice will have enough resources.  Check to see if we'd regen enough in-between.
                                        local time_diff = after.t - slice.t
                                        local deficit = amount - slice.v
                                        local regen_time = deficit / t.regen

                                        if regen_time < time_diff then
                                            t.times[ amount ] = ( slice.t + regen_time )
                                        else
                                            t.times[ amount ] = after.t
                                        end                        
                                        return max( 0, t.times[ amount ] - q )
                                    end
                                end
                                t.times[ amount ] = q + 3600
                                return max( 0, t.times[ amount ] - q )
                            end

                            return max( 0, t.expiry[ amount ] - state.query_time )
                        end
                    end
                end
            } ) )

        local rp_spent_since_pof = 0
        local virtual_rp_spent_since_pof = 0

        local function runeSpender( amount, resource )
            if resource == 'runes' then
                local r = state.runes

                r.actual = nil

                r.spend( amount )

                local spendMod = state.spec.unholy and ( 1 + ( state.artifact.runic_tattoos.rank * 0.0333 ) ) or 1

                state.gain( amount * 10 * spendMod, 'runic_power' )

                if state.spec.frost and state.talent.gathering_storm.enabled and state.buff.remorseless_winter.up then
                    state.buff.remorseless_winter.expires = state.buff.remorseless_winter.expires + ( 0.5 * amount )
                    if state.buff.gathering_storm.down then
                        state.applyBuff( "gathering_storm", state.buff.remorseless_winter.remains, math.min( 10, amount ) )
                    else
                        state.buff.gathering_storm.expires = state.buff.remorseless_winter.expires
                        state.buff.gathering_storm.count = math.min( 10, state.buff.gathering_storm.count + amount )
                    end
                end

                if state.spec.unholy and state.set_bonus.tier20_4pc == 1 then
                    state.setCooldown( 'army_of_the_dead', state.cooldown.army_of_the_dead.remains - ( 6 * amount ) )
                end

            elseif resource == 'runic_power' then
                -- HekiliTauri 0.3.5: Red Thirst (205723): 1 s off Vampiric Blood per 6 RP spent (sc_death_knight.cpp).
                if state.spec.blood and state.talent.red_thirst.enabled and amount > 0 then
                    state.setCooldown( 'vampiric_blood', math.max( 0, state.cooldown.vampiric_blood.remains - amount / 6 ) )
                end
                if state.set_bonus.tier20_2pc == 1 and state.buff.pillar_of_frost.up then
                    virtual_rp_spent_since_pof = virtual_rp_spent_since_pof + amount

                    while( virtual_rp_spent_since_pof > 40 ) do
                        state.applyBuff( 'pillar_of_frost', state.buff.pillar_of_frost.remains + 1 )
                        virtual_rp_spent_since_pof = virtual_rp_spent_since_pof - 40
                    end
                end
            end
        end

        local function runeGainer( amount, resource )
            if resource == 'runes' then
                local r = state.runes
                
                r.actual = nil

                r.gain( amount )
            end
        end

        addHook( 'spend', runeSpender )
        addHook( 'spendResources', runeSpender )
        addHook( 'gain', runeGainer )

        addMetaFunction( 'state', 'rune', function () return runes.current end )

        addPet( 'ghoul' )
        addPet( 'abomination' )

        addPet( 'army_of_the_dead' )

        addPet( 'gargoyle' )
        addPet( 'valkyr_battlemaiden' )

        registerCustomVariable( "last_army", 0 )
        registerCustomVariable( "last_valkyr", 0 )
        registerCustomVariable( "last_gargoyle", 0 )
        registerCustomVariable( "last_transform", 0 )


        RegisterUnitEvent( "UNIT_SPELLCAST_SUCCEEDED", function( _, unit, spell, _, _, spellID )

            if unit ~= 'player' then return end

            if spellID == class.abilities.army_of_the_dead.id then
                state.last_army = GetTime()
            
            elseif spellID == class.abilities.dark_arbiter.id then
                state.last_valkyr = GetTime()

            elseif spellID == class.abilities.dark_transformation.id then
                state.last_transform = GetTime()

            elseif spellID == class.abilities.summon_gargoyle.id then
                state.last_gargoyle = GetTime()

            elseif spellID == class.abilities.pillar_of_frost.id then
                rp_spent_since_pof = 0
                virtual_rp_spent_since_pof = 0
            end

        end )


        addHook( 'reset_precast', function ()
            state.runes.reset()

            state.runic_power.regen = 0

            state.pet.valkyr_battlemaiden.expires = state.last_valkyr > 0 and state.last_valkyr + 20 or 0
            state.pet.army_of_the_dead.expires = state.last_army > 0 and state.last_army + 40 or 0

            virtual_rp_spent_since_pof = rp_spent_since_pof

            if state.talent.sludge_belcher.enabled then
                if UnitExists( 'pet' ) then state.pet.abomination.expires = state.query_time + 3600
                else state.pet.abomination.expires = 0 end
                state.pet.ghoul.expires = 0
            else
                if UnitExists( 'pet' ) then state.pet.ghoul.expires = state.query_time + 3600
                else state.pet.ghoul.expires = 0 end
                state.pet.abomination.expires = 0
            end

        end )


        setPotion( "old_war" )
        setRole( state.spec.blood and 'tank' or 'attack' )

        addHook( 'specializationChanged', function ()
            setPotion( 'old_war' )
            setRole( state.spec.blood and 'tank' or 'attack' )
            if state.spec.frost then
                -- class.NoGCD = true
            else
                class.NoGCD = nil
            end
        end )


        -- Talents: Unholy
        --[[ All Will Serve: Your Raise Dead spell summons an additional skeletal minion, and its cooldown is removed. ]]
        addTalent( "all_will_serve", 194916 ) -- 22024

        --[[ Asphyxiate: Lifts the enemy target off the ground, crushing their throat with dark energy and stunning them for 5 sec. ]]
        addTalent( "asphyxiate", 108194 ) -- 22524

        --[[ Blighted Rune Weapon: Your next 5 auto attacks infect your target with 2 Festering Wounds. ]]
        addTalent( "blighted_rune_weapon", 194918 ) -- 22029

        --[[ Bursting Sores: Festering Wounds deal 50% more damage when burst, and all enemies within 8 yds of a burst Festering Wound suffer 4,728 Shadow damage. ]]
        addTalent( "bursting_sores", 207264 ) -- 22025

        --[[ Castigator: Each Festering Strike critical strike applies 2 additional Festering Wounds.  Each Scourge Strike critical strike bursts 1 additional Festering Wound. ]]
        addTalent( "castigator", 207305 ) -- 22518

        --[[ Clawing Shadows: Deals 10371.3 to 11461.9 Shadow damage and causes 1 Festering Wound to burst. ]]
        addTalent( "clawing_shadows", 207311 ) -- 22520

        --[[ Corpse Shield: For the next 10 sec, 90% of all damage you take is transferred to your ghoul.  If your ghoul is slain while this spell is active, it cannot be resummoned for 30 seconds. ]]
        addTalent( "corpse_shield", 207319 ) -- 22530

        --[[ Dark Arbiter: Summon a Val'kyr to attack the target for 15 sec. The Val'kyr will gain 1% increased damage for every 1 Runic Power you spend. ]]
        addTalent( "dark_arbiter", 207349 ) -- 22030

        --[[ Debilitating Infestation: Outbreak reduces the movement speed of all affected enemies by 50% for 3 sec. ]]
        addTalent( "debilitating_infestation", 207316 ) -- 22526

        --[[ Defile: Defile the targeted ground, dealing 29,414 Shadowfrost damage to all enemies over 10 sec.  Every 1 sec, if any enemies are standing in the Defile, it grows in size and increases your Mastery by 46, stacking up to 10 times.  While you remain within your Defile, your Scourge Strike will hit all enemies near the target. ]]
        addTalent( "defile", 152280 ) -- 22110

        --[[ Ebon Fever: Virulent Plague deals 20% more damage over time in half the duration. ]]
        addTalent( "ebon_fever", 207269 ) -- 22026

        --[[ Epidemic: Causes each of your Virulent Plagues within 100 yds to flare up, dealing 8,352 Shadow damage to the infected enemy, and an additional 1,531 Shadow damage to all other enemies near them. ]]
        addTalent( "epidemic", 207317 ) -- 22027

        --[[ Infected Claws: Your ghoul's Claw attack has a 35% chance to cause a Festering Wound on the target. ]]
        addTalent( "infected_claws", 207272 ) -- 22536

        --[[ Lingering Apparition: You move 30% faster during Wraith Walk, and its cooldown is reduced by 15 sec. ]]
        addTalent( "lingering_apparition", 212763 ) -- 22022

        --[[ Necrosis: Dealing damage with Death Coil causes your next Scourge Strike to deal 40% increased damage. ]]
        addTalent( "necrosis", 207346 ) -- 22534

        --[[ Pestilent Pustules: Every 8 Festering Wounds you burst, you gain 1 Rune. ]]
        addTalent( "pestilent_pustules", 194917 ) -- 22028

        --[[ Shadow Infusion: While your ghoul is not transformed, Death Coil will also reduce the remaining cooldown of Dark Transformation by 5 sec. ]]
        addTalent( "shadow_infusion", 198943 ) -- 22532

        --[[ Sludge Belcher: Raise Dead now summons an abomination instead of a ghoul, with improved innate abilities. ]]
        addTalent( "sludge_belcher", 207313 ) -- 22522

        --[[ Soul Reaper: Strike an enemy's soul for 24934.1 to 27381.1 Shadow damage, afflicting them with Soul Reaper for 5 sec.  Bursting a Festering Wound on an enemy afflicted by Soul Reaper grants 7% Haste for 15 sec, stacking up to 3 times. ]]
        addTalent( "soul_reaper", 130736 ) -- 22538

        --[[ Spell Eater: Your Anti-Magic Shell is 20% larger and lasts 5 sec longer. ]]
        addTalent( "spell_eater", 207321 ) -- 22528

        --[[ Unholy Frenzy: When a Festering Wound bursts, you gain 100% increased attack speed for 2.5 sec. ]]
        addTalent( "unholy_frenzy", 207289 ) -- 22516


        -- Talents: Frost
        --[[ Abomination's Might: Obliterate critical strikes have a 20% chance to drive lesser enemies to the ground, stunning them for 2 sec. Players are Dazed for 5 sec instead. ]]
        addTalent( "abominations_might", 207161 ) -- 22521

        --[[ Avalanche: While Pillar of Frost is active, your melee critical strikes cause jagged icicles to fall on your nearby enemies, dealing 2,347 Frost damage. ]]
        addTalent( "avalanche", 207142 ) -- 22519

        --[[ Blinding Sleet: Targets in a cone in front of you are blinded, causing them to wander disoriented for 4 sec. Damage may cancel the effect. ]]
        addTalent( "blinding_sleet", 207167 ) -- 22523

        --[[ Breath of Sindragosa: Continuously deal 13,494 Shadowfrost damage every 1 sec to enemies in a cone in front of you. Deals reduced damage to secondary targets. You will continue breathing until your Runic Power is exhausted or you cancel the effect.   ]]
        addTalent( "breath_of_sindragosa", 152279 ) -- 22109

        --[[ Freezing Fog: Howling Blast and Frost Fever deal 30% increased damage. ]]
        addTalent( "freezing_fog", 207060 ) -- 22019

        --[[ Frostscythe: A sweeping attack that strikes all enemies in front of you for 5130.8 to 5805.7 Frost damage. This attack benefits from Killing Machine. Critical strikes with Frostscythe deal 4 times normal damage. ]]
        addTalent( "frostscythe", 207230 ) -- 22531

        --[[ Frozen Pulse: While you have fewer than 2 full Runes, your auto attacks radiate intense cold, inflicting 3,099 Frost damage on all nearby enemies. ]]
        addTalent( "frozen_pulse", 194909 ) -- 22020

        --[[ Gathering Storm: Each Rune spent during Remorseless Winter increases its damage by 15%, and extends its duration by 0.5 sec. ]]
        addTalent( "gathering_storm", 194912 ) -- 22535

        --[[ Glacial Advance: Summon glacial spikes from the ground that advance forward, each dealing 17,599 Frost damage to enemies near their eruption point. ]]
        addTalent( "glacial_advance", 194913 ) -- 22537

        --[[ Horn of Winter: Blow the Horn of Winter, gaining 2 runes and generating 20 Runic Power. ]]
        addTalent( "horn_of_winter", 57330 ) -- 22021

        --[[ Hungering Rune Weapon: Empower your rune weapon, gaining 1 Rune and 5 Runic Power instantly and every 1.5 sec for 15 sec. ]]
        addTalent( "hungering_rune_weapon", 207127 ) -- 22517

        --[[ Icecap: Your Frost Strike and Obliterate critical strikes reduce the remaining cooldown of Pillar of Frost by 1.0 sec. ]]
        addTalent( "icecap", 207126 ) -- 22515

        --[[ Icy Talons: Frost Strike also increases your melee attack speed by 10% for 6 sec, stacking up to 3 times. ]]
        addTalent( "icy_talons", 194878 ) -- 22017

        --[[ Murderous Efficiency: Consuming the Killing Machine effect has a 65% chance to cause you to gain 1 Rune. ]]
        addTalent( "murderous_efficiency", 207061 ) -- 22018

        --[[ Obliteration: For the next 8 sec, every Frost Strike hit triggers Killing Machine, and Obliterate costs 1 less Rune. ]]
        addTalent( "obliteration", 207256 ) -- 22023

        --[[ Permafrost: When you deal damage with auto attacks, gain an absorb shield equal to 30% of the damage dealt. ]]
        addTalent( "permafrost", 207200 ) -- 22529

        --[[ Runic Attenuation: Auto attacks generate 1 Runic Power. ]]
        addTalent( "runic_attenuation", 207104 ) -- 22533

        --[[ Shattering Strikes: If there are 5 stacks of Razorice on the target, Frost Strike will consume them and deal 40% additional damage. ]]
        addTalent( "shattering_strikes", 207057 ) -- 22016

        --[[ Volatile Shielding: Your Anti-Magic Shell turns your enemies' magic against them, absorbing 35% more damage, but generating no Runic Power.    When it expires, 25% of all damage absorbed is dealt as Shadow damage divided among nearby enemies. ]]
        addTalent( "volatile_shielding", 207188 ) -- 22527

        addTalent( "inexorable_assault", 253593 ) 
        addAura( "inexorable_assault", 253595, "duration", 10, "max_stack", 10 )

        --[[ Winter is Coming: Enemies struck 5 times by Remorseless Winter while your Pillar of Frost is active are stunned for 4 sec. ]]
        addTalent( "winter_is_coming", 207170 ) -- 22525


        -- Traits (Frost)
        addTrait( "ambidexterity", 189092 )
        addTrait( "bad_to_the_bone", 189147 )
        addTrait( "blades_of_frost", 218931 )
        addTrait( "blast_radius", 189086 )
        addTrait( "chill_of_the_grave", 205209 )
        addTrait( "cold_as_ice", 189080 )
        addTrait( "concordance_of_the_legionfall", 239042 )
        addTrait( "crystalline_swords", 189186 )
        addTrait( "dead_of_winter", 189164 )
        addTrait( "ferocity_of_the_ebon_blade", 241047 )
        addTrait( "frozen_core", 189179 )
        addTrait( "frozen_skin", 204875 )
        addTrait( "frozen_soul", 189184 )
        addTrait( "hypothermia", 189185 )
        addTrait( "ice_in_your_veins", 189154 )
        addTrait( "mirror_ball", 189180 )
        addTrait( "nothing_but_the_boots", 189144 )
        addTrait( "overpowered", 189097 )
        addTrait( "runefrost", 238043 )
        addTrait( "runic_chills", 238079 )
        addTrait( "sindragosas_fury", 190778 )
        addTrait( "soulbiter", 214904 )
        addTrait( "thronebreaker", 238115 )


        -- Traits (Unholy)
        addTrait( "apocalypse", 220143 )
        addTrait( "armies_of_the_damned", 191731 )
        addTrait( "black_claws", 238116 )
        addTrait( "concordance_of_the_legionfall", 239042 )
        addTrait( "cunning_of_the_ebon_blade", 241050 )
        addTrait( "deadliest_coil", 191419 )
        addTrait( "deadly_durability", 191565 )
        addTrait( "deaths_harbinger", 238080 )
        addTrait( "double_doom", 191741 )
        addTrait( "eternal_agony", 208598 )
        addTrait( "feast_of_souls", 218280 )
        addTrait( "fleshsearer", 214906 )
        addTrait( "gravitational_pull", 191721 )
        addTrait( "lash_of_shadows", 238044 )
        addTrait( "plaguebearer", 191485 )
        addTrait( "portal_to_the_underworld", 191637 )
        addTrait( "rotten_touch", 191442 )
        addTrait( "runic_tattoos", 191592 )
        addTrait( "scourge_of_worlds", 191747 )
        addTrait( "scourge_the_unbeliever", 191494 )
        addTrait( "the_darkest_crusade", 191488 )
        addTrait( "the_shambler", 191760 )
        addTrait( "unholy_endurance", 191584 )


        -- Auras
        addAura( "aggramars_stride", 207438, "duration", 3600 )
        addAura( "antimagic_shell", 48707, "duration", 5 )
            modifyAura( "antimagic_shell", "duration", function( x ) return x + ( talent.spell_eater.enabled and 5 or 0 ) end )
        addAura( "army_of_the_dead", 42650, "duration", 4 )
        addAura( "blinding_sleet", 207167, "duration", 4 )
        addAura( "blighted_rune_weapon", 194918, "duration", 30, "max_stack", 5 )
        addAura( "breath_of_sindragosa", 152279, "duration", 3600, "friendly", true )
        addAura( "chilled_heart", 235592, "duration", 3600, "max_stack", 20 )
        addAura( "dark_command", 56222, "duration", 3 )
        addAura( "dark_succor", 101568, "duration", 20 )
        addAura( "death_and_decay", 188290, "duration", 10 )
        addAura( "defile", 156004, "duration", 10 )
        addAura( "defile_buff", 218100, "duration", 5, "max_stack", 10 )
        addAura( "festering_wound", 194310, "duration", 24, "max_stack", 8 )
        addAura( "frost_fever", 55095, "duration", 24 )
        addAura( "gathering_storm", 211805, "duration", 8, "max_stack", 10 )
        addAura( "hungering_rune_weapon", 207127, "duration", 12 )
        addAura( "icebound_fortitude", 48792, "duration", 8 )
        addAura( "icy_talons", 194879, "duration", 6, "max_stack", 3 )
        addAura( "killing_machine", 51124, "duration", 10 )
        addAura( "master_of_ghouls", 246995, "duration", 3 )
        addAura( "mastery_dreadblade", 77515 )
        addAura( "mastery_frozen_heart", 77514 )
        addAura( "necrosis", 207346, "duration", 30 )
        addAura( "on_a_pale_horse", 51986 )
        addAura( "obliteration", 207256, "duration", 10 )
        addAura( "outbreak", 196782, "duration", 6, "tick_time", 1.5 )
        addAura( "path_of_frost", 3714, "duration", 600 )
        addAura( "perseverance_of_the_ebon_martyr", 216059 )
        addAura( "pillar_of_frost", 51271, "duration", 20 )
        addAura( "razorice", 51714, "duration", 20, "max_stack", 5 )
        addAura( "remorseless_winter", 196770, "duration", 8, "friendly", true )
        addAura( "rime", 59052, "duration", 15 )
        addAura( "runic_corruption", 51462 )
        addAura( "runic_empowerment", 81229 )
        addAura( "soul_reaper", 130736, "duration", 5 )
        addAura( "sudden_doom", 81340, "duration", 10, "max_stack", 1 )
            modifyAura( "sudden_doom", "max_stack", function( x ) return x + ( artifact.sudden_doom.enabled and 1 or 0 ) end )
        addAura( "temptation", 234143, "duration", 30, "max_stack", 10 )
        addAura( "unholy_frenzy", 207290, "duration", 2.5 )
        addAura( "unholy_strength", 53365, "duration", 15 )
        addAura( "virulent_plague", 191587, "duration", 21, "tick_time", 3 )
            modifyAura( "virulent_plague", "duration", function( x )
                if talent.ebon_fever.enabled then return x / 2 end
                return x
            end )
            modifyAura( "virulent_plague", "tick_time", function( x )
                if talent.ebon_fever.enabled then return x / 2 end
                return x 
            end )
        addAura( "wraith_walk", 212552, "duration", 3 )


        addAura( "dark_transformation", 63560, "duration", 20, "feign", function ()
            local duration = 20 + ( artifact.eternal_agony.rank * 2 )
            local up = ( pet.ghoul.up or pet.abomination.up ) and last_transform + duration > state.query_time
            buff.dark_transformation.name = class.abilities.dark_transformation.name
            buff.dark_transformation.count = up and 1 or 0
            buff.dark_transformation.expires = up and last_transform + duration or 0
            buff.dark_transformation.applied = up and last_transform or 0
            buff.dark_transformation.caster = 'player'
        end )


        addGearSet( "blades_of_the_fallen_prince", 128292 )
        setArtifact( "blades_of_the_fallen_prince" )

        addGearSet( "apocalypse", 128403 )
        setArtifact( "apocalypse" )

        addGearSet( "tier19", 138355, 138361, 138364, 138349, 138352, 138358 )
        addGearSet( "tier20", 147124, 147126, 147122, 147121, 147123, 147125 )
        addGearSet( "tier21", 152115, 152117, 152113, 152112, 152114, 152116 )

        addGearSet( "acherus_drapes", 132376 )
        addGearSet( "aggramars_stride", 132443 )
        addGearSet( "cold_heart", 151796 ) -- chilled_heart stacks NYI
            addAura( "cold_heart", 235599, "duration", 3600, "max_stack", 20 )

        addGearSet( "consorts_cold_core", 144293 )
        addGearSet( "death_march", 144280 )
        -- addGearSet( "death_screamers", 151797 )
        addGearSet( "draugr_girdle_of_the_everlasting_king", 132441 )
        addGearSet( "kiljaedens_burning_wish", 144259 )
        addGearSet( "koltiras_newfound_will", 132366 )
        addGearSet( "lanathels_lament", 133974 )
        addGearSet( "perseverance_of_the_ebon_martyr", 132459 )
        addGearSet( "prydaz_xavarics_magnum_opus", 132444 )
        addGearSet( "rethus_incessant_courage", 146667 )
        addGearSet( "seal_of_necrofantasia", 137223 )
        addGearSet( "sephuzs_secret", 132452 )
        addGearSet( "shackles_of_bryndaor", 132365 ) -- NYI
        addGearSet( "soul_of_the_deathlord", 151740 )
        addGearSet( "soulflayers_corruption", 151795 )
        addGearSet( "the_instructors_fourth_lesson", 132448 )
        addGearSet( "toravons_whiteout_bindings", 132458 )
        addGearSet( "uvanimor_the_unbeautiful", 137037 )


        setTalentLegendary( 'soul_of_the_deathlord', 'blood',  'foul_bulwark' )
        setTalentLegendary( 'soul_of_the_deathlord', 'frost',  'gathering_storm' )
        setTalentLegendary( 'soul_of_the_deathlord', 'unholy', 'bursting_sores' )


        --[[ addToggle( 'artifact_ability', true, 'Artifact Ability', 'Set a keybinding to toggle your artifact ability on/off in your priority lists.' )

        addSetting( 'artifact_cooldown', true, {
            name = "Artifact Ability: Cooldown Override",
            type = "toggle",
            desc = "If |cFF00FF00true|r, when your Cooldown toggle is |cFF00FF00ON|r then the toggle for artifact ability will be overriden and your Artifact Ability will be shown regardless of your Artifact Ability toggle.",
            width = "full"
        } ) ]]

        ns.addSetting( 'bos_frost_strike_rp', 25, {
            name = "Frost: Breath of Sindragosa, Frost Strike Minimum RP",
            type = "range",
            desc = "If the Breath of Sindragosa talent is enabled and Breath of Sindragosa is ticking, the addon will not recommend Frost Strike unless you have at least this much Runic Power.  " ..
                "It can be helpful to increase this to 40 Runic Power (or higher), so that Frost Strike cannot cause you to fall below 15 Runic Power, causing Breath of Sindragosa to fall off.",
            min = 25,
            max = 100,
            step = 1,
            width = "full"
        } )

        ns.addSetting( 'forecast_breath', true, {
            name = 'Frost: Predict Breath of Sindragosa RP',
            type = 'toggle',
            desc = "If checked, the addon will predict Runic Power expenditure (15 per second) from Breath of Sindragosa and factor this in to future recommendations.  This is generally reliable and conservative, as " ..
                "Breath of Sindragosa ticks are rather consistent.  However, if Breath of Sindragosa does not tick when predicted, the addon may give recommendations assuming you have less Runic Power than you actually do.  " ..
                "The default value is |cFFFFD100true|r.",
            width = 'full'
        } )

        ns.addSetting( 'forecast_swings', true, {
            name = 'Frost: Predict Melee RP',
            type = 'toggle',
            desc = "If checked, the addon will predict when your next melee swings will land, generating 1 Runic Power if Runic Attenuation is talented.  This is generally reliable and conservative, but " ..
                "can result in occasional recommendations that are overly optimistic about your Runic Power income.  This can also be inaccurate if you are frequently outside of melee range of your " ..
                "target.  The default value is |cFFFFD100true|r.",
            width = "full"
        } )



        -- Abilities

        -- Anti-Magic Shell
        --[[ Surrounds you in an Anti-Magic Shell for 5 sec, absorbing up to 65,171 magic damage and preventing application of harmful magical effects. Damage absorbed generates Runic Power. ]]

        addAbility( "antimagic_shell", {
            id = 48707,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 60,
            -- min_range = 0,
            -- max_range = 0,
        } )

        addHandler( "antimagic_shell", function ()
            applyBuff( 'antimagic_shell', 5 + ( talent.spell_eater.enabled and 5 or 0 ) + ( equipped.acherus_drapes and 5 or 0 ) )
        end )


        -- Apocalypse

        addAbility( "apocalypse", {
            id = 220143,
            spend = 0,
            cast = 0,
            gcdType = "melee",
            cooldown = 90,
            -- min_range = 0,
            -- max_range = 0,
            known  = function () return equipped.apocalypse end,
            toggle = 'artifact'
        } )

        addHandler( "apocalypse", function ()
            if debuff.festering_wound.stack > 6 then
                applyDebuff( "target", "festering_wound", debuff.festering_wound.remains, debuff.festering_wound.stack - 6 )
            else
                removeDebuff( "target", "festering_wound" )
            end
            gain( 18, "runic_power" ) 
            if artifact.deaths_harbinger.enabled then gain( 2, 'runes' ) end
        end )
        

        -- Army of the Dead
        --[[ Summons a legion of Ghouls over 4 sec who will fight for you for 40 sec, swarming the area, fighting anything they can. ]]

        addAbility( "army_of_the_dead", {
            id = 42650,
            spend = 3,
            min_cost = 3,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            cooldown = 600,
            -- min_range = 0,
            -- max_range = 0,
            passive = true,
            toggle = 'cooldowns',
        } )

        addHandler( "army_of_the_dead", function ()
            applyBuff( "army_of_the_dead", 4 )
            -- not sure if we need to summon ghouls as pets, watch these mechanics.
        end )


        -- Blighted Rune Weapon

        addAbility( "blighted_rune_weapon", {
            id = 194918,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 60,
            usable = function () return talent.blighted_rune_weapon.enabled end,
        } )

        addHandler( "blighted_rune_weapon", function ()
            applyBuff( "blighted_rune_weapon", 30, 5 )
        end )
        

        -- Blinding Sleet
        --[[ Targets in a cone in front of you are blinded, causing them to wander disoriented for 4 sec. Damage may cancel the effect. ]]

        addAbility( "blinding_sleet", {
            id = 207167,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            talent = "blinding_sleet",
            cooldown = 60,
            min_range = 0,
            max_range = 0,
        } )

        addHandler( "blinding_sleet", function ()
            applyDebuff( "target", "blinding_sleet", 4 )
            active_dot.blinding_sleet = max( active_dot.blinding_sleet, active_enemies )
        end )


        -- Breath of Sindragosa
        --[[ Continuously deal 13,494 Shadowfrost damage every 1 sec to enemies in a cone in front of you. Deals reduced damage to secondary targets. You will continue breathing until your Runic Power is exhausted or you cancel the effect.   ]]

        addAbility( "breath_of_sindragosa", {
            id = 152279,
            spend = 15,
            ready = 50,
            min_cost = 0,
            spend_type = "runic_power",
            cast = 0,
            gcdType = "off",
            talent = "breath_of_sindragosa",
            cooldown = 120,
            min_range = 0,
            max_range = 0,
            toggle = "cooldowns",
        } )

        addHandler( "breath_of_sindragosa", function ()
            applyBuff( "breath_of_sindragosa", 3600 )
        end )


        -- Chains of Ice
        --[[ Shackles the target with frozen chains, reducing movement speed by 70% for 8 sec. ]]

        addAbility( "chains_of_ice", {
            id = 45524,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            -- min_range = 0,
            max_range = 30,
            recheck = function ()
                return buff.pillar_of_frost.remains - gcd, buff.pillar_of_frost.remains, buff.unholy_strength.remains - gcd, buff.unholy_strength.remains, buff.master_of_ghouls.remains - gcd, buff.master_of_ghouls.remains
            end,
        } )

        addHandler( "chains_of_ice", function ()
            applyDebuff( "target", "chains_of_ice", 8 )
            if equipped.cold_heart then removeBuff( "cold_heart" ) end
        end )


        -- Clawing Shadows

        addAbility( "clawing_shadows", {
            id = 207311,
            spend = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "melee",
            cooldown = 0,
            max_range = 30,
            talent = "clawing_shadows"
        } )

        addHandler( "clawing_shadows", function ()
            if debuff.festering_wound.up then
                applyDebuff( "target", "festering_wound", debuff.festering_wound.remains, debuff.festering_wound.stack - 1 )
                gain( 3, "runic_power" )
            end
            removeBuff( 'necrosis' )
        end )


        -- Control Undead
        --[[ Dominates the target undead creature up to level 101, forcing it to do your bidding for 5 min. ]]

        addAbility( "control_undead", {
            id = 111673,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 1.357,
            gcdType = "spell",
            cooldown = 0,
            -- min_range = 0,
            max_range = 30,
            usable = function () return target.is_undead and target.level <= level + 1 end
        } )

        addHandler( "control_undead", function ()
            summonPet( "controlled_undead", 300 )
        end )


        -- Dark Arbiter
        --[[ Summon a Val'kyr to attack the target for 15 sec. The Val'kyr will gain 1% increased damage for every 1 Runic Power you spend. ]]

        addAbility( "dark_arbiter", {
            id = 207349,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            talent = "dark_arbiter",
            cooldown = 120,
            -- min_range = 0,
            max_range = 30,
            toggle = 'cooldowns'
        } )

        addHandler( "dark_arbiter", function ()
            summonPet( "valkyr_battlemaiden", 20 )
        end )


        -- Dark Command
        --[[ Command the target to attack you, increasing threat you generate against that target for 3 sec. ]]

        addAbility( "dark_command", {
            id = 56222,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 8,
            -- min_range = 0,
            max_range = 30,
        } )

        addHandler( "dark_command", function ()
            applyDebuff( "target", "dark_command", 3 )
        end )


        -- Dark Transformation
        --[[ Transform your ghoul into a powerful undead monstrosity for 20 sec. The ghoul's abilities are empowered and take on new functions while the transformation is active. ]]

        addAbility( "dark_transformation", {
            id = 63560,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 60,
            -- min_range = 0,
            max_range = 100,
            usable = function () return pet.alive end,
        } )

        addHandler( "dark_transformation", function ()
            applyBuff( "dark_transformation", 20 )
        end )


        -- Death and Decay
        --[[ Corrupts the targeted ground, causing 16,533 Shadow damage over 10 sec to targets within the area. While you remain within the area, your Scourge Strike will hit all enemies near the target. ]]

        addAbility( "death_and_decay", {
            id = 43265,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            cooldown = 30,
            -- min_range = 0,
            max_range = 30,
            known = function () return not talent.defile.enabled end,
        } )

        addHandler( "death_and_decay", function ()
            applyBuff( "death_and_decay", 10 )
        end )


        -- Death Coil
        --[[ Fires a blast of unholy energy at the target, causing 8,352 Shadow damage to an enemy and restoring 10 Energy to your ghoul. ]]

        addAbility( "death_coil", {
            id = 47541,
            spend = 45,
            min_cost = 45,
            spend_type = "runic_power",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            -- min_range = 0,
            max_range = 30,
        } )

        modifyAbility( "death_coil", "spend", function( x )
            if buff.sudden_doom.up then return 0 end
            return x
        end )

        addHandler( "death_coil", function ()
            if talent.necrosis.enabled then applyBuff( "necrosis" ) end
            if talent.shadow_infusion.enabled and buff.dark_transformation.down then setCooldown( 'dark_transformation', cooldown.dark_transformation.remains - 7 ) end
            removeBuff( "sudden_doom" )
        end )


        -- Death Grip
        --[[ Harnesses the energy that surrounds and binds all matter, drawing the target toward you. ]]

        addAbility( "death_grip", {
            id = 49576,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 25,
            charges = 1,
            recharge = 25,
            -- min_range = 0,
            max_range = 30,
        } )

        addHandler( "death_grip", function ()
            target.minR = 5
            target.maxR = 5
        end )


        -- Death Strike
        --[[ Focuses dark power into a strike that deals 12453.2 to 13762.2 Physical damage and heals you for 20% of all damage taken in the last 5 sec, minimum 10% of maximum health. ]]

        addAbility( "death_strike", {
            id = 49998,
            spend = 45,
            min_cost = 45,
            spend_type = "runic_power",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            -- min_range = 0,
            -- max_range = 0,
        } )

        addHandler( "death_strike", function ()
            removeBuff( "dark_succor" )
            if spec.blood then
                applyBuff( "blood_shield", 10 )
                removeBuff( "haemostasis" )
            end
            if spec.unholy and equipped.death_march then
                local a = talent.defile.enabled and "defile" or "death_and_decay"
                setCooldown( a, cooldown[ a ].remains - 2 )
            end
        end )


        -- Defile

        addAbility( "defile", {
            id = 152280,
            spend = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            cooldown = 30,
            usable = function () return talent.defile.enabled end,
        } )

        addHandler( "defile", function ()
            applyBuff( "defile_buff", 10, 1 )
            applyDebuff( "target", "defile", 10 )
        end )


        -- Empower Rune Weapon
        --[[ Empower your rune weapon, immediately activating all your runes and generating 25 Runic Power. ]]

        addAbility( "empower_rune_weapon", {
            id = 47568,
            spend = -25,
            min_cost = -25,
            spend_type = "runic_power",
            cast = 0,
            gcdType = "off", -- HekiliTauri 0.3.6: no GCD in the spell data (47568)
            cooldown = 180,
            charges = 1,
            recharge = 180,
            toggle = "cooldowns",
            -- min_range = 0,
            -- max_range = 0,
            notalent = 'hungering_rune_weapon',
            recheck = function () return gcd * 0.1, gcd * 0.2, gcd * 0.3, gcd * 0.4, gcd * 0.5, gcd * 0.6, gcd * 0.7, gcd * 0.8, gcd * 0.9, gcd end,
        } )
        
        modifyAbility( "empower_rune_weapon", "charges", function( x ) return x + ( equipped.seal_of_necrofantasia and 1 or 0 ) end )
        modifyAbility( "empower_rune_weapon", "recharge", function( x ) return x / ( equipped.seal_of_necrofantasia and 1.10 or 1 ) end)

        addHandler( "empower_rune_weapon", function ()
            gain( 6, "runes" )            
        end )


        -- Epidemic
        --[[ Causes each of your Virulent Plagues within 100 yds to flare up, dealing 8,288 Shadow damage to the infected enemy, and an additional 1,520 Shadow damage to all other enemies near them. ]]

        addAbility( "epidemic", {
            id = 207317,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            talent = "epidemic",
            cooldown = 10,
            charges = 3,
            recharge = 10,
            -- min_range = 0,
            -- max_range = 0,
        } )

        modifyAbility( "epidemic", "cooldown", function( x ) return x * haste end )
        modifyAbility( "epidemic", "recharge", function( x ) return x * haste end )

        addHandler( "epidemic", function ()
            -- proto
        end )


        -- Festering Strike
        --[[ Deals 22912.1 to 25322.1 Physical damage and infects the target with 2 to 4 Festering Wounds.   Festering Wound  A pustulent lesion that will burst on death or when damaged by Scourge Strike, dealing 5,568 Shadow damage and generating 3 Runic Power. ]]

        addAbility( "festering_strike", {
            id = 85948,
            spend = 2,
            min_cost = 2,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            -- min_range = 0,
            -- max_range = 0,
        } )

        addHandler( "festering_strike", function ()
            applyDebuff( "target", "festering_wound", 24, debuff.festering_wound.stack + 2 )
        end )


        -- Frost Strike
        --[[ Chill your weapons with icy power, and quickly strike the enemy with both weapons, dealing a total of 15,991 to 18,091 Frost damage. ]]

        addAbility( "frost_strike", {
            id = 49143,
            spend = 25,
            min_cost = 25,
            ready = function ()
                if buff.breath_of_sindragosa.up then return runic_power[ 'time_to_' .. settings.bos_frost_strike_rp ] end
                return runic_power.time_to_25
            end,
            spend_type = "runic_power",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            recheck = function () return buff.icy_talons.remains - gcd, buff.icy_talons.remains end
        } )

        addHandler( "frost_strike", function ()
            if talent.shattering_strikes.enabled and debuff.razorice.stack >= 5 then
                applyDebuff( "target", "razorice", 20, 1 ) -- Shattering Strikes consumed the 5 stacks

            elseif talent.icy_talons.enabled then
                applyBuff( "icy_talons", 6, min( 3, buff.icy_talons.stack + 1 ) )
            end

            if buff.obliteration.up then
                applyBuff( "killing_machine" )
            end
        end )


        -- Frostscythe
        --[[ A sweeping attack that strikes all enemies in front of you for 5130.8 to 5805.7 Frost damage. This attack benefits from Killing Machine. Critical strikes with Frostscythe deal 4 times normal damage. ]]

        addAbility( "frostscythe", {
            id = 207230,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            talent = "frostscythe",
            cooldown = 0,
            -- min_range = 0,
            max_range = 8,
        } )

        addHandler( "frostscythe", function ()
            removeBuff( "killing_machine" )
        end )


        -- Glacial Advance
        --[[ Summon glacial spikes from the ground that advance forward, each dealing 17,599 Frost damage to enemies near their eruption point. ]]

        addAbility( "glacial_advance", {
            id = 194913,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            talent = "glacial_advance",
            cooldown = 15,
            min_range = 0,
            max_range = 100,
        } )

        addHandler( "glacial_advance", function ()
            -- proto
        end )


        -- Horn of Winter
        --[[ Blow the Horn of Winter, gaining 2 runes and generating 20 Runic Power. ]]

        addAbility( "horn_of_winter", {
            id = 57330,
            spend = -20,
            spend_type = "runic_power",
            cast = 0,
            gcdType = "spell",
            talent = "horn_of_winter",
            cooldown = 45,
            -- min_range = 0,
            -- max_range = 0,
        } )

        addHandler( "horn_of_winter", function ()
            gain( 2, "runes" )
        end )


        -- Howling Blast
        --[[ Blast the target with a frigid wind, dealing 3,872 Frost damage to that foe, and 3,097 Frost damage to all other enemies within 10 yards, infecting all targets with Frost Fever.     Frost Fever  A disease that deals 20,648 Frost damage over 24 sec and has a chance to grant the Death Knight 5 Runic Power each time it deals damage. ]]

        addAbility( "howling_blast", {
            id = 49184,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            -- min_range = 0,
            max_range = 30,
        } )

        modifyAbility( "howling_blast", "spend", function( x ) return buff.rime.up and 0 or x end )
        modifyAbility( "howling_blast", "min_cost", function( x ) return buff.rime.up and 0 or x end )

        addHandler( "howling_blast", function ()
            applyDebuff( "target", "frost_fever", 24 )
            active_dot.frost_fever = max( active_dot.frost_fever, active_enemies )

            if buff.obliteration.up then
                applyBuff( "killing_machine" )
            end

            if buff.rime.up then
                if set_bonus.tier19_4pc == 1 then
                    gain( 6, "runic_power" )
                end
                removeBuff( "rime" )
            end
        end )


        -- Hungering Rune Weapon
        --[[ Empower your rune weapon, gaining 1 Rune and 5 Runic Power instantly and every 1.5 sec for 15 sec. ]]

        addAbility( "hungering_rune_weapon", {
            id = 207127,
            spend = -5,
            spend_type = "runic_power",
            cast = 0,
            gcdType = "off",
            cooldown = 180,
            charges = 1,
            recharge = 180,
            toggle = "cooldowns",
            talent = 'hungering_rune_weapon',
            usable = function () return not buff.hungering_rune_weapon.up end,
            -- min_range = 0,
            -- max_range = 0,
        } )

        modifyAbility( "hungering_rune_weapon", "charges", function( x ) return x + ( equipped.seal_of_necrofantasia and 1 or 0 ) end )
        modifyAbility( "hungering_rune_weapon", "recharge", function( x ) return x / ( equipped.seal_of_necrofantasia and 1.10 or 1 ) end)

        addHandler( "hungering_rune_weapon", function ()
            gain( 1, "runes" )
            applyBuff( "hungering_rune_weapon", 12 )
            stat.spell_haste = ( ( 1 + stat.spell_haste ) * 1.2 ) - 1
        end )


        -- Icebound Fortitude
        --[[ Your blood freezes, granting immunity to Stun effects and reducing all damage you take by 20% for 8 sec. ]]

        addAbility( "icebound_fortitude", {
            id = 48792,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 180,
            -- min_range = 0,
            -- max_range = 0,
        } )

        addHandler( "icebound_fortitude", function ()
            applyBuff( "icebound_fortitude", 8 )
        end )


        -- Mind Freeze
        --[[ Smash the target's mind with cold, interrupting spellcasting and preventing any spell in that school from being cast for 3 sec. ]]

        addAbility( "mind_freeze", {
            id = 47528,
            spend = 0,
            min_cost = 0,
            spend_type = "runic_power",
            cast = 0,
            gcdType = "off",
            cooldown = 15,
            -- min_range = 0,
            max_range = 15,
            toggle = "interrupts",
            usable = function () return target.casting end,
        } )

        addHandler( "mind_freeze", function ()
            interrupt()
        end )


        -- Obliterate
        --[[ A brutal attack with both weapons that deals a total of 20,846 to 23,582 Physical damage. ]]

        addAbility( "obliterate", {
            id = 49020,
            spend = 2,
            min_cost = 2,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            -- min_range = 0,
            -- max_range = 0,
        } )

        modifyAbility( "obliterate", "spend", function( x ) return x - ( buff.obliteration.up and 1 or 0 ) end )
        modifyAbility( "obliterate", "min_cost", function( x ) return x - ( buff.obliteration.up and 1 or 0 ) end )

        addHandler( "obliterate", function ()
            -- talent.murderous_efficiency is a 65% chance, too inconsistent to predict RP gain.
            removeBuff( "killing_machine" )
        end )


        -- Obliteration
        --[[ For the next 8 sec, every Frost Strike hit triggers Killing Machine, and Obliterate costs 1 less Rune. ]]

        addAbility( "obliteration", {
            id = 207256,
            spend = 0,
            cast = 0,
            gcdType = "off",
            talent = "obliteration",
            cooldown = 90,
            min_range = 0,
            max_range = 0,
            toggle = "cooldowns",
            recheck = function () return buff.pillar_of_frost.remains - 12, buff.pillar_of_frost.remains end,
        } )

        addHandler( "obliteration", function ()
            applyBuff( "obliteration", 10 ) -- HekiliTauri 0.3.6: 207256 lasts 10 s (was 8)
        end )


        -- Outbreak
        --[[ Deals 1,996 Shadow damage and surrounds the target in a miasma lasting for 6 sec that causes the target and all nearby enemies to be infected with Virulent Plague.     Virulent Plague  A disease that deals 32,739 Shadow damage over 10.5 sec. It erupts when the infected target dies, dealing 5,253 Shadow damage divided among nearby enemies, and has a 30% chance to erupt each time it deals damage.   ]]

        addAbility( "outbreak", {
            id = 77575,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            -- min_range = 0,
            max_range = 30,
            recheck = function () return dot.virulent_plague.remains - gcd, dot.virulent_plague.remains end,
        } )

        addHandler( "outbreak", function ()
            applyDebuff( "target", "outbreak", 6 )
            applyDebuff( "target", "virulent_plague", 21 * ( talent.ebon_fever.enabled and 0.5 or 1 ) )
        end )


        -- Path of Frost
        --[[ Activates a freezing aura for 10 min that creates ice beneath your feet, allowing party or raid members within 50 yards to walk on water. Usable while mounted, but being attacked or damaged will cancel the effect. ]]

        addAbility( "path_of_frost", {
            id = 3714,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            -- min_range = 0,
            -- max_range = 0,
        } )

        addHandler( "path_of_frost", function ()
            applyBuff( "path_of_frost", 600 )
        end )


        -- Pillar of Frost
        --[[ The power of Frost increases your Strength by 20%, and grants immunity to external movement effects such as knockbacks.  Lasts 20 sec. ]]

        addAbility( "pillar_of_frost", {
            id = 51271,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 60,
            -- min_range = 0,
            -- max_range = 0,
        } )

        addHandler( "pillar_of_frost", function ()
            applyBuff( "pillar_of_frost" )
            virtual_rp_spent_since_pof = 0
        end )


        -- Raise Dead
        --[[ Raises a ghoul to fight by your side.  You can have a maximum of one ghoul at a time. ]]

        addAbility( "raise_dead", {
            id = 46584,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 60,
            -- min_range = 0,
            max_range = 30,
            passive = true,
            usable = function () return not pet.exists end,
        } )

        addHandler( "raise_dead", function ()
            summonPet( talent.sludge_belcher.enabled and "sludge_belcher" or "ghoul", 3600 )
            if talent.all_will_serve.enabled then summonPet( "skeleton", 3600 ) end
        end )


        -- Remorseless Winter
        --[[ Drain the warmth of life from all nearby enemies, dealing 15,210 Frost damage over 8 sec and reducing their movement speed by 50%. ]]

        addAbility( "remorseless_winter", {
            id = 196770,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            cooldown = 20,
            recheck = function ()
                return buff.remorseless_winter.remains - gcd, buff.remorseless_winter.remains
            end,
            -- min_range = 0,
            -- max_range = 0,
        } )

        addHandler( "remorseless_winter", function ()
            applyBuff( "remorseless_winter", 8 )
            -- active_dot.remorseless_winter = max( active_dot.remorseless_winter, 8 )
        end )


        -- Scourge Strike
        --[[ An unholy strike that deals 6030.8 to 6665.1 Physical damage and 4321.4 to 4775.8 Shadow damage, and causes 1 Festering Wound to burst. ]]

        addAbility( "scourge_strike", {
            id = 55090,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            -- min_range = 0,
            -- max_range = 0,
            notalent = "clawing_shadows"
        } )

        addHandler( "scourge_strike", function ()
            if debuff.festering_wound.up then
                applyDebuff( "target", "festering_wound", debuff.festering_wound.remains, debuff.festering_wound.stack - 1 )
                gain( 3, "runic_power" )
            end
            removeBuff( 'necrosis' )
        end )


        -- Sindragosa's Fury (Artifact Ability)
        --[[ Summons Sindragosa, who breathes frost on all enemies within 40 yd in front of you, dealing X Frost damage and slowing movement speed by 50% for 10 sec. ]]

        addAbility( "sindragosas_fury", {
            id = 190778,
            spend = 0,
            spend_type = "runic_power",
            cast = 0,
            gcdType = "spell",
            cooldown = 300,
            known = function () return equipped.blades_of_the_fallen_prince and artifact.sindragosas_fury.enabled end,
            toggle = "artifact",
        } )

        modifyAbility( "sindragosas_fury", "cooldown", function( x ) return x * ( equipped.consorts_cold_core and 0.5 or 1 ) end )


        -- Soul Reaper

        addAbility( "soul_reaper", {
            id = 130736,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            talent = "soul_reaper",
            cooldown = 45,
            -- min_range = 0,
            -- max_range = 0,
            usable = function () return talent.soul_reaper.enabled end,
        } )

        addHandler( "soul_reaper", function ()
            applyDebuff( "target", "soul_reaper", 5 )
        end )


        -- Summon Gargoyle
        --[[ A Gargoyle flies into the area and bombards the target for 40 sec. ]]

        addAbility( "summon_gargoyle", {
            id = 49206,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 180,
            -- min_range = 0,
            max_range = 30,
            notalent = "dark_arbiter",
            toggle = 'cooldowns'
        } )

        addHandler( "summon_gargoyle", function ()
            summonPet( "gargoyle", 40 )
        end )



        -- Wraith Walk
        --[[ Sidestep into the Shadowlands, removing all root effects and increasing your movement speed by 100%. While active, your movement speed cannot be reduced below 170%. Lasts 3 sec. Any action will cancel the effect. ]]

        addAbility( "wraith_walk", {
            id = 212552,
            spend = 0,
            cast = 3,
            channeled = true,
            gcdType = "spell",
            cooldown = 45,
            -- min_range = 0,
            -- max_range = 0,
        } )

        addHandler( "wraith_walk", function ()
            applyBuff( "wraith_walk", 3 )
        end )


        -- HekiliTauri 0.3.5: Blood (tank). Values from the SimC 7.3.5 spell data (legion-dev) and sc_death_knight.cpp.

        -- Talents: Blood
        addTalent( "bloodworms", 195679 )
        addTalent( "heartbreaker", 221536 )
        addTalent( "blooddrinker", 206931 )
        addTalent( "rapid_decomposition", 194662 )
        addTalent( "heart_of_ice", 246426 )
        addTalent( "spectral_deflection", 211078 )
        addTalent( "ossuary", 219786 )
        addTalent( "blood_tap", 221699 )
        addTalent( "antimagic_barrier", 205727 )
        addTalent( "mark_of_blood", 206940 )
        addTalent( "red_thirst", 205723 )
        addTalent( "tombstone", 219809 )
        addTalent( "tightening_grasp", 206970 )
        addTalent( "tremble_before_me", 206960 )
        addTalent( "march_of_the_damned", 219779 )
        addTalent( "will_of_the_necropolis", 206967 )
        addTalent( "rune_tap", 194679 )
        addTalent( "foul_bulwark", 206974 )
        addTalent( "bonestorm", 194844 )
        addTalent( "blood_mirror", 206977 )
        addTalent( "purgatory", 114556 )

        -- Traits (Blood, Maw of the Damned)
        addTrait( "consumption", 205223 )
        addTrait( "dance_of_darkness", 192514 )
        addTrait( "mouth_of_hell", 192570 )
        addTrait( "rattling_bones", 192557 )
        addTrait( "unending_thirst", 192567 )

        addGearSet( "maw_of_the_damned", 128402 )
        setArtifact( "maw_of_the_damned" )
        addGearSet( "skullflowers_haemostasis", 144281 )
        addGearSet( "archimondes_hatred_reborn", 144249 )

        -- Auras: Blood
        addAura( "bone_shield", 195181, "duration", 30, "max_stack", 10 )
        addAura( "blood_shield", 77535, "duration", 10 )
        addAura( "blood_plague", 55078, "duration", 24, "tick_time", 3 )
        addAura( "crimson_scourge", 81141, "duration", 15 )
        addAura( "dancing_rune_weapon", 81256, "duration", 8 )
        addAura( "vampiric_blood", 55233, "duration", 10 )
        addAura( "tombstone", 219809, "duration", 8 )
        addAura( "blooddrinker", 206931, "duration", 3 )
        addAura( "haemostasis", 235559, "duration", 3600, "max_stack", 5 )
        addAura( "rune_tap", 194679, "duration", 3 )
        addAura( "mark_of_blood", 206940, "duration", 25 )
        addAura( "blood_mirror", 206977, "duration", 10 )
        addAura( "gravewarden", 242010, "duration", 10 )
        addAura( "rune_master", 253381, "duration", 10 )
        addAura( "gorefiends_grasp", 108199, "duration", 10 )

        -- Blood: Death and Decay has a 15 s cooldown (Blood Death Knight 137008 #5: -50%), Crimson Scourge makes it free.
        modifyAbility( "death_and_decay", "cooldown", function( x ) return spec.blood and ( x * 0.5 ) or x end )
        modifyAbility( "death_and_decay", "spend", function( x ) return buff.crimson_scourge.up and 0 or x end )

        -- Ossuary: Death Strike costs 5 less with at least 5 Bone Shield charges; T20 4pc: Gravewarden -5.
        modifyAbility( "death_strike", "spend", function( x )
            if spec.blood then
                if talent.ossuary.enabled and buff.bone_shield.stack >= 5 then x = x - 5 end
                if set_bonus.tier20_4pc == 1 and buff.gravewarden.up then x = x - 5 end
            end
            return x
        end )

        addHook( 'reset_precast', function ()
            if state.spec.blood then state.runic_power.regen = 0 end
        end )

        local function bloodHits()
            -- Heart Strike hits 2 targets, 5 while standing in Death and Decay (sc_death_knight.cpp n_targets).
            return min( state.active_enemies, state.buff.death_and_decay.up and 5 or 2 )
        end

        -- Marrowrend
        addAbility( "marrowrend", {
            id = 195182,
            spend = 2,
            min_cost = 2,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            known = function () return spec.blood end,
        } )

        addHandler( "marrowrend", function ()
            local amount = 3
            if buff.dancing_rune_weapon.up then
                amount = artifact.mouth_of_hell.enabled and 10 or 9
            end
            addStack( "bone_shield", 30, amount )
        end )

        -- Heart Strike
        addAbility( "heart_strike", {
            id = 206930,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            known = function () return spec.blood end,
        } )

        addHandler( "heart_strike", function ()
            -- 15 RP in total: 10 from the rune (spend hook) + 5; Heartbreaker 210738: +2 RP per target hit.
            gain( 5, "runic_power" )
            if talent.heartbreaker.enabled then gain( 2 * bloodHits(), "runic_power" ) end
        end )

        -- Blood Boil
        addAbility( "blood_boil", {
            id = 50842,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 7.5,
            charges = 2,
            recharge = 7.5,
            known = function () return spec.blood end,
        } )

        modifyAbility( "blood_boil", "cooldown", function( x ) return x * haste end )
        modifyAbility( "blood_boil", "recharge", function( x ) return x * haste end )

        addHandler( "blood_boil", function ()
            applyDebuff( "target", "blood_plague", 24 )
            if equipped.skullflowers_haemostasis then
                addStack( "haemostasis", 3600, min( 5, active_enemies ) )
            end
            if set_bonus.tier20_2pc == 1 then applyBuff( "gravewarden", 10 ) end
        end )

        -- Death's Caress
        addAbility( "deaths_caress", {
            id = 195292,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            max_range = 30,
            known = function () return spec.blood end,
        } )

        addHandler( "deaths_caress", function ()
            applyDebuff( "target", "blood_plague", 24 )
        end )

        -- Dancing Rune Weapon
        addAbility( "dancing_rune_weapon", {
            id = 49028,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 180,
            toggle = "cooldowns",
            known = function () return spec.blood end,
        } )

        addHandler( "dancing_rune_weapon", function ()
            applyBuff( "dancing_rune_weapon", 8 + ( artifact.dance_of_darkness.enabled and 4 or 0 ) )
            if set_bonus.tier21_4pc == 1 then applyBuff( "rune_master", 10 ) end
        end )

        -- Vampiric Blood
        addAbility( "vampiric_blood", {
            id = 55233,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 90,
            toggle = "cooldowns",
            known = function () return spec.blood end,
        } )

        addHandler( "vampiric_blood", function ()
            applyBuff( "vampiric_blood", 10 )
        end )

        -- Tombstone
        addAbility( "tombstone", {
            id = 219809,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 60,
            talent = "tombstone",
            usable = function () return buff.bone_shield.up end,
        } )

        addHandler( "tombstone", function ()
            local n = min( 5, buff.bone_shield.stack )
            gain( 6 * n, "runic_power" )
            applyBuff( "tombstone", 8 )
            if n >= buff.bone_shield.stack then removeBuff( "bone_shield" )
            else applyBuff( "bone_shield", buff.bone_shield.remains, buff.bone_shield.stack - n ) end
            if set_bonus.tier21_2pc == 1 then setCooldown( "dancing_rune_weapon", max( 0, cooldown.dancing_rune_weapon.remains - 3 * n ) ) end
        end )

        -- Blooddrinker
        addAbility( "blooddrinker", {
            id = 206931,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 3,
            channeled = true,
            gcdType = "spell",
            cooldown = 30,
            max_range = 30,
            talent = "blooddrinker",
        } )

        modifyAbility( "blooddrinker", "cast", function( x ) return x * haste end )

        addHandler( "blooddrinker", function ()
            applyDebuff( "target", "blooddrinker", 3 * haste )
        end )

        -- Consumption (artifact)
        addAbility( "consumption", {
            id = 205223,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 45,
            known = function () return spec.blood and equipped.maw_of_the_damned end,
            toggle = "artifact",
        } )

        -- Bonestorm: 10 to 100 RP, 1 s per 10 RP.
        addAbility( "bonestorm", {
            id = 194844,
            spend = 10,
            min_cost = 10,
            spend_type = "runic_power",
            cast = 0,
            gcdType = "spell",
            cooldown = 60,
            talent = "bonestorm",
        } )

        modifyAbility( "bonestorm", "spend", function( x ) return max( x, min( 100, runic_power.current ) ) end )

        -- Blood Tap: 1 rune, 2 charges (60 s).
        addAbility( "blood_tap", {
            id = 221699,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 60,
            charges = 2,
            recharge = 60,
            talent = "blood_tap",
        } )

        addHandler( "blood_tap", function ()
            gain( 1, "runes" )
        end )

        -- Rune Tap
        addAbility( "rune_tap", {
            id = 194679,
            spend = 1,
            min_cost = 1,
            spend_type = "runes",
            cast = 0,
            gcdType = "off",
            cooldown = 25,
            charges = 2,
            recharge = 25,
            talent = "rune_tap",
        } )

        addHandler( "rune_tap", function ()
            applyBuff( "rune_tap", 3 )
        end )

        -- Mark of Blood
        addAbility( "mark_of_blood", {
            id = 206940,
            spend = 30,
            min_cost = 30,
            spend_type = "runic_power",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            max_range = 15,
            talent = "mark_of_blood",
        } )

        addHandler( "mark_of_blood", function ()
            applyDebuff( "target", "mark_of_blood", 25 )
        end )

        -- Blood Mirror
        addAbility( "blood_mirror", {
            id = 206977,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 120,
            talent = "blood_mirror",
            toggle = "cooldowns",
        } )

        addHandler( "blood_mirror", function ()
            applyDebuff( "target", "blood_mirror", 10 )
        end )

        -- Gorefiend's Grasp
        addAbility( "gorefiends_grasp", {
            id = 108199,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 120,
            max_range = 30,
            known = function () return spec.blood end,
            toggle = "cooldowns",
        } )


    end


    storeDefault( [[SimC Unholy: generic]], 'actionLists', 20171128.094747, [[diuKoaqiQsAreK0Muv1OKOoLQOvrqIxrqQ2fqdteDmvLLrv1ZKi10OkX1iLQTjHW3Ok14iiLZrkfTojenpcI7rkzFuvCqcQfks6HQctucPlsvPnskfoPeQzkrsUjQYoPWpjLswQe8uHPksDvjsSvjI9I8xs1GL6WQSyu5XIAYu6YqBMI(mPy0QsNMKxJQA2s62eA3O8BqdNahNuk1Yj65uz6kDDaBxK47IW5vvz9sKuZNQy)kM(O0uezPsWsbfffnpG6sPsrbSINdjd)j)8(7ZVqdmP20VxOieGz1vvL6Bvqgz4x7(Pq48QGmhLMm(O0u4l74QOLsLIilvcwkSihGPjOdcu1L4jaLGacM()0wKdW0e0eDlkvmn6jGamliGakeMtvv7pkCziGudQ7wPIpsrXmRkFlusbdYqk4bTLCsJtePGcJtePiYqaPgC6yLk(iffWkEoKm8N8Z7VKuuaDqazgDuAAP4XlM5ZdMckISL4OGh0ACIif0sg(P0u4l74QOLsLIilvcwkSihGPjOdcu1L4jaLGacM()0wKdW0e0eDlkvmn6jGamliGakeMtvv7pkY1lHIPr39EwychffZSQ8TqjfmidPGh0wYjnorKckmorKIh1lHIPz649SWeokkGv8Ciz4p5N3FjPOa6GaYm6O00sXJxmZNhmfuezlXrbpO14erkOLmknLMcFzhxfTuQuezPsWsHeGPY6cGjqjOfnvz1oTqM2V)P)pD5P3RISf09EwycDfZeWPGmqKDCv0oThptxEAVo9EvKTG2tYx)KCQfLGi74QODApEModHvlmbd0Es(6NKtTOeuIINI5M2NP1(0pN(jfcZPQQ9hfw82x9muvPOyMvLVfkPGbzif8G2soPXjIuqHXjIuuu823PFavvkkGv8Ciz4p5N3FjPOa6GaYm6O00sXJxmZNhmfuezlXrbpO14erkOLm8cLMcFzhxfTuQuezPsWsHxNMdW0eKHzj0PCGacM()0CaMMGoaRfz6wiueeqW0)NU80LN2RtVxfzlO9K81pjNArjiYoUkAN()0sagoTq0A6sp9ZP94z6mewTWemq7j5RFso1IsqjkEkMBAFMw7t)KcH5uv1(JclE7REgQQuumZQY3cLuWGmKcEqBjN04erkOW4erkkkE770pGQ60L)EsrbSINdjd)j)8(ljffqheqMrhLMwkE8Iz(8GPGIiBjok4bTgNisbTKH2P0u4l74QOLsLIilvcwkSihGPjOj6wuQyA0tabywq3Ez(tlKPlIP)pDgcRwycg4jaMV6pboeuIINI5MwiAnDrqHWCQQA)rHj6wuQyA0DRuXhPOyMvLVfkPGbzif8G2soPXjIuqHXjIuOnq3IsftZ0Xkv8rkkGv8Ciz4p5N3FjPOa6GaYm6O00sXJxmZNhmfuezlXrbpO14erkOLmkcknf(YoUkAPuPqyovvT)OWIMQksrXmRkFlusbdYqk4bTLCsJtePGcJtePOOOPQIuuaR45qYWFYpV)ssrb0bbKz0rPPLIhVyMppykOiYwIJcEqRXjIuqlz4nLMcFzhxfTuQuezPsWsXLxvkOoYqrf6M2hTM2pfcZPQQ9hf5Rw1V8QGm9QYTuumZQY3cLuWGmKcEqBjN04erkOW4erkEC160cNxfKnDPs5wkewQXrb7erTeQHs8X0Lc7fw)vKtlS2YxHkffWkEoKm8N8Z7VKuuaDqazgDuAAP4XlM5ZdMckISL4OGh0ACIifHs8X0Lc7fw)vKtlS2YxAjdHgLMcFzhxfTuQuezPsWsr5P5amnb5QknVlA1LamupbEcGmq3Ez(tluM2)0c9PTihGPjOj6wuQyA0tabywq3Ez(t)CAHO10(N2JNPlpD5P5amnb5QknVlA1LamupbEcGmq3Ez(tluM2)0c9PTihGPjOj6wuQyA0tabywq3Ez(t)CAHO10Ez6)tVxfzly(CRsZTqjiYoUkAN(50)NU80ziSAHjyGNu8No0uFFrDlEwqjkEkMBAFMw7t7XZ0sag6axLiQVqDVmTq0AAnz70pPqyovvT)OWeDlkvmn6UvQ4JuumZQY3cLuWGmKcEqBjN04erkOW4erk0gOBrPIPz6yLk(40L)EsrbSINdjd)j)8(ljffqheqMrhLMwkE8Iz(8GPGIiBjok4bTgNisbTKH2KstHVSJRIwkvkISujyPWRtZbyAcYWSe6uoqabt)F69QiBbzywcDkhiYoUkAN()0sag6axLiQVqDVmTpAnTMSLcH5uv1(JclE7REgQQuumZQY3cLuWGmKcEqBjN04erkOW4erkkkE770pGQ60L9)KIcyfphsg(t(59xskkGoiGmJoknTu84fZ85btbfr2sCuWdAnorKcAjJVKuAk8LDCv0sPsrKLkblfLNMdW0eKHzj0PCGacM2JNP5amnbbyVW6pD3krMM9feqW0E8mTeGHt7Jwt7F6Nt)FAlYbyAcAIUfLkMg9eqaMf0TxM)0(O10Ft)F6YtBroattqt0TOuX0ONacWSGU9Y8N2hTMU0t7XZ0ED6YtVxfzly(CRsZTqjiYoUkAN2JNPrTnGsGa0cUVOUI5wjqEHsNUjeqUV6v05GSPFo9ZP)pD5PZqy1ctWapP4pDOP((I6w8SGsu8um30(mT2N2JNPLam0bUkruFH6EzAHO10AY2PFsHWCQQA)rHldbKAqD3kv8rkkMzv5BHskyqgsbpOTKtACIifuyCIifrgci1GthRuXhNU83tkkGv8Ciz4p5N3FjPOa6GaYm6O00sXJxmZNhmfuezlXrbpO14erkOLm((O0u4l74QOLsLIilvcwkkpnhGPjidZsOt5abemThptZbyAccWEH1F6UvImn7liGGP94zAjadN2hTM2)0pN()0wKdW0e0eDlkvmn6jGamlOBVm)P9rRP)M()0LN2ICaMMGMOBrPIPrpbeGzbD7L5pTpAnDPN2JNP960O2gqjqaAb3xuxXCReiVqPt3eci3x9k6Cq20pN()0LNodHvlmbd8KI)0HM67lQBXZckrXtXCt7Z0AFApEMwcWqh4Qer9fQ7LPfIwtRjBN(jfcZPQQ9hf56LqX0O7EplmHJIIzwv(wOKcgKHuWdAl5KgNisbfgNisXJ6LqX0mD8Ewyc30L)EsrbSINdjd)j)8(ljffqheqMrhLMwkE8Iz(8GPGIiBjok4bTgNisbTKXNFknf(YoUkAPuPiYsLGLIYtVxfzlO9K81pjNArjiYoUkAN()0ziSAHjyG2tYx)KCQfLGsu8um30(m9xYPFoThpt71P3RISf0Es(6NKtTOeezhxfTuimNQQ2FuyXBF1ZqvLIIzwv(wOKcgKHuWdAl5KgNisbfgNisrrXBFN(buvNUCPFsrbSINdjd)j)8(ljffqheqMrhLMwkE8Iz(8GPGIiBjok4bTgNisbT0sHXjIuekXhtxkSxy9xroTgKHsvMwIaa]] )

    storeDefault( [[SimC Unholy: default]], 'actionLists', 20171128.094747, [[dmu5maqiiv1IOK0Muf0OufQtPkkVcsfULQOIDPeddroMQ0YeQEgKkzAuq5AqQITrbvFJcmoiv05GuLwhfK5rjX9OKAFqQuhuiwiKYdfstuvGCrkrBKeKtscntsqDtL0or4NQIQgQQOslLe9uIPssDvsGTsj8vvbQ9k9xkAWqCyQwmk9yfnzbxgSzHYNruJMcDAOEnKmBsDBf2Tk)gPHJclhvpxPMUORtP2ok67Qc58KK1RkG5RkY(vv33QUIm5ygzLkpiiMBRZIwfLGg8nuI4KEn49no6CHe6nUHvryatSRXpGNy6vI4ON4vImtm92vDjER6kwEoRgcfTkryXACQQYaFbZyCaEaOIIxap9KYRC0dQSsdw4CcFavQq4dOYk(cFefIdWdavucAW3qjIt61GxsvucBQnFc7QUzLOgHjQvktyaxw2kR0aHpGknlr8QUILNZQHqrRIm5ygzfU9HNMmOpc4lbigEIZpc6(JeN0h5HFKh)rya5ctxJsf3K1ZuddhhGBXNjMj8rE6Ppc6)rsxdxUeCoktNZItGVaNZQHWh5zvIWI14uvfNp9dmtkNdxwrXlGNEs5vo6bvwPblCoHpGkvi8bujcF6h8rut5C4Ykkbn4BOeXj9AWlPkkHn1MpHDv3SsuJWe1kLjmGllBLvAGWhqLMLaDv1vS8CwnekAvKjhZiRWaYfMUgLkUjRNPggooa3Iptmt4J80tFe0)JKUgUCj4CuMoNfNaFboNvdHkryXACQQcRMsdMXS5QQO4fWtpP8kh9GkR0GfoNWhqLke(aQGMMsdFefYMRQIsqd(gkrCsVg8sQIsytT5tyx1nRe1imrTszcd4YYwzLgi8buPzjmSQUILNZQHqrRIm5ygzfgqUW01OuXnz9m1WWXb4w8zIzcFKNE6JG(FK01WLlbNJY05S4e4lW5SAiujclwJtvvyb(g4OWh5kkEb80tkVYrpOYknyHZj8buPcHpGkOb8nWrHpYvucAW3qjIt61GxsvucBQnFc7QUzLOgHjQvktyaxw2kR0aHpGknlb6PQRy55SAiu0QitoMrwHbKlmDnkvCtwptnmCCaUfFMyMWh5PN(iO)hjDnC5sW5OmDolob(cCoRgcvIWI14uvLyGMI1qWeFXa(5AZHpnIpOIIxap9KYRC0dQSsdw4CcFavQq4dOIcb6NZZJ1q4JO4fd4NR)iR(0i(Gkr4K3voFawhd0uSgcM4lgWpxBo8Pr8bvucAW3qjIt61GxsvucBQnFc7QUzLOgHjQvktyaxw2kR0aHpGknlHHx1vS8CwnekAvKjhZiR84pcRDSyljmyKEIP3Yo9jQpI1FesFKh(rsNtgYLepaZKAgWWhbD)rmCsFKN9rE6Pps6CYqUK4byMuZag(iw5Jy4KQeHfRXPQkC8r2KgZCs1ANXgFKnJzN2CyxrXlGNEs5vo6bvwPblCoHpGkvi8burj(i)rOX(irPATZyJpYFefYoT5WUseo5DLZhG1C8r2KgZCs1ANXgFKnJzN2CyxrjObFdLioPxdEjvrjSP28jSR6MvIAeMOwPmHbCzzRSsde(aQ0Segu1vS8CwnekAvIWI14uvf7nyItySRO4fWtpP8kh9GkR0GfoNWhqLke(aQOGn8rumHXUIsqd(gkrCsVg8sQIsytT5tyx1nRe1imrTszcd4YYwzLgi8buPzjqNvDflpNvdHIwfzYXmYkS2XITyFgPAvM7Kdh504InJkryXACQQcdAIPxffVaE6jLx5OhuzLgSW5e(aQuHWhqLNlnX0RIsqd(gkrCsVg8sQIsytT5tyx1nRe1imrTszcd4YYwzLgi8buPzjqVvDflpNvdHIwfzYXmYkbG1owSLyWobo(iB(iQ9fw2Ppr9rSI1FedRsewSgNQQWQXKnMqWKBFG5JaNb9QO4fWtpP8kh9GkR0GfoNWhqLke(aQGMgt2ycHpIs7d(ipyWzqVkkbn4BOeXj9AWlPkkHn1MpHDv3SsuJWe1kLjmGllBLvAGWhqLML4LuvxXYZz1qOOvrMCmJSYJ)ibAUWeZT1WLMm0ozByjXtuMjEaMCy44B)rqhFKeprzM4b8rSI1FKanxyI52A4stgANSnSWHHJV9h5zFKh(rc0CHjMBRHlnzODY2Wchgo(2FeRy9hH8mujclwJtvvO2jlhCuvu8c4PNuELJEqLvAWcNt4dOsfcFavEE7KLdoQkr4K3vsNtgstCmRFCGMlmXCBnCPjdTt2gws8eLzIhGjhgo(2OJeprzM4byfRd0CHjMBRHlnzODY2Wchgo(2p7HbAUWeZT1WLMm0ozByHddhFBRyn5zOIsqd(gkrCsVg8sQIsytT5tyx1nRe1imrTszcd4YYwzLgi8buPzjEFR6kwEoRgcfTkryXACQQY01AtFMy6zQX7SIIxap9KYRC0dQSsdw4CcFavQq4dOsuxR)irMjMEFefgVZkr4K3voFawBvbpI(ruWzKQvzOpYKs1b6JUTvROe0GVHseN0RbVKQOe2uB(e2vDZkrnctuRuMWaUSSvwPbcFave8i6hrbNrQwLH(itkvhOp62nlXB8QUILNZQHqrRIm5ygzfgqUW01OuXnz9m1WWXb4w8zIzcFKh(rsxdxUeCoktNZItGVaNZQHqLiSynovvHBFM(mX0ZuJ3zffVaE6jLx5OhuzLgSW5e(aQuHWhqfL23hjYmX07JOW4DwjcN8UY5dWARk4r0pIcoJuTkd9ry6AuQ4wTIsqd(gkrCsVg8sQIsytT5tyx1nRe1imrTszcd4YYwzLgi8burWJOFefCgPAvg6JW01OuXBwIx0vvxXYZz1qOOvjclwJtvvMUwB6ZetptnENvu8c4PNuELJEqLvAWcNt4dOsfcFavI6A9hjYmX07JOW4D(rE87ZQeHtEx58byTvf8i6hrbNrQwLH(iKHd44PvROe0GVHseN0RbVKQOe2uB(e2vDZkrnctuRuMWaUSSvwPbcFave8i6hrbNrQwLH(iKHd44zZMvi8burWJOFefCgPAvg6JeGyUToB2c]] )

    storeDefault( [[SimC Unholy: precombat]], 'actionLists', 20171128.094747, [[dqt5caGEiK2LKuEnKy2s1nPIVrLANu1Ej7gP9dPgMinoiidfc0GrWWrvoiQ0XqPZHq1crvTurSyuSCP8qjXtbltcphQMiQWuLOjtPPRQlIqUkeuxw56iYVvzRqKnJkA7quNMIVcb8ziuFxsQEmu(lvYOLu3wuNes6WcxtssNhr9mjjMgcL1bHyXQsbawZW7fiGJXzqQ)IVGK1xGp5lszDZYwGqvlL4fetaWByMOBq04nhv(IQwiGl2BokUkLNvLciIgm9zfFbCzmDZtwaV7nhvaQuRbl(RjGE0jW5SifnFKNab(ipbi49MJkiz9f4t(Iuw3SPcsg(rQHnCvQxqL6HHIZH8YJ(IrGZz9rEc0lFHkfqeny6Zk(c4Yy6MNSGwyWNl7cRauPwdw8xta9OtGZzrkA(ipbc8rEcscd(qtGJfwbjRVaFYxKY6MnvqYWpsnSHRs9cQupmuCoKxE0xmcCoRpYtGE5RIkfqeny6Zk(c4Yy6MNSGOLj76401xpx2fwbOsTgS4VMa6rNaNZIu08rEce4J8eWTLjJMWXjAcF9qtGJfwbjRVaFYxKY6MnvqYWpsnSHRs9cQupmuCoKxE0xmcCoRpYtGE5jMkfqeny6Zk(c4Yy6MNSaMUbX1)SUAKOZv1xW7OcqLAnyXFnb0JoboNfPO5J8eiWh5jGF3G46Fw0esirhAciWcEhvqY6lWN8fPSUztfKm8JudB4QuVGk1ddfNd5Lh9fJaNZ6J8eOxVaFKNaWKRGMactRVozebnbETHDzM41lb]] )

    storeDefault( [[SimC Unholy: valkyr]], 'actionLists', 20171128.094747, [[d0trfaGEPeAtIc1UiPEnG2NOqMPOinBj9Be3ukonsFdK8yr2PuTxQDJY(jQFkLKHbQgNucopj5YQgmrgojCqs0PefvhtuDorrSqqQLIkwSqwUGfjLINcTmuP1ranrPuzQGYKLy6kDra6QeiptkvDDHAJsj1wjO2mi2oaoSIVlknncuZJa8xc52anAuvFgv5KeKTjLORjLs3tuWZj1djuJsuu25gMrmfOkwJgB3HmX11qBKZRF03DUWZHkpNBlOgEMWvWgrfprNkTfNLsyUZTTCnQmTuctByUNBygbKnr1xm0gvgrR0vLXYNLVOeHwnkeRqtZscgze2n2qkcpH(aEJg7d4n2UplFzjXeA1iNx)OV7CHNdvoCJCUMehsxByEnkM)taBiaCWZwhzSHu6d4n61DUgMraztu9fdTrmfOkwJLhfdbIAixVpqz8eLLeZkQ17KakljazPwklLXYsjcPwizzQhfK0uvPqF1HdouMwwsaYsT3OYiALUQmc569bkJNi9gOaVrHyfAAwsWiJWUXgsr4j0hWB0yFaVXwF9(aLXtwc3af4nY51p67ox45qLd3iNRjXH01gMxJI5)eWgcah8S1rgBiL(aEJEDV9gMraztu9fdTrmfOkwJtAPaCrNDq61YszugKL4AuzeTsxvgttTkAslLWevP61OqScnnljyKry3ydPi8e6d4nASpG3O4PwLLuMwkHjlLPu9AuzGN2iBaFgAdsbflljigFsvLaLLu2kaBJroV(rF35cphQC4g5CnjoKU2W8Aum)Na2qa4GNToYydP0hWBePGILLeeJpPQsGYskBfGEDxWgMraztu9fdTrmfOkwJLhfdbIAixVpqz8eLLeZkQ17KakljGmiljyJkJOv6QYiKR3hOmEI0BGc8gfIvOPzjbJmc7gBifHNqFaVrJ9b8gB917dugpzjCduGxwkZYZCJCE9J(UZfEou5WnY5AsCiDTH51Oy(pbSHaWbpBDKXgsPpG3Ox3BRHzeq2evFXqBetbQI1y5rXqGOgY17dugprzjXSI6yfgvgrR0vLrDIeh4Dr6nqbEJcXk00SKGrgHDJnKIWtOpG3OX(aEJyIeh4DzjCduG3iNx)OV7CHNdvoCJCUMehsxByEnkM)taBiaCWZwhzSHu6d4n619wAygbKnr1xm0gXuGQynwEumeiQHC9(aLXtuwsmROowHrLr0kDvzmvNSugprA(tHKvBuiwHMMLemYiSBSHueEc9b8gn2hWBuCDYsz8KLq(tHKvBKZRF03DUWZHkhUroxtIdPRnmVgfZ)jGneao4zRJm2qk9b8g961yFaVrKckwwsqm(KQkbklbWubQk41ga]] )

    storeDefault( [[SimC Unholy: AOE]], 'actionLists', 20171128.094747, [[dKZDeaGEskAtKuAxKeVgLSpuQMnsnFsQUPe9neQDQK9sTBuTFPmkesddjghjP8BsnyPA4OOdQu6uiGJjOZrsIfIKSuuyXsQLd0dvkEk0YKKNdyIietfrMmrth0ffWvjjvxw11LGtRyROu2mcY2jrpMW9qq9zb67si3wO)QunAe1HfDsKutdb6AsOCEs4zKK06iPWpLq1o0KmIcWHj0OrICcLfOHMkJmo9tG7vfLqIddRunvOOkve0iY8IjPh1mHJM7vvXQmUvahnhWK8k0KmgGN10xAQmIcWHj0ykGJYVF(JZbAD2jCRxzCB9qpqfgLpHK3tUCxErQWi1C5isOg0ixZVXsTKTeCLXB04kJ3irEcj36jx26e5IuHrgN(jW9QIsiXHumY4a6cGIdysgACd5lyvQv(45qxBSulxz8gn0RktYyaEwtFPPYikahMqJPaok)(5pohO1zV1jOXT1d9avy8mh5JJWi1C5isOg0ixZVXsTKTeCLXB04kJ3yaMJ8XryKXPFcCVQOesCifJmoGUaO4aMKHg3q(cwLALpEo01gl1YvgVrd9svnjJb4zn9LMkJOaCycnMc4O87N)4CGwNDc36vTUABDI26YNqY7jxUlVivOcCeSgEWwxD1BD5j0qFvGJG1Wd26eW426HEGkmci0fad(Dai4W6gPMlhrc1Gg5A(nwQLSLGRmEJgxz8grHUayW36ieCyDJmo9tG7vfLqIdPyKXb0fafhWKm04gYxWQuR8XZHU2yPwUY4nAOxe0KmgGN10xAQmIcWHj0ykGJYVF(JZbAD2jCRx16QT1jARlFcjVNC5U8IuHkWrWA4bBD1vV1LNqd9vbocwdpyRtaJBRh6bQWOGolA4b3biNsDragPMlhrc1Gg5A(nwQLSLGRmEJgxz8g3qNfn8GTosoL6IamY40pbUxvucjoKIrghqxauCatYqJBiFbRsTYhph6AJLA5kJ3OHEvmtYyaEwtFPPYikahMqJPaok)(5pohO1zV1RmUTEOhOcJN5iFCegPMlhrc1Gg5A(nwQLSLGRmEJgxz8gdWCKpoIwNOHeWiJt)e4EvrjK4qkgzCaDbqXbmjdnUH8fSk1kF8CORnwQLRmEJgAOXvgVrCIBADvNtwtRqnA9TfpGH2]] )

    storeDefault( [[SimC Unholy: cooldowns]], 'actionLists', 20171128.094747, [[d4JJhaGEGqTjHKDjQ2MiQ2NqQzskupxIzly(ssUjapMQUTsoSu7ej7v1UrSFOgfPGHbOFR48kvNMIbdz4I0bPIofqQJjPooqWcfrwkPQftLwojlIuKNsSmHQ1bKmrHqMkPYKP00bDrsPUkq0LrDDr5BsITkuAZiLTlu8rGq(oq10ifY8ec(Rs5qIOmAKQXjeQtke9zGY1if19iL8mjPEOi8AQWV(6UOnPDdS9UxO6fFrmReyeij0NWoOWi)mb7aoPCrph4UWNkoW6k11XJ486lIxzsHxU40dndPCDNQ(6UOnPDdS9jDr8ktk8cdczM0u2M7NGDJo3kigffg5MrJwUFc2n6CRG5fy7DGrrJr1aXOOWOKHrw2nJgT8YKf2uCNYQ8S0loDnbdC)IVdHT2dndzlykWlrsSgFdh1fYq4lagBSTIQx8Llu9IVKOdbmYPhAgcgPXMc8ItfyLlKEXAPjXSsGrGKqFc7GcJ8tWIr05wb10f9CG7cFQ4aRRud8IEUmzkpxUUdVKGo7DayIHxmbE3laglvV4lIzLaJajH(e2bfg5NGfJOZTcE4PIFDx0M0Ub2(KU401emW9lTATVn02G05nl32lrsSgFdh1fYq4lagBSTIQx8Llu9IV4uT2XOHggbPZyueXT9IEoWDHpvCG1vQbErpxMmLNlx3HxsqN9oamXWlMaV7faJLQx8Ldpv1x3fTjTBGTpPlIxzsHxSSBgnA504cKvgcyBGpzeBEb2Ehyu0AHrj)ItxtWa3V0PJVd7Pf(sKeRX3WrDHme(cGXgBRO6fF5cvV4lothFh2tl8f9CG7cFQ4aRRud8IEUmzkpxUUdVKGo7DayIHxmbE3laglvV4lhEkn66UOnPDdS9jDr8ktk8IgWOKHrmiKzstzBED1vawrZyuvvHr(zc2bCsUTvo2GQMuOnQvdndjxXR2qkyueWO4yeOXOOWivgX43shWzvULPz8gigfbmQAGxC6Acg4(fBRCS1kxdKvxIKyn(goQlKHWxam2yBfvV4lxO6fFjIALdmYPY1az1f9CG7cFQ4aRRud8IEUmzkpxUUdVKGo7DayIHxmbE3laglvV4lhEknFDx0M0Ub2(KUiELjfErdyuYWigeYmPPSnVU6kaROzmQQQWi)mb7aoj32khBqvtk0g1QHMHKR4vBifmkcyunqmc0yuuyKkJWLCOzXBWztJWOO1cJaZBV401emW9lLS1AiBG1kWM9aFjsI14B4OUqgcFbWyJTvu9IVCHQx8fjBTgcgbIAfyZEGVONdCx4tfhyDLAGx0ZLjt55Y1D4Le0zVdatm8IjW7EbWyP6fF5WtL8R7I2K2nW2N0fXRmPWlAaJSSBgnA504cKvgcyBGpzeBEb2Ehyu0AHrjhJIcJ8ZeSd4K8oD8DypTW5kE1gsbJIGwyeyElgbAmQQQWinGrw2nJgTCACbYkdbSnWNmInVaBVdmkATWOQXOOWivgHXOO1cJQgJIcJ8ZeSd4K8oD8DypTW5kE1gsbJIgJIdeJa9fNUMGbUFPmzHnf3PS6sKeRX3WrDHme(cGXgBRO6fF5cvV4lYKfWi9CNYQl65a3f(uXbwxPg4f9CzYuEUCDhEjbD27aWedVyc8UxamwQEXxo8uvUUlAtA3aBFsxeVYKcV4NjyhWj52w5ydQAsH2Own0mKCf329loDnbdC)IVdHT2dndzlykWlrsSgFdh1fYq4lagBSTIQx8Llu9IVKOdbmYPhAgcgPXMceJ0qnOV4ubw5cPxSwAsmReyeij0NWoOWilutx0ZbUl8PIdSUsnWl65YKP8C56o8sc6S3bGjgEXe4DVaySu9IViMvcmcKe6tyhuyKfE4HxKu2B6Gbe3qZqovCnh)WF]] )

    storeDefault( [[SimC Unholy: dt]], 'actionLists', 20171128.094747, [[d0dJhaGEsuQnPG2fQ8AfAFus9CPmBGMVuLUjj8yu1Tf1HPANK0EH2Tk7h0OqsnmPY4aOops0PrzWigUI6GusofsYXOuhNczHkGLksTykA5k9qrWQOqPLjswhjkmrPQAQiLjtQPRQlkcDvsu0LjUoGoejQARsvSzkX2vGMga5zuWNjrMhjQ8xfzBuOA0iHVdGtkvLBrHIRjIUhjk5Bivpv43sgTrAyK45MGIgnXq1ZcgblNaKOmpkkqkvgqI(XiTakEtq1uD20TTtbyoBmc(Ln)yGHv8pRUgsdvTrAyK45MGIghaJGFzZpgIrazZZIMZ2a9o6jHKHqY7GY9CAFhN81K9YYjNBckAiziKqnK8oOCpxJcxxamXolaBS64KZnbfnK0BVqcFvG6cGJt774KVMSxwUvYo7AqI1qsYuqcvqYqiHVkqDbWXP9DCYxt2ll3kzNDniXAiXqhKmesuEirmciBEw0C2aQdWDghdRmzGSNsm0(oo9RFnl1M9Nvhg9DAgV)1IXvNGHIs3JVQEwWadvply0VVJqcT1VMLAZ(ZQdJ0cO4nbvt1zt3UdJ0sRaU8sdPHpgjqHWpQOguYY9OjgkkTQNfmWhvtH0WiXZnbfnoagb)YMFmeJaYMNfnNTb6D0tcjdHeQHK3bL75Au46cGj2zbyJvhNCUjOOHKE7fs4RcuxaCCAFhN81K9YYTs2zxdsSgsOgssMcsmwiXMZGbdqcvqcvqYqirmciBEw0C2aQdWDghsgcj8vbQlaooTVJt(AYEz5wj7SRbjwdjudjg6GeJfsS5myWaKqfgwzYazpLyO9DC6x)AwQn7pRom670mE)RfJRobdfLUhFv9SGbgQEwWOFFhHeARFnl1M9NvhKqTnvyKwafVjOAQoB62DyKwAfWLxAin8Xibke(rf1GswUhnXqrPv9SGb(OQbKggjEUjOOXbWi4x28JHyeq28SO5SnqVJEsiziK8(QK8CplltFnPzcKOCqcFvG6cGJt774KVMSxwUvYo7AqIXajagdRmzGSNsm0(oo9RFnl1M9Nvhg9DAgV)1IXvNGHIs3JVQEwWadvply0VVJqcT1VMLAZ(ZQdsOofvyKwafVjOAQoB62DyKwAfWLxAin8Xibke(rf1GswUhnXqrPv9SGb(OkGqAyK45MGIghaJGFzZpgIrazZZIMZ2a9o6jHKHqc1qY7GY9CnkCDbWe7SaSXQJto3eu0qsV9cj8vbQlaoUgWCUUjL8vPIsqHBLSZUgKynKKmjKqfKmes4RcuxaCCnG5CDtk5RsfLGc3kzNDniXAiXqsmSYKbYEkXq7740V(1SuB2FwDy03Pz8(xlgxDcgkkDp(Q6zbdmu9SGr)(ocj0w)AwQn7pRoiHAduHrAbu8MGQP6SPB3HrAPvaxEPH0WhJeOq4hvudkz5E0edfLw1Zcg4JQjrAyK45MGIghaJGFzZpgIrazZZIMZ2a9o6jHKHqY7RsYZ9SSm91KMjqIYbj8vbQlaoUgWCUUjL8vPIsqHBLSZUgKymqcGXWktgi7PedTVJt)6xZsTz)z1HrFNMX7FTyC1jyOO094RQNfmWq1Zcg977iKqB9RzP2S)S6GeQbevyKwafVjOAQoB62DyKwAfWLxAin8Xibke(rf1GswUhnXqrPv9SGb(OQXrAyK45MGIghaJGFzZpgkpKigbKnplAoBd07ONesgcjlWtACplltFnbiiXALfKOeVgdRmzGSNsm0(oo9RFnl1M9Nvhg9DAgV)1IXvNGHIs3JVQEwWadvply0VVJqcT1VMLAZ(ZQdsOojvyKwafVjOAQoB62DyKwAfWLxAin8Xibke(rf1GswUhnXqrPv9SGb(4Jrml8mhKPS9NvhQMkzk8re]] )

    storeDefault( [[SimC Unholy: cold heart]], 'actionLists', 20171128.094747, [[duJBdaGEuqTjiyxq1RfQ2hkIzRWnHOBdPDcL9kTBe7NOrHczyOu)gyWegok5GOOofkshJkwOqXsfIfRklxKhsL8usltfTouqMkQYKvvth0frv5QqO6YuUUk9CQAROQAZIA7cLEmshwPptLAEOqDEH0PfmAf9nvOtQc(lQCniuUhkGTbH04qb6zqiUoLxv(i7By)(QITOwvnG6skqCYemIYqsbfm(sX02eSAeByR3k2jBNJooNmiUtvLMcSGvRYmfgaeF5vmNYRkFK9nSFJPQstbwWQVBoJFjtWikNhMmIB4epzOBG4LcglfUPFPabP4DZz8lzcgr58WKrCdN4xwsbcsX7MZ4uW4ZnTnbX9WLgxkyIu4GOvz(fgby0Q05giEoqMlqTQhi)aDHGuvcGyvrc(8VjSf1QwfBrTQUMBG4LcqwkoqTQrSHTERyNSDo6WUAeZdUjQ5lVcR6AA04ibXAOgb2xvKGp2IAvlSyNLxv(i7By)gtvLMcSGvF3CghD9qlXbYCUNG7WJNm0nq8sbJLc30VuGGu8U5mo66HwIdK5Cpb3Hh)YskqqkE3CgNcgFUPTjiUhU04sbtKcNJvz(fgby0Q05giEoqMlqTQhi)aDHGuvcGyvrc(8VjSf1QwfBrTQUMBG4LcqwkoqnPGromTAeByR3k2jBNJoSRgX8GBIA(YRWQUMgnosqSgQrG9vfj4JTOw1clgIuEv5JSVH9BmvvAkWcw9DZzCky85M2MG4E4sJlfmGuCYwkqqkE3Cg)sMGruopmze3Wj(LvvMFHragTkDUbINdK5cuR6bYpqxiivLaiwvKGp)BcBrTQvXwuRQR5giEPaKLIdutky0jtRgXg26TIDY25Od7Qrmp4MOMV8kSQRPrJJeeRHAeyFvrc(ylQvTWcRQSmAyhbgEHbaPyNi2zHTa]] )

    storeDefault( [[SimC Frost: standard]], 'actionLists', 20261213.2, [[deu8uaqikO2eQIrrjvNsqXQeurTlkAyOIJbWYeKNrb00GuIRjO02GusFtqLmouLoNGQADcQiZJc09OGSpifDquvTquvEifQjkOcUifYgPKYhfuHgPGk1jfGBcj7eP(jfGLscpLyQuITkG(QGQSxL)sPgmvDyPwmsESetwsxw1MbYNfOrJkDAuEnjA2cDBi2nIFdA4a64qk1YH65KA6IUojTDGQVdP68aL1dPW8PKSFQ8amlteGVW6idn6KbjJouybmH)sYGe9SmAaZYeJ5(IsuqWpYj5OMifmdyoj74jPjRaMD2rirBEstfF155X5PubbYKvaZo7iKOnXhPzeTZBqd58bl1jkE8T(Joeha8cGZKaivwPtiEcbs(euWkDJ8jtuCnufxUEwwobfSgyJPBKpzIrKMk(64Bc)uSilbBcimuN26eZu(j0nYNynmuNoVKyMYVC0HMLjgZ9fLOGGFKtYrnrkygWCI1D(J2QmGaF1SajAio12fySAxG478wzLZtPccKjqwm2yBiiBqyOonvb68HX55X5PubbYuLWfgbZwN4tcMCnvb688481tPccKjUrdiMvUPo7IsN3qoFyDEECESk5AZKHC7eABGopA68blvNNhN3WoF2XtsZGDY9ygjOToHyeZtAQ4RoppoF2Xtstn3oZJzKG26eZuET5jnv81jkE8T(Joeha8cGZKaivwPtiEcbs(euWkDJ8jtuCnufxUEwwobfSgyJPBKpzIrKMk(64Bc)uSilbBIMrQ4oiu3ABqQyWMq3iFIWivCheQBTZBnvmylhTboltmM7lkrbb)iNKJAIuWmG5KSJNKMAUDMhZibT1jMP8AZtAQ4RoppoF9uQGazIB0aIzLBQZUO05nKZhwNNhNNsfeiZGDY9ygjOToHyetD2fLoVbD(qoppoVHDEkvqGmXmKBQcCIIhFR)OdXbaVa4mjasLv6eINqGKpbfSs3iFYefxdvXLRNLLtqbRb2y6g5tMyePPIVo(MWpflYsWMacd1PToXmLFcDJ8jwdd1PZljMP8lhnAzwMym3xuIcc(rojh1ePGzaZjw35PubbYeZqUPkqNNhN)OTkdiWxnbES(GFCtk3gcYo5E7tbj2inobd78HX5TYkNp74jPzWo5EmJe0wNqmI5jnv81jkE8T(Joeha8cGZKaivwPtiEcbs(euWkDJ8jtuCnufxUEwwobfSgyJPBKpzIrKMk(64Bc)uSilbBc(iqS(XR12OZi5XtOBKprXrGy9JxRD(WJrYJxo6WoltmM7lkrbb)iNKJAIuWmG5eR78hTvzab(QPsymz4wBto6GGQKQn6Sy055X5ZoEsAccdrJtSbQg138KMk(QZZJZRFAtbjQAZKDmGW3oeWIZBiNhGZhgN3kRCESk5AZKHC7eAJwCEd68blvNNhNNsfeitUQKGhZibTXQKBJ(BGqIPkWjkE8T(Joeha8cGZKaivwPtiEcbs(euWkDJ8jtuCnufxUEwwobfSgyJPBKpzIrKMk(64Bc)uSilbBcKkYYJ78tOBKpXaOIS84o)YrJwNLjgZ9fLOGGFKtYrnrkygWCI1DEd78zhpjn1C7mpMrcARtmt51MN0uXxDERSY5RNsfeitCJgqmRCtD2fLoVbD(W68HX55X5XQewXgie9JnRheRWsN3Gopaotu84B9hDioa4faNjbqQSsNq8ecK8jOGv6g5tMO4AOkUC9SSCckynWgt3iFYeJinv81X3e(Pyrwc2eqyOoT1jMP8tOBKpXAyOoDEjXmLF5OdxZYeJ5(IsuqWpYj5OMifmdyoHsfeitmd5MQaNO4X36p6qCaWlaotcGuzLoH4jei5tqbR0nYNmrX1qvC56zz5euWAGnMUr(KjgrAQ4RJVj8tXISeSjCHOhzKG2uXwNtOBKpjCdrpYibDE(IToxoAENLjgZ9fLOGGFKtYrnrkygWCI1D(J2QmGaF1ujmMmCRTjhDqqvs1gDwm68848zhpjnbHHOXj2avJ6BEstfF155X51pTPGevTzYogq4BhcyX5nKZdW5dJZBLvopwLCTzYqUDcTdRZBqNpyPorXJV1F0H4aGxaCMeaPYkDcXtiqYNGcwPBKpzIIRHQ4Y1ZYYjOG1aBmDJ8jtmI0uXxhFt4NIfzjytGurwECNFcDJ8jgavKLh35xo6WFwMym3xuIcc(rojh1ePGzaZjw35pARYac8vZcKOH4uBxGXQDbIVZBLvopLkiqMazXyJTHGSbHH60ufOZhgNNhNNsfeitvcxyemBDIpjyY1ufOZZJZxpLkiqM4gnGyw5M6SlkDEd58HDIIhFR)OdXbaVa4mjasLv6eINqGKpbfSs3iFYefxdvXLRNLLtqbRb2y6g5tMyePPIVo(MWpflYsWMOzKkUdc1T2gKkgSj0nYNimsf3bH6w78wtfd2YrdGZSmXyUVOefe8JCsoQjsbZaMtWQewXgie9JnRheRWsN3GopaooppoVHDEkvqGm5QscEmJe0gRsUn6VbcjMQaNO4X36p6qCaWlaotcGuzLoH4jei5tqbR0nYNmrX1qvC56zz5euWAGnMUr(KjgrAQ4RJVj8tXISeSjGWqDARtmt5Nq3iFI1WqD68sIzk)YrdaWSmXyUVOefe8JCsoQjsbZaMtOubbYujlgzKG2iDHlJCtvGoppoV1DEd78hTvzab(QPsymz4wBto6GGQKQn6Sy05TYkNVljd8BFYryx78OPHC(qoFyMO4X36p6qCaWlaotcGuzLoH4jei5tqbR0nYNmrX1qvC56zz5euWAGnMUr(KjgrAQ4RJVj8tXISeSjGWqDQlGLC)e6g5tSggQtDbSK7xoAaHMLjgZ9fLOGGFKtYrnrkygWCcLkiqMkzXiJe0gPlCzKBQcCIIhFR)OdXbaVa4mjasLv6eINqGKpbfSs3iFYefxdvXLRNLLtqbRb2y6g5tMyePPIVo(MWpflYsWMaPIS84o)e6g5tmaQilpUZVC0amWzzIXCFrjki4h5KCutKcMbmNGvjSInqi6hBwpiwHLoVbD(qCMO4X36p6qCaWlaotcGuzLoH4jei5tqbR0nYNmrX1qvC56zz5euWAGnMUr(KjgrAQ4RJVj8tXISeSjGWqDARtmt5Nq3iFI1WqD68sIzk)YrdaTmltmM7lkrbb)iNKJAIuWmG5KUKmWV9jhHDTZJMgY5dnrXJV1F0H4aGxaCMeaPYkDcXtiqYNGcwPBKpzIIRHQ4Y1ZYYjOG1aBmDJ8jtmI0uXxhFt4NIfzjytWhbI1pET2gDgjpEcDJ8jkoceRF8ATZhEmsE8YrdiSZYeJ5(IsuqWpYj5OMifmdyoPljd8BFYryx78OPHC(qtu84B9hDioa4faNjbqQSsNq8ecK8jOGv6g5tMO4AOkUC9SSCckynWgt3iFYeJinv81X3e(Pyrwc2KGXUW6ODxbVjLpHUr(KWXyxyD055VcEtkF5ObGwNLjgZ9fLOGGFKtYrnrkygWCsxsg43(KJWU25rtd58g4efp(w)rhIdaEbWzsaKkR0jepHajFckyLUr(KjkUgQIlxpllNGcwdSX0nYNmXistfFD8nHFkwKLGnbegQtDbSK7Nq3iFI1WqDQlGLC)YrdiCnltmM7lkrbb)iNKJAIuWmG5ed78zhpjnd2j3JzKG26eIrmpPPIV68wzLZxGWyfIoXeFeiw)41AB0zK8yt8rAgr78OPZBDNpyP68HZoFiNpmtu84B9hDioa4faNjbqQSsNq8ecK8jOGv6g5tMO4AOkUC9SSCckynWgt3iFYeJinv81X3e(Pyrwc2eivKLh35Nq3iFIbqfz5XD(LJgaVZYeJ5(IsuqWpYj5OMifmdyoXWopLkiqMCvjbpMrcAJvj3g93aHetvGoppoV1DESk5AZKHC7eAhY5rtNpyP68wzLZByNp74jPjimenoXgOAuFZtAQ4RoFyMO4X36p6qCaWlaotcGuzLoH4jei5tqbR0nYNmrX1qvC56zz5euWAGnMUr(KjgrAQ4RJVj8tXISeSjCHyIneKn6msE8e6g5tc3qmX5naqoF4Xi5XlhnGWFwMym3xuIcc(rojh1ePGzaZjg25TUZJvjSInqi6hBwuX4tsN3GoFy548848zhpjnHurwECNmiX8KMk(QZZJZxGWyfIoXesfz5XDYGet8rAgr78g0qoFWs15dZefp(w)rhIdaEbWzsaKkR0jepHajFckyLUr(KjkUgQIlxpllNGcwdSX0nYNmXistfFD8nHFkwKLGnbegQtBDIzk)e6g5tSggQtNxsmt5xo6qCMLjgZ9fLOGGFKtYrnrkygWCIHD(SJNKMb7K7XmsqBDcXiMN0uXxDERSY5ZoEsAYkGzNDes0MN0uXxNO4X36p6qCaWlaotcGuzLoH4jei5tqbR0nYNmrX1qvC56zz5euWAGnMUr(KjgrAQ4RJVj8tXISeSjqQilpUZpHUr(edGkYYJ78lhDiaZYeJ5(IsuqWpYj5OMifmdyoXWoF2Xtstk87KRneKTMrQ4oiu3MN0uXxDERSY5Zgh8PzYqUDcTRS78g05lqyScrNysHFNCTHGS1msf3bH62eFKMr0tu84B9hDioa4faNjbqQSsNq8ecK8jOGv6g5tMO4AOkUC9SSCckynWgt3iFYeJinv81X3e(Pyrwc2KJaeI(X2yvYTr)nqizcDJ8jgHaeI(XoVcvYD(W7nqiz5YjkE8T(JoeNqOvaHayGMHMeoCqTAmhFtOBKpryig78wdd1z4KZRZMuBCD5g]] )

    storeDefault( [[SimC Frost: obliteration]], 'actionLists', 20261213.2, [[d0t(haGFsDquLwOkXdrunrkf0fPkAJsL0iLkXjPu1Tf1LbZxQ4Msv7eQ(jLsz0qXOqewkQQNsmvkPZRsARuf(kLc57ishtO2ovPRlKPl55c2RYFfPbtXHv1IvXJLYKrytikBweFwL6uiIonKLtYRPQA2uzxOYUrAyuIHdLwgvLNrPIPrPqDnkLQTrPeFJsrmouf)gL1rPiTEkf18OuG7rPK2NuPoeLk9IN1jcwOHEhYM)cXOd3NThpH3wHy0WSo84zDc5yGM)EMxid0ANjstHWwtQ3b0I7(lmGcrVtdftL5a6FCaXe(Gd(amCFwI5j2Ye7PeO2xm1ekJct6ze4FgMmHpeyrQgeM1vt6zeE8k8pdtM4j9poGyxMW7b5q11jkiZubWbHqkPiAbQj4FgMWhYmvaCqiOn2ieTa1QH7BwNqogO5VN5fYaT2zI0uiS1esOnNOKeo)iNdrVtZFddIcCry1gY0gsOnNOKeo)iNdrVtZFddIcCry1MoD0gSkWB6DJGlMlrXcvAOui)G20PJ2GvbEtVBeCXCyyK6q070J7dL2qsTHKAdzAZ3kKxifOqgbbTPBTjEcFWbFagUplX8eBzI9ucu7lMAcLrHj9mc8pdtMWhcSivdcZ6Qj9mcpEf(NHjt8K(hhqSlt49GCO66KefluH21cdmb)ZWKUQyHk0UwyGvd3oZ6eYXan)9mVqgO1otKMcHTMqcT5eLKW5h5Ci6DA(ByquGlcR2qM2qcT5eLKW5h5Ci6DA(ByquGlcR20PJ2GvbEtVBeCXCjkwOsdLc5h0MoD0gSkWB6DJGlMddJuhIENECFO0gsQnKuB60rBiH28Tc5fsbkKrqqB62w1g7OnKPn2vBorjjCkug4IWQnKPn2vBQ3b0IlrXcvODTWaCa9poGqBi5e(Gd(amCFwI5j2Ye7PeO2xm1ekJct6ze4FgMmHpeyrQgeM1vt6zeE8k8pdtM4j9poGyxMW7b5q11jSJdvG6lyc(NHj22XHkq9fSA424zDc5yGM)EMxid0ANjstHWwtorjjCkug4IWQnKPnFRqEHuGczee0MU1M4j8bh8by4(SeZtSLj2tjqTVyQjugfM0ZiW)mmzcFiWIunimRRM0Zi84v4FgMmXt6FCaXUmH3dYHQRtWWi1HO3Ph3hQj4FgM0fgPoe9wBU4(qTA42(SoHCmqZFpZlKbATZePPqyRj2vBorjjCkug4IWQnKPnFRqEHuGczee0MU1gFAdzAJkIcAt3AJD0gY0M6DaT4suayZi6DAc7MdO)XbeAdzAt9oGwC3FHbui6DAOyQmhq)JdiMWhCWhGH7ZsmpXwMypLa1(IPMqzuyspJa)ZWKj8Hals1GWSUAspJWJxH)zyYepP)Xbe7YeEpihQUobdJuhIENECFOMG)zysxyK6q0BT5I7d1QHBlZ6eYXan)9mVqgO1otKMcHTMyxT5eLKWPqzGlcR20PJ2OIOqGRqziTyPXAt32Q2C3i0MoD0gvef1sXYifuCeqcQHkTXgOn(SmHp4Gpad3NLyEITmXEkbQ9ftnHYOWKEgb(NHjt4dbwKQbHzD1KEgHhVc)ZWKjEs)Jdi2Lj8EqouDDsIIfQ0qPq(Hj4FgM0vfluAJukKFy1WTjZ6eYXan)9mVqgO1otKMcHTMCIss4uOmWfHDcFWbFagUplX8eBzI9ucu7lMAcLrHj9mc8pdtMWhcSivdcZ6Qj9mcpEf(NHjt8K(hhqSlt49GCO66emmsDi6D6X9HAc(NHjDHrQdrV1MlUpuRgopZ6eYXan)9mVqgO1ot4do4dWW9zjMNyltSNsGAFXutOmkmPNrG)zyYe(qGfPAqywxnPNr4XRW)mmzIN0)4aIDzcVhKdvxNWooubQVGj4FgMyBhhQa1xWQvt4do4dWW9zXNTe7l2oC(MydHKpYv7Ye8pdteuMCTPRkwOSPAd74qfO(cXOR2a]] )

    storeDefault( [[SimC Frost: default]], 'actionLists', 20261213.2, [[dydHgaGFkoiuSqKspuqtuPQYffGncQojLQMPsr3ee7eQwkI6POMkLyRcOFt11Ou4yGYYj8CiNxPWIuQSxv)fknyIoSIfJWJL0KvYLjTzKIpJunAqQtl14Ou61kLMTq7cKSBGHrjnCePLjqpdrW0uQQA6I2gIqBNsLVJi66iX6qsRNsrZtPQ4Ekv52sSjLQsFy3YzMuT2tST5KTdoEqBa7mMA2oaDlhh2TCoeATUfIBNwuqEIZK1Ooi94bTcZwywpBpy11jDXzGd0Zq8f(u0ZNjRiNIOQOB55zi(kWrGpf985aadruxN2Zyi6yNBCU0GfwAeQAt9m(u0ZqAWYiHlu1M6ZJh8wohcTw3cXTtlkipXzYAuhKE8GwHzlmRNThS66KU4mWb6zmc6OZGPO7TJ7sOrcx4OKQrwDpUCscq7odXx4trpZDj0iHlCus1iRUhxojbOZKvKtruv0T88meFf4iWNIEM7sOrcx4OKQrwDpUCscqNdamerDDApJHOJDUX56eJyNA2oaBSr5z8PONdNy0iXuZ2bg5MnkFECs4wohcTw3cXTtlkipXzUkAsZZ5evqcfHqNeASonyrnyjg6oAGsbdruxg5(AKv3JlNKaOie6KqJ1PblQblXq3rducTmnazK7JrcZgNjRrDq6XdAfMTWSE2EWQRt6IZahONXiOJodMIU3oUlHgjCHJsQgjHJmssDp2a67odXx4trpZDj0iHlCus1ijCKrsQ7Xgq)mzf5uevfDlppdXxboc8PON5UeAKWfokPAKeoYij19ydOFoaWqe11P9mgIo25gNfuayNA2oaBSr5z8PONjtbyKyQz7aJCZgLpp((FlNdHwRBH42PffKN4mxfnP55LNqri0jHgRtdwudwIHUJgOYUUTb0ptwJ6G0Jh0kmBHz9S9GvxN0fNboqpJrqhDgmfDVDCxcns4chLunschzKzx32a67odXx4trpZDj0iHlCus1ijCKrMDDBdOFMSICkIQIULNNH4Rahb(u0ZCxcns4chLunschzKzx32a6NdamerDDApJHOJDUXzbfa2PMTdWgBuEgFk6zYuagjMA2oWi3Sr5ZJBJB5Ci0ADle3oTOG8eN5QOjnptqHgAGYjIDQIjBhaffsptwJ6G0Jh0kmBHz9S9GvxN0fNboqpJrqhDgmfDVDCxcns4chLunsNi2PkMSDWUZq8f(u0ZCxcns4chLunsNi2PkMSDWzYkYPiQk6wEEgIVcCe4trpZDj0iHlCus1iDIyNQyY2bNdamerDDApJHOJDUXzbfa2PMTdWgBuEgFk6zYuagjMA2oWi3Sr5ZJtI3Y5qO16wiUDArb5jotwJ6G0Jh0kmBHz9S9GvxN0fNboqpJrqhDgmfDVDCxcns4chLunsuoG1iw7odXx4trpZDj0iHlCus1ir5awJyDMSICkIQIULNNH4Rahb(u0ZCxcns4chLunsuoG1iwNdamerDDApJHOJDUX56eJyNA2oaBSr5z8PONdNy0iXuZ2bg5MnkF(8mznQdspEqRbjrybHrcqf88(P0muI5P9m(u0ZCxcns4chLunYLsZqjMp)ba]] )

    storeDefault( [[SimC Frost: precombat]], 'actionLists', 20261213.2, [[b4vmErLxtnfCLnwAHXwA6fgDP9MBE5Km1eJxtf0y0L2BUnNxu5LtX4fvEn1qOv2yR10B2vwBL5gDEjMxtjvzSvwyZvMxojdmXGtmW41uj5gzPnwy09MCEnLBV5wzEnvtVrMtH1wzEnLxtjvzZ9wDYnwzZ5fvErNxt10BKzvyY5uyTvMxt51uf5wyIXwzK5LqEnvqILgBPrxEEnfCVrxAV5Mxt5uyTvMxtb1B0L2BU5fDErNxtjvzSvwyZvMxojdmYytmYeZmUiJxtruzMfwDSrNxc51uofwBL51utLwBd5hygj3BZrNo(bgCYv2yV1MyHrNx05Lx]] )

    storeDefault( [[SimC Frost: cooldowns]], 'actionLists', 20261213.2, [[dm0MtaqiOOwKGkztujnksv6uci7IkggeDmvQLPcEMGQAAQqY1GIyBqr6BQqkJJuvNtfs16euL5PcX9uHAFOu5GqWcjv6HOuMOGk1ffu2ikvnsbv0jfGzkOcDtvYoj4NcOgkPkAPc0tPmvQuxLufQTki(kPkK9c(lkgmrhw0IH0JLQjlLlJSzc9zuYOHsNgvVgkmBQ62q1Uv1VLmCv0XfublxPNl00vCDsz7uj(UG05jvSEsvW8Hq7NKHBWny2j15PNRhYHxpiCatUbdH(WRpcUbHBWnySHL6yCvUq40pakywF5NdyR2Z7mNvO060irENpkj7owjpGujDvjXSsoPN(XbDPCWYuImr(32Kvfth6tup1ali5PmsGWbK36FJeSa(gVNtTG91tGDvnHeNadSGuS02ofb3Wa2v1cjxHeNadSW(e1tnqxWqaL75JoGLBpFIzQDPFatiXjWqy75tkP7Ax6hyaHdGBWydl1X4QCHWPFauWS(YphWA14GUuoyzkrMi)BBYQIPZW7yWFwkPRk5Q98oZzfkTonsK35JsYUJvsmbPs6QsUApPKhrjpawqYtzKaHdiV1)gjyb8nEpNAb7RNa7QAcjobgybPyPTDkcUHbSRQfsUcjobgyH9jQNAGUGHak3ZhDal3E(eZu7s)aMqItGHW2ZNus31U0pWacHp4gm2WsDmUkxiC6hafmRV8ZbmunrrNtU3NltjYiUvCC0obli5PmsGWbK36FJeSa(gVNtTG91tGDvnHeNadSGuS02ofb3Wa2v1cjxHeNadSW(e1tnqxWqaL75JoGH6RQXiQT6aMqItGPRVQMsYETvhyaHJcCdgByPogxLleo9dGcM1x(5agQMOOZj37ZLPeze3kooANGfK8ugjq4aYB9VrcwaFJ3ZPwW(6jWUQMqItGbwqkwABNIGBya7QAHKRqItGbwyFI6PgOlyiGY98rhWqPnslg8NfycjobMU0gPfd(Zcgqata3GXgwQJXv5cHt)aOGfK8ugjq4aYB9VrcwaFJ3ZPwW(6jWUQMqItGbwqkwABNIGBya7QAHKRqItGbwyFI6PgOlyiGY98rhW0IedFi8iycjobMECKuYagcpcdiGPGBWydl1X4QCHWPFauWS(YphW0RsIQjk6me(5KdVEN4KDmuYJvsKkPRk5KllACgooXmftJtkj7usmfPsgiLerevYjxw04mCCIzkMgNuYJOKyksWcsEkJeiCa5T(3iblGVX75ulyF9eyiSSIG9joD8YFwmLitV8(8mYFwmIAJ2srWUQMqItGbwqkwABNIGBya7QAHKRqItGbwyFI6PgOlyiGY98rhWw(ZIPez6L3NNr(ZIruB0wkcMqItGfK)SuYalQKSvEFEg5plLK9AJ2sryaHJg4gm2WsDmUkxiC6hafmRV8ZbmunrrNtU3NltjYiUvCC0ovsxvs9QKywjN0t)4GUuoyzkrMi)BBYQIPd9jQNAkjIiQKywj7v5BvOVd6s5GLPezI8VTjRkMolHN8pQKStjrQKbcSGKNYibchqER)nsWc4B8Eo1c2xpbgclRiyFIthJT2NPezCj91c2v1esCcmWcsXsB7ueCddyxvlKCfsCcmWc7tup1aDbdbuUNp6ag2AFMsKXL0xlycjobw4S2xjdSOsgs6RfgqqFWnySHL6yCvUq40pakywF5NdyR2trNHJtmtXGjk5ruYWxjDvj1RsIzLSvJd6s5GLPezI8VTjRkModVJb)zPKiIOsUApVZCwHsRtxBx6hLKDkjMIujdeybjpLrceoG8w)BKGfW349CQfSVEcmewwrW(eNoUTPglSdtjYelnFeSRQjK4eyGfKIL22Pi4ggWUQwi5kK4eyGf2NOEQb6cgcOCpF0bS2MASWomLitS08rWesCcSW9MASWokzGfvsR08ryaHJo4gm2WsDmUkxiC6hafmRV8ZbmmRKt6PFCkupFOnhE9o0NOEQPKiIOsIQjk6uOE(qBo86D0obli5PmsGWbK36FJeSa(gVNtTG91tGHWYkc2N40XIKV4EQXWFrA)0ZGNDS8Na7QAcjobgybPyPTDkcUHbSRQfsUcjobgyH9jQNAGUGHak3ZhDatK8f3tng(ls7NEg8SJL)eycjobg7jFX9utjd4fP9tVsELDS8NGbeUrcUbJnSuhJRYfcN(bqbZ6l)Cadvtu05K795YuImIBfhhTtL0vLuVkzRgh0LYbltjYe5FBtwvmDgEhd(ZsjrerLevtu0Pq98H2C417ODQKiIOsoPN(XbR2ZIw(ZIz1EIjukpR3H(e1tnLmqGfK8ugjq4aYB9VrcwaFJ3ZPwW(6jWUQMqItGbwqkwABNIGBya7QAHKRqItGbwyFI6PgOlyiGY98rhWoRHxpycjobMEwdVEyaH7BWnySHL6yCvUq40pakywF5Ndyt6PFCkupFOnhE9o0NOEQPKUQK6vj7v5BvOVtH65dT5WR3zj8K)rLKDk5bKkjIiQK9Q8Tk03Pq98H2C417SeEY)OsEeL8gPsIiIkjMvYj90po8o1Zth6tup1uYabwqYtzKaHdiV1)gjyb8nEpNAb7RNa7QAcjobgybPyPTDkcUHbSRQfsUcjobgyH9jQNAGUGHak3ZhDa7K795YuImIBfhWesCcm9K795QKbwujz)wXbgq4(a4gm2WsDmUkxiC6hafmRV8ZbSj90poOlLdwMsKjY)2MSQy6qFI6PMs6Qs2RY3QqFh0LYbltjYe5FBtwvmDwkB6OKUQKR2Z7mNvO06012L(rjzNsIjibli5PmsGWbK36FJeSa(gVNtTG91tGDvnHeNadSGuS02ofb3Wa2v1cjxHeNadSW(e1tnqxWqaL75JoGDY9(CzkrgXTIdycjobMEY9(CvYalQKSFR4adiCh(GBWydl1X4QCHWPFauWS(YphWM0t)4GUuoyzkrMi)BBYQIPd9jQNAkPRkzVkFRc9DqxkhSmLitK)TnzvX0zj8K)rLKDk5rHeSGKNYibchqER)nsWc4B8Eo1c2xpb2v1esCcmWcsXsB7ueCddyxvlKCfsCcmWc7tup1aDbdbuUNp6a2j37ZLPeze3koGjK4ey6j37ZvjdSOsY(TIdmGW9rbUbJnSuhJRYfcN(bqbZ6l)CaBsp9JdwTNfT8NfZQ9etOuEwVd9jQNAGfK8ugjq4aYB9VrcwaFJ3ZPwW(6jWUQMqItGbwqkwABNIGBya7QAHKRqItGbwyFI6PgOlyiGY98rhWo5EFUmLiJ4wXbmHeNatp5EFUkzGfvs2VvCGbeUXeWnySHL6yCvUq40pakywF5NdyOAIIoNCVpxMsKrCR44ODcwqYtzKaHdiV1)gjyb8nEpNAb7RNa7QAcjobgybPyPTDkcUHbSRQfsUcjobgyH9jQNAGUGHak3ZhDadDPCWYuImr(32KvftWesCcmDxkhSkzGfvsJ)TnzvXegq4gtb3GXgwQJXv5cHt)aOGz9LFoGrHdA8ZtQ50lFJblL7OKUQK6vj1RsIQjk60lFJblL74eNSJHsYUJvYBKkPRkjMvsunrrNc1ZhAZHxVJ2Ps6Qs2iunrrNn1d1Y7KtCYogk5XkjMOKbsjrerLCYLfnodhNyMIPXjL8ihRKS6nLmqGfK8ugjq4aYB9VrcwaFJ3ZPwW(6jWqyzfb7tC64WLXXztjz)wXj8uYE5Bkjwk3jCb2v1esCcmJJZMsY(TIt4PK9Y3usSuUdybPyPTDkcUHbSRQfsUcjobMXXztjz)wXj8uYE5Bkjwk3bSW(e1tnqxWqaL75JoG1tVNj7dVEgppoGjK4eySLEVsIqF41RKHJ84adiCF0a3GXgwQJXv5cHt)aOGz9LFoGTApPKS7yL8wjDvjxTN3zoRqP1PRTl9JsYUJvYdivsxvs9QKywjN0t)4iULEGEMtnFKCOpr9utjrerLC1EsjpIsEqjrerLevtu05K795YuImIBfhNLWt(hvYJCSsEFqjdKs6QsQxLeZk5KE6hhw5GLw(ZIjo1I7qFI6PMsIiIkjMvYEv(wf67SeETrYtXitO8FO1zPSPJsgiL0vLuVkjQMOOZj37ZLPeze3kooANkjIiQKywjN0t)4W7uppDOpr9utjdeybjpLrceoG8w)BKGfW349CQfSVEcSRQjK4eyGfKIL22Pi4ggWUQwi5kK4eyGf2NOEQb6cgcOCpF0bSc1ZhAZHxpycjobwGr98H2C41ddiCRp4gm2WsDmUkxiC6hafmRV8ZbmmRKOAIIoy1Ew0YFwmR2tmHs5z9oANkPRk5Q9u0z44eZumhus2PKS6nL0vLC1EEN5ScLwNU2U0pk5ruYJcjybjpLrceoG8w)BKGfW349CQfSVEcSRQjK4eyGfKIL22Pi4ggWUQwi5kK4eyGf2NOEQb6cgcOCpF0bmSAplA5plMv7jMqP8SEWesCcSWP2ZIw(ZsjdQ9KsQhr5z9WadybjpLrceoG8aMEF4o8Doaw4Metn)a6cMqItGzCC2us2VvCcpLSxLVvH(ryaaa]] )

    storeDefault( [[SimC Frost: bos ticking]], 'actionLists', 20261213.2, [[da0inaqiukztIuJcuQtbkAxuPHbOJHswgP0ZaLmnuk11ifSnqH6BcQkJJkQZHsbRduiMhPq3Juv7dLQdskAHKQ8qbXebfsxKkYgbf8rbvvJeLcDsbPBII2jr(PGkwkPYtPmvbARckFfLI2RQ)sIbJ4WOAXK0JfAYGCzLndWNrHgTaonHxlsMTOUnq7gQFdz4I44cQ0YL65u10LCDIA7OGVtfopOY6fuL5dQA)i9z9G3SKff8Si84LaHVKwnW6MMXsGW(h8sSEWBHeyXumrmmWHRREZITiPUv88WLRpaVQ1cmJk(QfPM3DyUAEqusAkPLXIOscYXA3OC3dxuIgPe2giLKMsAz88ULaCkfsrlLWoLOLsstjrekdHCGDhycYXALwgpfhJNGWU9a5cSNsyNsasjPPeOPkdaGBZdpulIZ1x8ykkrFkrdusAkb2useHYqihy3aOgRGaO4qGR1U9a5cSNsyNsasjWdpLWwusXZdxUbqnwbbqXHaxRDhMRMheLaZB6wEC)UKwGSCMfWBHIHerEH6ByeE3yIGK4G72nDZJK748p4RBmrqHXBjo4UDZjmxnpOR3nnvfzrb3nanYxk(QfP2njo4UbdnYxuIvTi1EDjTp4TqcSykMigg4W1vVzXwKu3AzSiQKGCS2nk39WfLWU(ucSasjPPeytjWMsuLbaWTfGZvoHsstjlCLfjjdYnzTFmSMJJtbbqPcmLPIWkG8UGRPeysjWdpLaBkP45Hlxg5vG1cmJk(c1GUdZvZdIsstjWMsuLbaWThiQ9lpVxXHaxRD7bYfypLOr9PegJquc8WtjSfLOkdaGBpqu7xEEVIdbUw7kNqjWKsGjLaZB6wEC)UKwGSCMfWBHIHerEH6ByeE3yIGK4G72nDZJK748p4RBmrqHXBjo4UDZjmxnpOR3nnvfzrb3TEGO2V88EfhcCT(MehC30nqu7xEEpLWMcCT(1LG1dElKalMIjIHboCD1BwSfj1nytjWMsAzSiQKGCS2nk39WfLWU(uIwGusAkXVsrfHL9ULynl2GcBNePe2PeGucmPe4HNsAzSiQKGCS2nk39WfLWU(ucSasjWKsstjQYaa42cW5kNCt3YJ73L0cKLZSaElumKiYluFdJW7gteKehC3UPBEKChN)bFDJjckmElXb3TBoH5Q5bD9UPPQilk4Ufa5ilWmQOM5(6MehC3yJihzbMrkrVm3xVUeB)G3cjWIPyIyyGdxx9MfBrsDZVsrfHL9ULyTwGkAtIuc7ucqkjnL0Yyrujb5yTl0aiIIIs0O(uclnqjPPKwgpkrJ6tjWIsstjQYaa4MiYzERGaOaOr(YvoHsstjSfLu88WLRpaVQ1cmJk(QfPM3DyUAEq30T84(DjTaz5mlG3cfdjI8c13Wi8UXebjXb3TB6Mhj3X5FWx3yIGcJ3sCWD7MtyUAEqxVBAQkYIcUBaAKVu8vlsTBsCWDdgAKVOeRArQ96sA4bVfsGftXeXWahUU6nl2IK6wlJfrLeKJ1Ur5UhUOenQpLW2AGsGhEkPLXZ7wcWPuifnqjAKsymcDt3YJ73L0cKLZSaElumKiYluFdJW7gteKehC3UPBEKChN)bFDJjckmElXb3TBoH5Q5bD9UPPQilk4UHuZIAnV2njo4UfoQzrTMx71LGXp4TqcSykMigg4W1vVzXwKu3GnLSWvwKKmi3ic7rD5vIOmKse1JsGhEkrvgaa3eroZBfeafanYxUYjucmPK0uIQmaaUY4aOmCk(QhMXkGRCcLKMsGMQmaaUnp8qTioxFXJPOe9PenCt3YJ73L0cKLZSaElumKiYluFdJW7gteKehC3UPBEKChN)bFDJjckmElXb3TBoH5Q5bD9UPPQilk4U5fyOMZiYZ9kaKB4UjXb3ntGHAoJip3tjWGCd3Rlf(EWBHeyXumrmmWHRREZITiPU1Yyrujb5yTl0aiIIIsyxFkbwaPK0uslJN3TeGtPqkWIsyNsymcDt3YJ73L0cKLZSaElumKiYluFdJW7gteKehC3UPBEKChN)bFDJjckmElXb3TBoH5Q5bD9UPPQilk4Ufa1yfeafhcCT(MehC3yJOgtjHdakHnf4A9Rl58dElKalMIjIHboCD1BwSfj1nvzaaCtjYzbMrfqEmGapx5ekjnLaBkHTOKfUYIKKb5McLlrZ9k45aasgdP4qKZuc8WtjfppC5YiVcSwGzuXxOg0DyUAEquc8Wtj8yjyykdpqX8uc76tjAPeyEt3YJ73L0cKLZSaElumKiYluFdJW7gteKehC3UPBEKChN)bFDJjckmElXb3TBoH5Q5bD9UPPQilk4UbOr(YhHRcSBsCWDdgAKV8r4Qa71Lydp4TqcSykMigg4W1vVzXwKu34XsWWugEGI5Pe21Ns0Et3YJ73L0cKLZSaElumKiYluFdJW7gteKehC3UPBEKChN)bFDJjckmElXb3TBoH5Q5bD9UPPQilk4UXyMhf8SchIbooUBsCWDl8N5rbptjAcXahh3RlXc4dElKalMIjIHboCD1BwSfj1nESemmLHhOyEkHD9PeT30T84(DjTaz5mlG3cfdjI8c13Wi8UXebjXb3TB6Mhj3X5FWx3yIGcJ3sCWD7MtyUAEqxVBAQkYIcUB9arTF559koe4A9njo4UPBGO2V88EkHnf4A9RlXI1dElKalMIjIHboCD1BwSfj1TwglIkjihRDHgaruuuc7uIwnqjWdpL0Y4rjStjW6MULh3VlPfilNzb8wOyirKxO(ggH3nMiijo4UDt38i5oo)d(6gteuy8wIdUB3CcZvZd66DttvrwuWDdPMf1AETBsCWDlCuZIAnV2RlXs7dElKalMIjIHboCD1BwSfj1TwglIkjihRDJYDpCrjAKsGfqkjnL0Y45Dlb4ukKIwkHDkHXi0nDlpUFxslqwoZc4TqXqIiVq9nmcVBmrqsCWD7MU5rYDC(h81nMiOW4TehC3U5eMRMh017MMQISOG72atqowR0Y4P4y8ee(MehC3Ccmb5ynLOtgpkHnhpbHF96MULh3VlPfOwymlTSGLR2BWOdaxoxxVBsCWDZeGHqjWqJ8fmcLOI8usjIPeygF9d]] )

    storeDefault( [[SimC Frost: bos pooling]], 'actionLists', 20261213.2, [[deudtaqiqsBIuLrjqDkbLvrvc2fjggPYXavltk5zcQAAuL01OQkBdKOVrvImoQsDoQsuRJQeY8qvQ7bsyFujDqQelKuvpKQktevj0ffGnkOYhPkHAKOkbNuGCtqzNK0pPQQSuQupLYuPQSvb0xrvI2l0FPIbJ4WkwmQ8yjMSKUSQndIptknAuvNMOxtvmBHUTuTBu(TsdNuCCQQQwoWZjmDrxxk2oQIVlL68GuRhvjnFbz)inch9HMP5f5eL86KYLHQT8hC0CPKYLjqFOkC0hA(X)fpWwEE)Se5qZkaPMeTCINLkANK)bsMwhrUGUYzdx8v0C)4hXr1w6G7nCDOfeRkltUa0yl7ObBRQt)OHM7l2gq5c0hMObBRboa1PF0qla2WfFf1hnx4KrzcnAG3xG4XleoTLS8a0uN(rZ97lq84fckHxkz5byIQTqFO5h)x8aB559ZsKdnRaKAs04AGarbi7xPrdLOhLaAyxOKY(DY1XRucVPKGPeTLkL4fOKwusyO5(XpIJQT0b3B46qliwvwMCbOXw2rd2wvN(rdn3xSnGYfOpmrd2wdCaQt)OHwaSHl(kQpAUWjJYeA04VTJsMwhU4is0uN(rJxyBhLmTuI(XrKyIQHh9HMF8FXdSLN3plro0ScqQjrd0WUqjL97KRdusj8Ms0wQuIEucuPKCINLkANK)bsMwhrUGUYzdx8v0C)4hXr1w6G7nCDOfeRkltUa0yl7ObBRQt)OHM7l2gq5c0hMObBRboa1PF0qla2WfFf1hnx4KrzcnAlxuMhm5rtD6hn)JlkZdM8yIQEf9HMF8FXdSLN3plro0ScqQjrd0WUqjL97KRJxPeEtjAlvkrpkjykPSBSUTzkCGpjFNfIJqYQGr7kgfW7JKjOexPeDusOqucOHjloA22hOupezrMuIRqbLeEDusyO5(XpIJQT0b3B46qliwvwMCbOXw2rd2wvN(rdn3xSnGYfOpmrd2wdCaQt)OHwaSHl(kQpAUWjJYeA0wUOmpyYJM60pA(hxuMhm5Xev9h6dn)4)IhylpVFwICOzfGutIgOHjloA22hOupezrMucVPe)rj6rjINoClRrOKYdG7LD8QMcL4kLOJs0Jsk7gRBBMch4tY3zH4iKSky0UIrb8(izckXvkrhLOhLemLavkjN4zPIG)K5bsMwhrcKEUq5SHl(kLekeLupxdeikGHxxGSCfrofpucVPe)rjHcrjLDJ1TntHd8j57SqCeswfmAxXOaEFKmbL4kLaLusyO5(XpIJQT0b3B46qliwvwMCbOXw2rd2wvN(rdn3xSnGYfOpmrd2wdCaQt)OHwaSHl(kQpAUWjJYeA0Gawr6isG0ZrtD6hTWbwrsjwcKEoMOkuI(qZp(V4b2YZ7NLihAwbi1KOX1abIcq2VsJgkrpk5(FJuJMxv0CG48CWWk3zH4K8VZ5wMtFaj0a0C)4hXr1w6G7nCDOfeRkltUa0yl7ObBRQt)OHM7l2gq5c0hMObBRboa1PF0qla2WfFf1hnx4KrzcnAG3xG4XleoTLS8a0uN(rZ97lq84fckHxkz5byIQEj0hA(X)fpWwEE)Se5qZkaPMenUgiquaY(vA0qj6rjbtjCnqGOaEFbIhVq40wYYduA0qjHcrjLDJ1Tntb8(cepEHWPTKLhOaEFKmbL4kLOTuPKqHOKGPeOsj3)BKA08QIMdeNNdgw5oleNK)Do3YC6diHgqj6rjqLsYjEwQODs(hizADe5c6kNnCXxPKWOKWqZ9JFehvBPdU3W1HwqSQSm5cqJTSJgSTQo9JgAUVyBaLlqFyIgSTg4auN(rdTaydx8vuF0CHtgLj0OXFBhLmToCXrKOPo9JgVW2okzAPe9JJiXev9g9HMF8FXdSLN3plro0ScqQjrdQucxdeikaz)knAOe9OeOsjbtj5eplv0oj)dKmToICbDLZgU4RuIEucuPKGPKYUX62MPaEFbIhVq40wYYduaVpsMGsCLscMs0wQuIxGsArjHrjHcrjGg2PexPeVsjHrjHrj6rjGg2PexPKWJM7h)ioQ2shCVHRdTGyvzzYfGgBzhnyBvD6hn0CFX2akxG(WenyBnWbOo9JgAbWgU4RO(O5cNmktOrB5IY8GjpAQt)O5FCrzEWKhtu1lJ(qZp(V4b2YZ7NLihAwbi1KOfmLC)VrQrZRkLLjwqkCkBS6uwWPKqHOeUgiqu0iJXb4SqCGawrQ0OHscJs0Js4AGarPHXFJq7isWzAt(knAOe9OK65AGarbm86cKLRiYP4HsGckXFO5(XpIJQT0b3B46qliwvwMCbOXw2rd2wvN(rdn3xSnGYfOpmrd2wdCaQt)OHwaSHl(kQpAUWjJYeA0eswfmAxXiCG0aGgn1PF0mjRcgTRyeus4AaqJjQcxh6dn)4)IhylpVFwICOzfGutIgOHjloA22hOupezrMucVPKWRJs0JscMsGkLKt8SurWFY8ajtRJibspxOC2WfFLscfIsQNRbcefWWRlqwUIiNIhkH3uI)OKqHOKYUX62MPWb(K8DwiocjRcgTRyuaVpsMGsCLsanSlusz)o564vkjm0C)4hXr1w6G7nCDOfeRkltUa0yl7ObBRQt)OHM7l2gq5c0hMObBRboa1PF0qla2WfFf1hnx4KrzcnAqaRiDejq65OPo9Jw4aRiPelbsphtufoC0hA(X)fpWwEE)Se5qZkaPMenUgiqu8iJrjtRtFk8LSR0OHs0JscMsGkLC)VrQrZRkE2ykbJWH92q2gw1PTmgPKqHOKPKsEUZzVlVGsCfkOKwusyO5(XpIJQT0b3B46qliwvwMCbOXw2rd2wvN(rdn3xSnGYfOpmrd2wdCaQt)OHwaSHl(kQpAUWjJYeA0GawrkkqN8pAQt)OfoWksrb6K)XevH3c9HMF8FXdSLN3plro0ScqQjrBkPKN7C27YlOexHckPfAUF8J4OAlDW9gUo0cIvLLjxaASLD0GTv1PF0qZ9fBdOCb6dt0GT1ahG60pAOfaB4IVI6JMlCYOmHgnTXPiNOZu5zyLJM60pAEXXPiNiL4sLNHvoMOk8WJ(qZp(V4b2YZ7NLihAwbi1KOnLuYZDo7D5fuIRqbL0cn3p(rCuTLo4EdxhAbXQYYKlan2YoAW2Q60pAO5(ITbuUa9HjAW2AGdqD6hn0cGnCXxr9rZfozuMqJg49fiE8cHtBjlpan1PF0C)(cepEHGs4LswEaMOkCVI(qZp(V4b2YZ7NLihAwbi1KOnLuYZDo7D5fuIRqbLeE0C)4hXr1w6G7nCDOfeRkltUa0yl7ObBRQt)OHM7l2gq5c0hMObBRboa1PF0qla2WfFf1hnx4KrzcnAqaRiffOt(hn1PF0chyfPOaDY)yIQW9h6dn)4)IhylpVFwICOzfGutIwWusz3yDBZuaVVaXJxiCAlz5bkG3hjtqj8MscMs0wQuIxGsArjHrjHcrjCnqGOODs(hizADe5c6kICkEOeOGsGRJscJs0Jsk7gRBBMch4tY3zH4iKSky0UIrb8(izckXvkb0WUqjL97KRJxPe9OKCINLkANK)bsMwhrUGUYzdx8vkrpkjykbQusoXZsfb)jZdKmToIei9CHYzdx8vkjuikPEUgiquadVUaz5kICkEOeEtj(JscfIsk7gRBBMch4tY3zH4iKSky0UIrb8(izckXvkbkPKWqZ9JFehvBPdU3W1HwqSQSm5cqJTSJgSTQo9JgAUVyBaLlqFyIgSTg4auN(rdTaydx8vuF0CHtgLj0ObbSI0rKaPNJM60pAHdSIKsSei9Cmrv4qj6dn)4)IhylpVFwICOzfGutIguPeUgiquaY(vA0qj6rjbtjqLsYjEwQODs(hizADe5c6kNnCXxPKqHOKYUX62MPaEFbIhVq40wYYduaVpsMGsCLs0wQusyO5(XpIJQT0b3B46qliwvwMCbOXw2rd2wvN(rdn3xSnGYfOpmrd2wdCaQt)OHwaSHl(kQpAUWjJYeA0wUOmpyYJM60pA(hxuMhm5XevH7LqFO5h)x8aB559ZsKdnRaKAs0k7gRBBMch4tY3zH4iKSky0UIrb8(izckXvkb0WUqjL97KRJxPe9OKGPeOsj5eplve8NmpqY06isG0ZfkNnCXxPKqHOK65AGarbm86cKLRiYP4Hs4nL4pkjuikPSBSUTzkCGpjFNfIJqYQGr7kgfW7JKjOexPeOKscdn3p(rCuTLo4EdxhAbXQYYKlan2YoAW2Q60pAO5(ITbuUa9HjAW2AGdqD6hn0cGnCXxr9rZfozuMqJgeWkshrcKEoAQt)OfoWkskXsG0ZXet0C)4hXr1w6AbLWBbp8kTqJx8qMMyI6JM60pAMS7hLeoWksVikHBfuIMDJsMwmrea]] )

    storeDefault( [[SimC Frost: cold heart]], 'actionLists', 20261213.2, [[dOtchaGFihKQIfsK6HsWeLKQUOePncfLoPK42e1nrKDIu)uIy0i5EejlLQQNkmvkYVb2QKKJjPopuytufFxcvBxIY1PW0vSxv)fQgmOdl1Ir4XOAYk5YK2SOgLekNscPtt45u61uLMTi7sP2nkdJigoIAzuuptskttcX1OQeBdkY3OQKgNevlNkRdkkwVKuzEuvQ5dfv7dk1NHs(130JGSYfDsuD9iaStB2xQF4dFeaM9MoD9n9OaLY9scuMkRS5epcUtqEEqyKZBoiTWP02nB70CViOuiOzjiOheKWiN3gmkqcdC74ugwd12Gmc6bb5aqAbkoBtwKsTdhKXZoGD2ovUfmlcIncIPh(1K2w90MLuxETKhvylbVhG7bdW0hKal6wwF8WVAbgoUAVPppibwv1o6wwF8OuwtK01L(HpeIKyW4bNQfmloiJl46d6wwFuGQfmlcwsgbRW1pN28n9OaLY9scuMkRS5epcUtqEEqyKZBoiTWP02nB70CVii2sHG1ycb9GGfdb5aqAbkoBdisIrD9iaSTt7fgiOheC6KYMnGijg11JaW2kRjs6cblkc6bbjmY5nzrk1oCqgp7a2zBq(HFnPTvpTzj1Lxl5rf2sW7b4EWam9bjWIUL1hp8RwGHJR2B6ZdsGvvTJUL1hpkL1ejDDPF4dHijgmEWPAbZIdY4cU(GUL1hfOAbZIGLKrWkC9ZPR2n9OaLY9scuMkRS5epcUtqEEqyKZBYIuQD4GmE2bSZ2Gmc6bbjmY5nzrk1oCqgp7a2z7u5wWSiOVrqS4le0dcwmeKWiN3CqAHtPTB22P5ErqSLcbRRrqmhZrWIHGeg58MdslCkTDZ2on3lcITuiyTee0dcA1bNaWmS7rOoZsWlczocInckbblkcw0h(1K2w90MLuxETKhvylbVhG7bdW0hKal6wwF8WVAbgoUAVPppibwv1o6wwF8OuwtK01L(HpeIKyW4bNQfmloiJl46d6wwFuGQfmlcwsgbRW1pNUi30Jcuk3ljqzQSYMt8i4ob55bHroV5G0cNsB3STtZ9IGylfcw7RiOheKWiN3gmkqcdC74ugwd12Gmc6bbjmY5TbJcKWa3ooLH1qTDQClywe03iiw8fc6bb5aqAbkoBtwKsTdhKXZoGD2ovUfmlcIncIPh(1K2w90MLuxETKhvylbVhG7bdW0hKal6wwF8WVAbgoUAVPppibwv1o6wwF8OuwtK01L(HpeIKyW4bNQfmloiJl46d6wwFuGQfmlcwsgbRW1pN2xUPhfOuUxsGYuzLnN4rWDcYZdcJCEZbPfoL2UzBNM7fbXwkeSUAiOheKWiN3gmkqcdC74ugwd12Gmc6bbNoPSzBP6zuNGHfUDCcVQDRSMiPRh(1K2w90MLuxETKhvylbVhG7bdW0hKal6wwF8WVAbgoUAVPppibwv1o6wwF8OuwtK01L(HpeIKyW4bNQfmloiJl46d6wwFuGQfmlcwsgbRW1pNgt30Jcuk3ljqzQSYMt8i4ob55bHroV5G0cNsB3STtZ9IGylfcwee0dcoTdlD2JqwXha(sOiOVLcbXIVE4xtAB1tBwsD51sEuHTe8EaUhmatFqcSOBz9Xd)Qfy44Q9M(8Geyvv7OBz9XJsznrsxx6h(qisIbJhCQwWS4GmUGRpOBz9rbQwWSiyjzeScx)85HFnPTvpTzjMXuT56QTn)O61CBKMl9d6wwFec5ciiM1bSdMbb5G0cbP02nF(ba]] )


    storeDefault( [[Frost Primary]], 'displays', 20261205.1, [[dOZSgaGFQWbLklKk9qPKjsOQlkvTrO0hLcgjsKtcvEjssZukYnrIANu6NkQHIslLq5PGPQQUksITsOstxP1IeKZtrhJQAyQs7v8CIgmv0HLSyk8yumzc5Yq2mbFgkgnsDAsUocVwk0TqczxibA3O63QmCeTmvHNrOIPHeuxtkQTHeW2HQ(ovz8QIwhsOwVuQLtQJJK62kYSv44NFariHIySDSnfautTC4eR(Klf7WPiKqrm2aKA1uPnXXCCq1gfBZVbmgQ2TByCEDJrmcyoliir7V0yqRm23apNfeKO9xAmOvg7BaDXXGArJyAmUb4et4yoUmwkCaQjqeiryp(cQ2Oy9FeOi0fv4Qna5Omr6a1GKUADtg1YINnw)apNfeKOfhxKIP2tlJ9nG5SGGeT44Ium1EAzSVbK0NxRICvhxgJa1GKUADtg1YIVpw)ass0yGDus6w3405hWiw)ayI1pGow)avS(zdqnbIajchxKIP2tlJBafZXbYIrXXeBZbK0Nh4Pwg6U(4gylng0YIVpgbOMarG6gkm8jeFdWeGPix1XXE8fuTrX6)iqniPRUHxzkzXZgRFaBnHcGvFY1HtwTAQ0Mb0OrGw92FVybykYvDCShFH1CGcmtLFt4S9bOMarGeHJ54GQnk2MFd0OrhNH(0b(ZSIHRbk9dijrJb2rjPJrGAqsx)sJbTS47J1pGIlsXu7P74m0NoGy4AGs)atkExFSItaZzbbjA7i0vSVbA0a7Xxq1gfR)JanAG94lSMduGzQ8BcNTpaPwnvAtShFbvBuS(pcSLgdAXE8na73HtO4shoTLwFEbOMarGervxzCdiPppCCrkMApTmUb2sJbTDCg6thWD()NPSy4AGs)a1GKUa6ZJfFFS(bMQNWpw)apNfeKOLQUYy9d8m23as6ZJQitdfxKIJrg3amf5QoE3qHHhOvV93lwaMBYOww89XiqniPRUHxzkzX3hRFaj951rSxCdGxjvgQHAn)MKOagbA0a7X3aSFhoHIlD40wA95fqQMihOU5(yFeONxgdKO4gqsFEDe6chx4IrGIqxFtsuadcbHas6Zd(XnGU4yqFtsuGYqnuRzGA4vMsw89XnGI54uO7MI1V5afHU64m0NoG78)pt5M6X(dSLgdAXE8fuTrX6)iqniPlG(8yXZgRFaQjumnkUkjSMduGkqrOlGeng4eFSVbyUjJAzXZgJas6ZRRpUbK0Nhl((4gGAcebs8knIzvhpGy4AGs)amf5Qoo2JVby)oCcfx6WPT06ZlGK(8yXZg3apNfeKOTJqxX(gylng0I94lSMduGzQ8BcNTpWwAmOLfpBmciEKqrm24gyQE21h7BGAqsx)sJbTS4zJ1pG5SGGeTu1vglf5hWyOA3UHX5f3aMXsrpeN3achFdW(D4ekU0HtBP1NxaGeXOQHQDTQJh7JM9diPppWtTm0De7f3afHUOSIJIBaQjqeirTkYvDCzCdiPpVFPXGwzCdmvp7i2l23aKAeZnzuBhBtba1ulhoXQp5sXoCsQrm3KrTbePKKJY8BsIcubykYvD8ood9Pd4o))ZuoWKId)yFdue6chx4(MKOageccbQHxzkzXZg3apNfeKOTvrUQJlJ9nG5SGGeTTkYvDCzSVbednqLef7J3hua)hVntb9dmP4De7f7B2ea]] )

    storeDefault( [[Frost AOE]], 'displays', 20261205.1, [[dOJSgaGFQWbPQwOu1dLsnrPGUOuzJiXhLImsKKoju5LKsmtPOUjuQ2jL(PImuuzPKs9uWuH0vrsSviu6yKQ1cHQopvAyqXYGG9kMUsdMk6Wswmk9yKAYKIlRQnJQ(menAuCAsUocVwk0TiL0UGqLDt43QmCeDCKuptkW0GsX1Gq2gek2ou13PkJhkzDqP06LsEorlNIBROMTch9GgqZZxeJ1NR5aGAUTdNumNCXwho188fXydudsMcyopo8DXQhGDOA1QPX55pgHnG7epV8x0YG8xzSycG1epV8x0YG8xzSycykbYVnZt3y6diiMXrFczS6bOM4jEnuoXcQwFS6ieOimfveQna5OCFtGAqYuTVz2A5WZfREGIWu(cAMZeOFcfDc7n3rbnqnizk0YG8xo8CXQhqYCETlYvDczydudsMQ9nZwlh(Uy1dij)XGYOKmTVXzcAatS6bqgREa2y1duXQNna1epXRbNqJIU2ZitFaf9jaYIwjqglIcizopWtT0m(DHnWwgK)YHVlSbOM4jE)HcPy(fBa6a0f5QobLtSGQ1hRocbQbjt5p8kxjhEUy1dyR5pafZjxho9N6cy(rG2Dw0oTdqxKR6euoXcR74dmrf0MXz7cqnXt8AWrFcq16JfBWeOrwFbnZzcGoXPnUMOkAaj5pgugLKjSbQbjtHwgK)YHVlw9akHgfDTNXxqZCMaAJRjQIgywj87ITbbCN45L)6tyQyXeOrwkNybvRpwDec0ilLtSW6o(atubTzC2UasMZtlVlRsOrjqktFGTmi)LYj2aCOoCcLq6WPTmMZla1epXRrl9Y0hqYCE4eAu01Egz6dSLb5V(cAMZeOFcfDc7AJRjQIgqYCEC45sFaSIvR6narbu0NaXF3CS6ikaDrUQt4lOzotG(ju0jShG0OMlJlo6taQwFSydMa0f5QoH)qHueODNfTt7aynXZl)fNqJIU2ZiJfta3jEE5V4eAu01EgzSycizopFI9cBa8kPIvnuRlQl5hGnqrykG8hdCnmwmbKQzYX7p1flcb6ef741K(asMZZNWu4e8xydueMc1L8dWsWZhqYCEaA6dykbYh1L8duSQHADdudVYvYHNl9bkctHtWFOUKFawcE(aBzq(lLtSGQ1hRocbOM4jEnTlYvDcz6dudsMcyopo8CXQhGAcfDJiwLew3XhGna9nZwlhEUWgqYCEC47sFajZ553f2a1WRCLC47sFaQjEIVHkZtVQteqBCnrv0a0f5QobLtSb4qD4ekH0HtBzmNxGAqYu(dVYvYHVlw9aynXZl)1NWuXIjWwgK)s5elSUJpWevqBgNTlWCHfGgREGg(8fXytFa6BMTwo8DHnWwgK)YHNlSbCN45L)QLEzSAvpawt88YF1sVmw9aKg1CzCPCIfuT(y1ria)j2aCOoCcLq6WPTmMZlGBSAfHgGjGK58ap1sZ4tSx6dWouTA1048sFGIWuyxj(0hqYCEOLb5VY0hyUWYNyVyXeG0803mBT(CnhauZTD4KI5Kl26WjP5PVz2AdOrjjhLlQl5hGoWCHLFxSycmReaASyc0ilLtSb4qD4ekH0HtBzmNxaG8Pv1q1Qw1jIfbePhaRjEE5VTlYvDczSyc4oXZl)TDrUQtiJftaT)XxYpweWGaIrhbmicXPhywj8j2lwmzta]] )

    storeDefault( [[Unholy Primary]], 'displays', 20261205.1, [[dOJTgaGFQOdQGfsvEOuyIuv0fvuBKK6Juv1irjCse8suIMjvvUjuQ2jf)uvmuuSusspfmvv1vjj2kvf68eATkuLJjLgMQ00uOs7vmDLgmv4WswmjEmsnzuQldzZe8zOy0q1Pj66i61kuUfukTlfQy3O63QmCKSmfYZGsXZj11OQ02uOQ2oc9DQ04HswhvfSEPOLtPJJs62kYSLQtB(byJekY(oW4xaqo1WPdv44xx0hC6GnsOi7BGQtHxa(5YqCoM2akDzZM(3p3HEpkbeFee0O9xwmOvhZBaSEee0O9xwmOvhZBaBXXGAGJOhlEb4KteOpUoMXnaRKiseB1hFbztumTJcuK2sfUCdq1lrKnq1PWRg3KsTmezIPnawpccA0sGZwsx7z1X8gq8rqqJwcC2s6ApRoM3aA8ZTrrTYJRJsGQtHxnUjLAziohtBanfQ3v3lnEJRF28dOetBamX0gWgtBGkM2SbyLerIytGZwsx7z1XlaqHOLvx2Sw5XJzKVJcOXpxWvU04dZXlWwwmOLH4CucWkjIen0Ly4ti(gGoaDrTYJR(4liBIIPDuGQtHxdD3suZqKjM2aMAcfqfo(1fD6GXkNkRya2snvVe)IuOava6IALhx9Xxyf7OapQ89JGzoaRKiseBc0hhKnrX47BGXug404NnW)Hrvc(ZIFanfQ3v3lnEucuDk86xwmOLH4CmTbKC2s6Ap7aNg)SbuLG)S4hysYhMJbBci(iiOr7aPTI5nWykQp(cYMOyAhfymf1hFHvSJc8OY3pcM5auw5uzfvF8fKnrX0okWwwmOv9X3amFNoGIRD6Wuw75gGvsejInl90XlGg)CjWzlPR9S64fyllg0oWPXpBaVN))b7QsWFw8dG1JGGgTS0thtBGPcl4htBan(5YqKjEb04NllrIksoBjhJoEbOlQvE8HUedpqJzZFw1ay9iiOr7aPTI5na9nPuldX5OeqJFUdK7fVaeLAPISlxXVifkGsGQtHxdD3suZqCoM2aJPO(4BaMVthqX1oDykR9CdOLtuD0WZCmJcOXp3bsBrGlCrjqrARVifkGcPGqan(5c)4fWwCmOVifkqPi7YvmWmVu6i2XlGK(4J3DtX06Ban(5YqCoEbeJbBhHnVb2YIbTQp(cYMOyAhfO6u4fGFUmezIPnaRKs6X8rPgwXokqfOiT1aNg)Sb8E()hS73S6FGI0wafQ3j4ZyEdqFtk1YqKjkb04N7WC8cWkjIe5tPfrVYJhqvc(ZIFa6IALhx9X3amFNoGIRD6Wuw75gO6ULOMH4C8cqzLtLvKa9Xbztum((gyllg0Q(4lSIDuGhv((rWmhyllg0YqKjkb8jsOi7B8cmvynmhZBGQtHx)YIbTmezIPnG4JGGgTS0thd22gqPlB20)(5gLayfZBaHJVby(oDafx70HPS2ZnaDrTYJpWPXpBaVN))b7b04Nl4kxA8bY9IxGI0wyxYrXlq1DlrndrM4fqJFU)YIbT64fyQWAGCVyEdqzr03KsTdm(faKtnC6qfo(1f9bNoOSi6BsP2awupqJzZFw1aSsIirSBuuR8464fysYHFmVbksBrGlCFrkuafsbHas6JdufTKJjgFdG1JGGgTnkQvECDmVbeFee0OTrrTYJRJ5nGQOoQ0Oyg9oA8Bh96740gysYhi3lM3Sja]] )

    storeDefault( [[Blood Primary]], 'displays', 20261213.1, [[dOZSgaGFkLdkLwijEOu0ejPQlQiBKK8rfKrcvQtcv9sKeZuk0nrsANu8tf1qrXsjP8uWuHYvHkzRkOYZuqzTQIs)wPHJW6iPI9kMUkdMs1HLSyu1JrQjRQ6Yq2mQ8zvLrJsNMORJOxlfClvr1Uuff7MWWuLogv1YufwovMgjv6AQISnfu12rIVtvgpuX5PK1RapNuhhj1TvOzlvh)GfqZUEGN8OzBNIsan76XqHjkbgLI2PygwaRzoon6Wk3h60X8gaNzoon6Wk3h60X8g4k3h6Af0SRlGYmg2mvvd)q4glGMa17Q6LMn8bksxrvPafLanW3kOzxxaSzg1WpeUXcOzxVwYBJsGrPaWI5na1Ks6ggoPgoRokqf4hXvK9RLPXaGCSPn7k9D)vhB2)rCfz)cCL7dDmuMcFaP4xsx36Af0SRlGA4hc3ybWzMJtJo8IFjDDRthZBGjrX3r)rjG1mhNgDTKUkM3a4mZXPrxlPRI5nqr6Qwbn76cOmJHnt1gNuHfGAsej6Nkk6OeO6ELLMHctucWTIladMn7qj02SBkNB9c0aVQvCWz1rbMXfwJ4ntb0SRhw5(qNokbglCANI5naoZCCA01Sio5k0X8g4xQj6LfMfbkqfO6eSfWUEmuMIXpa1Kis0pE6vaYbOyE6nWOu0sEBmVbQobB1Ch5RJHYum(bud1rLgfZJ3hdV)d)H9m(bOlItUcvR4a5aum(pcqnjIe12LFIrK4cqhGVlhmyO(6127HpG1mhNgDnlItUcDmVbUY9HovR4a5aum(pcCL7dDQwXfGbZMDOeAB2nLZTEbksxHxWTyweOa8KCCbOMerI(BweNCf6OeWAMJtJo8IFjDDRthZBGI0v4siVae9Yc5cq4q07iFDTmngaKJnTzxPV7V6yZoHdrVJ81fGAsej6x1koqoafJ)JaA21d8KhnBl5Trjq1jyR2UxzPzOmfJFa6I4KROvqZUUakZyyZunGPgrbu67(BZoJtowoRax5(qNQvCWz1rbMXfwJ4ntbiCYXYzPAfhihGIX)rGXchalg)aAcuVRQxA2MBFDblWxm(bCX4hOIXpaFm(5c4q9anNmytQfO6eSfw5(qhdfMy8dynZXPrhvu0X8C)aQhXvK9lkb0SRxlPRWl42Whqlhj6O25PyEeOiDfqG6D8QpM3avNGTA7ELLMHctm(bAGx1koqoafJ)JautIir)4f)s66wNokbCL4d1Kfr3qucOzxpgktrjaoZCCA0rffDm(bUY9HogkmHpaDrCYvOAfxagmB2HsOTz3uo36fySWPL82yEdOzxp8IFjDDRthLaA21RDkkbO3r(6yOWe(acYr80RqhJ6gO6eSfWUEmuyIXpaDrCYvOAfhCwDuGzCH1iEZuGQtWwn3r(6yOWeJFaCI5nGvmp)XWEdqrQL8YU8SWSiqb4dOzxVMfXjxHo8b47YbdgQVEHpGReFimlcuGIx2LNvan76byrja1KisK6Loe9jxra1WpeUXcuDc2cRCFOJHYum(biCYXYzHNEfGCakMNEdOzxpQGS4LIFP4thLa0fXjxrBx(jc0CYGnPwaj9kE2DhJX)PanWRAfxagmB2HsOTz3uo36fO6ELLMHYuucuKUcZIafGNKJla9oYxhdLPWhqsVcGOOLIVyEkaqGOLvxoOo5kI5XtV5sa]] )

    storeDefault( [[Unholy AOE]], 'displays', 20261205.1, [[dOtTgaGFkPdkflurEOuQjsjYfvOnsu9rQugjkHtIGxIs0mvqUjrHDsXpvudLGLsj8uWuvvxLO0wHsjNNiRfkfDmk1WuLEoP2Ry6knyQKdlzXi1JrXKrPUmKntOpdfJgQonjxhjVMkv3IOODbLc7gv)wLHJOLPapJsutdkvUMcQTbLsTDe67uX4HswhuQA9sjlNQookPBRkMTuDSZpaBKyr13gHHcaQN2wDjlh)6syVvxSrIfvFdq6vpLxIaZXbvlumy3Ba6UQvl36NttVh6asZIIA0(lpg0QJ5nawZIIA0(lpg0QJ5nGV4yqTXrmUNPaCQhcmhxhJDawPqui2Yp(cQwOySheOO8LSC1gGSxsiFGQtIxTVh6AfikeJDaSIrM2wE4avNeV(LhdAfikeJDan(50Uix1X1Hoq1jXR23dDTcehJXoGMe17Y7LgV91pF(b8Xyhatm2bOJXoqfJD2aSsHOqSjWzRyQ986mfqXCCGSyuCmXmCan(5aoQLbVzm0b2YJbTcehdDawPquOMUcd)bX3ambykYvDC5hFbvlum2dcuDs8QP7usAbIcXyhWupOaYYXVUKvxnZJb8OEG2JM)OfbykYvDC5hFHvQJcml7FicMXaSsHOqSjWCCq1cfd29gWD6god(5d8NfSGGBS4hqtI6D59sJh6avNeV(LhdAfiogJDafNTIP2Z3WzWpFali4gl(bEu8MXySCaPzrrnABO8vmVbCNw(Xxq1cfJ9GaUtl)4lSsDuGzz)drWmgqJFoSejrR4SvCm6mfylpg0k)4BaHVvxqX1wDzkV)CcWkfIcXMLt6mfqJFoe4Svm1EEDMcSLhdAB4m4NpW08)pldli4gl(b04NJarHmf4PWc(XyhqXCCS5DpXypCaMICvhVHZGF(atZ))Smcq3vTA5w)CcDaMICvhVPRWWd0E08hTiawZIIA0sGZwXu751X8gqAwuuJwcC2kMApVoM3aA8ZPHAVqhGOsROvD1k9LirbOduu(cir9oblfZBaT6HSJAMhJzqGrEr3rSZuan(50q5lcCXl0bkkF9LirbOPefdOXph4NPa(IJb9LirbkAvxTsbQUtjPfioMPav3PK0cefYuGIYxe4I3xIefGMsumWwEmOv(Xxq1cfJ9GaajIrvDvRAvhpMbdpiq1jXla)CeikeJDawPumUJTuAyL6Oa0bkkF1WzWpFGP5)Fwgdnk)hG5EORvGOqOdOXphbIJzkGg)CAgdDawPquilP8iMvD8awqWnw8dWuKR64Yp(gq4B1fuCTvxMY7pNavNeVa8ZrG4ym2bQojE10DkjTaXXySdSLhdALF8fwPokWSS)HiygdSLhdAfike6awcjwu9ntbyUh6Afiog6aynlkQrBdLVI5nG0SOOgTSCshJmTdG1SOOgTSCshJDaPyK5al)gq84BaHVvxqX1wDzkV)Cc8uy1mgZBan(5aoQLbVHAVmfGTst2lPVejkatGIYxYqXrzkGg)C(LhdA1zkWtHvd1EX8gG0JyUh6ABegkaOEAB1LSC8RlH9wDr6rm3dDTbyLcrHy3Uix1X1zkWJId)yEd4oT8JVbe(wDbfxB1LP8(ZjaPx9uEj5hFbvlum2dcG1SOOgTTlYvDCDmVbKMff1OTDrUQJRJ5nGfOoQ0Oyg8oaBBp4DySHDGhfVHAVyEZMa]] )

    storeDefault( [[Blood AOE]], 'displays', 20261213.1, [[dOJSgaGFkXbPslukEOcAIsjCrfAJKOpkLQrIIQtcvEjkKzkL0nrrzNu8tfzOOYsjHEkyQq5QOi2kkqgocRffOUgkuddIMTuTxX1r0GPKoSKfJKhJutgsDzvTzu1NHKrJsNMOZtPETuk3skr7cfGDt43kDmsAzqWZqrAAOGmDv2gkG2ou13PIXdHwhkOwVc8CsTCQ64KGBROoQblWSuayXGmG9epV(VHfXjxHogKbK0RGbV7CmQmoGMDDWjqlPRB960eWEINx)hJA0X0s1aZfIUK3gdYakq(KFlK(N(KRiGI4AN5ybksFXeH8cq0l73ha9ZxK9ZLR1aGCEOfRn9DrZWwSI(5lY(fyuuu9hDAcOa5t(OzuJonb8La1pK9PBlnb8FpWWrd2OIbUYJ6pLR4a5GpgvecuK(cNGFXSj(auK88b0SRJ7yOcuDc2cyxho8CXOgqkqlPRB9UcA21hqrCTZCSaT45lY(LMaAIV3v2ln7WTV(GfWhJAGkg1auXOgavmQ5cuDNYwZHNlnbqCINx)NlPVIbzan764sEBOcaepTS6Yb1jxrmiWyKbSN451)5s6RyqgOi9fMnXhGIKNpGMDD4WpMMaTrPCfhih8XOIqaf)(x6pgeqIadufbvMYaudCLh1FkxXbND)dmXeSwXzgdq4LZL3gh9ka5Gpggcza6DMQoo8CHkavxoyq791XT3dvafiFY3TlrjMFXfGoavxoyq791jub0YzI(7ongdcbeKZ4OxHog1aAIV3v2lnBOcOzxNHfXjxHoubMLcxYBJbzaeN451)nSio5k0XGmaHxoxEBLR4a5GpgvecOzxhWrE0SUJHkGcKs62yqsnC29pavGR8O(t5kUaCywScLqBXQP8(1jGcKp5JEyrCYvOttG2OuUIdo7(hyIjyTIZmgGENPQJd)yOcOzxhalnbuG8jF04Oxbih8XWqidqxeNCfkxXbND)dmXeSwXzgduK(IzsXNMav3PS1C4httaeJPLQmLXbql1e9YgZM4dqhqZUoGJ8OzDjVnnbWl1skzxE2y2eFaQavNGTgUZu1XHFmg1avNGTgUZu1XHNlg1aioXZR)dNaTKUU1RJbzan76WHNlnbSJPLiWuKbSN451)HtGwsx361XGmaIt886)yuJog1ae(NENPQZLR1aGCEOfRn9DrZWwSs4F6DMQUax5r9NRGMD9bAMWWMyMI4AN5ybOlItUcLR4cWHzXkucTfRMY7xNavNGTWkpQ)4WpgJAGI0xaX374ArmiduDc2cyxho8JXOgWxcupMnXhOOKD5zhGUio5kCf0SRpqZeg2eZc0gLRGMD9bWM4uex7mhlGMDDWkpQ)0PjWCHiGfJAGQtWwUDNYwZHFmg1aZfIUJXGmGMDDy0BtjfOLcu60eywkChJHPbuG8jF04eOL01TEDAc0gLYvCb4WSyfkH2Ivt59Rta6I4KRWTlrjcmC0GnQyaj9kaIIwkqfdJdWVIlahMfRqj0wSAkVFDcuK(YvqZU(antyytmR1rLybUYJ6po8CHkq1jyl3UtzR5WZfJAafiFYhTYvCGCWhJkcbUYJ6po8JHkGMDDCj9fob)gQa0fXjxHYvCGCWhJkcbqCINx)hw5r9NogKbSN451)HvEu)PJbzGQtWwyLh1FC45IrnGPM)an9DrBXQ70yUe]] )

    storeDefault( [[SimC Blood: precombat]], 'actionLists', 20261213.1, [[b4vmErLxtf0y0L2BUnNxu5LtX4fvEnvsUrwAJfgDVjNxt52BUvMxtfKyPXwA0LNxtb3B0L2BU51usvgBLf2CL5LtYatm4edmEnLuLn3B1j3yLnNxu5fDEnvtVrMvHjNtH1wzEnLxtneALn2An9MDL1wzUrNxI51un9gzofwBL51uEnvrUfMySvgzEjKxt5uyTvMxtb1B0L2BU5fDErNxt5uyTvMxtnvATnKFGjeBV9gz64hyWjxzJ9wBIfgDEn1uWv2yPfgBPPxy0L2BU5LtYudmEnLuLXwzHnxzE5KmWiJnXitmZ4smEnfrLzwy1XgDEjKx05Lx]] )

    storeDefault( [[SimC Blood: default]], 'actionLists', 20261213.1, [[d8ZUhaGFs1VL6GcQfsGhskMiHOUiIYgjK4WsMpjIoPQs7sr8zsuZerL6MK0ov48Ksdfrvz0QswkI8uOPQkUkHaBvvLVIOknovP2UQIRRethPNRulNO9s9xc6qiQyrecTyeESitgLnriOnRQQrHOkofIQQtJQJPOETGmBHUTO2TkdtjnCsyzeQNriLPPirxJqsBJeHVrivFxrQZHOswhjsRxrsxgCpcr2NIegSa7z)ymCIY7B7hpM9JXVhJNkAlnE9bgdtWJCQwJz(Xe(xcWubJKGiuBWdXRZVNxnsc29ImbB)yQr1M9RKJkdgnQ5fKcP2FGmCutyuTzJkdgns2verGzbghvgmQYpMEGOibyQGPEi2pg)EmEQOT041hymmbpYPAnwYuDGqAlLWrnIjjxb1OC54jHk6Pb5eg8NN4u9GPqpq8QrsqeQn4H4153ZRgjb7ErMGTFm1OAZ(vYrLbJg18csHu7pqgoQjmQ2SrLbJgj7kIiWSaJJkdgdlt1b6bpTuch1upen)y87X4PI2sJxFGXWe8iNQ1irSBMW)lsTgjbrO2GhIxNFpVAKeS7fzc2(XuJQn7xjhvgmAuZlifsT)az4OMWOAZgvgmAKSRiIaZcmoQmyuqSBMEGOSi1AQhtPFm(9y8urBPXRpWyycEKt1AKaKBqgIFkBetsUcQrIL))NWQlXpLfkxoq40qPOVjlkmscIqTbpeVo)EE1ijy3lYeS9JPgvB2VsoQmy0OMxqkKA)bYWrnHr1MnQmy0izxrebMfyCuzWOaqUbzi(PSPEiQ(X43JXtfTLgV(aJHj4rovRXLniKtH82ijic1g8q86875vJKGDVitW2pMAuTz)k5OYGrJAEbPqQ9hidh1egvB2OYGrJKDfreywGXrLbJIGnOh8Lc5TPEOe(X43JXtfTLgV(aJHj4rovRrfnL3Nrmj5kOgjw()FcRUe)uwOC5aHtdLI(MSOWijic1g8q86875vJKGDVitW2pMAuTz)k5OYGrJAEbPqQ9hidh1egvB2OYGrJKDfreywGXrLbJKVMY7ZupeD)y87X4PI2sJxFGXWe8iNQ1iRUe)uwOC5aHtdLI(mIjjxb1i5rpGC0dOveo6eIy3mMKFHa5e4kIiW0dusLupGC0dsDhz903eIy3mMKFHa5ejumT6bKF9arOEa5OhK6oY6PVjmOOVewhtidsL2jsOyAnscIqTbpeVo)EE1ijy3lYeS9JPgvB2VsoQmy0OMxqkKA)bYWrnHr1MnQmy0izxrebMfyCuzWOixxIFkRhqA5a9aYluk6ZupE7hJFpgpv0wA86dmgMGh5uTg)uzfCjpjKi2nZijic1g8q86875vJKGDVitW2pMAuTz)k5OYGrJAEbPqQ9hidh1egvB2OYGrJKDfreywGXrLbJ)QScUKN0dee7MzQhKl)y87X4PI2sJxFGXWe8iNQ1iTZeBAFGrmj5kOgjw()FcrFGW9loezt20kfspykej9ar3ijic1g8q86875vJKGDVitW2pMAuTz)k5OYGrJAEbPqQ9hidh1egvB2OYGrJKDfreywGXrLbJpDMyt7dm1J5v)y87X4PI2sJxFGXWe8iNQ1yQIrHvIY7tyKVPgjbrO2GhIxNFpVAKeS7fzc2(XuJQn7xjhvgmI8Sg9abXUzkvpytRJvsMXWsL3gVkdIKiI8Sg9abXUzkvpytRJvsMiAuZlifsT)az4OMWOAZgvgmI8Sg9abXUzkvpytRJvsMrYUIicmlW4OYGrnvmQheor59PhqU5BQPMACuzWiYZA0dee7MPu9ag8VwIuJOciXRiFQfL3NhIf1vJKGiuBWdXRIvIzXZI2KzJIm8VwIulWuBa]] )

    storeDefault( [[SimC Blood: standard]], 'actionLists', 20261213.1, [[dWJwmaGFQ6GayHsOhIKAIaKlsOmsaQCscv)wvFMIQ7HKOBkr7ufJwP60eDEfXsjONIAQivhsrsBLq67ueBhP01PW0b9Cfwoj7ssTxXFvudMkhwQfRspMstMuBIqyZkLrPivNsrkRcGshtsEnbMnq3wj7gXWqIHdOLjbpdjPPbqvxJq02uKW3aOOXHuCofjQ1PirwpafMhfL5trAFijCzOtvOhgalu(KrONtvOhwCIwAB4RctEcggGReucNewJnCFEavsbyy2QKaHHvgePDg4BcQQ14M0kHENzExfLWcrqShyofOurtfLWcXXBOS4i0dmC5RfTvNEHHdt9oAfu(0IlKaZnC5Rp9cdhwmsFbrDkg(0lmmGWgU7DmujfGbMtHqpS4eT02WxfM8emmaxjOeojSgB4(Ct0ZA02tcZwLeimmSbrcSw1aL6znA)fWFiHYNuJK(cIAVteE3u9URX2wTUjwjX8zLbbNnbBGpP2ayyHii2dmNcuQOPIsyH44nuwCe6bgU81I2QtVWWHPEhTckFAXfsG5gU81NEHHdlgPVGOofdF6fggqyd39oaiAVdqOTNeyoun0dlorlTn8vHjpbddWvckHtcFb)xRvsIaufMTkjqy4P6DxJTTADtSsI5ZkdcoBc2aFsTbWWcrqShyofOurtfLWcXXBOS4i0dmC5RfTvNEHHdt9oAfu(0IlKaZnC5Rp9cdhwmsFbrDkg(0lmCrW)1ALKiavbMdGp0dlorlTn8vHjpbddWvckHtcVAL6nrHeDy2QKaHHVgBB13NGZJDjcQRv4QLKH3zgv6DMB1EhG17kewicI9aZPaLkAQOewioEdLfhHEGHlFTOT60lmCyQ3rRGYNwCHeyUHlF9Pxy4WIr6liQtXWNEHHlBL6nrHeDG5iYqpS4eT02WxfM8emmaxjOeoj8f8F989LGHzRsceg2U3kZXX8MQTq5tAqVJkOsVRQMgVteE31yBREVX1pG9qoQhW2kW7mZ7eP3jcVB6E31yBREVX1pG9qoQhW2kW7mZ7OQ3zQPE3u9URX2wTUjwjX8zLbbNnbBGpP2aO3nTWcrqShyofOurtfLWcXXBOS4i0dmC5RfTvNEHHdt9oAfu(0IlKaZnC5Rp9cdhwmsFbrDkg(0lmCrW)1ExXxcgyotrOhwCIwAB4RctEcggGReucNeE1k1BIcj6WSvjbcdpDV7ASTvFFcop2LiOUEaBRaVZmVtKENi8oydIey9pggTAsns6liQ9UP5DMAQ3Dn22QVpbNh7seuxRWvljdVZmVZCR27aSEhvdlebXEG5uGsfnvuclehVHYIJqpWWLVw0wD6fgom17Ovq5tlUqcm3WLV(0lmCyXi9fe1Py4tVWWLTs9MOqIoWCamd9WIt0sBdFvyYtWWaCLGs4KW3NGd4RwHzRscegwzqK2zGVjOQ2AOuib6Dubv6DvuO4DIW7AlusloJeCjXH3rfuP3r1WcrqShyofOurtfLWcXXBOS4i0dmC5RfTvNEHHdt9oAfu(0IlKaZnC5Rp9cdhwmsFbrDkg(0lmCXNGd4RwbMdnHEyXjAPTHVkm5jyyaUsqjCsyn2W95bujfGHzRsceg(ASTvFb)xpp2LiOU2aO3zQPE309oLbrANb(MGQAnUjTsO3zM3vjsVteE309oLbrANb(MGQAnUjTsO3zM3vqKENPM6Dt17UgBB16MyLeZNvgeC2eSb(KAdGE308UPfwicI9aZPaLkAQOewioEdLfhHEGHlFTOT60lmCyQ3rRGYNwCHeyUHlF9Pxy4WIr6liQtXWNEHHbe2WDVJHkPamWCMYHEyXjAPTHVkm5jyyaUsqjCsy7tgglGq5tclebXEG5uGsfnvuclehVHYIJqpWWLVw0wD6fgom17Ovq5tlUqcm3WLV(0lmCyXi9fe1Py4tVWWu)KHXciu(KaZPIsOhwCIwAB4RctEcggGReucNeEhBfCEavsbyy2QKaHHVgBB16MyLeZNvgeC2eSb(KAdGHfIGypWCkqPIMkkHfIJ3qzXrOhy4YxlARo9cdhM6D0kO8PfxibMB4YxF6fgoSyK(cI6um8Pxyyah2kO3XqLuagyovvHEyXjAPTHVkm5jyyaUsqjCsyn2W95MON1OTNeMTkjqy4RX2wTvjxJNmpSVHYCS2ayyHii2dmNcuQOPIsyH44nuwCe6bgU81I2QtVWWHPEhTckFAXfsG5gU81NEHHdlgPVGOofdF6fggqyd39oaiAVdqOTNeyovfc9WIt0sBdFvyYtWWaCLGs4KWxW)1Z3xcgMTkjqy4RX2w9EJRFa7HCupGTvG3zM3jsVteE309URX2w9EJRFa7HCupGTvG3zM3rvVZut9UP6DxJTTADtSsI5ZkdcoBc2aFsTbqVBAHfIGypWCkqPIMkkHfIJ3qzXrOhy4YxlARo9cdhM6D0kO8PfxibMB4YxF6fgoSyK(cI6um8Pxy4IG)R9UIVemWCQOAOhwCIwAB4RctEcggGReucNewJnCFUj6znA7jHfIGypWCkqPIMkkHfIJ3qzXrOhy4YxlARo9cdhM6D0kO8PfxibMB4YxF6fgoSyK(cI6um8PxyyaHnC37aGO9oaH2EsG5ub4d9WIt0sBdFvyYtWWaCLGs4KW7yRGZdOskadZwLeimSYGGJAOCHZWFMQENzEN5wT3zQPE31yBR((eCESlrqD9a2wbEhv4DtryHii2dmNcuQOPIsyH44nuwCe6bgU81I2QtVWWHPEhTckFAXfsG5gU81NEHHdlgPVGOofdF6fggWHTc6DmujfGbgy4tVWWSCrT3ve8F9uY7gWMOBLomdeTYgucy0q5tYPGiPewicI9aZPaLctrvHkQwxfgq4wBactXataa]] )


end

