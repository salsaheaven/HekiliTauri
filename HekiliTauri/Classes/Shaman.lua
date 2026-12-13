-- Shaman.lua
-- October 2016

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
local addTalent = ns.addTalent
local addTrait = ns.addTrait
local addResource = ns.addResource
local addStance = ns.addStance

local registerCustomVariable = ns.registerCustomVariable
local registerInterrupt = ns.registerInterrupt

local removeResource = ns.removeResource

local setArtifact = ns.setArtifact
local setClass = ns.setClass
local setPotion = ns.setPotion
local setRole = ns.setRole
local setRegenModel = ns.setRegenModel
local setTalentLegendary = ns.setTalentLegendary

local RegisterEvent = ns.RegisterEvent
local RegisterUnitEvent = ns.RegisterUnitEvent
local storeDefault = ns.storeDefault


local PTR = ns.PTR or false


-- This table gets loaded only if there's a supported class/specialization.
if ( select(2, UnitClass('player')) == 'SHAMAN' ) then

    ns.initializeClassModule = function ()

        setClass( 'SHAMAN' )
        -- Hekili.LowImpact = true

        addResource( 'mana', SPELL_POWER_MANA )
        addResource( 'maelstrom', SPELL_POWER_MAELSTROM, true )

        -- Hackish to just leave this here, but...
        Hekili.DB.profile.clashes.windstrike = Hekili.DB.profile.clashes.windstrike or 0.25

        setRegenModel( {
            mainhand = {
                resource = 'maelstrom',

                spec = 'enhancement',
                setting = 'forecast_swings',

                last = function ()
                    local swing = state.swings.mainhand
                    local t = state.query_time

                    return swing + ( floor( ( t - swing ) / state.swings.mainhand_speed ) * state.swings.mainhand_speed )
                end,

                interval = 'mainhand_speed',

                value = function( x )
                    -- HekiliTauri: In 7.3.5 gibt Doom Winds keinen Extra-Mahlstrom (nur Windfury-Procs); Log-geprüft: 5 pro Schlag.
                    return 5
                end,
            },

            offhand = {
                resource = 'maelstrom',

                spec = 'enhancement',
                setting = 'forecast_swings',

                last = function ()
                    local swing = state.swings.offhand
                    local t = state.query_time

                    return swing + ( floor( ( t - swing ) / state.swings.offhand_speed ) * state.swings.offhand_speed )
                end,

                interval = 'offhand_speed',

                value = function( x )
                    -- HekiliTauri: In 7.3.5 gibt Doom Winds keinen Extra-Mahlstrom (nur Windfury-Procs); Log-geprüft: 5 pro Schlag.
                    return 5
                end,
            },

            fury_of_air = {
                resource = 'maelstrom',
                setting = 'forecast_fury',

                spec = 'enhancement',
                talent = 'fury_of_air',
                aura = 'fury_of_air',

                last = function ()
                    local app = state.buff.fury_of_air.applied
                    local t = state.query_time

                    return app + floor( t - app )
                end,

                stop = function( x )
                    return x < 3
                end,

                interval = 1,
                value = -3,
            },

        } )


        -- TODO:  Decide if modeling feral_spirit gain is worth it.

        addTalent( 'windsong', 201898 )
        addTalent( 'hot_hand', 201900 )
        addTalent( 'landslide', 197992 )

        addTalent( 'rainfall', 215864 )
        addTalent( 'feral_lunge', 196884 )
        addTalent( 'wind_rush_totem', 192077 )

        addTalent( 'lightning_surge_totem', 192058 )
        addTalent( 'earthgrab_totem', 51485 )
        addTalent( 'voodoo_totem', 196932 )

        addTalent( 'lightning_shield', 192106 )
        addTalent( 'ancestral_swiftness', 192087 )
        addTalent( 'hailstorm', 210853 )

        addTalent( 'tempest', 192234 )
        addTalent( 'overcharge', 210727 )
        addTalent( 'empowered_stormlash', 210731 )

        addTalent( 'crashing_storm', 192246 )
        addTalent( 'fury_of_air', 197211 )
        addTalent( 'sundering', 197214 )

        addTalent( 'ascendance', 114051 )
        addTalent( 'boulderfist', 246035 )
        addTalent( 'earthen_spike', 188089 )


        addTalent( 'path_of_flame', 201909 )
        addTalent( 'earthen_rage', 170374 )
        addTalent( 'totem_mastery', 210643 )

        addTalent( 'gust_of_wind', 192063 )
        addTalent( 'ancestral_swiftness', 108281 )

        addTalent( 'elemental_blast', 117014 )
        addTalent( 'echo_of_the_elements', 108283 )

        addTalent( 'elemental_fusion', 192235 )
        addTalent( 'primal_elementalist', 117013 )
        addTalent( 'icefury', 210714 )

        addTalent( 'elemental_mastery', 16166 )
        addTalent( 'storm_elemental', 192249 )
        addTalent( 'aftershock', 210707 )

        addTalent( 'lightning_rod', 210689 )
        addTalent( 'liquid_magma_totem', 192222 )


        -- Traits
        -- Enhancement
        addTrait( "alpha_wolf", 198434 )
        addTrait( "concordance_of_the_legionfall", 239042 )
        addTrait( "crashing_hammer", 238070 )
        addTrait( "doom_vortex", 199107 )
        addTrait( "doom_winds", 204945 )
        addTrait( "doom_wolves", 198505 )
        addTrait( "earthshattering_blows", 214932 )
        addTrait( "elemental_healing", 198248 )
        addTrait( "forged_in_lava", 198236 )
        addTrait( "gathering_of_the_maelstrom", 198349 )
        addTrait( "gathering_storms", 198299 )
        addTrait( "hammer_of_storms", 198228 )
        addTrait( "lashing_flames", 238142 )
        addTrait( "might_of_the_earthen_ring", 241203 )
        addTrait( "raging_storms", 198361 )
        addTrait( "spirit_of_the_maelstrom", 198238 )
        addTrait( "spiritual_healing", 198296 )
        addTrait( "stormflurry", 198367 )
        addTrait( "unleash_doom", 198736 )
        addTrait( "weapons_of_the_elements", 215381 )
        addTrait( "wind_strikes", 198292 )
        addTrait( "wind_surge", 198247 )
        addTrait( "winds_of_change", 238106 )

        -- Elemental
        addTrait( "call_the_thunder", 191493 )
        addTrait( "concordance_of_the_legionfall", 239042 )
        addTrait( "earthen_attunement", 191598 )
        addTrait( "electric_discharge", 191577 )
        addTrait( "elemental_destabilization", 238069 )
        addTrait( "elementalist", 191512 )
        addTrait( "firestorm", 191740 )
        addTrait( "fury_of_the_storms", 191717 )
        addTrait( "lava_imbued", 191504 )
        addTrait( "master_of_the_elements", 191647 )
        addTrait( "molten_blast", 191572 )
        addTrait( "power_of_the_earthen_ring", 241202 )
        addTrait( "power_of_the_maelstrom", 191861 )
        addTrait( "protection_of_the_elements", 191569 )
        addTrait( "seismic_storm", 238141 )
        addTrait( "shamanistic_healing", 191582 )
        addTrait( "static_overload", 191602 )
        addTrait( "stormkeeper", 205495 )
        addTrait( "stormkeepers_power", 214931 )
        addTrait( "surge_of_power", 215414 )
        addTrait( "swelling_maelstrom", 238105 )
        addTrait( "the_ground_trembles", 191499 )
        addTrait( "volcanic_inferno", 192630 )


        -- Player Buffs.
        addAura( 'ascendance', 114051, 'duration', 15 )
        addAura( 'astral_shift', 108271, 'duration', 8 )
        addAura( 'boulderfist', 218825, 'duration', 10 )
        addAura( 'crash_lightning', 187878, 'duration', 10 )
        addAura( 'crashing_lightning', 242286, 'duration', 16, 'max_stack', 15 )
        addAura( 'doom_winds', 204945, 'duration', 6 )
        addAura( 'earthen_spike', 188089, 'duration', 10 )
        addAura( 'flametongue', 194084, 'duration', 16 )
        addAura( 'frostbrand', 196834, 'duration', 16 )
        addAura( 'fury_of_air', 197211 )
        addAura( 'hot_hand', 215785, 'duration', 15 )
        addAura( 'landslide', 202004, 'duration', 10 )
        addAura( 'lashing_flames', 240842, 'duration', 10, 'max_stack', 99 )
        addAura( 'lightning_crash', 242284, 'duration', 16 )
        addAura( 'lightning_shield', 192109, 'duration', 3600 )
        addAura( 'rainfall', 215864 )
        addAura( 'stormbringer', 201846, 'max_stack', 1 )
        addAura( 'windsong', 201898 )

        addAura( 'ancestral_guidance', 108281 )
        addAura( 'echoes_of_the_great_sundering', 208723, 'duration', 10 )
        addAura( 'elemental_blast_critical_strike', 118522, 'duration', 10 )
        addAura( 'elemental_blast_haste', 118522, 'duration', 10 )
        addAura( 'elemental_blast_mastery', 173184, 'duration', 10 )
        addAura( 'elemental_focus', 16164, 'duration', 30, 'max_stack', 2 )
        addAura( 'elemental_mastery', 16166, 'duration', 20 )
        addAura( 'emalons_charged_core', 208742, 'duration', 10 )
        addAura( 'ember_totem', 210658, 'duration', 120 )
        addAura( 'fire_of_the_twisting_nether', 207995, 'duration', 8 )
        addAura( 'chill_of_the_twisting_nether', 207998, 'duration', 8 )
        addAura( 'shock_of_the_twisting_nether', 207999, 'duration', 8 )
        addAura( 'flame_shock', 188389, 'duration', 30 )
        addAura( 'frost_shock', 196840, 'duration', 5 )
        addAura( 'icefury', 210714, 'duration', 15, 'max_stack', 4 )
        addAura( 'lava_surge', 77762, 'duration', 10 )
        addAura( 'lightning_rod', 197209, 'duration', 10 )
        addAura( 'power_of_the_maelstrom', 191877, 'duration', 20, 'max_stack', 3 )
        addAura( 'resonance_totem', 202192, 'duration', 120 )
        addAura( 'static_overload', 191634, 'duration', 15 )
        addAura( 'storm_tempests', 214265, 'duration', 15 )
        addAura( 'storm_totem', 210652, 'duration', 120 )
        addAura( 'stormkeeper', 205495, 'duration', 15, 'max_stack', 3 )
        addAura( 'tailwind_totem', 210659, 'duration', 120 )
        addAura( 'thunderstorm', 51490, 'duration', 5 )


        class.auras[ 114050 ] = class.auras[ 114051 ]
        modifyAura( 'ascendance', 'id', function( x )
            if spec.elemental then return 114050 end
            return x
        end )


        -- Fake Buffs.
        registerCustomVariable( 'last_feral_spirit', 0 )
        registerCustomVariable( 'last_crash_lightning', 0 )
        registerCustomVariable( 'last_rainfall', 0 )
        registerCustomVariable( 'last_ascendance', 0 )
        registerCustomVariable( 'last_totem_mastery', 0 )

        RegisterUnitEvent( "UNIT_SPELLCAST_SUCCEEDED", function( _, unit, spell, _, _, spellID )

            if unit ~= 'player' then return end

            if spell == class.abilities[ 'feral_spirit' ].name then
                state.last_feral_spirit = GetTime()
            
            elseif spell == class.abilities[ 'crash_lightning' ].name then
                state.last_crash_lightning = GetTime()

            elseif spell == class.abilities.earthen_spike.name then
                Hekili.DB.profile[ 'Toggle State: save_earthen_spike' ] = false

            elseif spell == class.abilities[ 'rainfall' ].name then
                state.last_rainfall = GetTime()

            elseif spell == class.abilities[ 'ascendance' ].name then
                state.last_ascendance = GetTime()

            elseif spell == class.abilities[ 'totem_mastery' ].name then
                state.last_totem_mastery = GetTime()

            end

        end )

        addAura( 'feral_spirit', -100, 'name', 'Feral Spirit', 'duration', 15, 'feign', function ()
            local up = last_feral_spirit + duration > query_time
            buff.feral_spirit.name = 'Feral Spirit'
            buff.feral_spirit.count = up and 1 or 0
            buff.feral_spirit.expires = up and last_feral_spirit + 15 or 0
            buff.feral_spirit.applied = up and last_feral_spirit or 0
            buff.feral_spirit.caster = 'player'
        end )

        addAura( 'alpha_wolf', -101, 'name', 'Alpha Wolf', 'duration', 8, 'feign', function ()
            local time_since_cl = now + offset - last_crash_lightning        
            local up = buff.feral_spirit.up and last_crash_lightning > buff.feral_spirit.applied
            buff.alpha_wolf.name = 'Alpha Wolf'
            buff.alpha_wolf.count = up and 1 or 0
            buff.alpha_wolf.expires = up and last_crash_lightning + 8 or 0
            buff.alpha_wolf.applied = up and last_crash_lightning or 0
            buff.alpha_wolf.caster = 'player'
        end )


        addAura( 'totem_mastery', -102, 'name', 'Totem Mastery', 'duration', 120, 'feign', function ()
            local totem_expires = 0
            local totem_remains = 0

            for i = 1, 5 do
                local _, totem_name, cast_time = GetTotemInfo( i )

                if totem_name == class.abilities.totem_mastery.name then
                    totem_expires = cast_time + 120
                    totem_remains = totem_expires - now
                end
            end

            local in_range = buff.resonance_totem.up or totem_remains > 118

            if totem_expires > 0 and in_range then
                buff.totem_mastery.name = class.abilities.totem_mastery.name
                buff.totem_mastery.count = 4
                buff.totem_mastery.expires = totem_expires
                buff.totem_mastery.applied = totem_expires - 120
                buff.totem_mastery.caster = 'player'

                applyBuff( "resonance_totem", totem_remains )
                applyBuff( "storm_totem", totem_remains )
                applyBuff( "ember_totem", totem_remains )
                applyBuff( "tailwind_totem", totem_remains )
                return
            end

            buff.totem_mastery.name = class.abilities.totem_mastery.name
            buff.totem_mastery.count = 0
            buff.totem_mastery.expires = 0
            buff.totem_mastery.applied = 0
            buff.totem_mastery.caster = 'nobody'
        end )


        state.feral_spirit = setmetatable( {}, {
            __index = function( t, k )
                if k == 'cast_time' then
                    t.cast_time = state.last_feral_spirit and state.last_feral_spirit or 0
                    return t[k]
                elseif k == 'active' then
                    return state.query_time < t.cast_time + 15 or false
                elseif k == 'remains' then
                    return max( 0, t.cast_time + 15 - state.query_time )
                end

                return false
            end
        } )


        state.twisting_nether = setmetatable( {}, {
            __index = function( t, k )
                if k == 'count' then
                    return ( state.buff.fire_of_the_twisting_nether.up and 1 or 0 ) + ( state.buff.chill_of_the_twisting_nether.up and 1 or 0 ) + ( state.buff.shock_of_the_twisting_nether.up and 1 or 0 )
                end

                return 0
            end
        } )


        addHook( 'reset_precast', function( x )
            if state.spec.enhancement then
                state.feral_spirit.cast_time = nil 
            end

            -- HekiliTauri 0.3.7: Swelling Maelstrom (+25 max Maelstrom) is taken from the real maximum, not from the artifact
            -- data (LibArtifactData can be stale on Tauri). The SimC lines switch their thresholds on this trait
            -- (117/111 with it, 92/86 without); with a wrong value Earth Shock waits for Maelstrom you can never reach.
            if state.spec.elemental then
                local mx = UnitPowerMax( 'player', class.resources.maelstrom )
                if mx and mx > 0 then
                    state.artifact.swelling_maelstrom.rank = mx > 100 and 1 or 0
                end
            end

            if state.spec.elemental and state.talent.totem_mastery.enabled then
                local totem_expires = 0
                local totem_remains = 0

                for i = 1, 5 do
                    local _, totem_name, cast_time = GetTotemInfo( i )

                    if totem_name == class.abilities.totem_mastery.name then
                        totem_expires = cast_time + 120
                        totem_remains = totem_expires - state.now
                    end
                end

                local in_range = state.buff.resonance_totem.up or totem_remains > 118

                if totem_expires > 0 and in_range then
                    state.buff.totem_mastery.name = class.abilities.totem_mastery.name
                    state.buff.totem_mastery.count = 4
                    state.buff.totem_mastery.expires = totem_expires
                    state.buff.totem_mastery.applied = totem_expires - 120
                    state.buff.totem_mastery.caster = 'player'

                    state.applyBuff( "resonance_totem", totem_remains )
                    state.applyBuff( "storm_totem", totem_remains )
                    state.applyBuff( "ember_totem", totem_remains )
                    state.applyBuff( "tailwind_totem", totem_remains )
                    return
                else
                    state.buff.totem_mastery.name = class.abilities.totem_mastery.name
                    state.buff.totem_mastery.count = 0
                    state.buff.totem_mastery.expires = 0
                    state.buff.totem_mastery.applied = 0
                    state.buff.totem_mastery.caster = 'nobody'
                end
            end

        end )


        -- Pick an instant cast ability for checking the GCD.
        -- setGCD( 'global_cooldown' )

        -- Gear Sets
        addGearSet( 'tier21', 152169, 152171, 152167, 152166, 152168, 152170 )
            addAura( 'force_of_the_mountain', 254308, "duration", 10 )
            addAura( 'earthen_strength', 252141, "duration", 15 )
            addAura( 'exposed_elements', 252151, 'duration', 4.5 )

        addGearSet( 'tier20', 147175, 147176, 147177, 147178, 147179, 147180 )
        addGearSet( 'tier19', 138341, 138343, 138345, 138346, 138348, 138372 )
        addGearSet( 'class', 139698, 139699, 139700, 139701, 139702, 139703, 139704, 139705 )
        
        addGearSet( 'doomhammer', 128819 )
        setArtifact( 'doomhammer' )
        addGearSet( 'fist_of_raden', 128935 )
        setArtifact( 'fist_of_raden' )

        addGearSet( 'akainus_absolute_justice', 137084 )
        addGearSet( 'alakirs_acrimony', 137102 )
        addGearSet( 'the_deceivers_blood_pact', 137035 ) 
        addGearSet( 'echoes_of_the_great_sundering', 137074 )
        addGearSet( 'emalons_charged_core', 137616 )
        addGearSet( 'eye_of_the_twisting_nether', 137050 )
        addGearSet( 'pristine_protoscale_girdle', 137083 )
        addGearSet( 'prydaz_xavarics_magnum_opus', 132444 )
        addGearSet( 'smoldering_heart', 151819 )
        addGearSet( 'soul_of_the_farseer', 151647 )
        addGearSet( 'spiritual_journey', 138117 )
        addGearSet( 'storm_tempests', 137103 )
        addGearSet( 'uncertain_reminder', 143732 )

        setTalentLegendary( 'soul_of_the_farseer', 'enhancement',   'tempest' )
        setTalentLegendary( 'soul_of_the_farseer', 'elemental',     'echo_of_the_elements' )
        setTalentLegendary( 'soul_of_the_farseer', 'restoration',   'echo_of_the_elements' )


        addHook( 'specializationChanged', function ()
            setPotion( 'prolonged_power' )
            setRole( 'attack' )
            state.ranged = state.spec.elemental
        end )

        addHook( 'spend', function( amt, resource )
            if amt > 0 and resource == 'maelstrom' and state.spec.elemental and state.talent.aftershock.enabled then
                state.gain( amt * 0.3, 'maelstrom' )
            end
        end )


        -- HekiliTauri 0.3.3: Stormkeeper charges and Icefury Frost Shocks are instant and expire. Both together can need up to
        -- seven GCDs, and the SimC conditions only look at one buff at a time and leave no room for reaction time. Plan both
        -- like a deadline schedule (earliest expiration first): slack = remains - (all instant casts due until then) x (GCD +
        -- reaction time). As soon as the smallest slack is shorter than one normal cast (2 s x haste + reaction time), the
        -- buff that expires first is spent now.
        local function eleDump()
            local b = state.buff
            local sk, ic = b.stormkeeper, b.icefury
            local skUp, icUp = sk.up and sk.stack > 0, state.talent.icefury.enabled and ic.up and ic.stack > 0
            if not skUp and not icUp then return nil end

            local margin = state.settings.ele_reaction_time or 0.25
            local per = state.gcd + margin
            local items = {}
            if skUp then items[ #items + 1 ] = { "stormkeeper", sk.remains, sk.stack } end
            if icUp then items[ #items + 1 ] = { "icefury", ic.remains, ic.stack } end
            if #items == 2 and items[2][2] < items[1][2] then items[1], items[2] = items[2], items[1] end

            local cum, minSlack = 0, 3600
            for _, it in ipairs( items ) do
                cum = cum + it[3] * per
                minSlack = min( minSlack, it[2] - cum )
            end

            if minSlack < 2 * state.spell_haste + margin then return items[1][1] end
            return nil
        end

        ns.addMetaFunction( 'state', 'ele_sk_dump', function () return eleDump() == "stormkeeper" end )
        ns.addMetaFunction( 'state', 'ele_if_dump', function () return eleDump() == "icefury" end )

        ns.addSetting( 'ele_reaction_time', 0.25, {
            name = "Elemental: Reaction Time per Cast (Stormkeeper/Icefury)",
            type = "range",
            desc = "Time in seconds that you lose per cast through latency and reaction. The addon plans this much extra per GCD so that Stormkeeper charges and Icefury Frost Shocks are spent before they expire. Raise it if charges still expire, lower it if they are spent too early.",
            min = 0,
            max = 1,
            step = 0.05,
            width = "full"
        } )

        ns.addMetaFunction( 'state', 'gambling', function ()
            return spec.elemental and equipped.smoldering_heart
        end )

        ns.addSetting( 'save_for_aoe', false, {
            name = "Elemental: Save Stormkeeper, Liquid Magma Totem for AOE",
            type = "toggle",
            desc = "If |cFF00FF00true|r, the addon will not recommend Stormkeeper or Liquid Magma Totem unless there are 3 or more targets available.\n\n" ..
                "This may be useful on some fights, but would be a DPS loss overall if left on all the time.",
            width = "full"
        } )

        ns.addSetting( 'optimistic_overload', false, {
            name = "Elemental: Optimistic Overload Prediction",
            type = "toggle",
            desc = "If |cFF00FF00true|r, when your Mastery value is greater than 50%, the addon will anticipate that your cast will Overload and adjust recommendations accordingly.\n\n" ..
                "Otherwise, the addon is conservative and does not try to predict Overload Maelstrom generation at all.",
            width = "full",
        } )

        ns.addMetaFunction( 'state', 'rebuff_window', function()
            return gcd + ( settings.safety_window or 0 )
        end )

        ns.addSetting( 'allow_dw_desync', true, {
            name = "Enhancement: Allow Doom Winds to Desynchronize from Ascendance",
            type = "toggle",
            desc = "If |cFFFF0000false|r, the addon will not be able to recommend Doom Winds when cooldowns (|cFFFFD100toggle.cooldowns|r) are disabled and Ascendance is not on cooldown (if you've talented for Ascendance).\n\n" ..
                "When |cFF00FF00true|r, the addon will be able to recommend Doom Winds even if Ascendance is not on cooldown, such as when fighting trash and saving Ascendance for a boss fight.",
            width = "full",
        } )

        ns.addToggle( 'hold_t20_stacks', false, 'Save Tier 20 Stacks', "(Enhancement)  If checked, the addon will |cFFFF0000STOP|r recommending Crash Lightning when you have the specified number of Crashing Lightning stacks (or more).  " ..
            "This only applies when you have the tier 20 four-piece set bonus.  This may help to save stacks for a big burst of AOE instead of refreshing the tier 20 two-piece bonus." )


        ns.addToggle( 'save_earthen_spike', false, "Save Earthen Spike", "(Enhancement)  If checked, the addon will |cFFFF0000STOP|r recommending Earthen Spike until you cast the ability yourself.  " ..
            "This may be useful if you know you are fighting short-lived adds and you will want to use Earthen Spike on another target soon." )



        ns.addSetting( 'forecast_fury', true, {
            name = 'Enhancement: Predict Fury of Air MP',
            type = 'toggle',
            desc = "If checked, the addon will predict Maelstrom expenditure (3 per second) from Fury of Air and factor this in to future recommendations.  This is generally reliable and conservative, as " ..
                "Fury of Air ticks are rather consistent.  However, if Fury of Air does not tick when predicted, the addon may give recommendations assuming you have less Maelstrom than you actually do.  " ..
                "The default value is |cFFFFD100true|r.",
            width = 'full'
        } )

        ns.addSetting( 'forecast_swings', true, {
            name = 'Enhancement: Predict Melee MP',
            type = 'toggle',
            desc = "If checked, the addon will predict when your next melee swings will land, generating 5 Maelstrom (or 15 if Doom Winds is active).  This is generally reliable and conservative, but " ..
                "can result in occasional recommendations that are overly optimistic about your Maelstrom income.  This can also be inaccurate if you are frequently outside of melee range of your " ..
                "target.  The default value is |cFFFFD100true|r.",
            width = "full"
        } )

        ns.addSetting( 't20_stack_threshold', 12, {
            name = 'Enhancement: Crashing Lightning Stack Threshold',
            type = 'range',
            desc = "If |cFFFFD100Save Crash Lightning Stacks|r is enabled, the addon will stop recommending Crash Lightning when you at least this number of Crashing Lightning Stacks.  " ..
                "This only applies when you have the tier 20 four-piece set bonus.",
            width = "full",
            min = 0,
            max = 15,
            step = 1
        } )


        addAbility( 'ancestral_guidance', {
            id = 108281,
            spend = 0,
            spend_type = 'mana',
            cast = 0,
            gcdType = 'off',
            talent = 'ancestral_guidance',
            passive = true,
            cooldown = 120
        } )

        addHandler( 'ancestral_guidance', function ()
            applyBuff( 'ancestral_guidance', 10 )
        end )


        addAbility( 'ascendance', {
            id = 114051,
            spend = 0,
            spend_type = 'mana',
            cast = 0,
            ready = function () return buff.ascendance.remains end,
            gcdType = 'off',
            talent = 'ascendance',
            cooldown = 180,
            passive = true,
            toggle = 'cooldowns',
            recheck = function () return buff.ascendance.remains end,
            usable = function () return buff.ascendance.down end,
        }, 114050 )

        modifyAbility( 'ascendance', 'id', function( x )
            if spec.elemental then return 114050 end
            return x
        end )

        class.abilities[ 114050 ] = class.abilities.ascendance -- Elemental.

        addHandler( 'ascendance', function ()
            applyBuff( 'ascendance', 15 )
            if spec.enhancement then setCooldown( 'stormstrike', 0 ); setCooldown( 'windstrike', 0 ) end
            if spec.elemental then gainCharges( 'lava_burst', class.abilities.lava_burst.charges ) end
        end )


        addAbility( 'astral_shift', {
            id = 108271,
            spend = 0,
            spend_type = 'mana',
            cast = 0,
            gcdType = 'off',
            cooldown = 90,
            passive = true,
        } )

        addHandler( 'astral_shift', function ()
            applyBuff( 'astral_shift', 8 )
        end )


        addAbility( 'bloodlust', {
            id = 2825,
            spend = 0.215,
            cast = 0,
            gcdType = 'off',
            cooldown = 300,
            toggle = 'cooldowns',
            passive = true,
        } )


        addAbility( 'chain_lightning', {
            id = 188443,
            spend = 0,
            spend_type = 'mana',
            cast = 2,
            gcdType = 'spell',
            cooldown = 0,
            nobuff = 'ascendance',
            texture = 136015,
            aura = 'lightning_rod',
            cycle = 'lightning_rod'
        } )

        modifyAbility( 'chain_lightning', 'cast', function( x )
            if buff.stormkeeper.up then return 0 end
            return x * haste
        end )

        modifyAbility( 'chain_lightning', 'cycle', function( x )
            if talent.lightning_rod.enabled then
                return 'lightning_rod'
            end
            return x
        end )

        addHandler( 'chain_lightning', function ()
            local overload = floor( ( buff.static_overload.up or ( settings.optimistic_overload and stat.mastery_value > 0.50 ) ) and ( 0.75 * max( 5, active_enemies ) * 6 ) or 0 )
            gain( 6 * max( 5, active_enemies ) + overload, 'maelstrom' )
            removeStack( 'stormkeeper', 1 )
            removeStack( 'elemental_focus' )
            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'shock_of_the_twisting_nether', 8 )
            end
        end )


        addAbility( 'crash_lightning', {
            id = 187874,
            spend = 20,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'spell',
            cooldown = 6,
            recheck = function () return buff.crash_lightning.remains end,
            usable = function ()
                if set_bonus.tier20_4pc == 1 and toggle.hold_t20_stacks and buff.crashing_lightning.stack >= settings.t20_stack_threshold and active_enemies == 1 then return false end
                return true
            end
        } )

        addHandler( 'crash_lightning', function ()
            if active_enemies >= 2 then
                applyBuff( 'crash_lightning', 10 )
            end

            removeBuff( 'crashing_lightning' )
            if set_bonus.tier20_2pc > 1 then
                applyBuff( 'lightning_crash' )
            end

            if equipped.emalons_charged_core and active_enemies >= 3 then
                applyBuff( 'emalons_charged_core', 10 )
            end

            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'shock_of_the_twisting_nether', 8 )
            end

            if feral_spirit.active and artifact.alpha_wolf.enabled then
                applyBuff( 'alpha_wolf', min( 8, buff.feral_spirit.remains ) )
            end
        end )

        modifyAbility( 'crash_lightning', 'cooldown', function( x )
            return x * haste
        end )


        addAbility( 'doom_winds', {
            id = 204945,
            spend = 0,
            spend_type = 'mana',
            cast = 0,
            gcdType = 'off',
            cooldown = 60,
            known = function() return equipped.doomhammer end,
            passive = true,
            recheck = function () return cooldown.stormstrike.remains, cooldown.ascendance.remains - 6 end,
            toggle = 'artifact'
        } )

        addHandler( 'doom_winds', function ()
            applyBuff( 'doom_winds', 6 )
        end )


        addAbility( 'earthen_spike', {
            id = 188089,
            spend = 30,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'spell',
            cooldown = 20,
            talent = 'earthen_spike',
            usable = function () return not toggle.save_earthen_spike end,
        } )

        addHandler( 'earthen_spike', function ()
            applyDebuff( 'target', 'earthen_spike', 10 )
            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'shock_of_the_twisting_nether', 8 )
            end
        end )


        addAbility( 'earth_elemental', {
            id = 198103,
            spend = 0,
            spend_type = 'mana',
            cast = 0,
            gcdType = 'spell',
            cooldown = 300,
            passive = true,
        } )

        addHandler( 'earth_elemental', function ()
            summonPet( 'earth_elemental', 60 )
        end )


        addAbility( 'earth_shock', {
            id = 8042,
            spend = 10,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'spell',
            cooldown = 0,
        } )

        modifyAbility( 'earth_shock', 'spend', function( x )
            return max( 10, min( 100 + ( artifact.swelling_maelstrom.enabled and 25 or 0 ), maelstrom.current ) ) -- * ( talent.aftershock.enabled and 0.7 or 1 )
        end )

        addHandler( 'earth_shock', function ()
            removeStack( 'elemental_focus' )
            removeBuff( "earthen_strength" )
            -- spend( min( maelstrom.current, 90 + ( artifact.swelling_maelstrom.enabled and 25 or 0 ) ), "maelstrom" )
            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'shock_of_the_twisting_nether', 8 )
            end
        end )


        addAbility( 'earthquake', {
            id = 61882,
            spend = 50,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'spell',
            cooldown = 0
        } )

        modifyAbility( 'earthquake', 'spend', function( x )
            if buff.echoes_of_the_great_sundering.up then return 0 end
            return x -- * ( talent.aftershock.enabled and 0.7 or 1 )
        end )

        addHandler( 'earthquake', function ()
            removeStack( 'elemental_focus' )
            removeBuff( 'echoes_of_the_great_sundering' )
            removeBuff( "earthen_strength" )
            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'shock_of_the_twisting_nether', 8 )
            end
        end )


        addAbility( 'elemental_mastery', {
            id = 16166,
            spend = 0,
            spend_type = 'mana',
            cast = 0,
            gcdType = 'off',
            cooldown = 120,
            talent = 'elemental_mastery',
            toggle = 'cooldowns',
            passive = true,
        } )

        addHandler( 'elemental_mastery', function ()
            applyBuff( 'elemental_mastery', 20 )
            stat.spell_haste = stat.spell_haste + 0.20 -- LegionFix: Giving more than 0.20, actually.
        end )


        addAbility( 'elemental_blast', {
            id = 117014,
            spend = 0,
            spend_type = 'mana',
            cast = 2,
            gcdType = 'spell',
            cooldown = 12,
            talent = 'elemental_blast'
        } )

        modifyAbility( 'elemental_blast', 'cast', function( x )
            return x * haste
        end )

        addHandler( 'elemental_blast', function ()
            removeStack( 'elemental_focus' )
            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'fire_of_the_twisting_nether', 8 )
                applyBuff( 'chill_of_the_twisting_nether', 8 )
                applyBuff( 'shock_of_the_twisting_nether', 8 )
            end
        end )


        addAbility( 'feral_spirit', {
            id = 51533,
            spend = 0,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'spell',
            cooldown = 120,
            toggle = 'cooldowns',
            passive = true,
        } )

        addHandler( 'feral_spirit', function ()
            summonPet( 'feral_spirit', 15 )
            feral_spirit.cast_time = state.now + state.offset
        end )


        addAbility( 'fire_elemental', {
            id = 198067,
            spend = 0,
            spend_type = 'mana',
            cast = 0,
            gcdType = 'spell',
            cooldown = 300,
            known = function () return spec.elemental end,
            notalent = 'storm_elemental',
            toggle = 'cooldowns',
            passive = true,
        } )

        addHandler( 'fire_elemental', function ()
            summonPet( 'fire_elemental', 60 )
            if talent.primal_elementalist.enabled then summonPet( 'primal_fire_elemental', 60 ) end
        end )


        addAbility( 'flametongue', {
            id = 193796,
            spend = 0,
            spend_type = 'mana',
            cast = 0,
            gcdType = 'spell',
            cooldown = 12,
            recheck = function () return buff.flametongue.remains, buff.flametongue.remains - 4.8, buff.flametongue.remains - ( 6 + gcd ), cooldown.doom_winds.remains - gcd * 2 end,
        } )

        modifyAbility( 'flametongue', 'cooldown', function( x )
            return x * haste
        end )

        addHandler( 'flametongue', function ()
            applyBuff( 'flametongue', 16 + min( 4.8, buff.flametongue.remains ) )
            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'fire_of_the_twisting_nether', 8 )
            end
        end )


        addAbility( 'flame_shock', {
            id = 188389,
            spend = 0,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'spell',
            cooldown = 0,
            cycle = 'flame_shock'
        } )

        addHandler( 'flame_shock', function ()
            local cost = min( 20, maelstrom.current )

            applyDebuff( 'target', 'flame_shock', min( class.auras.flame_shock.duration * 0.3, debuff.flame_shock.remains ) + 15 + ( 15 * ( cost / 20 ) ) )
            removeStack( 'elemental_focus' )

            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'fire_of_the_twisting_nether', 8 )
            end

            spend( cost, 'maelstrom' ) -- * ( talent.aftershock.enabled and 0.7 or 1 ), 'maelstrom' )
        end )


        addAbility( 'frostbrand', {
            id = 196834,
            spend = 20,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'spell',
            cooldown = 0,
            recheck = function () return buff.frostbrand.remains, buff.frostbrand.remains - 4.8, buff.frostbrand.remains - ( 6 + gcd ), cooldown.doom_winds.remains - gcd * 2 end,
        } )

        addHandler( 'frostbrand', function ()
            applyBuff( 'frostbrand', 16 + min( 4.8, buff.frostbrand.remains ) )
            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'chill_of_the_twisting_nether', 8 )
            end
        end )


        addAbility( 'frost_shock', {
            id = 196840,
            spend = 0,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'spell',
            cooldown = 0
        } )

        addHandler( 'frost_shock', function ()
            local cost = min( 20, maelstrom.current ) 
            applyDebuff( 'target', 'frost_shock', 5 + ( 5 * ( cost / 20 ) ) )
            removeStack( 'icefury' )
            removeStack( 'elemental_focus' )
            if talent.icefury.enabled then
                removeBuff( "earthen_strength" )
            end
            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'chill_of_the_twisting_nether', 8 )
            end
            spend( cost, 'maelstrom' ) -- * ( talent.aftershock.enabled and 0.7 or 1 ), 'maelstrom' )
        end )


        addAbility( 'fury_of_air', {
            id = 197211,
            spend = 3,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'spell',
            cooldown = 0,
            talent = 'fury_of_air',
            -- usable = function () return active_enemies > 1 or settings.st_fury end,
            passive = true,
        } )

        modifyAbility( 'fury_of_air', 'gcdType', function( x )
            if buff.fury_of_air.up then return 'off' end
            return x
        end )

        addHandler( 'fury_of_air', function ()
            if buff.fury_of_air.up then
                removeBuff( 'fury_of_air' )
            else
                applyBuff( 'fury_of_air', 3600 )
            end
        end )


        addAbility( 'healing_surge', {
            id = 188070,
            spend = 0,
            spend_type = 'maelstrom',
            cast = 2.0,
            gcdType = 'spell',
            cooldown = 0,
            usable = function() return mana.current / mana.max > 0.22 end,
            passive = true,
        }, 8004 )

        modifyAbility( 'healing_surge', 'id', function( x )
            if spec.elemental then return 8004 end
            return x
        end )

        modifyAbility( 'healing_surge', 'cast', function( x )
            if spec.enhancement and maelstrom.current >= 20 then
                return 0
            end
            return x
        end )

        modifyAbility( 'healing_surge', 'spend', function( x )
            if spec.elemental then return 0.22 end
            return maelstrom.current >= 20 and 20 or x
        end )

        modifyAbility( 'healing_surge', 'spend_type', function( x )
            if spec.elemental then return "mana" end
            return x
        end )


        addAbility( 'heroism', {
            id = 32182,
            spend = 0.215,
            cast = 0,
            gcdType = 'off',
            cooldown = 300,
            toggle = 'cooldowns',
            passive = true,
        } )

        if state.faction == 'Alliance' then
            class.abilities.bloodlust = class.abilities.heroism
        else
            class.abilities.heroism = class.abilities.bloodlust
        end


        addAbility( 'icefury', {
            id = 210714,
            spend = -24,
            spend_type = 'mana',
            cast = 2,
            gcdType = 'spell',
            cooldown = 30
        } )

        modifyAbility( 'icefury', 'cast', function( x )
            return x * haste
        end )

        addHandler( 'icefury', function ()
            applyBuff( 'icefury', 15, 4 )
            removeStack( 'elemental_focus' )
            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'chill_of_the_twisting_nether', 8 )
            end
        end )


        addAbility( 'lava_beam', {
            id = 114074,
            known = 188443,
            spend = 0,
            spend_type = 'mana',
            cast = 2,
            gcdType = 'spell',
            cooldown = 0,
            buff = 'ascendance',
            texture = 236216
        } )

        modifyAbility( 'lava_beam', 'cast', function( x )
            return x * haste
        end )

        addHandler( 'lava_beam', function ()
            removeStack( 'elemental_focus' )
            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'fire_of_the_twisting_nether', 8 ) -- or shock?
            end
            local overload = floor( settings.optimistic_overload and stat.mastery_value > 0.50 and ( 0.75 * max( 5, active_enemies ) * 6 ) or 0 )
            gain( 6 * max( 5, active_enemies ) + overload, 'maelstrom' )
        end )


        addAbility( 'lava_burst', {
            id = 51505,
            spend = -12,
            spend_type = 'maelstrom',
            cast = 2,
            gcdType = 'spell',
            cooldown = 8,
            charges = 1,
            recharge = 8
        } )

        modifyAbility( 'lava_burst', 'spend', function( x )
            local overload = floor( settings.optimistic_overload and stat.mastery_value > 0.50 and ( 0.75 * 12 ) or 0 )
            return x - overload
        end )

        modifyAbility( 'lava_burst', 'cast', function( x )
            return x * haste
        end )

        modifyAbility( 'lava_burst', 'charges', function( x )
            if talent.echo_of_the_elements.enabled then return 2 end
            return x
        end )

        modifyAbility( 'lava_burst', 'recharge', function( x )
            if buff.ascendance.up then return 0 end
            return x
        end )

        modifyAbility( 'lava_burst', 'cooldown', function( x )
            if buff.ascendance.up or buff.lava_surge.up then return 0 end
            return x
        end )

        addHandler( 'lava_burst', function ()
            removeBuff( 'lava_surge' )
            if set_bonus.tier21_2pc > 0 then applyBuff( "earthen_strength" ) end
            if talent.path_of_flame.enabled then active_dot.flame_shock = min( active_enemies, active_dot.flame_shock + 1 ) end
            if artifact.elementalist.enabled then
                if talent.storm_elemental.enabled then
                    setCooldown( 'storm_elemental', max( 0, cooldown.storm_elemental.remains - 2 ) )
                else
                    setCooldown( 'fire_elemental', max( 0, cooldown.fire_elemental.remains - 2 ) )
                end
            end
            removeStack( 'elemental_focus' )
            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'fire_of_the_twisting_nether', 8 )
            end
        end )



        addAbility( 'lava_lash', {
            id = 60103,
            spend = 30,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'melee',
            cooldown = 0
        } )

        modifyAbility( 'lava_lash', 'spend', function( x )
            if buff.hot_hand.up then return 0 end
            return x
        end )

        addHandler( 'lava_lash', function ()
            removeBuff( 'hot_hand' )
            removeDebuff( 'target', 'lashing_flames' )
            if buff.rainfall.up then
                buff.rainfall.expires = min( buff.rainfall.applied + 30, buff.rainfall.expires + 3 )
            end
            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'fire_of_the_twisting_nether', 8 )
                if buff.crash_lightning.up then
                    applyBuff( 'shock_of_the_twisting_nether', 8 )
                end
            end
        end )


        addAbility( 'lightning_bolt', {
            id = 187837,
            spend = 0,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'spell',
            cooldown = 0,
            velocity = 1000,
            aura = 'lightning_rod',
            cycle = 'lightning_rod'
        } )

        modifyAbility( 'lightning_bolt', 'id', function( x )
            if spec.elemental then return 188196 end
            return x
        end )

        class.abilities[ 188196 ] = class.abilities.lightning_bolt

        modifyAbility( 'lightning_bolt', 'spend', function( x )
            if spec.elemental then
                local overload = ( buff.static_overload.up or ( settings.optimistic_overload and stat.mastery_value > 50 ) ) and 6 or 0
                return -1 * ( 8 + ( overload ) + ( buff.power_of_the_maelstrom.up and 6 or 0 ) )
            end

            if talent.overcharge.enabled then
                return min( maelstrom.current, 40 )
            end
            return x
        end )

        modifyAbility( 'lightning_bolt', 'cast', function( x )
            if spec.elemental then 
                if buff.stormkeeper.up then return 0 end
                return 2 * haste
            end
            return x
        end )

        modifyAbility( 'lightning_bolt', 'cooldown', function( x )
            if talent.overcharge.enabled then
                return 12 * haste
            end
            return x
        end )

        modifyAbility( 'lightning_bolt', 'cycle', function( x )
            if talent.lightning_rod.enabled then
                return 'lightning_rod'
            end
            return x
        end )

        addHandler( 'lightning_bolt', function ()
            if buff.stormkeeper.up then removeStack( 'stormkeeper' ) end 
            removeStack( 'elemental_focus' )
            removeStack( 'power_of_the_maelstrom' )
            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'shock_of_the_twisting_nether', 8 )
            end
        end )


        addAbility( 'lightning_shield', {
            id = 192106,
            spend = 0,
            spend_type = 'mana',
            cast = 0,
            gcdType = 'spell',
            cooldown = 0,
            talent = 'lightning_shield',
            usable = function() return buff.lightning_shield.remains < 30 end,
            passive = true,
        } )

        addHandler( 'lightning_shield', function ()
            applyBuff( 'lightning_shield', 3600 )
        end )


        addAbility( 'liquid_magma_totem', {
            id = 192222,
            spend = 0,
            spend_type = 'mana',
            cast = 0,
            gcdType = 'spell',
            cooldown = 60,
            talent = 'liquid_magma_totem',
            usable = function () return not settings.save_for_aoe or active_enemies > 2 end
        } )

        addHandler( 'liquid_magma_totem', function ()
            summonPet( 'liquid_magma_totem', 15 )
        end )


        addAbility( 'rainfall', {
            id = 215864,
            spend = 0,
            spend_type = 'mana',
            cast = 0,
            gcdType = 'spell', 
            cooldown = 10,
            talent = 'rainfall',
            passive = true,
        } )

        addHandler( 'rainfall', function ()
            applyBuff( 'rainfall', 10 )
        end )


        -- LegionFix: Adjust spend value based on artifact traits.
        addAbility( 'rockbiter', {
            id = 193786,
            spend = -25,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'spell',
            cooldown = 6,
            charges = 2,
            recharge = 6,
            recheck = function () return ( 1.7 - charges_fractional ) * recharge, buff.landslide.remains end,
        } )

        modifyAbility( 'rockbiter', 'spend', function( x )
            return x - ( artifact.gathering_of_the_maelstrom.rank )
        end )

        modifyAbility( 'rockbiter', 'cooldown', function( x )
            if talent.boulderfist.enabled then x = x * 0.85 end
            return x
        end )

        modifyAbility( 'rockbiter', 'recharge', function( x )
            if talent.boulderfist.enabled then x = x * 0.85 end
            return x
        end )

        addHandler( 'rockbiter', function ()
            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'shock_of_the_twisting_nether', 8 )
            end
            if talent.landslide.enabled then
                applyBuff( 'landslide', 10 )
            end
            removeBuff( "force_of_the_mountain" )
            if set_bonus.tier21_4pc > 0 then applyDebuff( "target", "exposed_elements", 4.5 ) end
        end )


        addAbility( 'storm_elemental', {
            id = 192249,
            spend = 0,
            spend_type = 'mana',
            cast = 0,
            gcdType = 'spell',
            cooldown = 150,
            talent = 'storm_elemental',
            toggle = 'cooldowns',
            passive = true,
        } )

        addHandler( 'storm_elemental', function ()
            summonPet( 'storm_elemental', 60 )
            if talent.primal_elementalist.enabled then summonPet( 'primal_storm_elemental', 30 ) end
        end )


        addAbility( 'stormkeeper', {
            id = 205495,
            spend = 0,
            spend_type = 'mana',
            cast = 1.5,
            gcdType = 'spell',
            cooldown = 60,
            known = function() return equipped.fist_of_raden end,
            passive = true,
            toggle = 'artifact',
            usable = function () return not settings.save_for_aoe or active_enemies > 2 end
        } )

        modifyAbility( 'stormkeeper', 'cast', function( x )
            return x * haste
        end )

        addHandler( 'stormkeeper', function ()
            applyBuff( 'stormkeeper', 15, 3 )
            if artifact.static_overload.enabled then applyBuff( 'static_overload', 15 ) end
            if artifact.fury_of_the_storms.enabled then summonPet( 'fury_of_the_storms', 8 ) end
        end )


        addAbility( 'stormstrike', {
            id = 17364,
            spend = 40,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'melee',
            cooldown = 15,
            usable = function() return not buff.ascendance.up end,
            texture = 132314,
        } )

        class.abilities.strike = class.abilities.stormstrike -- For SimC compatibility.

        modifyAbility( 'stormstrike', 'spend', function( x )
            if buff.stormbringer.up then x = x / 2 end
            if buff.ascendance.up then x = x / 5 end
            return x
        end )

        modifyAbility( 'stormstrike', 'cooldown', function( x )
            if buff.stormbringer.up then return 0 end
            if buff.ascendance.up then x = x / 5 end
            return x * haste
        end )

        addHandler( 'stormstrike', function ()
            if buff.rainfall.up then
                buff.rainfall.expires = min( buff.rainfall.applied + 30, buff.rainfall.expires + 3 )
            end
            
            removeBuff( 'stormbringer' )

            if equipped.storm_tempests then
                applyDebuff( 'target', 'storm_tempests', 15 )
            end

            if set_bonus.tier20_4pc > 0 then
                addStack( 'crashing_lightning', 16, 1 )
            end

            if equipped.eye_of_the_twisting_nether and buff.crash_lightning.up then
                applyBuff( 'shock_of_the_twisting_nether', 8 )
            end
        end )


        addAbility( 'sundering', {
            id = 197214,
            spend = 20,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'spell',
            cooldown = 40,
            talent = 'sundering'
        } )

        addHandler( 'sundering', function ()
            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'shock_of_the_twisting_nether', 8 )
            end
        end )



        addAbility( 'thunderstorm', {
            id = 51490,
            spend = 0,
            spend_type = 'mana',
            cast = 0,
            gcdType = 'spell',
            cooldown = 45,
        } )

        addHandler( 'thunderstorm', function ()
            applyDebuff( 'thunderstorm', 'target', 5 )
            removeStack( 'elemental_focus' )

            if equipped.eye_of_the_twisting_nether then
                applyBuff( 'shock_of_the_twisting_nether', 8 )
            end
        end )


        addAbility( 'totem_mastery', {
            id = 210643,
            spend = 0,
            spend_type = 'mana',
            cast = 0,
            gcdType = 'spell',
            cooldown = 0,
            passive = true,
            talent = 'totem_mastery',
            usable = function () return buff.totem_mastery.remains < 15 end
        } )

        addHandler( 'totem_mastery', function ()
            applyBuff( 'resonance_totem', 120 )
            applyBuff( 'storm_totem', 120 )
            applyBuff( 'ember_totem', 120 )
            if buff.tailwind_totem.down then stat.spell_haste = stat.spell_haste + 0.02 end
            applyBuff( 'tailwind_totem', 120 )
            applyBuff( 'totem_mastery', 120 )
        end )


        addAbility( 'wind_shear', {
            id = 57994,
            spend = 0,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'off',
            cooldown = 12,
            usable = function() return target.casting end,
            toggle = 'interrupts'
        } )

        addHandler( 'wind_shear', function ()
            interrupt()
        end )

        registerInterrupt( 'wind_shear' )


        addAbility( 'windsong', {
            id = 201898,
            spend = 0,
            spend_type = 'mana',
            cast = 0,
            gcdType = 'spell',
            cooldown = 45,
            talent = 'windsong'
        } )

        addHandler( 'windsong', function ()
            applyBuff( 'windsong', 20 )
        end )


        addAbility( 'windstrike', {
            id = 115356,
            spend = 8,
            spend_type = 'maelstrom',
            cast = 0,
            gcdType = 'spell',
            cooldown = 3,
            known = 17364,
            usable = function () return buff.ascendance.up end,
            texture = 1029585
        } )

        modifyAbility( 'windstrike', 'spend', function( x )
            if buff.stormbringer.up then x = x / 2 end
            return x
        end )

        modifyAbility( 'windstrike', 'cooldown', function( x )
            if buff.stormbringer.up then return 0 end
            return x * haste
        end )

        addHandler( 'windstrike', function ()
            setCooldown( 'stormstrike', 3 * haste )

            if buff.rainfall.up then
                buff.rainfall.expires = min( buff.rainfall.applied + 30, buff.rainfall.expires + 3 )
            end
            
            removeBuff( 'stormbringer' )

            if equipped.storm_tempests then
                applyDebuff( 'target', 'storm_tempests', 15 )
            end

            if set_bonus.tier20_4pc > 0 then
                addStack( 'crashing_lightning', 16, 1 )
            end

            if equipped.eye_of_the_twisting_nether and buff.crash_lightning.up then
                applyBuff( 'shock_of_the_twisting_nether', 8 )
            end
        end )

    end


    storeDefault( [[SimC Enhancement: default]], 'actionLists', 20180122.221851, [[du0sGaqirPwejGnrQyuOWPqKzjkYUqPHrjhdQSmPsptbLPrQKRjk02ivkFJeACII6CKa16uaMNcOUhuv7tuYbLkwOcYdjvnrsG4IkvDsfOzsQuDtsQDsP(POGgQOalvP4PsMQuLRQaITcv5RkG0Bvk1DvkzVe)ffnyHomvlgHhtXKHYLbBwrFMKmAr1PfSAsGuVwPYSr62sz3Q63OA4KOJRGQLd55kz6QCDsz7iQVtc68svTEsGK5Rq7xKfCspPuqGPRrpziPS9givfA6tX9FU)gOb)nGuedMUg9KAdqbFbIDxlCz2cNLISDhw3HHtrPkdkO8KsQoMlW)L0tSXj9KA)7euatgsQoebA46lLcdpgZvo4iPg8Xcg)4iPE(dsPMJHNJS9giLu2EdKAGgESuSYbhj1gGc(ce7Uw4ueNLuBGfxdzGL0toP0NdMDQ5KHg8NqiLAoMT3aPKtS7k9KA)7euatgsQYGckpPyKImsXZPWFS5EGUooQXcVtqbSuuNum7uKqBozNi(6iq(JXQPmfjLIJJPy2P45u4p2Cpqxhh1yH3jOawkssQoebA46lfzhfCckiL(CWStnNm0G)ecPuZXWZr2EdKk3d01Xrn95GzNu2EdKA0mNwwgZCUDDCeKI45unyRrKuDqQws9EdWp3d01Xrn95GzxMi7unaFgmoNc)XM7b664Ogl8obfW0jBcT5KDI4RJa5pgRMssJJzFof(Jn3d01Xrnw4DckGrsQnaf8fi2DTWPiolP2alUgYalPNCsn4Jfm(Xrs98hKsnhZ2BGuYj2dt6j1(3jOaMmKuLbfuEsXifZofpNc)Xo1q9zYNm9aIfENGcyP44ykYifpNc)Xo1q9zYNm9aIfENGcyPOoPyZb66q8gRrdHG)sXSsXmBLIKsrss1HiqdxFPi7OGtqbP0NdMDQ5KHg8NqiLAogEoY2BGutnuF95GzxMTKY2BGuJM50YYyMZTRJJGuepNQbBnIsrg4ijvhKQLuV3a8NAO(6ZbZUmBLjYovdWNr2NtH)yNAO(m5tMEaXcVtqbSXrgNtH)yNAO(m5tMEaXcVtqbmDAoqxhI3YkZwKij1gGc(ce7Uw4ueNLuBGfxdzGL0toPg8Xcg)4iPE(dsPMJz7nqk5eBDj9KA)7euatgsQYGckpPyKIzNINtH)yNAO(m5tMEaXcVtqbSuCCmfzKINtH)yNAO(m5tMEaXcVtqbSuuNuS5aDDiEJ1OHqWFPywPOIwPiPuKKuDic0W1xkYok4euqk95GzNAozOb)jesPMJHNJS9gi1ud1xFoy2POLu2EdKA0mNwwgZCUDDCeKI45unyRrukYOljP6GuTK69gG)ud1xFoy2POvMi7unaFgzFof(JDQH6ZKpz6bel8obfWghzCof(JDQH6ZKpz6bel8obfW0P5aDDiEllfTirsQnaf8fi2DTWPiolP2alUgYalPNCsn4Jfm(Xrs98hKsnhZ2BGuYj2zu6j1(3jOaMmKuLbfuEsXifZofpNc)Xo1q9zYNm9aIfENGcyP44ykYifpNc)Xo1q9zYNm9aIfENGcyPOoPyZb66q8gRrdHG)sXSsrDLXuKukssQoebA46lfzhfCckiL(CWStnNm0G)ecPuZXWZr2EdKAQH6Rphm70vgLY2BGuJM50YYyMZTRJJGuepNQbBnIsrgdJKuDqQws9EdWFQH6Rphm70vgZezNQb4Zi7ZPWFStnuFM8jtpGyH3jOa24iJZPWFStnuFM8jtpGyH3jOaMonhORdXBzPRmsIKuBak4lqS7AHtrCwsTbwCnKbwsp5KAWhly8JJK65piLAoMT3aPKtS1nPNu7FNGcyYqsvguq5jfJum7u8Ck8h7ud1NjFY0diw4DckGLIJJPiJu8Ck8h7ud1NjFY0diw4DckGLI6KInhORdXBSgnec(lfZkf7MXuKukssQoebA46lfzhfCckiL(CWStnNm0G)ecPuZXWZr2EdKAQH6Rphm76MrPS9gi1OzoTSmM5C764iifXZPAWwJOuKHUijvhKQLuV3a8NAO(6ZbZUUzmtKDQgGpJSpNc)Xo1q9zYNm9aIfENGcyJJmoNc)Xo1q9zYNm9aIfENGcy60CGUoeVLv3msIKuBak4lqS7AHtrCwsTbwCnKbwsp5KAWhly8JJK65piLAoMT3aPKtSvu6j1(3jOaMmKuLbfuEsXifpNc)XYjditUJubSW7eualf1jfj7OGtqb2PgQV(CWStxzmf1jfBoqxhI3ynAie8xkMf(POUSsrss1HiqdxFPi7OGtqbP0NdMDQ5KHg8NqiLAogEoY2BGuCYaYK7ivGu2EdKA0mNwwgZCUDDCeKI45unyRrukYiJKKQds1sQ3Ba(CYaYK7ivqMi7unaFgNtH)y5KbKj3rQaw4DckGPdzhfCckWo1q91NdMD6kJ60CGUoeVLf(6YIKuBak4lqS7AHtrCwsTbwCnKbwsp5KAWhly8JJK65piLAoMT3aPKtSZS0tQ9VtqbmziPkdkO8KIrkMDkEof(JLtgqMChPcyH3jOawkooMImsXZPWFSCYaYK7ival8obfWsrDsrgPyZb66q8gRrdHG)sXSsrCwwP44ykA4CkgxHplnOk)(WRIjbNESiO5HFLIzLIQmyPiPuKukssQoebA46lfzhfCckiL(CWStnNm0G)ecPuZXWZr2EdKkd1NbCofNLLu2EdKA0mNwwgZCUDDCeKI45unyRrukYq3ijvhKQLuV3a8Zq9zaNtXzzLjYovdWNr2NtH)y5KbKj3rQaw4DckGnoY4Ck8hlNmGm5osfWcVtqbmDy0CGUoeVLfolRXrdNtX4k8zPbv53hEvmj40Jfbnp8RSuzWirIKuBak4lqS7AHtrCwsTbwCnKbwsp5KAWhly8JJK65piLAoMT3aPKtSvWspP2)obfWKHKQmOGYtkgPy2P45u4pwozazYDKkGfENGcyP44ykYifpNc)XYjditUJubSW7eualf1jfzKInhORdXBSgnec(lfZkfZSvkooMIgoNIXv4ZsdQYVp8QysWPhlcAE4xPywPOkdwkskfjLIKKQdrGgU(sr2rbNGcsPphm7uZjdn4pHqk1Cm8CKT3aPYq9zaNtZSLu2EdKA0mNwwgZCUDDCeKI45unyRrukYqrss1bPAj17na)muFgW50mBLjYovdWNr2NtH)y5KbKj3rQaw4DckGnoY4Ck8hlNmGm5osfWcVtqbmDy0CGUoeVLvMTghnCofJRWNLguLFF4vXKGtpwe08WVYsLbJejssTbOGVaXURfofXzj1gyX1qgyj9KtQbFSGXposQN)GuQ5y2EdKsoXgNL0tQ9VtqbmziPkdkO8KIrkMDkEof(JLtgqMChPcyH3jOawkooMImsXZPWFSCYaYK7ival8obfWsrDsrgPyZb66q8gRrdHG)sXSsrfTsXXXu0W5umUcFwAqv(9Hxftco9yrqZd)kfZkfvzWsrsPiPuKKuDic0W1xkYok4euqk95GzNAozOb)jesPMJHNJS9givgQpd4CQIwsz7nqQrZCAzzmZ521XrqkINt1GTgrPiJmtsQoivlPEVb4NH6ZaoNQOvMi7unaFgzFof(JLtgqMChPcyH3jOa24iJZPWFSCYaYK7ival8obfW0HrZb66q8wwkAnoA4CkgxHplnOk)(WRIjbNESiO5HFLLkdgjsKKAdqbFbIDxlCkIZsQnWIRHmWs6jNud(ybJFCKup)bPuZXS9giLCInoCspP2)obfWKHKQmOGYtkgPy2P45u4pwozazYDKkGfENGcyP44ykYifpNc)XYjditUJubSW7eualf1jfzKInhORdXBSgnec(lfZkf1nRuCCmfnCofJRWNLguLFF4vXKGtpwe08WVsXSsrvgSuKukskfjjvhIanC9LISJcobfKsFoy2PMtgAWFcHuQ5y45iBVbsLH6ZaoNQBwsz7nqQrZCAzzmZ521XrqkINt1GTgrPidfmjP6GuTK69gGFgQpd4CQUzLjYovdWNr2NtH)y5KbKj3rQaw4DckGnoY4Ck8hlNmGm5osfWcVtqbmDy0CGUoeVLLUznoA4CkgxHplnOk)(WRIjbNESiO5HFLLkdgjsKKAdqbFbIDxlCkIZsQnWIRHmWs6jNud(ybJFCKup)bPuZXS9giLCInUUspP2)obfWKHKQmOGYtkgPimCTGsLag7QXPyak8QyMdo6srss1HiqdxFPi7OGtqbP0NdMDQ5KHg8NqiLAogEoY2BGu5GJU9dxlOujGjLT3aPgnZPLLXmNBxhhbPiEovd2AeLImWzrsQoivlPEVb4Ndo62pCTGsLawMi7unaFgWW1ckvcyS4YiUmJtbtsQnaf8fi2DTWPiolP2alUgYalPNCsn4Jfm(Xrs98hKsnhZ2BGuYj24gM0tQ9VtqbmziPkdkO8KIrkcdxlOujGX678WRTy6elov7aMkO1wxWaPijP6qeOHRVuKDuWjOGu6ZbZo1CYqd(tiKsnhdphz7nqkFNhET9dxlOujGjLT3aPgnZPLLXmNBxhhbPiEovd2AeLImWHJKuDqQws9EdW335HxB)W1ckvcyzISt1a8zadxlOujGXIBykALzDrsQnaf8fi2DTWPiolP2alUgYalPNCsn4Jfm(Xrs98hKsnhZ2BGuYj240L0tQ9VtqbmziPkdkO8KIrkcdxlOujGXUooQX8GMsyDRuuNum7uedi0Mt21XrnMh0ucRBXQPmfjjvhIanC9LISJcobfKsFoy2PMtgAWFcHuQ5y45iBVbsTooQ1dAkH1TKY2BGuJM50YYyMZTRJJGuepNQbBnIsrg46ssQoivlPEVb4VooQ1dAkH1TYezNQb4ZagUwqPsaJf3WueN1W0jBmGqBozxhh1yEqtjSUfRMsssTbOGVaXURfofXzj1gyX1qgyj9KtQbFSGXposQN)GuQ5y2EdKsoXgxgLEsT)DckGjdjvzqbLNumsrYok4euG135HxB)W1ckvcyPOoPiH2CYMZpM5(JXQPmf1jfZofj0Mt2jIVocK)ySAktrss1HiqdxFPi7OGtqbP0NdMDQ5KHg8NqiLAogEoY2BGu(op8ADkPS9gi1OzoTSmM5C764iifXZPAWwJOuKbUHrsQoivlPEVb4778WR1PYezNQb4ZGSJcobfy9DE412pCTGsLaMoeAZjBo)yM7pglcCZPt2eAZj7eXxhbYFmwnLKKAdqbFbIDxlCkIZsQnWIRHmWs6jNud(ybJFCKup)bPuZXS9giLCInoDt6j1(3jOaMmKuLbfuEsXifZofj0MtwAqv(9HxftdYx5SAktrDsXfCmj4V2I9caQRfZUknPywPOvkssQoebA46lfzhfCckiL(CWStnNm0G)ecPuZXWZr2EdKs3dQYVp8Q0J8vUn)gikLY2BGuJM50YYyMZTRJJGuepNQbBnIsrg40fjP6GuTK69gGVUhuLFF4vPh5RCB(nquMjYovdWNr2eAZjlnOk)(WRIPb5RCwnL6SGJjb)1wSxaqDTy2vPHKuBak4lqS7AHtrCwsTbwCnKbwsp5KAWhly8JJK65piLAoMT3aPKtSXPO0tQ9VtqbmziPkdkO8KIrkYifj0MtwNQm3zQqoDYIGMh(vkoWPy3uuNuKqBozDQYCNPc50jlcAE4xP4aNIDtrDsrcT5K1PkZDMkKtNSiO5HFLIdCk2nfjLI6KIta5uMlLbu4yrqZd)kfZkf1vkssQoebA46lfzhfCckiL(CWStnNm0G)ecPuZXWZr2EdKYPkZ9bkNo1NdMDsz7nqQrZCAzzmZ521XrqkINt1GTgrPidCzKKuDqQws9EdW3PkZ9bkNo1NdMDzISt1a8zWqjCSteFDmviNozj0MtwNQm3zQqoDYIGMh(1a3vhLWXodaQptfYPtwcT5K1PkZDMkKtNSiO5HFnWD1rjCS0GQ87dVkMkKtNSeAZjRtvM7mviNozrqZd)AG7ssNjGCkZLYakCSiO5HFLLUij1gGc(ce7Uw4ueNLuBGfxdzGL0toPg8Xcg)4iPE(dsPMJz7nqk5eBCzw6j1(3jOaMmKuDic0W1xkTfWmCqBj1GpwW4hhj1ZFqk1Cm8CKT3aPKY2BGuJM50YYyMZThilifh8G2ARrKuBak4lqS7AHtrCwsTbwCnKbwsp5KsFoy2PMtgAWFcHuQ5y2EdKsoXgNcw6j1(3jOaMmKuDic0W1xkJtPmDZf4ptAyDsn4Jfm(Xrs98hKsnhdphz7nqkPS9gi1OzoTSmM5CB9oLMIDmxG)POUhw3wJiP6GuTK69gGVcuHM(uC)N7VbAWFdif5kHhqkGuBak4lqS7AHtrCwsTbwCnKbwsp5KsFoy2PMtgAWFcHuQ5y2EdKQcn9P4(p3Fd0G)gqkYvcpGKtS7Aj9KA)7euatgsQYGckpPi0MtwFzGhZFdWQPuQoebA46lLXPuMU5c8NjnSoP0NdMDQ5KHg8NqiLAogEoY2BGusz7nqQrZCAzzmZ526Dknf7yUa)trDpSUTgrPidCKKQds1sQ3Ba(kqfA6tX9FU)gOb)nGu0xgfqQnaf8fi2DTWPiolP2alUgYalPNCsn4Jfm(Xrs98hKsnhZ2BGuvOPpf3)5(BGg83asrFzKtS7It6j1(3jOaMmKuDic0W1xkJtPmDZf4ptAyDsn4Jfm(Xrs98hKsnhdphz7nqkPS9gi1OzoTSmM5CB9oLMIDmxG)POUhw3wJOuKrxss1bPAj17naFfOcn9P4(p3Fd0G)gqksOnNlfqQnaf8fi2DTWPiolP2alUgYalPNCsPphm7uZjdn4pHqk1CmBVbsvHM(uC)N7VbAWFdifj0MZLCID3UspP2)obfWKHKQdrGgU(szCkLPBUa)zsdRtQbFSGXposQN)GuQ5y45iBVbsjLT3aPgnZPLLXmNBR3P0uSJ5c8pf19W62AeLImggjP6GuTK69gGVcuHM(uC)N7VbAWFdif1RGSuaP2auWxGy31cNI4SKAdS4AidSKEYjL(CWStnNm0G)ecPuZXS9givfA6tX9FU)gOb)nGuuVcYsoXU7WKEsT)DckGjdjvhIanC9LY4ukt3Cb(ZKgwNud(ybJFCKup)bPuZXWZr2EdKskBVbsnAMtllJzo3wVtPPyhZf4FkQ7H1T1ikfzOlss1bPAj17naFfOcn9P4(p3Fd0G)gqkA4iqbKAdqbFbIDxlCkIZsQnWIRHmWs6jNu6ZbZo1CYqd(tiKsnhZ2BGuvOPpf3)5(BGg83asrdhbYj2D1L0tQ9VtqbmziP6qeOHRVugNsz6MlWFM0W6KAWhly8JJK65piLAogEoY2BGusz7nqQrZCAzzmZ526Dknf7yUa)trDpSUTgrPiJmssQoivlPEVb4RavOPpf3)5(BGg83asXzGsbKci1gGc(ce7Uw4ueNLuBGfxdzGL0toP0NdMDQ5KHg8NqiLAoMT3aPQqtFkU)Z93an4VbKIZaLci5KtQsjyconOGYVa)f7U62WKtea]] )

    storeDefault( [[SimC Enhancement: precombat]], 'actionLists', 20180122.221851, [[dmtUbaGEujTlqLEnQsZeuLzlX8rvCtr6UOsCBrTtb7LSBf7NQYWGYVHmuqvnyHy4uOdsv1XqPfkuwkOSyk1YHQhkIEQQhtL1Hk0erfzQsYKbz6sDrr4YixxOARuu2SKA7OQ6Wk9zkYZrXYOKNjKgnvzCOI6KOQ8nk40aNhvQ3sr1FbvSnublwvPZjQEJxAftpSzs)GCsFrsmE74Omnnh9fXio5qz7T1HrfAzifSWy5mglMb4Af1kkRb97WbgBDD)UgGggvPaRQ0tmRDHGumD)2GcO5w3iQbOrNVbc42gHRpOH0trqMT4Hnt66Hnt684QRXWCU6AZHpQbOHl8GRdJk0YqkyHXAGfthgXGIJ7igvPwpPh54nfXpLPPLTEkckSzsxTcwQspXS2fcsX09BdkGMB9cWKxpGXeCy8aubsNVbc42gHRpOH0trqMT4Hnt66Hnt6WdyYRhWyYxK7bOcKomQqldPGfgRbwmDyedkoUJyuLA9KEKJ3ue)uMMw26PiOWMjD1Q1VrYb2cGRBdqJcwCiQAja]] )

    storeDefault( [[SimC Enhancement: core]], 'actionLists', 20180122.221851, [[diurqaqikuQnrrzuuiNIuQDbrddchtcltI8mkQmnkQ6AsuSnjk5BkvghuPCokuX6KOuMhuPs3dQK9PuvhKKyHqPEifzIqLkUiuXgLOuDsssZuPk3ukTtv5NuOkdLcv1sjPEkQPcvDvOsvTvsjFLcfTxXFPGbRWHPAXQQhlPjdPld2mP4ZqXOjvNgPxtIMTuDBLSBe)MWWjHJtHkTCIEoLMUkxxk2Us57uOKXtHcNhkz9qLQmFjQ2VIofbFyChqJ30VGDyUkPkUWHvdDWTqELquGBikqSdzjZvYCf7cZkGk17uCp)OcsELklZfwL6rfeBWNxrWhghI)7aAWomxLufx4nxs9FhqQPrILjDOQSuzcRYN2PhwHbxE6aXGvbvjewvckT6NqgMiiq4wbQwU85liC4NVGW44YthiZbRGQecRg6GBH8kHOyxbIWQbROrwbBWNlSjDOQSvSblGC5hUvG(8feoxELc(W4q8Fhqd2H5QKQ4cBSNJFJgniRs3QBOtXOFekbdYgfZHzZHxp6gyaiWIc25yFCnhLcRYN2PhwHRs3QBOtXOFekbtyvjO0QFczyIGaHBfOA5YNVGWHF(ccBs6w95ypkg9JqjycRg6GBH8kHOyxbIWQbROrwbBWNlSjDOQSvSblGC5hUvG(8feoxEMl4dJdX)DanyhwLpTtpScBSOeuRGGjSQeuA1pHmmrqGWTcuTC5Zxq4WpFbHnMucQvqWewn0b3c5vcrXUceHvdwrJSc2Gpxyt6qvzRydwa5YpCRa95liCU8mFWhghI)7aAWomxLufxyVE0nWaqGffSZX(4AoWT5O8YNdJMdVE0nWaqGffSZX(4AokR5WS548oqoKvPB1PemgSNqUqce)3b05q7WQ8PD6Hv4Q0T6g6um6hHsWewvckT6NqgMiiq4wbQwU85liC4NVGWMKUvFo2JIr)iucM5WOcTdRg6GBH8kHOyxbIWQbROrwbBWNlSjDOQSvSblGC5hUvG(8feoxELj4dJdX)DanyhMRsQIl8VrJgKAeYkyqOXWPdgwIgY5ucYgfZHzZrv3LyaRbnsVEubX7ZX(ZrbYDZHzZHxp6gyaiWIc25a3fxZH5dRYN2PhwHLIQYp9azyvjO0QFczyIGaHBfOA5YNVGWHF(ccRwuv(PhidRg6GBH8kHOyxbIWQbROrwbBWNlSjDOQSvSblGC5hUvG(8feoxELvWhghI)7aAWomxLufx4nxs9FhqApHCHhwka7zdRYN2PhwHTNqUSNKQecBshQkBfBWcix(HBfOA5YNVGWHF(ccZNqUSNKQecRIeJn85smWzGQbxBUK6)oG0Ec5cpSua2Zgwn0b3c5vcrXUceHvdwrJSc2GpxyvjO0QFczyIGaHBfOpFbHZL3UGpmoe)3b0GDyUkPkUW)gnAqApHC9LucgqISrXCy2CS5sQ)7asnnsSmPdvLLktyv(0o9WkS9eYL9KuLqyvjO0QFczyIGaHBfOA5YNVGWHF(ccZNqUSNKQeMdJk0oSAOdUfYReIIDficRgSIgzfSbFUWM0HQYwXgSaYLF4wb6Zxq4C5HBbFyCi(VdOb7WCvsvCH3Cj1)DaPydKvDxIbMdZMdu43OrdsWyOqybudqhwa5SiBuewLpTtpSc3Py0pcLGXWx0VWQsqPv)eYWebbc3kq1YLpFbHd)8feEpkg9JqjyMdSf9lSAOdUfYReIIDficRgSIgzfSbFUWM0HQYwXgSaYLF4wb6Zxq4C5zCc(W4q8Fhqd2H5QKQ4c71JUbgacSOGDo2hxZH5NJYlFomAo86r3adabwuWoh7JR5O0Cy2CCEhihYQ0T6ucgd2tixibI)7a6CODyv(0o9WkCv6wDdDkg9JqjycRkbLw9tidteeiCRavlx(8feo8Zxqyts3Qph7rXOFekbZCyujTdRg6GBH8kHOyxbIWQbROrwbBWNlSjDOQSvSblGC5hUvG(8feoxEfic(W4q8Fhqd2H5QKQ4c)B0ObPgHScgeAmC6GHLOHCoLGSrryv(0o9WkSuuv(PhidRkbLw9tidteeiCRavlx(8feo8Zxqy1IQYp9a5CyuH2HvdDWTqELquSRary1Gv0iRGn4Zf2Kouv2k2GfqU8d3kqF(ccNlVIIGpmoe)3b0GDyUkPkUWN3bYHuSbYQUlXaibI)7a6Cy2CS5sQ)7asnnsSmPdvLMVmZHzZXYHU9KIfYAJucKBo2hxZH5rewLpTtpSc3Py0pcLGXWx0VWQsqPv)eYWebbc3kq1YLpFbHd)8feEpkg9JqjyMdSf9BomQq7WQHo4wiVsik2vGiSAWkAKvWg85cBshQkBfBWcix(HBfOpFbHZLxrPGpmoe)3b0GDyUkPkUWgnh)gnAqQlod6obfzJI5WS5WO5WO5yZLu)3bKUsNsAWX42qvOaqNdZMJFJgni1if27lDckYgfZH2Zr5Lphgnhg75yZLu)3bKUsNsAWX42qvOaqNdTNdTNdTdRYN2PhwH7(MBO7w9WQsqPv)eYWebbc3kq1YLpFbHd)8feEpFZNJ9CREy1qhClKxjef7kqewnyfnYkyd(CHnPdvLTInybKl)WTc0NVGW5YRWCbFyCi(VdOb7WCvsvCHnAowo0TNuSqwBKsGCZX(4AokdI5WS5yZLu)3bKgptgFHOVdXCy2CS5sQ)7asnnsSmPdvL4gI5WS5af(nA0Gemgkewa1a0HfqolYgfZHzZbk8B0Obz3T6ucgdA6(cSiTNxvoh7phgheZH2Hv5t70dRWDFZn0DREyvjO0QFczyIGaHBfOA5YNVGWHF(ccVNV5ZXEUvFomQq7WQHo4wiVsik2vGiSAWkAKvWg85cBshQkBfBWcix(HBfOpFbHZLxH5d(W4q8Fhqd2H5QKQ4cV5sQ)7asXgiR6UedewLpTtpSc3Py0pcLGXWx0VWQsqPv)eYWebbc3kq1YLpFbHd)8feEpkg9JqjyMdSf9BomQK2HvdDWTqELquSRary1Gv0iRGn4Zf2Kouv2k2GfqU8d3kqF(ccNlVIYe8HXH4)oGgSdZvjvXfEZLu)3bKAAKyzshQknFzMdZMdJMJnxs9FhqA8mz8fIoUHyokV8543OrdsuHyzWyrjOwKnkMdTdRYN2PhwHTNqUSNKQecRkbLw9tidteeiCRavlx(8feo8Zxqy(eYL9KuLWCyujTdRg6GBH8kHOyxbIWQbROrwbBWNlSjDOQSvSblGC5hUvG(8feoxEfLvWhghI)7aAWomxLufx4nxs9Fhq6kDkPrfoSkFANEyfwJuyVV0jOHvLGsR(jKHjcceUvGQLlF(cch(5liCzxkS3x6e0WQHo4wiVsik2vGiSAWkAKvWg85cBshQkBfBWcix(HBfOpFbHZLxXUGpmoe)3b0GDyUkPkUWE9OBGbGalkyNJ9X1CyUWQ8PD6HvyBdbfKucMWQsqPv)eYWebbc3kq1YLpFbHd)8feMBiOGKsWewn0b3c5vcrXUceHvdwrJSc2Gpxyt6qvzRydwa5YpCRa95liCU8kWTGpmoe)3b0GDyUkPkUWE9OBGbGalkyNJ9X1CyU5O8YNJnxs9FhqUhfJ(rOemMKUv)joCFfZr5LphBUK6)oG07k0DJPORXKouvgwLpTtpScxLUv3qNIr)iucMWQsqPv)eYWebbc3kq1YLpFbHd)8fe2K0T6ZXEum6hHsWmhgzoTdRg6GBH8kHOyxbIWQbROrwbBWNlSjDOQSvSblGC5hUvG(8feoxUWpFbHz6Y0CGdr3jvybKRSnhvHeYLa]] )

    storeDefault( [[SimC Enhancement: opener]], 'actionLists', 20180122.221851, [[dadqbaGEjQ2KqXUKI2guPzdLBIK(gsStLSxQDt0(vQHrkJtIyWkA4sLdkjDmfwOKQLkLwmjTCcpeQ4PGhJYZjXeLqMQu1Kjvtx0fLuEgu11rQ2Qe0MLqTDjkltiFwOQ5jj(nQUSQrlfUTGtku50iUMe48cLomKxJuwNeP9W9gk6fJOJLUUbGjiDPbdTh7iL7vK2OeTHgLMr4JWpOya6oJGWiLJscx6veU4nuLLeUuX9EnCVHAsKk21DDdatq6sdb0Xusbp0KrxiUm3Zk75OG9mM9mjHVNv2Z4z6gQQsWizSgeCgnvsEHH4K6egk5cdsU8gOY1lejwOWnyyHc3qlNrtLKxyO9yhPCVI0gugAgAVcNUGDf370aonoJgvEzpCzAvdu56lu4gC60WcfUbGeWzpRjBGKShUmlDp5DxEHtBa]] )

    storeDefault( [[SimC Enhancement: CDs]], 'actionLists', 20180122.221851, [[da0UgaqiKeTjHIgfrkNcjv7Isnmk5ykvltiEgsktdjsUMkW2is8nvOXHevwhsu18qs6EijyFQGoiKYcrcpesAIcfUiKQnsKkJejHojrv3uPStigksuSuIYtrnvIyRev(ksK6TirP7Ier7v6VQunysoSOfJupMktMQUmyZQOptK0OfsNMWRfQMTIUTs2TQ(nudxHoorQA5u8CbthX1vW2vP8DHsNhsSEKimFvY(j1DVskhd4mhMKsrzKCbLzXcvTc9pA(oybpHYRvOgJqzzWeYauKiw7uoRDRJ2rOweQTFSmpcorofuIKiWFrIifQvgnhrG)qLuK9kPm6FspbFPlZoJyKuMKgPce7OqojrThDeTIQAvKd0QRlTIiwGwDOwzzFGLvz0OftbbLYrbdwewLL)9cxsWMYp(HYByVCPbjxq5Yi5cktfbdwewLLbtidqrIyTFC3QSmiGhmoiujLug1OGl(g(gSGNu6YBypsUGYLuKivsz0)KEc(srz2zeJKY0dNN2zWbVpFhypmQvxxAL00khgp94yFBpgVUhR49b7HrTI6A11LwnHBWuROQwTBzvgnAXuqqPmnycGjU4LAz5FVWLeSP8JFO8g2lxAqYfuUmsUGYuaMayIlEPwwgmHmafjI1(XDRYYGaEW4GqLuszuJcU4B4BWcEsPlVH9i5ckxsrOwLug9pPNGVuuMDgXiPm9W5PDgCW7Z3b2dJA11LwjnT6em58EyuyeeBdSsXh0Qd1Qd0kQRvxxA1eUbtTIQA1ULvz0OftbbLY0tm2F)CWGsz5FVWLeSP8JFO8g2lxAqYfuUmsUGYumXyVwjDdgukldMqgGIeXA)4UvzzqapyCqOskPmQrbx8n8nybpP0L3WEKCbLlPiuQkPm6FspbFPOm7mIrsz6HZt7m4G3NVdShg1QRlTsAAfvQvKCcpXodo4957aB4t6j41QyQvuPwDlnIKEc2rH0qqx6heJJGxRIPwDcMCEpmkmcITbwP4dA1HA1bAf11QRlTIKgPceBIyb3j47EbOvuLkOvsXQmA0IPGGs5rmrG)YY)EHljyt5h)q5nSxU0GKlOCzKCbLVCNNwwo35jLLYGjc8tjVmLLbtidqrIyTFC3QSmiGhmoiujLug1OGl(g(gSGNu6YBypsUGYLuKdQKYO)j9e8LIYOrlMcckLpbtoVhgfgbPS8Vx4sc2u(XpuEd7Llni5ckxgjxqzPdm5uR4rHrqkldMqgGIeXA)4UvzzqapyCqOskPmQrbx8n8nybpP0L3WEKCbLlPisPskJ(N0tWxkkZoJyKu2HXtpo23odo4957aBdSsXh0Qd1kPOvxxAfjNWtSPXdtpyofbIn8j9e8A11Lw5b6HZtBinKOWFpmkId2dJLrJwmfeuk7X419yfVpuw(3lCjbBk)4hkVH9YLgKCbLlJKlOCmW4LwrPfVpuwgmHmafjI1(XDRYYGaEW4GqLuszuJcU4B4BWcEsPlVH9i5ckxsrowjLr)t6j4lfLzNrmsklnTYHXtpo23oqWMvGyeXbBdSsXh0Qd1klTI6Avm1k6HZt7m4G3NVdS94y)YOrlMcckLZGdEF(oOS8Vx4sc2u(XpuEd7Llni5ckxgjxqz0co4957GYYGjKbOirS2pUBvwgeWdgheQKskJAuWfFdFdwWtkD5nShjxq5skPm7mIrs5sAb]] )

    storeDefault( [[SimC Enhancement: filler]], 'actionLists', 20180122.221851, [[d4Z(iaGEHcAteu7sPSnHcTpLeZuOKLrkMTG5deDtL43i9nHQldTtvzVs7g0(f1OasnmHmoGKZtinuGqdwKHRK6GeKtbu6yuY5ekWcjelLalgWYr8qsLNI6XkADeH0ejcXujutwvnDvUiq1Pj5zcL66uQnQKKTsKSzIY2jQUnfFMuAAebZdi4Wu9AsvJwP6VePojr0pvsQRju09akEUchIiuDCIq5AvXLLiOm3oCvKY8KOwFLlladOpW(0ezbQiRO4BAITMyBfVmVgNkpOIH(POW(0eJXUSqZtrHJkUpRkUm4qhiG)kszEsuRVYghdJJqnBtBcbHxobc5KLMOCs4CAU7eT4qAzeFEkk0d50k5K1w8YcbOcQt0Ye6upG6qszjHF10pkPmKcXYl0Vuo55gSC5NBWYcOt9aQdjLfGb0hyFAISIBfvwaoO2KjoQ4EL1TJt9lu5ObHxbkVq)p3GL71NMkUm4qhiG)kszEsuRVYa2YKTjl4g8OqT24gbnUcoYjqiNKWgOkleGkOorlll4g8OqT2yzjHF10pkPmKcXYl0Vuo55gSC5NBWYRk4g8OqT2yzbya9b2NMiR4wrLfGdQnzIJkUxzD74u)cvoAq4vGYl0)Zny5E9f7kUm4qhiG)kszEsuRVYGoNopGWBBs8XUcQv6XrjMne6ab8NtGeK5KppLCuAeIgfoYPvatoPjNaBojCo9raBzY2qNC7iu6XALECZEDojCozCmmoc1SnTjeeE50kGjNKquojCoj3jkhiGBRwhisPbqfvwiavqDIwEs8XU0bL29dQGAllj8RM(rjLHuiwEH(LYjp3GLl)CdwwhXh75uSuA3pOcQTSamG(a7ttKvCROYcWb1MmXrf3RSUDCQFHkhni8kq5f6)5gSCV(KqfxgCOdeWFfPmpjQ1x5Zdi822DvyCuIzdHoqa)5KW5eGTmzBYi0XbqC4FJGgxbh5eiKtsydu5KW5KXXW4iuZ20Mqq4LtRKtsiQSqaQG6eTSmcDCaeh(llj8RM(rjLHuiwEH(LYjp3GLl)CdwEve64aio8xwagqFG9PjYkUvuzb4GAtM4OI7vw3oo1VqLJgeEfO8c9)CdwUxFXSIldo0bc4VIuMNe16RSCNOCGaU56Df0gCjMTA9A8NtcNts8CcWwMSnze64aio8VzVoNeoNmogghHA2M2eccVCAfWKtXJzzHaub1jAzze64aio8xws4xn9JskdPqS8c9lLtEUblx(5gS8Qi0XbqC4pNaTfylladOpW(0ezf3kQSaCqTjtCuX9kRBhN6xOYrdcVcuEH(FUbl3RVySIldo0bc4VIuwiavqDIwEyd)irb1wws4xn9JskdPqS8c9lLtEUblx(5gSmBd)irb1wwagqFG9PjYkUvuzb4GAtM4OI7vw3oo1VqLJgeEfO8c9)CdwUxFXR4YGdDGa(RiL5jrT(kBCmmoc1SnTjeeE50kGjNIzuojCoj3jkhiGBRwhisPbROOCs4CsUtuoqa3Kztev3oo1hpQSqaQG6eTCWL7sh8XEzjHF10pkPmKcXYl0Vuo55gSC5NBWYXYL75uS8XEzbya9b2NMiR4wrLfGdQnzIJkUxzD74u)cvoAq4vGYl0)Zny5E9bQkUm4qhiG)kszHaub1jAzcDQhqDiPSKWVA6hLugsHy5f6xkN8CdwU8Znyzb0PEa1HKCc0wGTSamG(a7ttKvCROYcWb1MmXrf3RSUDCQFHkhni8kq5f6)5gSCV(IbvCzWHoqa)vKY8KOwFLbDozCmmoc1SnTjeeE50kGjNKqmZjqcYC68acVTjXh7kOwPhhLy2qOdeWFobsqMt(8uYrPriAu4iNwbm5KMCcS5KW5KCNOCGaUTADGiLgavuzHaub1jA5jXh7shuA3pOcQTSKWVA6hLugsHy5f6xkN8CdwU8ZnyzDeFSNtXsPD)GkO2Cc0wGTSamG(a7ttKvCROYcWb1MmXrf3RSUDCQFHkhni8kq5f6)5gSCV(SIQ4YGdDGa(RiLfcqfuNOLLfCdEuOwBSSKWVA6hLugsHy5f6xkN8CdwU8Zny5vfCdEuOwBmNaTfylladOpW(0ezf3kQSaCqTjtCuX9kRBhN6xOYrdcVcuEH(FUbl3Rx5NBWYSYOlNahU7WjAq4jrZjzQqaj9Ab]] )

    storeDefault( [[SimC Enhancement: buffs]], 'actionLists', 20180122.221851, [[dSJNgaGEiOAteKDrHTbP0(Gu0mHGy2u5MkLBtvlJOStv1EL2nW(fAuqkmmiACqq6WI(MsLbly4evhesCkkICmf1NjIfsqTuczXQYYH6HksRcsQEScpxjtKIOMkrAYuA6QCrc4vqs6YixNuTrkQ2kfLntkBhcDAsEgKQMgKuMhKkVwrCikcJMqToiOCsksFhcCnijoVsv)La9Bqpf1DUslBYKwQ7UkC5F6PYSYpngeaiobdYtGdHfdpDnTvzrKJYf1VmKZiuKZi3zid9Yq)8UYSCAOsNcHNNcc6xgArFzugNccwvA)ZvAzba5Zr2kCzEGvYVYx6iWz4sGD5uwYGa5Zr2yqOyWeXWtxtZWLa7YPSKHU8YO8uo1TVmgoM8uhHlBkWQg5bXLbqavEdAnlX)0tLl)tpvweCm5Pocxwe5OCr9ld58UzKLfrlOoEqRkTx5PIPXKniIKNaxFL3G2F6PY96xwLwwaq(CKTcxMhyL8RSjIHtnMOasIbHIbFsU1HHEJHogtGlgqZyqMSYO8uo1TVSMoEVGqnbtfUSPaRAKhexgabu5nO1Se)tpvU8p9uzZ1X7JbOwmGIcxwe5OCr9ld58UzKLfrlOoEqRkTx5PIPXKniIKNaxFL3G2F6PY96h9vAzba5Zr2kCzEGvYVYj(uA54msNCXPGia60mWjysmGMXaYyqOyqoMquqjdRXSHgHtNGl5kS6kJYt5u3(YdCUelOtjr8buajLnfyvJ8G4YaiGkVbTML4F6PYL)PNkpfNlXXacrjr8buajLfrokxu)YqoVBgzzr0cQJh0Qs7vEQyAmzdIi5jW1x5nO9NEQCV(rTkTSaG85iBfUmpWk5xztedpDnndnx6PdcKOtg6YlJYt5u3(YAU0theirNkBkWQg5bXLbqavEdAnlX)0tLl)tpv2Cx6PdcKOtLfrokxu)YqoVBgzzr0cQJh0Qs7vEQyAmzdIi5jW1x5nO9NEQCV(rLkTSaG85iBfUmpWk5x5lDe4meNk36GyVbbYNJSXGqXGjIHNUMMHggUUhobwdD5XGqXaIjwLphzOPJ3pvmnMGAOszuEkN62xwddx3dNaBztbw1ipiUmacOYBqRzj(NEQC5F6PYMJHR7HtGTSiYr5I6xgY5DZillIwqD8GwvAVYtftJjBqejpbU(kVbT)0tL71pAR0YcaYNJSv4Y8aRKFLF6AAgAU0theirNmWKpvGvmGUyaTXaQgdsg2yqOyyaHolebadle6febkGDzGjFQaRyaDXGKHngq9yqwzuEkN62xwZLE6Gaj6uztbw1ipiUmacOYBqRzj(NEQC5F6PYM7spDqGeDkgqJztQSiYr5I6xgY5DZillIwqD8GwvAVYtftJjBqejpbU(kVbT)0tL71)UkTSaG85iBfUmpWk5x5lDe4meNk36GyVbbYNJSXGqXWtxtZqddx3dNaRbM8PcSIb0fdOngq1yqYWgdcfddi0zHiayyHqVGiqbSldm5tfyfdOlgKmSXaQhdYkJYt5u3(YAy46E4eylBkWQg5bXLbqavEdAnlX)0tLl)tpv2CmCDpCcSXaAmBsLfrokxu)YqoVBgzzr0cQJh0Qs7vEQyAmzdIi5jW1x5nO9NEQCVEL5bwj)k3Rf]] )

    storeDefault( [[SimC Enhancement: asc]], 'actionLists', 20180122.221851, [[dKZgeaGEsKAtKaTlHQTrcQ9rcYmjbmBeUPq(MiStrTxQDRQ9JugfjKgMszCKqSmKQbJKgosCqr0Pir4yKYVrzHiILIOwmHworpus5PqpwjphvtKevtvKMSetxQlkuUm4zKQCDc68eOTIiTzsITtsDAv(kPQMgju9DsshwXFLunAj51kvNKaUTGRrcL7rIYNjvoejIwhjs2Ao1OYbvgHeTjXisbw3qCk90h7DMUcRNrYabmCWz6BAkYM2wI401JUEAjmIl5rPnAm5Qp2ZDQZAo1ySFejGIjXysXJ4AbncJSRGVoNYTdgf4l3AAM04ZEWyeRq6iZtamAmpbWySr2vWtJks52bJKbcy4GZ030sOTzKmWzcLlG7u3gRvbR9iMAiaFBrJrSsEcGr3ot3PgJ9JibumjgXL8O0gxmgrHP6hN3mzG3YBhIlKIXKIhX1cASWyH6QEFHBuGVCRPzsJp7bJrScPJmpbWOX8eaJkNXc0OQ)9fUrYabmCWz6BAj02msg4mHYfWDQBJ1QG1EetneGVTOXiwjpbWOBN1ZPgJ9JibumjgXL8O0gvsAuffQIkXxYHxvN40v1)96IlKcnQkinQZQp1qD4HWbCAuviLrJkDJjfpIRf04so8Q6eNUQ(VxNrb(YTMMjn(ShmgXkKoY8eaJgZtamwto8kAuvGtxv)3RZizGago4m9nTeABgjdCMq5c4o1TXAvWApIPgcW3w0yeRKNay0TZkUtng7hrcOysmIl5rPnQEK3isaX5ntgsHafG3CJjfpIRf0OQ3x4T82bJ1QG1EetneGVTOXiwH0rMNay0yEcGr9VVWB5Tdgtk1Xn2Juh01pvuM6rEJibeN3mzifcuaEZnsgiGHdotFtlH2MrYaNjuUaUtDBuGVCRPzsJp7bJrSsEcGr3oRyo1ySFejGIjXysXJ4AbnQ69fElVDWOaF5wtZKgF2dgJyfshzEcGrJ5jag1)(cVL3oqJQIQPegjdeWWbNPVPLqBZizGZekxa3PUnwRcw7rm1qa(2IgJyL8eaJUDBmpbWiEHA0Og7RMFbb4BLIg1HVCBd]] )

    storeDefault( [[SimC Elemental: default]], 'actionLists', 20261126.4, [[diKzmaqiif1IqPytOusJcGkofarTlsLHbQogGwgj6zqkY0ivHRbPuBdGY3GuOghKQZbqvwhj08ivr3dG0(ivPdssTquOhssMiKc5IqyJOuIrcqKtIsmtiLCtQ0ob5Naegkav1sHONImvu0vHuGTIs1xbOs7v8xQWGPQdlzXKYJLQjd0LvTzusFgumAaCAOEnky2O62eTBf)MWWjblNspNIPR01HKTdk9Duk15PIwpKcA(KQA)s5ammdPUVyXycZabmmdXYaI71kSHgX8qip)L5bsjCGOdeEi1AyoEDgcGBfyJmeujFiaPBfyJmKRaK9YcvYhkeIP04hmAHCfGqL8HcrDlwHn0wwy(QdGx8faDk03MxpBELODZRV(n)ILV51BZdxhAdhEiva8odUcyV8ZgTqiVrGY2VjmZMnqkdZqSmG4ETcBOrmpeYZFzEGuchi6aHhsTgMJxNHuqSyXecQKpeGVyXIjKRaK9YcvYhkeIP04hmmgYvacvYhke1Tyf2qDHGdky7rhRy7DC(LF2IRZEzHhtZR3Mxj6WBE91V53YcZxDlwEhRWbi(nVEcOnpGbpKkaENbxbSx(zJwiK3iqz73eMzZgi0uygILbe3RvydnI5HqE(lZdKs4arhi8qQ1WC86meBJhqhgaEzdbvYhcWfpGnpbWlBixbi7LfQKpuietPXpyymKRaeQKpuiva8odUcyV8ZgTqiVrGY2VjmZMnq6rygILbe3RvydnI5HqE(lZdKs4arhi8qQ1WC86m0k2lDilZERZqqL8Hyk2lBE3YS36mKRaK9YcvYhkeIP04hmmgYvacvYhke1Tyf2qAOyLvD2Betn97yf7L6Sxw4X086zZRmKkaENbxbSx(zJwiK3iqz73eMzZgi0omdXYaI71kSHgX8qip)L5bsjCGOdeEi1AyoEDgIvS9oo)YpBXdbvYhITGTV5rWV8Zw8qUcq2llujFOqiMsJFWWyixbiujFOqQa4DgCfWE5NnAHqEJaLTFtyMnBGaSWmeldiUxRWgAeZdH88xMhiLWbIoq4HuRH541ziZkSshNF5NT4HGk5drRWkBEe8l)SfpKRaK9YcvYhkeIP04hmmgYvacvYhkKkaENbxbSx(zJwiK3iqz73eMzZgi04WmeldiUxRWgAeZdH88xMhiLWbIoq4HuRH541zOZV8ZwChYYS36meujFie8l)SfV5DlZERZqUcq2llujFOqiMsJFWWyixbiujFOqQa4DgCfWE5NnAHqEJaLTFtyMnBGqpmdXYaI71kSHgX8qip)L5bsjCGOdeEi1AyoEDgcL5oW7LMqqL8HqdmV5zzV0eYvaYEzHk5dfcXuA8dggd5kaHk5dfsfaVZGRa2l)SrleYBeOS9BcZSzdeGxygILbe3RvydnI5HqE(lZdKs4arhi8qQ1WC86mKgxiaDWkkRZqqL8HyKleGnpBbL1zixbi7LfQKpuietPXpyymKRaeQKpuiQBXkSHqZn)w8pRUY0)awt)6(uA8d286RFZRHIvw1vM(hWA6xhkfAE91V57cbhuW2JUY0)awt)6Sxw4X086T5rB4HubW7m4kG9YpB0cH8gbkB)MWmB2abeEygILbe3RvydnI5HqE(lZdKs4arhi8qQ1WC86mK2TMBzapWecQKpeJ3AULb8atixbi7LfQKpuietPXpyymKRaeQKpuiQBXkSHqZn)w8pRUY0)awt)6(uA8d286RFZRHIvw1vM(hWA6xhkfcPcG3zWva7LF2Ofc5ncu2(nHz2SbciWWmeldiUxRWgAeZdH88xMhiLWbIoq4HuRH541zilQXr1xSyCWXMneujFiKOMMxDFXIP5rlSzd5kazVSqL8HiSuvZJGF5NT4k28QbeicP2cJj0uYdOSHWsvnpc(LF2IRyZRgqGGnHqmLg)GHXqUcqOs(qewQQ5rWV8ZwCfBE1aceHOUfRWgQ6lg274ZL4BAE928kBE2AZd408vFXWEhFUeFtZR3MxzZRV(nF1xmS3XNlX3086T5v28aYHubW7m4kG9YpB0cH8gbkB)MWmB2abuzygILbe3RvydnI5HqE(lZdKs4arhi8qQ1WC86mKf14O6lwmo4yZgcQKpesutZRUVyX08Of2SHCfGSxwOs(qewQQ5rWV8ZwCfBEdEGH)MVm9qQTWycnL8akBiSuvZJGF5NT4k28g8ad)nFz6SjeIP04hmmgYvacvYhIWsvnpc(LF2IRyZBWdm838LPhI6wScBOT4FwDLP)bSM(19P04hmKkaENbxbSx(zJwiK3iqz73eMzZgiGOPWmeldiUxRWgAeZdH88xMhiLWbIoq4HuRH541zilQXr1xSyCWXMneujFiKOMMxDFXIP5rlSzd5kazVSqL8HiSuvZJGF5NT4k28g8ad)npM1qQTWycnL8akBiSuvZJGF5NT4k28g8ad)npMv2ecXuA8dggd5kaHk5dryPQMhb)YpBXvS5n4bg(BEmRHOUfRWgAl(NvhUFwrzDQ7tPXpyiva8odUcyV8ZgTqiVrGY2VjmZMnqa1JWmeldiUxRWgAeZdH88xMhiLWbIoq4HuRH541zilQXr1xSyCWXMneujFiKOMMxDFXIP5rlSzd5kazVSqL8HiSuvZJGF5NT4k28g8ad)np3gsTfgtOPKhqzdHLQAEe8l)SfxXM3Ghy4V55w2ecXuA8dggd5kaHk5dryPQMhb)YpBXvS5n4bg(BEUne1Tyf2qBX)S64yyayh8aJdRau3NsJFWqQa4DgCfWE5NnAHqEJaLTFtyMnB2qip)L5bsjCLagqGkbmD6riOs(qewQQ5rWV8ZwCfBEWZAHIVHifEhxCmAyTyXeiLaMYqOrN1cfFdJzta]] )

    storeDefault( [[SimC Elemental: precombat]], 'actionLists', 20261126.4, [[d8c0caGFf4GcYcPipKIAIQI4IiYgru6KQsDtuzNuAOQcSuf5PGPkWwvvzVK)IQ0GfuhMQfJWJH0KH4YsBgrXWuuJwvvNwONPksVwvXSr62OSBO(TkhJcltHwUs9CLmDrBdr12vLmovLgoQI1PkO1RkKPPkQZJQAxQc11vqldfiieAgp8sbYAOabVXirupVTa8HRGPsRVQSJZgFnMfeIisJjFb5LLXlZxz38fyDwfeCzzdcZ5RSB(c4oKF(26SkqajStqlImjG7qSoRcey(Fr)WDVkR4uecM66gUr7sbkvk7Oce8gJer982cWhUcMkT(QYooB81ywqiIinM8fqM4U8wAzfNovG1zvazJ7oimjAzfNova3H8Z3wNvbciHDcArKjbChI1zvGaZ)l6hU7vzfNIqWux3WnAxkqPszFQce8gJer982cWhUcMkT(QYooB81ywqiIinM8fWZLXdlW6Sk4bxgpSaUd5NVToRceqc7e0Iitc4oeRZQabM)x0pC3RYkofHGPUUHB0UuGsLY(Sce8gJer982cWhUcMkT(QYooB81ywqiIinM8fuAzfNoLxcQVsbwNvbKOLvC60bHnr9vkG7q(5BRZQabKWobTiYKaUdX6SkqG5)f9d39QSItriyQRB4gTlfOuPsbtLwFvzhNhj3WyK8h)SaRZQaiYmpimjAzfNo9HdcZZUOhJWtbapfn604J8mEyzhjFuWtkz8H0uMukba]] )

    storeDefault( [[SimC Elemental: single lr]], 'actionLists', 20261213.3, [[d8dsyaGFuTlL4GiOfQu6HuiteHK4IiuBebsxgmFc4KcL(SGgnfntHkDtL0or06eQO61urJJaTuQupL0uPu2ovyRujDDHmDfpxKNHa1YukoMadJc2RQ)sjhIGshwQftOhlQjlPnrq2Ss1OqaNsOQtt0RqijnlHkkZwIBtv7gYVHA4uQoobvlhPPjurUgceBJGIVjuHVJqCoesCEkuRhHKAEiK6Ecf7JkXGr5hCBxv7qw2fjrDpsm6KBeMnxjQa7Duz(2RUHc0j4KBmSryc2eqWle8vY2dxvP3ioJ4c4b00L4ColjrHfGZk0ReMhjgLUTtgCBxDdjCendPB7ZvY2dxjOL2dCMAIZoVglQkZ9GPxryeCLqrzrogFDV0EWkzIZoVQzQ0(Cvy5SrMDkrHCMacWzv8SSxApyLmXzNluW3suIZi6y4SWC96kU6AtjBpC96kUs2E46v3qb6eCYngcemWWvIrTybQF7vJmHSZvSdWdO5IFo5MB7QBiHJOziDBFUsmQflq9BVglQkZ9GPxryeCLqrzrogFTidnhKefAjIlZvntL2NRqbSsoTQrE7xxXvxBkz7HRxDdfOtWj3yiqWadxxXvY2dxVs2E4ACLHMdsIc5ST4YC1iti7Cf7a8aAU4NtsW32v3qchrZq62(CLyulwG63EnwuvM7btVIWi4kHIYICm(kuapGMUyjw60C1iti7Cf7a8aAU4v3qb6eCYngcemWWvY2dxjUaEanDHZ2w60CDfxjBpC96kU6AtjBpC9ZjJt32v3qchrZq62(CLS9WvIB6yk8O2jCnwuvM7btVIWi4kHIYICm(k00Xu4rTt4QMPs7ZvXO99fiBIHKfE3AmbRqk0JvkcvbQefUezNZeIZiaNjgTVVanDmbKvAOakCmxISZzciaNjgTVVaztmKSW7wJjyfsHESsrOkqLOWLAeThjgXzeDmCgbZzciaN5BOKgk2VKJOuanCMlXWzbbXbNfpNjGaCgb4mXO99fOPJjGSsdfqHJ5sKDotab4mFdL0qX(LCeLcOHZCjgolWqCIZeqaoty5SMoY9opljIaLIefA5BOKgk2VaOwSavotioZ3qjnuSFjhrPaA4mxIHZIdIcNfpNjeN15r6aSae4LqIZCHZc4mH4mHLZaHhjTBhQlq2edjl8U1ycwHuOhRueQcujk86kU6AtjBpC96kUs2E46v3qb6eCYngcemWWvIrTybQF7vJmHSZvSdWdO5IFojb52U6gs4iAgs32NRKThUsCthtotnXzNxJfvL5EW0RimcUsOOSihJVcnDmTsM4SZRAMkTpxjaN5BOKgk2VKJOuanCMlXWzbbXbNjGaCMWYznDK7DEwsebkfjk0Y3qjnuSFbqTybQCMqCMVHsAOy)soIsb0WzUedNru2WzXZzcXzeGZ68iDawac8siXzXWzbCMacWzGWJK2Td1fiBIHKfE3AmbRqk0JvkcvbQefYzXFDfxDTPKThUEDfxjBpC9QBOaDco5gdbcgy4kXOwSa1V9QrMq25k2b4b0CXpNuyUTRUHeoIMH0T95kz7HR6GPENayhOxJfvL5EW0RimcUsOOSihJVMgm17ea7a9QMPs7ZvHLZeJ23x6ugq1gLHLi7xxXvxBkz7HRxxXvY2dxV6gkqNGtUXqGGbgUsmQflq9BVAKjKDUIDaEanx8ZjJJB7QBiHJOziDBFUs2E4ACLcpsw5S1o03CMn8a(RXIQYCpy6vegbxjuuwKJXxlsHhjRw(o03wdEa)vntL2NRxxXvxBkz7HRxxXvY2dxV6gkqNGtUXqGGbgUsmQflq9BVAKjKDUIDaEanx8Zjf82U6gs4iAgs32NRKThUg32rZzBJOP5ASOQm3dMEfHrWvcfLf5y81s7OTeJOP5QMPs7Z1kEw2lThSsM4SZfk4BjkXzUWz5onwJ0dCMqCwgJlvmrqwuOZZ1vC11Ms2E461vCLS9W1RUHc0j4KBmeiyGHReJAXcu)2RgzczNRyhGhqZf)CsIYTD1nKWr0mKUTpxjg1IfO(TxjKgMUonnegl5EmuyNcjZwSaxJfvL5EW0RimcUsOOSihJVUxApyLmXzNx1mvAFUsaoZ3qjnuSFjhrPaA4mxIHZ2yGZeIZeJ23xGc4b00fRDCokTezNZINZeIZiaNrHDkKmBXcWzXFDfxDTPKThUEDfxjBpC9QBOaDco5gdbcgy4kz7HRe0s7botnXzNxnYeYoxXoapGMl(5KbgUTRUHeoIMH0T95kz7HRe30Xu4rTt4ASOQm3dMEfHrWvcfLf5y8vOPJPWJANWvntL2NRIr77lq2edjl8U1ycwHuOhRueQcujkCjYoNjeNraoZ3qjnuSFjhrPaA4mxIHZccc4mbeGZewoRPJCVZZsIiqPirHw(gkPHI9laQflqLZeIZ8nusdf7xYrukGgoZLy4mbfgotab4mq4rs72H6YycwvidshanzjwW4QL9opCMqCMVHsAOy)soIsb0WzUWzcsq4mH4SPlaAw69bOjtC25cGAXcu5S4VUIRU2uY2dxVUIRKThUE1nuGobNCJHabdmCLyulwG63E1iti7Cf7a8aAU4NtgeCBxDdjCendPB7ZvY2dxjUPJjNPM4SZRXIQYCpy6vegbxjuuwKJXxHMoMwjtC25vntL2NReGZ68iDawac8siXzXWzbCMacWzGWJK2Td1fiBIHKfE3AmbRqk0JvkcvbQefYzXZzcXzeGZ8nusdf7xYrukGgoZLy4SGGaotab4mHLZA6i378SKicuksuOLVHsAOy)cGAXcu5mH4mFdL0qX(LCeLcOHZCjgotqHHZeqaodeEK0UDOUmMGvfYG0bqtwIfmUAzVZdNjeNnDbqZsVpanzIZoxaulwGkNjeNraoZ3qjnuSFjhrPaA4mx4mbjiCMqCgi8iPD7qDbYMyizH3TgtWkKc9yLIqvGkrHCMacWz(gkPHI9l5ikfqdN5cNfhg4mH4mq4rs72H6sYJlvGkrHwMqtholEol(RR4QRnLS9W1RR4kz7HRxDdfOtWj3yiqWadxjg1IfO(TxnYeYoxXoapGMl(5KbBUTRUHeoIMH0T95kz7HR2Wd45S1ona14RXIQYCpy6vegbxjuuwKJXxh8aElFNgGA8vntL2NRIr77luiHrnkdwdEa)cf8TeL4mIMZcmWzciaNraotmAFFHcjmQrzWAWd4xOGVLOeNr0Cgb4mXO99LoLbuTrzyPgr7rIrCgrvolJXLkMiOLoLbuTrzyHc(wIsCw8CMqCwgJlvmrqlDkdOAJYWcf8TeL4mIMZciiCw8xxXvxBkz7HRxxXvY2dxV6gkqNGtUXqGGbgUsmQflq9BVAKjKDUIDaEanx8Zjdi4B7QBiHJOziDBFUsmQflq9BVsinmDDAAimwY9yQGy0((srgAoijk0IIRlvmrqxJfvL5EW0RimcUsOOSihJVwKHMdsIcTeXL5QMPs7ZvcWzIr77l2XebOw4DRXeS8nusdf7xISZzcXzDEKoalabEjK4mIMZiyolEotioJaCwfeJ23xkYqZbjrHwuCDPIjcIZI)6kU6AtjBpC96kUs2E46v3qb6eCYngcemWWvY2dxJRm0CqsuiNTfxMRgzczNRyhGhqZf)CYG40TD1nKWr0mKUTpxjBpCnUYqZbjrHC2wCzUglQkZ9GPxryeCLqrzrogFTidnhKefAjIlZvntL2NRIr77l2XebOw4DRXeS8nusdf7xISZzcXzDEKoalabEjK4mIMZi4RR4QRnLS9W1RR4kz7HRxDdfOtWj3yiqWadxjg1IfO(TxnYeYoxXoapGMl(5KbeKB7QBiHJOziDBFUsmQflq9BVsinmDDAAimwY9yQGy0((srgAoijk0IIRlvmrqxJfvL5EW0RimcUsOOSihJVwAhTLi0(RAMkTpxjaN15r6aSae4LqIZCHZc4mH4SopshGfGaVesCMlCwaNfpNjeNraoRcIr77lfzO5GKOqlkUUuXebXzXFDfxDTPKThUEDfxjBpC9QBOaDco5gdbcgy4kz7HRXTD0C2wO9xnYeYoxXoapGMl(5KbcZTD1nKWr0mKUTpxjBpCnUTJMZ2cT)ASOQm3dMEfHrWvcfLf5y81s7OTeH2FvZuP95ANhPdWcqGxcjoZfolGZeIZ68iDawac8siXzUWzbxxXvxBkz7HRxxXvY2dxV6gkqNGtUXqGGbgUsmQflq9BVAKjKDUIDaEanx8ZjdIJB7QBiHJOziDBFUsmQflq9BVsinmDDAAimwY9yQGy0((srgAoijk0IIRlvmrqxJfvL5EW0RimcUsOOSihJVMnBjYQidnhKefEvZuP95kb4SopshGfGaVesCMlCwaNjeN15r6aSae4LqIZCHZc4S45mH4mcWzvqmAFFPidnhKefArX1LkMiiol(RR4QRnLS9W1RR4kz7HRxDdfOtWj3yiqWadxjBpC1iZwI4S4kdnhKefE1iti7Cf7a8aAU4Ntgi4TD1nKWr0mKUTpxjBpC1iZwI4S4kdnhKefEnwuvM7btVIWi4kHIYICm(A2SLiRIm0Cqsu4vntL2NRDEKoalabEjK4mx4SaotioRZJ0bybiWlHeN5cNfCDfxDTPKThUEDfxjBpC9QBOaDco5gdbcgy4kXOwSa1V9QrMq25k2b4b0CXpNmGOCBxDdjCendPB7ZvIrTybQF7vcPHPRttdHXsUhtfeJ23xkYqZbjrHwuCDPIjc6ASOQm3dMEfHrWvcfLf5y81Im0CqsuOLiUmx1mvAFUwbXO99LIm0CqsuOffxxQyIGUUIRU2uY2dxVUIRKThUE1nuGobNCJHabdmCLS9W14kdnhKefYzBXL5QrMq25k2b4b0CXpNCJHB7QBiHJOziDBFUsmQflq9BVglQkZ9GPxryeCLqrzrogFTidnhKefAjIlZvJmHSZvSdWdO5IxDdfOtWj3yiqWadxjBpCnUYqZbjrHC2wCzUUIRKThUEDfxDTPKThU(5KBcUTRUHeoIMH0T95kXOwSa1V96kU6AtjBpC9kH0W0vp2HefgtqC200qySK7XqHDkKmBXcCnwuvM7btVIWi4kHIYICm(6EP9GvYeNDEvZuP95kf2PqYSflW1vCLS9W1RUHc0j4KBmeiyGHRRyhsu4jdUs2E4kbT0EGZutC25vJmHSZvSdWdO5B)CYnBUTRUHeoIMH0T95kXOwSa1V9kH0W0vp2HefgtW1yrvzUhm9kcJGRekklYX4RqthtRKjo786kU6AtjBpC96k2HefEYGRR4kz7HRxjBpCL4MoMCMAIZoV6gkqNGtUXqGGbgUAKjKDUIDaEanF7NtUHGVTRUHeoIMH0T95kXOwSa1V96kU6AtjBpC9kH0W0vp2HefgtW1yrvzUhm9kcJGRekklYX4R7L2dwjtC25vntL2NRttdHzPkttJYaN5cNjmxxXvY2dxV6gkqNGtUXqGGbgUUIDirHNm4kz7HRe0s7botnXzNxnYeYoxXoapGMV9ZNp)a]] )

    storeDefault( [[SimC Elemental: single if]], 'actionLists', 20261213.3, [[da0NBaqivHSjvjJcPQofrIvPkG8kvbuZsvOs7sunmI4yczzIspdPknnvb4AQc02GkX3GkvJdj6CQcL1PkuX8GkL7rj1(efDqKkluv0djsnrvHQCrKWgrQItsjzMqL0nLu7eklLs5PKMkLyRIc7v5Vc1Gr1HvzXu4XImzv1LbBws(mu1OPOttvVgPmBjUnv2nk)gYWrshNiPLJ45cMUuxNO2oLQVRkOZRk16vfQQ5dvSFcVOzzkDP2JyHzzyrZYunr8u7PpsWBFIMNHxWXbhb)J68QY5G4GjkrlNaUZZccoUzTGJp9NkTjKOvJSdoG1ZykDg(IVFpTQCoioyIs0MIDoyk9uohi4QjkrBkfSZOa)9CAn6JDoy6uRyFF6AezkdXGP1OFghb7CW0P2GcCbyyzLerzKKP2GasMKGWSSE9WYolt1eXtTNcfioql(l7OovAtirRgzhCaRNXu6m8fF)EAXJ3SzEg(yduPNIDoykU6XB2mpdVG)ev6PuWoJc83ZP1Op25GPtTI99PRrKPmedMwJ(zCeSZbtNAdkWfGHLvseLrsMAdcizsccZY61dJENLPAI4P2tHce7RI)YoQtL2es0Qr2bhW6zmLodFX3VNwrqHooyIs0MIDoyk9qqHwWvtuI2ukyNrb(750A0h7CW0PwX((01iYugIbtRr)moc25GPtTbf4cWWYkjIYijtTbbKmjbHzz96H9aMLPyNdMsrbCaRVIG)SCHEQ0MqIwnYo4awpJP0z4l((9uOaoG1xj2OCHEkfSZOa)9CAn6JDoy6uRyFF6AezkdXGP1OFghb7CW0P2GcCbyyzLerzKKP2GasMKGWSSE9WEWzzQMiEQ9ud5QQCizIGqmQkUnHy8e464Gm7depdFUmvb)LGtFb3qUQkhosBcS4qtag(2mxMQGJdocUHCvvoKmrqigvf3MqmEcCDCqM9bINHp)ltU2JycoUzTGtVcoo4i4UdkHMGC5jzcbyTGNP1cEueUl4srWXbhbN(cUHCvvoCK2eyXHMam8TzUmvbhhCeC3bLqtqU8KmHaSwWZ0AbpsYdqWXbhb)rc(rAF1L68WdHsXZWh7oOeAcYLdSZOaFb)LG7oOeAcYLNKjeG1cEMwl44(Jj4srWFj4xQ92HyGbopee8mf8ib)LG)ibhKQSNkv4NdjteeIrvXTjeJNaxhhKzFG4z4NkTjKOvJSdoG1ZykDg(IVFpfosBkv5Jgmf7CWukosBkv5JgmLc2zuG)EoTg9XohmDQvSVpDnImLHyW0A0pJJGDoy6uBqbUamSSsIOmsYuBqajtsqywwVEy4YSmvtep1Ek9fC3bLqtqU8KmHaSwWZ0AbpkksWXbhb)rc(rAF1L68WdHsXZWh7oOeAcYLdSZOaFb)LG7oOeAcYLNKjeG1cEMwl4pwwbxkc(lbN(c(LAVDigyGZdbb3AbpsWXbhbhKQSNkv4NdjteeIrvXTjeJNaxhhKzFG4z4fCPi4VeCd5QQC4iTjWIdnby4BZCzQtL2es0Qr2bhW6zmLodFX3VNchPnJdMOeTPyNdMsXrAtbxnrjAtPGDgf4VNtRrFSZbtNAf77txJitzigmTg9Z4iyNdMo1guGladlRKikJKm1geqYKeeML1RhgUplt1eXtTNAixvL7tqLm5DUmvb)LG7oOeAcYLNKjeG1cEMwl4zLi4Ve8hj4gYvv5xibS)XsqUmvb)LGBixvLdhPnbwCOjadFBMltDQ0MqIwnYo4awpJP0z4l((90kck0XbtuI2uSZbtPhck0cUAIs0Msb7mkWFpNwJ(yNdMo1k23NUgrMYqmyAn6NXrWohmDQnOaxagwwjrugjzQniGKjjimlRxpmkNLPAI4P2tPVG7oOeAcYLNKjeG1cEMwl4rr4UGJdoc(Je8J0(Ql15HhcLINHp2Dqj0eKlhyNrb(c(lb3Dqj0eKlpjtiaRf8mTwWFSScUue8xco9f8l1E7qmWaNhccU1cEKGJdocoivzpvQWphsMiieJQIBtigpbUooiZ(aXZWl4szQ0MqIwnYo4awpJP0z4l((9u4iTzCWeLOnf7CWukosBk4QjkrBkfSZOa)9CAn6JDoy6uRyFF6AezkdXGP1OFghb7CW0P2GcCbyyzLerzKKP2GasMKGWSSE9WESzzQMiEQ90pQZRkNdIdMOeTCc4opli4zk4Pl0XT3bc(lbpHqLp6HSycCPwWFj4UdkHMGC5jzcbyTGJBcEuKKPsBcjA1i7Gdy9mMsNHV473tlN9l2qMe6PyNdMIRN9tWFktc9ukyNrb(750A0h7CW0PwX((01iYugIbtRr)moc25GPtTbf4cWWYkjIYijtTbbKmjbHzz96HfjzwMQjINAp9rcUHCvv(fsa7FSeKltDQ0MqIwnYo4awpJP0z4l((90qJioAaqfitXohmvBeXrdaQazkfSZOa)9CAn6JDoy6uRyFF6AezkdXGP1OFghb7CW0P2GcCbyyzLerzKKP2GasMKGWSSE9WIIMLPAI4P2tPVG7oOeAcYLNKjeG1coUzTGhjjsWFj4hP9vxQZdpekfpdFS7GsOjixoWoJc8fCCWrWFKGFK2xDPop8qOu8m8XUdkHMGC5a7mkWxWFj4UdkHMGC5jzcbyTGJBwl44oUi4srWFj4psWnKRQYVqcy)JLGCzQtL2es0Qr2bhW6zmLodFX3VN6tqLm59uSZbtTkbvYK3tPGDgf4VNtRrFSZbtNAf77txJitzigmTg9Z4iyNdMo1guGladlRKikJKm1geqYKeeML1Rhwu2zzQMiEQ90PsBcjA1i7Gdy9mMsNHV473tlEPk7)XUdV7IBudUPyNdMIREPk7)cE9H3DcUfudUPuWoJc83ZP1Op25GPtTI99PRrKPmedMwJ(zCeSZbtNAdkWfGHLvseLrsMAdcizsccZY61dlIENLPAI4P2tnKRQYPIEiqIrvXTje7oOeAcYLltvWFj4gYvv5HgrC0aGkqYLPk4Ve8l1E7qmWaNhccoUj407uPnHeTAKDWbSEgtPZWx897PfpEZM5z4JnqLEk25GP4QhVzZ8m8c(tuPNsb7mkWFpNwJ(yNdMo1k23NUgrMYqmyAn6NXrWohmDQnOaxagwwjrugjzQniGKjjimlRxpSOhWSmvtep1E6h15vLZbXbtuIwobCNNfe8mf80f6427ab)LGNqOYh9qwmbUupvAtirRgzhCaRNXu6m8fF)EA5SFXgYKqpf7CWuC9SFc(tzsONsb7mkWFpNwJ(yNdMo1k23NUgrMYqmyAn6NXrWohmDQnOaxagwwjrugjzQniGKjjimlRxpSOhCwMQjINAp1qUQk3NGkzY7CzQc(lbN(co9fC3bLqtqU8KmHaSwWZ0AbpRebxkcoo4i4gYvv5(eujtENta35zbbh3eC6l4r5pOG)aj4bQqPeBEHge8hib3qUQk3NGkzY78qFjAc(dSGhj4srWLYuPnHeTAKDWbSEgtPZWx897PveuOJdMOeTPyNdMspeuOfC1eLOnLc2zuG)EoTg9XohmDQvSVpDnImLHyW0A0pJJGDoy6uBqbUamSSsIOmsYuBqajtsqywwVEyr4YSmvtep1Ek9fC3bLqtqU8KmHaSwWZ0AbpReb)LGBixvLdfWbS(kXvOKCixMQGlfb)LGtFbNaveiyEgfqWLYu6i4dt7JGh6yFL1eOIabZZOatPZWx897PvLZbXbtuI2uSZbtPNY5abxnrjAtL2es0Qr2bhW6zmLc2zuG)EoTg9XohmDQvSVpDnImLHyW0A0pJJGDoy6uBqbUamSSsIOmsYuBqajtsqywwVEyr4(Smvtep1EQHCvvoKmrqigvf3MqmEcCDCqM9bINHpxMQG)sWPVG7oOeAcYLNKjeG1cEMwl4rrrcoo4i4psWps7RUuNhEiukEg(y3bLqtqUCGDgf4l4VeC3bLqtqU8KmHaSwWZ0AbNsCrWXbhbhKQSNkv4N3Mq8hsG3oqcXgfe6ht9sTG)sWDhucnb5YtYecWAbptbNYhuWFj49vawNFvnqcMOeTCGDgf4l4szQ0MqIwnYo4awpJP0z4l((9u4iTPuLpAWuSZbtP4iTPuLpAWukyNrb(750A0h7CW0PwX((01iYugIbtRr)moc25GPtTbf4cWWYkjIYijtTbbKmjbHzz96Hfr5SmTgz3ZWpSOPuWoJc83ZPsBcjA1i7Gdy9Eof7CWu6HGcTGRMOeTPAI4P2tnKRQY9jOsM8oxM6uRyFF6AezkdXGP0rWhM6q29m8whnTg9XohmDkDg(IVFpTIGcDCWeLOnTg9Z4iyNdMo1guGladlRKikJKm1geqYKeeML1Rhw0Jnlt1eXtTNsFb)sT3oedmW5HGGBTGhj44GJGdsv2tLk8ZHKjccXOQ42eIXtGRJdYSpq8m8cUue8xco9fC3bLqtqU8KmHaSwWZ0AbpkksWXbhb)rc(rAF1L68WdHsXZWh7oOeAcYLdSZOaFb)LG7oOeAcYLNKjeG1cEMwl4uIlcoo4i4GuL9uPc)82eI)qc82bsi2OGq)yQxQf8xcEFfG15xvdKGjkrlhyNrb(c(lbN(cU7GsOjixEsMqawl4zk4u(Gc(lbhKQSNkv4NdjteeIrvXTjeJNaxhhKzFG4z4fCCWrWDhucnb5YtYecWAbptbh3Li4VeCqQYEQuHFEWHkFG4z4JnHJ0cUueCPmvAtirRgzhCaRNXu6m8fF)EkCK2moyIs0MIDoykfhPnfC1eLOnLc2zuG)EoTg9XohmDQvSVpDnImLHyW0A0pJJGDoy6uBqbUamSSsIOmsYuBqajtsqywwVEyzLmlt1eXtTNAixvLtGaIDSee3OgC5eWDEwqWXnbpsYuPnHeTAKDWbSEgtPZWx897PnQbxS7cnqEpf7CWulOgCcE9fAG8EkfSZOa)9CAn6JDoy6uRyFF6AezkdXGP1OFghb7CW0P2GcCbyyzLerzKKP2GasMKGWSSE9WYgnlt1eXtTNAixvLtf9qGeJQIBti2Dqj0eKlxMQG)sWVu7TdXadCEii44MGtVtL2es0Qr2bhW6zmLodFX3VNw84nBMNHp2av6PyNdMIRE8MnZZWl4prLEkfSZOa)9CAn6JDoy6uRyFF6AezkdXGP1OFghb7CW0P2GcCbyyzLerzKKP2GasMKGWSSE9WYMDwMQjINAp9sT3oedmW5HGGNPGhj4Ve8l1E7qmWaNhccEMcE0uPnHeTAKDWbSEgtPZWx897PLZ(fBaNBk25GP46z)e8NW5Msb7mkWFpNwJ(yNdMo1k23NUgrMYqmyAn6NXrWohmDQnOaxagwwjrugjzQniGKjjimlRxpSS07Smvtep1E6LAVDigyGZdbbptbpsWFj4xQ92HyGbopee8mf8OPsBcjA1i7Gdy9mMsNHV473ttMNNfx84nBMNHFk25GPsBEEMGJRE8MnZZWpLc2zuG)EoTg9XohmDQvSVpDnImLHyW0A0pJJGDoy6uBqbUamSSsIOmsYuBqajtsqywwVEyzFaZYuSZbtXvpEZM5z4f8NOspvAtirRgzhCaRNXu6m8fF)EAXJ3SzEg(yduPNsb7mkWFpNwJ(yNdMo1k23NUgrMYqmyAn6NXrWohmDQnOaxagwwjrugjzQniGKjjimlRxpSSp4SmTgz3ZWpSOPuWoJc83ZPsBcjA1i7Gdy9Eof7CWu6PCoqWvtuI2unr8u7PeOIabZZOatTI99PRrKPmedMshbFyQdz3ZWBD0JBFe8qh7RSMaveiyEgfyAn6JDoy6u6m8fF)EAv5CqCWeLOnTg9Z4iyNdMo1guGladlRKikJKm1geqYKeeML1RhwwCzwMwJS7z4hw0ukyNrb(75u6i4dtDi7EgERJMsNHV473tHJ0MXbtuI2uSZbtP4iTPGRMOeTPwX((01iYugIbtL2es0Qr2bhW69CAn6JDoy60A0pJJGDoy6uBqbUamSSsIOmsYuBqajtsqywwVEyzX9zzAnYUNHFyrtPGDgf4VNtL2es0Qr2bhW69Ck25GP0t5CGGRMOeTPAI4P2t7JGh68Vp0hlbcEMcoUm1k23NUgrMYqmykDe8HPoKDpdV1rtRrFSZbtNsNHV473tRkNdIdMOeTP1OFghb7CW0P2GcCbyyzLerzKKP2GasMKGWSSE96Pkvi5VI)X)ApInSS4s2PyNdMQEN0coffWbS(kpocEWZWxab3xn1guGladlRKS4su2i6nNEN(4bvNCP3Z1Ba]] )

    storeDefault( [[SimC Elemental: AOE]], 'actionLists', 20261126.4, [[d4tykaGFs5GeXcjupurzIsPexurSrPuLHHGlR6KiPgTenkfjzMkQ6Me1oLQFkLk51eY5jGLIepfAQkv3wKTIKmoeX2rORRuMoWZvy5KSmI0EP(lI6qksQdlSyK6XkzYsAtisTzc6ZsXPKsvDAunCc0SKsfnBrTlPKDd63OCmjCCfP6zksyAsP4AsPcBtrfFtkvQVRiLZjLszDsPKwVukvZtrLUhIK9PirdMuTl8UrjlaNbhE39cVBKAyLVcatzeYG3iLNFmU7sjuqsbbJsO5zoqaJdatLe9l4vg7r6gratLe9l4vgLzvQcvps3OXjWGo)QfBuMv7r6gnoR8lrYmIpDiW0gP8bBtT(W7gyG7s9UrQHv(kamLridEJuE(X4UlLqbjfemkHMN5abmgJ1H1aUUXEKUrjJ1H1aUUrzwLQq1J0nACcmOZVAXgLz1EKUrJZk)sKmJ4thcmTrkFW2uRp8Ubg4(u4DJudR8vaykJqg8gP88JXDxkHcskiyucnpZbcymZN(gVsofnPGmGbEYyps3488PVXRA6Yrtk003zGNmkZQufQEKUrJtGbD(vl2OmR2J0nACw5xIKzeF6qGPns5d2MA9H3nWa3BJ3nsnSYxbGPmczWBKYZpg3DPekiPGGrj08mhiGrH5iDYJs2sKXEKUX2lhPRPJLSLiJYSkvHQhPB0OevZWiiunhqMlKuQlu9rzqNVXjWGo)QfBuMv7r6gnIlfxqGXPstpwaoXt(WN4FOPpxn92OPtAn9u88aOyPwRnL6qGM(usknDPe00BFnDsRPpvA6Qlu9rzqNVME7BCw5xIKzeF6qGPns5d2MA9H3nWa3BhE3i1WkFfaMYiKbVrkp)yC3LsOGKccgLqZZCGagFOaLtFleDJ9iDJtcfOC6BHOBuMvPku9iDJgNad68RwSrzwThPB04SYVejZi(0HatBKYhSn16dVBGbUphVBKAyLVcatzeYG3iLNFmU7sjuqsbbJsO5zoqaJ5GyqMEtnag7r6gNpigA6I3udGrzwLQq1J0nACcmOZVAXgLz1EKUrJ4sXfeySYaTeMJ0jpkzlrTupfC4qtFk10xXaqgWtxtN0A60Bcf2khedYJnvZBTjOMoP10NAnDqKpe0kZBkbqoSHSIvBDyqNFvtN0A6XcWjEYh(e)dn95QP3gJZk)sKmJ4thcmTrkFW2uRp8Ubg4E727gPgw5RaWugHm4ns55hJ7UucfKuqWOeAEMdeW4ZpDiiYKPZXayShPBCs(PdbrwtxCogaJYSkvHQhPB04eyqNF1InkZQ9iDJgXLIliW4uRPdI8HGwzEtjaYHnKvSARdd68RA6KwtpwaoXt(WN4FOPpxn92yCw5xIKzeF6qGPns5d2MA9H3nWa3jX7gPgw5RaWugHm4ns55hJ7UucfKuqWOeAEMdeWyoigKPFKm2J0noFqm00f)izuMvPku9iDJgLOAggbHQ5aYCHKQE6nHcBL5nLaih2qwXQTQSPbnobg05xTyJYSAps3OrCP4ccmwp9MqHTY8MsaKdBiRy1wv20GgNv(LizgXNoeyAJu(GTPwF4DdmW92M3nsnSYxbGPmczWBKYZpg3DPekiPGGrj08mhiGXCqmit)izShPBC(GyOPl(rYOmRsvO6r6gnobg05xTyJYSAps3OXzLFjsMr8PdbM2iLpyBQ1hE3adCVGG3nsnSYxbGPmczWBKYZpg3DPekiPGGrj08mhiGXvzWHKZ8MsaKdBm2J0noRm4qn955nLaih2yuMvPku9iDJgLOAggbHQ5aYCHKQE6nHcBL5nLaih2qwXQTQSPbnobg05xTyJYSAps3OrCP4ccmwp9MqHTY8MsaKdBiRy1wv20GgNv(LizgXNoeyAJu(GTPwF4DdmW9IcVBKAyLVcatzeYG3iLNFmU7sjuqsbbJsO5zoqaJRYGdjN5nLaih2yShPBCwzWHA6ZZBkbqoSXOmRsvO6r6gnobg05xTyJYSAps3OXzLFjsMr8PdbM2iLpyBQ1hE3adCVqQ3nsnSYxbGPmczWBKYZpg3DPekiPGGrj08mhiGXCqmitVPgaJ9iDJZhednDXBQbWOmRsvO6r6gnkr1mmMye5WgsvyCcmOZVAXgLz1EKUrJYmICyJ7fgNv(LizgXNoeyXgP8bBtT(W7gyG7ftH3nsnSYxbGPmczWBKYZpg3DPekiPGGrj08mhiGrH5iDYJs2sKXEKUX2lhPRPJLSLiJYSkvHQhPB0OevZWyIrKdBivr7eeQMdiZfsk1fQ(OmOZ34eyqNF1InkZQ9iDJgXLIliWO6cvFug05BuMrKdBCVW4SYVejZi(0Hal2iLpyBQ1hE3admWiLNFmU7sjiDoffsNtR2yShPBe5PzA6tYpDiiYTvnDjTRjgrb)IhzEBpaCg0DPZrQX2YfgBzGfBGna]] )

    storeDefault( [[SimC Elemental: single asc]], 'actionLists', 20261213.3, [[d8ZCxaGFuggHCqcLfQu5HuuMOOQIUicAJIQuxw19OO6KckJIamAbMPsv5MkXor05jQ61eLXrGwQG8ustLISDrLTkO66uy6kEUqlhvltj5yIYTP0Eb)vehsPkoSKftKhtvtwQ2ecSzLYNrOtraDAQ8krvLMLOQcZwk7sK2nu)gYWjOJtOYZuQQMMOkX1iuvBtPk9ncv57IQ4CIQQwNOkPwVOkjZtuvMVsQ9ruzWinKbMavm)4q4iyciZatGsw2dQyr)X9c7pOHEezW9pcMGb0qV9kEGCLOmbZeb6cQhEXjl7bfucXLu7DyhOIj5AUrEqRO)4EH9h0fuNSShuqdd3D(AqCqXi8b1SG7LTGYD7XdibQ65oHdOD0KU1k7tIbiVSu(TLdhzu5yujJTT0k6pUxy)t7g8ACimJsaJkagDC2ZOYzoJUxrm661mQKX2wQudH6nJ4KAiKrfiJsaJ6rOwhLhCARYvjsg84KYVTC4iJkhJkIrjGr3dJkzSTLghe3k7x45PgcHbixbMaLSSh08Uv2ZOAaYld0qpIm4(hbtWaAO3EfpqUsuMGzIaDb1dV4KL9GckH4sQ9oSduXKCn3ipOBTY(KyaYld0fuNSShuqdd3D(AqCqXi8b1SG7LTGYD7XdibQ65oHdO7HrhNxMdtKrxVMr7OjDRv2NedqEzP8BlhoYO5ZCgLOVddqUFWeOKL9GM3TYEgvdqEzGg6rKb3)iycgqd92R4bYvIYemteOlOE4fNSShuqjexsT3HDGkMKR5g5bDRv2NedqEzGUG6KL9GcAy4UZxdIdkgHpOMfCVSfuUBpEajqvp3jCa1wVfhoYM6n48JhgvoZz0vIyucyu(TLdhz08zoJkzSTLwr)X9c7FA3GxJdHzucyupc16O8GtRO)4EH9pLFB5Wrgn)YOsgBBPv0FCVW(N2n414qygnFMZODdEnoeggGmVaMaLSSh095igmyhMiJUd1gqd9iYG7FembdOHE7v8a5krzcMjc0fup8Itw2dkOeIlP27WoqftY1CJ8G2CedgSdtmrc1gqxqDYYEqbnmC35RbXbfJWhuZcUx2ck3ThpGeOQN7eoG(2tIYs6gwHWaKIpycuYYEqjSD7Xt1y0DTkoGAwW9Ywq5U94bKan0BVIhixjktWmrGUG6HxCYYEqbLqCj1Eh2bQysUMBKh03U94PAjsTkoGUG6KL9GcAy4UZxdIdkgHpOHEezW9pcMGbgGCVGjqjl7bLWIpbIZOKDqd9iYG7FembdOHE7v8a5krzcMjc0fup8Itw2dkOeIlP27WoqftY1CJ8G(IpbIZOKDqxqDYYEqbnmC35RbXbfJWhuZcUx2ck3ThpGeOQN7eoGkzSTLEFa6Xe0wYe8eI8xts0a3p3HjMAiKrjGrfaJkzSTL(IpbhNeh(XeNGudHm661mQKX2w69bOhtqBjtWtiYFnjrdC)ChMyA3GxJdHz08zoJUFgD9Ag1wVfhoYM6n48JhgvoZz0SmXJrfiJUEnJkagvYyBl9fFcoojo8JjobPgcz01RzuB9wC4iBQ3GZpEyu5mNrZeLxy01Rz09WOfFCBLFsJ55TMdtmXwVfhoYMECj1ENrjGrT1BXHJSPEdo)4HrLZCgv8YFgvGmkbmA5hxUNC8TUhzu5y0mgLagDpm6fNHtOW3tVpa9ycAlzcEcr(RjjAG7N7WeHbifpWeOKL9GsyXNagvdqEzGg6rKb3)iycgqd92R4bYvIYemteOlOE4fNSShuqjexsT3HDGkMKR5g5b9fFcsIbiVmqxqDYYEqbnmC35RbXbfJWhuZcUx2ck3ThpGeOQN7eoGkag1wVfhoYM6n48JhgvoZz0SmXJrxVMr3dJw8XTv(jnMN3AomXeB9wC4iB6XLu7DgLag1wVfhoYM6n48JhgvoZz08FfJkqgLagvamA5hxUNC8TUhzuZz0mgD9Ag9IZWju47P3hGEmbTLmbpHi)1KenW9ZDyImQaHbifembkzzpO6G4wz)cph0qpIm4(hbtWaAO3EfpqUsuMGzIaDb1dV4KL9GckH4sQ9oSduXKCn3ipOXbXTY(fEoOlOozzpOGggU781G4GIr4dQzb3lBbL72Jhqcu1ZDchqhN9mQCmQ4ZOeWO7HrLm22sRO)4EH9p1qimaz(dMaLSSh095eNHRZOlfrBXOMqZTGg6rKb3)iycgqd92R4bYvIYemteOlOE4fNSShuqjexsT3HDGkMKR5g5bT5eNHRNylI2kzqZTGUG6KL9GcAy4UZxdIdkgHpOMfCVSfuUBpEajqvp3jCafgGmteycuYYEq3NJyWGDyIm6ouBan0JidU)rWemGg6TxXdKReLjyMiqxq9WlozzpOGsiUKAVd7avmjxZnYdAZrmyWomXejuBaDb1jl7bf0WWDNVgehumcFqnl4EzlOC3E8asGQEUt4aQKX2wQquEopbTLmbpXwVfhoYMAiKrjGrLm22sJdIBL9l88udHmkbmA5hxUNC8TUhz08XO7hgGmldmbkzzpO7RYvm6odECan0JidU)rWemGg6TxXdKReLjyMiqxq9WlozzpOGsiUKAVd7avmjxZnYdARYvjsg84a6cQtw2dkOHH7oFnioOye(GAwW9Ywq5U94bKav9CNWb0oAs3AL9jXaKxwk)2YHJmQCmQVItY4SNrjGrfaJ6rOwhLhCc)LFy01RzujJTT0k6pUxy)tneYOcegGmBfycuYYEqZ7wzpJQbiVmqnl4EzlOC3E8asGg6TxXdKReLjyMiqxq9WlozzpOGsiUKAVd7avmjxZnYd6wRSpjgG8YaDb1jl7bf0WWDNVgehumcFqd9iYG7FembdOIXjgbDkoXpjUnZ5FJ)yqj1oOQN7eoGkag1wVfhoYM6n48JhgvoZz0vIyucyujJTT03U94PAjBiVrm1qiJkqgLagvamk)B8hdkP2zubcdqMTFWeOKL9GsyXNaXzuYoOHEezW9pcMGb0qV9kEGCLOmbZeb6cQhEXjl7bfucXLu7DyhOIj5AUrEqFXNaXzuYoOlOozzpOGggU781G4GIr4dQzb3lBbL72Jhqcu1ZDchqLm22sVpa9ycAlzcEcr(RjjAG7N7WetneYOeWOcGrT1BXHJSPEdo)4HrLZCgnllJrxVMr3dJw8XTv(jnMN3AomXeB9wC4iB6XLu7DgLag1wVfhoYM6n48JhgvoZzub3lJUEnJEXz4ek890j4j97Vl35XePgc1tew(HrjGrT1BXHJSPEdo)4HrLJrfu8zucy0PAhpP12CEma5LLECj1ENrfimazwEbmbkzzpOew8jGr1aKxgOHEezW9pcMGb0qV9kEGCLOmbZeb6cQhEXjl7bfucXLu7DyhOIj5AUrEqFXNGKyaYld0fuNSShuqdd3D(AqCqXi8b1SG7LTGYD7XdibQ65oHdOcGrl)4Y9KJV19iJAoJMXORxZOxCgoHcFp9(a0JjOTKj4je5VMKObUFUdtKrfiJsaJkag1wVfhoYM6n48JhgvoZz0SSmgD9AgDpmAXh3w5N0yEER5WetS1BXHJSPhxsT3zucyuB9wC4iBQ3GZpEyu5mNrfCVm661m6fNHtOW3tNGN0V)UCNhtKAiupry5hgLagDQ2XtATnNhdqEzPhxsT3zucyubWO26T4Wr2uVbNF8WOYXOck(mkbm6fNHtOW3tVpa9ycAlzcEcr(RjjAG7N7Wez01RzuB9wC4iBQ3GZpEyu5yuXteJsaJEXz4ek890Of16N7WetcEXhgvGmQaHbiZeFWeOKL9GAcn3YOlvCoxEqd9iYG7FembdOHE7v8a5krzcMjc0fup8Itw2dkOeIlP27WoqftY1CJ8GoO52eBfNZLh0fuNSShuqdd3D(AqCqXi8b1SG7LTGYD7XdibQ65oHdOsgBBP8hr4c7FYGMBt53woCKrZhJMjIrxVMrfaJkzSTLYFeHlS)jdAUnLFB5WrgnFmQayujJTT0k6pUxy)t7g8ACimJMFzupc16O8GtRO)4EH9pLFB5WrgvGmkbmQhHADuEWPv0FCVW(NYVTC4iJMpgnt8zubcdqMTxWeOKL9GUVkxXO7Ezbn0JidU)rWemGg6TxXdKReLjyMiqxq9WlozzpOGsiUKAVd7avmjxZnYdARYvjsVSGUG6KL9GcAy4UZxdIdkgHpOMfCVSfuUBpEajqvp3jCaT8Jl3to(w3JmQCmAgJsaJw(XL7jhFR7rgvogndgGmt8atGsw2d6(CedgSdtKr3HAdOHEezW9pcMGb0qV9kEGCLOmbZeb6cQhEXjl7bfucXLu7DyhOIj5AUrEqBoIbd2HjMiHAdOlOozzpOGggU781G4GIr4dQzb3lBbL72Jhqcu1ZDchqLm22sfIYZ5jOTKj4j26T4Wr2udHmkbmA5hxUNC8TUhz08XO7hgGmtqWeOKL9GAwq5Wm6(CedgSdte0qpIm4(hbtWaAO3EfpqUsuMGzIaDb1dV4KL9GckH4sQ9oSduXKCn3ipO(GYHtAoIbd2Hjc6cQtw2dkOHH7oFnioOye(GAwW9Ywq5U94bKav9CNWb0YpUCp54BDpYOYXOzmkbmA5hxUNC8TUhzu5y0myaYS8hmbkzzpO7ZrmyWomrgDhQnGAwW9Ywq5U94bKan0BVIhixjktWmrGUG6HxCYYEqbLqCj1Eh2bQysUMBKh0MJyWGDyIjsO2a6cQtw2dkOHH7oFnioOye(Gg6rKb3)iycgyaYvIatGsw2dAE3k7zuna5LbQzb3lBbL72JhyhOHE7v8a5krzcMjc0fup8Itw2dkOeIlP27WoqftY1CJ8GU1k7tIbiVmqxqDYYEqbDbLZHjcKzGggU781G4GIr4dQ65oHdO8VXFmOKAh0qpIm4(hbtWaQyCIrqTOComrZZYpMIt8tIBZC(34pgusTddqUkdmbkzzpOew8jGr1aKxgOMfCVSfuUBpEGDGg6TxXdKReLjyMiqxq9WlozzpOGsiUKAVd7avmjxZnYd6l(eKedqEzGUG6KL9GcAy4UZxdIdkgHpOlOComrGmd0qpIm4(hbtWaQyCIrqTOComrZZGbixTcmbkzzpO5DRSNr1aKxgOMfCVSfuUBpEGDGg6TxXdKReLjyMiqxq9WlozzpOGsiUKAVd7avmjxZnYd6wRSpjgG8YaDb1jl7bf0fuohMiqMbAy4UZxdIdkgHpOQN7eoGofN4N0Ulof2FgvogDVGg6rKb3)iycgqfJtmcQfLZHjAEgmWaAO3EfpqUs0Q9MTkB)P7h08ZVvgTb2bQk8Ex1C5v14qyGC1ExbkzzpOQZAgJsy72JNQLxZOrhMy7mAf9Waa]] )


    storeDefault( [[Enhancement Primary]], 'displays', 20261205.1, [[d8t1jaGFvPHtWbvslujEijAIiLCrfSrb5JckJurPtIQSmfvVKKKzIQQBssQDsPFcrdvGJkOclfPYtbtfLUkjrBvqf9vbvzSKeQFd1AvuO1HuQNl00vzVsxhjdwvCyrlwrEmKMmeUmvBMcFMegnkonrFxv51QQ0TeuPDjOQ2nIHrrhtHoUQQEMQkMgjbxdvLTPOOTtsnoffmEKQopHwpsXYj19ijKBJkZwPUJLTqKb)fOoOlfYTatcm4Va1d1owyAlPHMW24V19UtfqtHtIjReugSUWcswwKQUa9IkXe1U(CeDPGojkCLmo6VDPqsPtvljExk8NYPCeHWKdK041ooVqsPtvsKxbHDk66c5wGjvI5MYlqDqTJfskDUsqzW6clizzrQA(hcXwqePHr0pEees08W6yTMfchuoLhlBTJLTGn58cGKt57ZaHjjOoNtoA)(iODum3uEfwrpjM8(WVmEfajNY3NbctsqDoNC0(9rq7OyUP8kmqYPTJOlfOZ3Eg9ANBooZrtZFkaOAPWv4KCUkYSxTZlBHbsoTDeDPGn58cGKt57ZaHjjOoNtoA)(GWnsQ9vGoF7z0RDU54mhnn)PWk6jXK3h(LXRai5u((mqyscQZ5KJ2VpiCJKAF96viYG)uMcNetIDQqKb)bFYdLzf5qxkKBbMujMBkVa1d1owGqXXdftI1QcfKOyYmIXC1oYxHOGV3H2zKrjEJ1LTWuTJfuu7ybDTJfYAh7vygXyoLyIAxFoIUu4pLt5i4rqirZdRJDPqKb)rlFNIfyhuXSfKOyciKOsIIA5RGisdJOF0Y3PyTMfOhPHr0pA57uSwZcGGJkZTKM8KysTZN5pfIm4p4tEOmRdDPWLAf(fOEOtf(t5u(6wQGW5KRaAb0u4Kysim5ajnETJZlGW3Pyim5ajnETJZlKu6KhXaZkk4fMOmmkezWFWN8qzwPoCxk8NYPCektHtIjXUuWMCEHbctsqDoNCVpbAjxQfliI0Wi6hBQv4xSwZc5wGjx3FPymq9qTJfqtHtIjHWKdoXTxaPkz5NNDOaczuyNISIcEHSquYjS9vKd1(tH)uoLJGhkMasA8A5ZSWVtReugSUalYa64f2SSfgi502r0LcjLobbFV5rRANBoodQaFf(tjr)foXTxiliOLCPwKhkMeEsehtT8zwik47DODgz6uH)uoLdN42lqhVWMLTa9inmI(TsPZAnlKBbMKn1k8lq9qTJfKees08W6vckdwxGoEHnlBb2C7K79jmnMsOwZcCsY6qT)u4sTc)cHjhiPXRDCEbrKggr)wP0zTMf(DkeMCGKgV2X5f(DkeMCWjU9civjl)8Sdfe0sUulgctoqsJx748cOPWjXK1TubPGYbl7aDfUuRWVqyYviG99bss89XMAn(RWFkNYrOQLyxkezWF8iiKO5H1XUui3cmjBQv4xG6GAhlCPwHFReugSUWcswwKQMoEHnlBb6rAye9Jn1k8lwRzbum3uEbQd6uH)uoLJGhkMeEsehtT8zw4pLt5ReugSgPHr0VA5RaNKSsD4AnlGW3P4kbLbRlWImG)HqSfY9xkgdup0Lc8NXtjMO21rjMu7CZXzWCCufc)FkezWFRuhUlfulJYj5wEISIcEHPcbAjxQfFFuMcNetke15jXfq47umeMCWjU9civjl)8SdfIm4Va1dDPqKb)TsPtEedCxkKu6KvuWlmrzyuiYG)a2UuqNefoROGxiNKB5jwaHBKu7BnG)cGKt57ZaHjjOoNtoA)(GWnsQ9vi3FPymqDqxkezWFQYfNKeesIIyxkWL0VouRzHaTKl1IVpktHtIjVpRu6SaCyn3Kwsu46c5wGjbg8xG6GAhl8NsI(B4ugHtC7fYccAjxQf5HIjZ6sfmxT8zwi3cm56(lfJbQdQDSGQCxynk4OhD5jXDPaGQLcxHc)PCkNwsTJEsmPaD8cBw2cOPWjXKqyYviG99bss89XMAn(RGGwYLArEOyciPXRLpZc0xRzHl1k8leMCWjU9civjl)8SdfUuRWVa1bDQaTCJKAFDPakMBkVa1dDQGyTH78FmliI0Wi6NQwI1gUJfM2sAOjSn(Rtf0(UGYbl7aDfmWKRqa77dKK47Jn1A8xbvN0l5O4EFyLCET)ywiYG)wh6sb6rAye9JhbHenpSowRzbe(ofdHjxHa23hijX3hBQ14Vcrg8hBQv4xSlf(t5u(kbLbRlqhVWMLTGG2rXCt5TgWFbqYP89zGWKeuNZjhTFFe0okMBkVc0J0Wi6NQwI1owGlPFL6W1AwGtsa2Anl87uim5keW((ajj((ytTg)vGlPhyRDSa9inmI(PmfojMeR1SGisdJOFktHtIjXAnlqNV9m61o3C(mhNBYx4pw4pLt5i4HIjZ6sfmxT8z2Rfa]] )

    storeDefault( [[Enhancement AOE]], 'displays', 20261205.1, [[d8tUjaGFvXZf5GkXcb4HeQjIkXfPkBKs5JuQmsvvCsuXXeLxss0mrL6Mui2jv(jGgkv1rrLuTuKQEk0urXvjjSvvvsFLcPglfsAyIQ1QQsSmsQPRY5jXELUosgSs6Wkwmf9yGMSQ0Lf2mL8zcz0O0Pj67QkVgPu3cvs2fLQSBq)gXWj44ifpJK00uvPUgfQTrPQ2ofmokKy8ivwhsjRxvvlNu3dvs52OQzRu3SYumXs(8n4xaff0s(rRWbKar5)OUFNx0Cl))3Un5BzVRzrfGwwP4ygTO4s1LxKofXeOHqFXBbuupqrHy2aK2fqrifphqcmvxwrAOcQ41gbEO8FuxM6IdLEubuEff2JsOloBb2rmH3CoFd(1LvCO0ZceKLOlcaiddqJWTNnMIZwGDygTO48n4xxwrUovqfPYuxwzk6g(Oik5f)S6bzhiyWhWJwpRc6aKWBoxXfWtsGpRCltxruYl(z1dYoqWGpGhTEwf0biH3CUIEWXChVfqr6JDmPOo15zgNBF7PwDwreulfUINKp4A59QtDzk6bhZD8wafDdFueL8IFw9GSdem4d4rRN13WAO2xr6JDmPOo15zgNBF7PwDwXfWtsGpRCltxruYl(z1dYoqWGpGhTEwFdRHAF96vuPoUsTQ5fNTa7iMWBoNVbV6YkMyjFCj2JsrgpJktXHspOqS3C4sD5ftcXEBBpjwXKnrxMI66YkkQUSIM1LvCQlRxXB0IIZgbEO8FuxM6I0qfuXlh4ReCoIovafrqTu4kMKqr7O4Vqi8IjqdH(I3cOOcqlRuCCj2JsD5fPdOLvkoUe7rPU8IOqakNT8)CscSo12x1IjwYh(jpq2fVAw8gTO48n4vZI0qfuXYwkcYhWRiyrWr4KeOnc8q5)OUm1f5LWfQJuNQfPdOLvkoMrlkUuD5fPHkOIxXJWjjWubu0n8rrpi7abd(aEpRla9kshqlRuCQeqQUSI6yxuSNJXJ(IGJWjjqBe4HNYokcufmCZX5vC2cSdYs(8n4vxwrjib(lecFDzgxKgQGkE5asGO8Fu3VZlsBZfiilrxKbOp9CS7hMIjwY3IxnlMK8c7ybOxDQw0doM74TakkOL8JwHdibA0Y3JToJZlMeI922EsS1S4qPhJiHrbuKFOBXRU8IZwGDygTO48n4vxwrj8vcohrVabzj6I0ZXUFykYm7aEpR2Pjuc1LxKxcx8Qt1I(Aj)OvEwfpcNKalM0ZjjfvaAzLIBHsp1LxK2M2iWdL)J6YuxK2M2iWdpLDueOky4MJZROGwYpAfBe4HY)rDzQlMyjFQmumLWxjuuQakEJwuC2iWROpZZkoW0ZQB0AYxrAOcQ4vLasfqXel5Jd8vcohrNkGIkaTSsXXb(kbNJOt1Lx8gTO4wGGSeDraazyaAe65y3pmfbj8MZ5BWVMftSKpFdEfqrAOcQ4LdibA0Y3JToJZlsdvqflqqwIgOLvkU6mU4S)gLKVbVcOi4iCscCzlfblk2ZX4rFrAOcQapLDuKEo29dtrUN0jMane6KKaRtDEMrjpl732tDXel5BH6i1SObzsAk3YtHrrikAwKoGwwP44aFLGZr0P6Yl(g7rXgbE4PSJIavbd3CCEfFJ9OSabzj6Ima952ZgtXel5BHspCGwKAwCO0dJIqu0KYYQyIL8Hmfqr9affmkcrXXuULNsXel5t8iCscmvZIZ(Bus(g8lGIMB5))2TjF1S4SfyNL93OK8n4xxwrFTKF0kpRIhHtsGpRlu6PiEenVPwcff6IZwGDqwYNVb)6YksdLeK2)QmHNYokAwKFOBH6i1Lx8n2JInc8q5)OUm1fvzecljHa8OFojPakkbjquyaLqr1zCrAOcQGlsDaEscSi9CS7hMIGJWjjqBe4v0N5zfhy6z1nAn5RiDaTSsXTqPN6Yl(ktc7rHrrikcw8gTO4SrGhEk7OiqvWWnhNxr(HoKPU8ICjSgQ9vafbj8MZ5BWRMfPTPnc8k6Z8SIdm9S6gTM8vubOLvkovcivhxLvuql5hTchqc8NqkI9Qt18I0vhxLPQXfTiWROpZZkoW0ZQB0AYxrJm0j5P4FwzK8rDQMxmXs(Wp5bYUqDKcO4nArX5BWVMfFJ9OyJaVI(mpR4atpRUrRjFftSKpMrlkUubuKgQGkwGGSeDr65y3pmff0biH3CUfFUlIsEXpREq2bcg8b8O1ZQGoaj8MZvC2cSZY(Bus(g8QlR4Bynu7BXN7IOKx8ZQhKDGGbFapA9S(gwd1(kYlHitDQwCO0dhOfHrrikAszzveCeojbUabzj6IaaYWa0ifPdOLvkoXJWjjWuD5fvaAzLIt8iCscmvxEr6JDmPOo15QTFM6CJTxwrAOcQ4Ldib(tifXE1PAEVwa]] )

    storeDefault( [[Elemental Primary]], 'displays', 20261205.1, [[d8JQjaGFvPJPOoOszHkvpurAIkrDrsAJurFKk0ivICse63q9ssGzQQYnjbTtQ6NqyOu4OiLQwkc6PGPIORsc1wvcWxrkfJfPu54QQATkbABkH65kCEcTxPPRYGvfhw0IvspgjtgIUSWMPOpJunAu1Pj67QkVgPKBPes7sjO2nkdJknCuzzkINrczAkb5AubxhsBNenoLaA8ifRtjeRhbwoPUhsP0Tjy2u6oxYcdE8NHsJUxiTC8jWJ)muQw)CHvRKacC0I)2S2UwqeHP5ioYutpUr9UfObHP5ioYutpUr9Uf0jJEmLpOOv3lKO6uHsw09c)rd0aPtm7ajbr9ZtkKO6uXm5vGZMIHUqA54ZPyH18muAu)CHevNBmkESUWocssek8NQtYcPLJpjtn94muAu)CbApAGgJsw)Cjl4tHOaO(79r1gcb7s77JHoOWcR5vyJ6Ky27Zp54kaQ)EFuTHqWU0((yOdkSWAEfuz5Qnq29ceg2ihr9tCNx8SRRIkauAj3v4KcbT1Tx9tkzbFkefa1FVpQ2qiyxAFFwomtu7vyJ6Ky27Zp54kaQ)EFuTHqWU0((SCyMO2RGklxTbYUxGWWg5iQFI78INDDvubGsl5Uc96vazytrNy2bscI6NNuiTC85uSWAEgkvRFUWGh)bFYJIFdHA3lqt9Ufqg2uCJrXJ1firy8t1jzHbxyToT5GFk2I1LSWA9ZfOx)CbD9ZfY6N7vyWJ)muQ29c)rd0ajrgsjvEy9O7fwqmwykMPm0xGS7fqkhC2uKuKlkKferyAoIB5WMI17wGgeMMJ4woSPy9UfaUGsMwjb5jXS6NS4jfg84p4tEu8BQDVWLA6XzOuTRf(JgOXMvsNjeSRavbQK7KyMtm7ajbr9ZtkKwo(CZ(LIddLQ1pxqsHzaxsjz0R3Hccs2MA9kQWF0anqon5ojMn6EbFkefuTHqWU0((yOLcPwSaNwkKArIuygijiQ3b3c6WwyQQNuLWcuj3jXmNy2bNOnkGqXK)i6vlm4XFttUtIzJUwqsHzliglu)Sdf(JgObsIuygijiQ3b3c0ADJrXJ1firyqirhxISWqkWzJneQ1pPGklxTbYUxir1jWfwlXLR3TaNwkKArIuygTrI84R3b3cdUWADAZbFxlm4XFkiexLmKsg9r3lCPMECoXSdKee1ppPqA54tYutpodLQ1pxqYqkPYdR3yu8yDbcj64sKfitBWU3hh1yuU6Dlm4XFlh2uSaPkTJSaTwDIzhijiQFEsbreMMJ42q1z9Ufm0sHul((mn5ojMv4sn94gfO1Qtm7Gt0gfqOyYFe9Qf40sHul6eZoqsqu)8KcIimnhXrKHusLhwpQ3TWLA6X5eZUcgKVpqYgVp(uRXFf(JgObsfSp6EHbp(JidPKkpSE09c0GW0CehrgsjvEy9OE3cxQPh3gJIhRlSJGKeHcjKOJlrwGclSMNHsJUwyWJ)2u7EH)ObAGKifMrBKip(6DWTWF0an2yu8ynctZrC17qH0(LIddLQDVavYDsmBZkPZkmv1tQsybHKgGS(5c)YXnfZug6HeZQFI78c0DEEHw4jfg84Vn0d39ckLd5Q0kprsrUOqwiTC85M9lfhgknQFUaYWMIoXSdorBuaHIj)r0RwGwRoXSRGb57dKSX7Jp1A8xHbp(BdvNezM4Uwir1jPixuyf10SWGh)bKDVGoz0dsrUOqUkTYtSGqsZMA9Ufs7xkomuA09cRwjbe4Of)11cgAPqQfFFMMCNeZEF2q1zHcPLJpbE8NHsJ6Nl8hvsrRfGCaNOnkKfakTK7ku4pAGgWjAJces0XLilOGi42gCb1ryEsC3lqJ4umtzOVaz3l8hnqJLL6G6Kywbcj64sKfOsUtIzoXSRGb57dKSX7Jp1A8xbbjBd9W17wGgeMMJ42q1z9UfUutpoNy2bNOnkGqXK)i6vlCPMECgkn6AHLdZe1EDVafwynpdLQDTaYWmrT3MXVcGuy67JQnec2L2f59bzyMO2RGictZrCkyFu)IoxGgeMMJ4uW(O(5cI1VOtuKBbtm7kyq((ajB8(4tTg)vqHjnsbuH3hsPquVIClm4XFWN8O43qpC3liK0SHE46DlGmSPOtm7kyq((ajB8(4tTg)vyWJ)itn94gDVWF0an2yu8yDbcj64sKf40bfwynVnJFfaPW03hvBieSlTlY7dNoOWcR5vGk5ojMTXO4X6c7iijrOWcCAPqQfjsHzlfs68x9o4wqqYaY6DlKO6KiZetkYffwrnnlWqfisHzJ6xOc0GW0Ce30K7Ky2OE3cIimnhXnn5ojMnQ3TaHHnYru)e3jlEEIRdl8CH)ObAGKifMTuiPZF17GBVwa]] )

    storeDefault( [[Elemental AOE]], 'displays', 20261205.1, [[d8dFjaGFi65s6GkLfcHhQKmrvbxuI2iLYhjjnsLuojs5ys4LKeMjKYnrQQDsQFQQAOuPJsPkAPivEkyQi6QKeTvkvjFvjvASuQsnmLyTuQQwgj10v58eAVIRJWGvLoSIftfpgjtwv5YsTzk5ZOkJMGtt03vQETQq3sjvTlvr1Ur53qnCu54qINrPY0ufLRPkY2qQY2rvnokvLXdPADkPI1djTCkUhLQWTjXSPQtridufW7U8DdIaCgPYyePrHzGe1o6NTeWXlrfvv949nVpobe)TSQ9rogE9vJEja6IRWm(T56VGiGzy86vcn1JbrGHWm0xY6Giakenr)zdZoqIAhDH6adHzujtEb48JyBcmEoHzfwXzox(Urxea9FlRAF0yFsQ5WMA0lbe)TSQ9rJ9jPMdBQrVeWEs0eDnKrxeYa6rPdaLOH8T03kn7gpYxxttHvCMlWg1jXmKVOjRx02xGs2447VGiaDTVNAhT6Lc6vSSyxaGYi5UaNuPThl5IwDidOhLoauIgY3sFR0SB8iFFOTgc)fyJ6KygYx0K1lA6fOKno((licqx77P2rREPGEfll298IaaLrYDbYLlWx7hrBy2bsu7Oluhy8CcZkSIZCU8lJUia1WDsmBZl5XcSQutwsxGkx7928tvyf2JnHmGt0fb4fDrat0fbMOlYfyimZgJsaBcG4NK8N(OvAJmakenr)rJ9jPMdBQbrauiAIgorFhGoAQUgza7hJvwHz8BZ1FbraXFlRAFp0(rm6LaO)Bzv77H2pIrVeqsHza3qjz8I(Pavb8oSlpkHTY4e4gdV(C5xgNaOq0e9MxYJP0SlavaQH7KyMnm7ajQD0fQdufW7U8ldIaO)Bzv7tfiQrxeqsHz2pgReDXtbqHOj6Vvd3jXSAqeqpkDGsFR0SB8iF3(ldufW7BLXjGP9bwvQjlPla1WDsmZgMDWj67a)QKenA6Yakd6BLrVey8CcZMFFeRU8lJUiakenr)rJcZajQD0pBjWJoBmkbSja5VlD0uDnYavPcNV3(lJ2UaLSXX3FbrGHWmax790Ei6LaCgPYyePrHzRR87eI(PLavU27T5NQqCcOizBehoA1b(Kvo)iskY1bOcmEoHHCm86ZLFz0fbKSpj1CyZgJsaBcqhnvxJma54B2H8vvdMGl6Lavb8(dTFedqwAVjdCJHxF2WSdKO2rxOoG4VLvTVncZe9sGhDSHzhirTJUqDGhDSHzhCI(oWVkjrJMUmaNrQmgrBy2bsu7OluhOkG3xnCNeZQXjWngE9zdZUaUKiFHHvr(QhJbVhafIMO)ubIAqeOkG3PX(KuZHn1GiW45egYXWRpx(Urxe4gdV(2yucytae)KK)0NoAQUgza0JE9f29uakSIZCU8DJtauiAI(JgfMTUYVti6NwcGcrt0BmkbS53YQ2x0pfy87Jy1LFzqe4R9J4gJsaBcq(7IwPnYaFT1q4Vnx0casLviFl9TsZUXVoiF)ARHWFbqBQ3kmJFBQsmlA1lf23srXZEUDbQc49nIdhNa8LvPJ0lprsrUoGtaxJuzmIiFxnCNeZcyMtId81(r0gMDWj67a)QKenA6Yavb8UkArhj7tY4vdIavb8(gHzOXSWXjWqygsrUoGdHLvGQaEhidIaMHXRjf56aJJ0lpXadHzOXSWKICDahclRaJFFeRU8DdIaJNty287Jy1LVB0fbakJK7cuLmE(oGRrQmgrKVRgUtIziF3imtaB(rPr(ccyQhdmEoHbeW7U8DJUiakesQhTxYkCI(oGtaLb9nIdh9safjBRmA1bur3CBvUM6OBojoicig96vB3sauiAI(bPPPojMfGoAQUgzaQH7KyMnm7c4sI8fgwf5REmg8Ea0)TSQ9TryMOxcmEoHbeW7U8lJUiWngE9zdZo4e9DGFvsIgnDzGBm86ZLVBCc8qBne(licqHvCMZLFzCcOmOdKrVeq83YQ2NkquJE9fbC8survvpEpobq)3YQ2h5y41xn6Lawy2fWLe5lmSkYx9ym49a0FqxQqOG8LuQ0rB3sGQaEh2LhLWgXHdIaCgPYyePrHzR1sEcx02Te4R9JOnm7c4sI8fgwf5REmg8EGQaENCm86RgebqHOj6ngLa2eGoAQUgzaottHvCMBZfTaGuzfY3sFR0SB8RdYxottHvCMla1WDsmBJrjGnbq8ts(t)aaxtjhVe15Kyw0QPN6aksgqgT6ap6ydZUaUKiFHHvr(QhJbVhGrOqJcZQrxea9FlRAFRgUtIz1Oxci(Bzv7B1WDsmRg9sa6AFp1oA1lQPxH6LNEErauiAI(JgfMTwl5jCrB3sUea]] )


end
