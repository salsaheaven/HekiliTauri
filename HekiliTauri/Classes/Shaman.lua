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

    storeDefault( [[SimC Elemental: single lr]], 'actionLists', 20261126.4, [[d8ZsxaGFunmkYbrqlebEirQjIqs6IiuBeHexgmFIWjPs6Zcz0uyMcv6MkLDIOZtP0RPIghr0sPs9ustLs12PO2QqPRtvnDfpxKLJ0YuQ6yuLBlyVQ(lLCikf5WsTyI6XIAYkztejBwsnkLkoLqvNMWROuuzwiKeZwIDjj7gYVHA4uHJtPWZeQW0uQKUMqfTnLk13uQeFhH4CukkRJsrvRhHKAEiK6Ecf7JkXGr57D7xjmpcmkD7N072V6kAjY9GPxryeC1nuGobNCVjpj9mDLqzrrm2ETU0bWkzGZoVs2b4krP0bGZudC251n8k2Ms2b46vIrTCbwNGRB4fzhGRx1mv4yUAtC2iYofOiotcj4SfEQQlDaSsg4SZkkeAbkXzeDmCwuEDvAdi7CdBgcaAU8v3qc7tZq62)85K7V9RUIwICpy6vegbxDdfOtWj3BYtsptxjuwueJTxHcea00fl5sNMRKDaUsCbcaA6cNrqPtZ1n8k2Ms2b46vIrTCbwNGRB4fzhGRxL2aYo3WMHaGMlF1nKW(0mKU9pFozCC7xDfTe5EW0RimcU6gkqNGtU3KNKEMUsOSOigBVcnDmSHF7eUs2b4kXnDmSHF7eUUHxX2uYoaxVsmQLlW6eCDdVi7aC9QMPchZvz)66kiBGHKfU2AmaRik0JvYhTaQafv57GZKIZ2HZK9RRRGMogaYknuafngv(o4mjKGZK9RRRGSbgsw4ARXaSIOqpwjF0cOcuu1YN2JaJ4mIogolo4mjKGZcnusdfhQY(ukGgoZLy4mpVDHZINZKqcoBhot2VUUcA6yaiR0qbu0yu57GZKqcol0qjnuCOk7tPaA4mxIHZ8mTRCw8CMuCwNhHzWcqqqajoZfoZJZKIZSjodSHVWHdyvbzdmKSW1wJbyfrHESs(OfqfOORsBazNByZqaqZLV6gsyFAgs3(NpNCxV9RUIwICpy6vegbxDdfOtWj3BYtsptxjuwueJTxHMogwjdC25vYoaxjUPJbNPg4SZRB4vSnLSdW1ReJA5cSobx3WlYoaxVQzQWXCDhol0qjnuCOk7tPaA4mxIHZ882fotcj4mBIZA6iQ78uLicukcuKvOHsAO4qfGA5cS4mP4SqdL0qXHQSpLcOHZCjgoZMTNZINZKIZ2HZ68imdwaccciXzXWzECMesWzGn8foCaRkiBGHKfU2AmaRik0JvYhTaQafXzXFvAdi7CdBgcaAU8v3qc7tZq62)85KX5TF1v0sK7btVIWi4QBOaDco5EtEs6z6kHYIIyS9AAW0GtaCa0RKDaUQdMgCcGdGEDdVITPKDaUELyulxG1j46gEr2b46vntfoMR2eNj7xxx1PmGwnkdv(oUkTbKDUHndbanx(QBiH9PziD7F(CYDF7xDfTe5EW0RimcU6gkqNGtU3KNKEMUsOSOigBVwe2WxSScDuOTg8aHRKDaUgxHn8floBRJcnNzhpq46gEfBtj7aC9kXOwUaRtW1n8ISdW1RAMkCmxVkTbKDUHndbanx(QBiH9PziD7F(CYD52V6kAjY9GPxryeC1nuGobNCVjpj9mDLqzrrm2ET0MBlzFAAUs2b4ACBZnNrGpnnx3WRyBkzhGRxjg1YfyDcUUHxKDaUEvZuHJ56cpv1LoawjdC2zffcTaL4mx4SCNgRreaotkolJXLfMiilk055Q0gq25g2mea0C5RUHe2NMH0T)5ZjL82V6kAjY9GPxryeC1nuGobNCVjpj9mDLqzrrm2ETU0bWkzGZoVs2b4krP0bGZudC251n8k2Ms2b46vcPrPRttJGXsuhdfQPqYOLlWvIrTCbwNGRB4fzhGRx1mv4yUUdNfAOKgkouL9PuanCMlXWz7nXzsXzY(11vqbcaA6Ivno7NQ8DWzXZzsXz7WzuOMcjJwUaCw8xL2aYo3WMHaGMlF1nKW(0mKU9pFoPn72V6kAjY9GPxryeC1nuGobNCVjpj9mDLqzrrm2EfA6yyd)2jCLSdWvIB6yyd)2jCDdVITPKDaUELyulxG1j46gEr2b46vntfoMRY(11vq2adjlCT1yawruOhRKpAbubkQY3bNjfNTdNfAOKgkouL9PuanCMlXWzEEECMesWz2eN10ru35PkreOueOiRqdL0qXHka1YfyXzsXzHgkPHIdvzFkfqdN5smCMK7MZKqcodSHVWHdyvngG1cYGWmqtwYfmEz5OZdNjfNfAOKgkouL9PuanCMlCMKXjNjfNnDbqtvxpanzGZoRaulxGfNf)vPnGSZnSziaO5YxDdjSpndPB)ZNt6z62V6kAjY9GPxryeC1nuGobNCVjpj9mDLqzrrm2EfA6yyLmWzNxj7aCL4MogCMAGZoVUHxX2uYoaxVsmQLlW6eCDdVi7aC9QMPchZ1D4SopcZGfGGGasCwmCMhNjHeCgydFHdhWQcYgyizHRTgdWkIc9yL8rlGkqrCw8CMuC2oCwOHsAO4qv2Nsb0WzUedN555XzsibNztCwthrDNNQerGsrGIScnusdfhQaulxGfNjfNfAOKgkouL9PuanCMlXWzsUBotcj4mWg(choGv1yawlidcZanzjxW4LLJopCMuC20fanvD9a0Kbo7ScqTCbwCMuC2oCwOHsAO4qv2Nsb0WzUWzsgNCMuCgydFHdhWQcYgyizHRTgdWkIc9yL8rlGkqrCMesWzHgkPHIdvzFkfqdN5cNTlM4mP4mWg(choGvvkGllGkqrwgqtholEol(RsBazNByZqaqZLV6gsyFAgs3(NpN0Z72V6kAjY9GPxryeC1nuGobNCVjpj9mDLqzrrm2EDWdeScDAaQTxj7aC1oEGaNT1PbO2EDdVITPKDaUELyulxG1j46gEr2b46vntfoMRY(11vuiHrnkdwdEGqffcTaL4mIMZ8mXzsibNTdNj7xxxrHeg1Omyn4bcvui0cuIZiAoBhot2VUUQtzaTAugQw(0EeyeNzZXzzmUSWebv1PmGwnkdvui0cuIZINZKIZYyCzHjcQQtzaTAugQOqOfOeNr0CMxCYzXFvAdi7CdBgcaAU8v3qc7tZq62)85KE7V9RUIwICpy6vegbxDdfOtWj3BYtsptxjuwueJTxlIiJbjqrwY4YCLSdW14kImgKafXzeGlZ1n8k2Ms2b46vcPrPRttJGXsuhZcK9RRRkIiJbjqrwu8QAHjc6kXOwUaRtW1n8ISdW1RAMkCmx3HZK9RRRCGjcqTW1wJbyfAOKgkou57GZKIZ68imdwaccciXzenNfhCw8CMuC2oC2cK9RRRkIiJbjqrwu8QAHjcIZI)Q0gq25g2mea0C5RUHe2NMH0T)5Zj9IJB)QROLi3dMEfHrWv3qb6eCY9M8K0Z0vcLffXy71IiYyqcuKLmUmxj7aCnUIiJbjqrCgb4YCDdVITPKDaUELyulxG1j46gEr2b46vntfoMRY(11voWebOw4ARXaScnusdfhQ8DWzsXzDEeMblabbbK4mIMZIJRsBazNByZqaqZLV6gsyFAgs3(NpN0BxV9RUIwICpy6vegbxDdfOtWj3BYtsptxjuwueJTxlT52sg6WvYoaxJBBU5mcGoCDdVITPKDaUELqAu6600iySe1XSaz)66QIiYyqcuKffVQwyIGUsmQLlW6eCDdVi7aC9QMPchZ1D4SopcZGfGGGasCMlCMhNjfN15rygSaeeeqIZCHZ84S45mP4SD4Sfi7xxxvergdsGISO4v1cteeNf)vPnGSZnSziaO5YxDdjSpndPB)ZNt6fN3(vxrlrUhm9kcJGRUHc0j4K7n5jPNPReklkIX2RL2CBjdD4kzhGRXTn3CgbqhUUHxX2uYoaxVsmQLlW6eCDdVi7aC9QMPchZ1opcZGfGGGasCMlCMhNjfN15rygSaeeeqIZCHZ8UkTbKDUHndbanx(QBiH9PziD7F(CsVDF7xDfTe5EW0RimcU6gkqNGtU3KNKEMUsOSOigBVMnAbYQiImgKafDLSdWvPnAbIZIRiYyqcu01n8k2Ms2b46vcPrPRttJGXsuhZcK9RRRkIiJbjqrwu8QAHjc6kXOwUaRtW1n8ISdW1RAMkCmx3HZ68imdwaccciXzUWzECMuCwNhHzWcqqqajoZfoZJZINZKIZ2HZwGSFDDvrezmibkYIIxvlmrqCw8xL2aYo3WMHaGMlF1nKW(0mKU9pFoP3UC7xDfTe5EW0RimcU6gkqNGtU3KNKEMUsOSOigBVMnAbYQiImgKafDLSdWvPnAbIZIRiYyqcu01n8k2Ms2b46vIrTCbwNGRB4fzhGRx1mv4yU25rygSaeeeqIZCHZ84mP4SopcZGfGGGasCMlCM3vPnGSZnSziaO5YxDdjSpndPB)ZNt6j5TF1v0sK7btVIWi4QBOaDco5EtEs6z6kHYIIyS9ArezmibkYsgxMRKDaUgxrKXGeOioJaCzUUHxX2uYoaxVsinkDDAAemwI6ywGSFDDvrezmibkYIIxvlmrqxjg1YfyDcUUHxKDaUEvZuHJ56cK9RRRkIiJbjqrwu8QAHjc6Q0gq25g2mea0C5RUHe2NMH0T)5Zj9Sz3(vxrlrUhm9kcJGRUHc0j4K7n5jPNPReklkIX2RfrKXGeOilzCzUs2b4ACfrgdsGI4mcWL56gEfBtj7aC9kXOwUaRtW1n8ISdW1RsBazNByZqaqZLV6gsyFAgs3(NpNCVPB)QROLi3dMEfHrWv3qb6eCY9M8K0Z0vcLffXy716shaRKbo78kzhGReLshaotnWzNx3WRyBkzhGRxjKgLUgWMfOOy8iQmnncglrDmuOMcjJwUaxjg1YfyDcUUHxKDaUEvZuHJ5kfQPqYOLlW1nSzbk6KExL2aYo3WMHaGMtWv3qc7tZq62)85K79U9RUIwICpy6vegbxDdfOtWj3BYtsptxjuwueJTxHMogwjdC25vYoaxjUPJbNPg4SZRB4vSnLSdW1ResJsxdyZcuumExjg1YfyDcUUHxKDaUEDdBwGIoP3vPnGSZnSziaO5eC1nKW(0mKU9pFo5(93(vxrlrUhm9kcJGRUHc0j4K7n5jPNPReklkIX2R1LoawjdC25vYoaxjkLoaCMAGZoVUHxX2uYoaxVsinkDnGnlqrX4DLyulxG1j46gEr2b46vntfoMRttJGPAjstJYaN5cNT7RByZcu0j9UkTbKDUHndbanNGRUHe2NMH0T)5ZNRUHc0j4K7nTF3EE73D1UELSdWvveKMZiUabanDXMNZscuub4Sc9Q6aYIUiiQ7rGrNC)U3FLOku3(L5e85h]] )

    storeDefault( [[SimC Elemental: single if]], 'actionLists', 20261127.1, [[dae)AaqivHAtQsgfuuNckYQuLcELQuuZsvks7suggr5yuQLjQ6zQc00uLQ6AQcyBQsPVruHXHu5CQsvwNQuiZtvq3JsQ9jQ0brQAHQIEirvtuvkIlIe2irfDskjZuvQCtj1oHQLkepL0uPeBvuXEv(RqnyuoSklMcpwKjRQUmyZsYNHsJMIonv9AKYSL42uz3e(nKHJKoorLwoINly6sDDISDH03vfY5HcRxvkuZhjA)O6zpltPp1EKimld3EwMkVjKOvJIcoq0ZyQMiEQ90hZzTprZlWYzusjN9rDwv5CqCWeLOLra35fbo7HwZzyt)P1OFohb)CW0PrGcCby45LztNTSPwj((01iYubsatRrF8ZbtNIFoyQCwohWzQjkrBk9g(IVXyAv5CqCWeLOnLcXzuG)EonceqsKeeML1RhE(zzQ8MqIwnkk4arpJPAI4P2tnKQQYcnI4ObavGKjrLZEXzgsvvzHgrC0aGkqYiG78IaN9qodB6ZzVbodZCMHuvvwOrehnaOcKSqFjAC2BMZS5mmnTg9Z5i4NdMoncuGladpVmB6SLn1kX3NUgrMkqcyAn6JFoy6u8ZbtFNhRzl8cSC2tuPNsVHV4BmMw8ynBHxGn2av6PuioJc83ZPrGasIKGWSSE9WFWzzQ8MqIwnkk4arpJP1Op(5GPtRr)Coc(5GPtJaf4cWWZlZMoBztTs89PRrKPcKaMIFoykffWbI(kC2ZYf6P0B4l(gJPqbCGOVsSr5c9ukeNrb(750iqajrsqywwVE4V)SmvEtirRgffCGONXunr8u7PgsvvzqYebHyuvCBcXyjW1XbjXhiEb2mjQC2lodZCMHuvvgCK2eeXHMacSTzMevoJsk5mdPQQmizIGqmQkUnHySe464GK4deVaB2xICThj4ShAnN9GCgLuYzUdkHMGCzjjcbenNLR1CMTTCWzyIZOKsodZCMHuvvgCK2eeXHMacSTzMevoJsk5m3bLqtqUSKeHaIMZY1AoZw27ZzyIZEXzxQ9rHyqaope4SC5mBo7fN9yodKRKNkv4NbjteeIrvXTjeJLaxhhKeFG4fyNwJ(5Ce8ZbtNgbkWfGHNxMnD2YMAL47txJitfibmTg9XphmDk(5GPuCK2uUshnyk9g(IVXykCK2uUshnykfIZOa)9CAeiGKijimlRxp8hywMkVjKOvJIcoq0ZyQMiEQ9umZzUdkHMGCzjjcbenNLR1CMTTnNrjLC2J5SJ0(Ql1zHhbLIxGn2Dqj0eKldeNrb(C2loZDqj0eKlljriGO5SCTMZEV8CgM4SxCgM5Sl1(OqmiaNhcCM1CMnNrjLCgixjpvQWpdsMiieJQIBtiglbUooij(aXlWYzyIZEXzgsvvzWrAtqehAciW2MzsuNwJ(5Ce8ZbtNgbkWfGHNxMnD2YMAL47txJitfibmTg9XphmDk(5GPuCK2KZutuI2u6n8fFJXu4iTzCWeLOnLcXzuG)EonceqsKeeML1Rh(BNLPYBcjA1OOGde9mMQjINAp1qQQkZNGkjcgzsu5SxCM7GsOjixwsIqarZz5AnNLxgN9IZEmNzivvLDHei(Nibzsu5SxCMHuvvgCK2eeXHMacSTzMe1P1OFohb)CW0PrGcCby45LztNTSPwj((01iYubsatRrF8ZbtNIFoyQCsqHMZutuI2u6n8fFJX0kck0XbtuI2ukeNrb(750iqajrsqywwVE4YXSmvEtirRgffCGONXunr8u7PyMZChucnb5YsseciAolxR5mBB5GZOKso7XC2rAF1L6SWJGsXlWg7oOeAcYLbIZOaFo7fN5oOeAcYLLKieq0CwUwZzVxEodtC2lodZC2LAFuigeGZdboZAoZMZOKsodKRKNkv4NbjteeIrvXTjeJLaxhhKeFG4fy5mmnTg9Z5i4NdMoncuGladpVmB6SLn1kX3NUgrMkqcyAn6JFoy6u8ZbtP4iTjNPMOeTP0B4l(gJPWrAZ4GjkrBkfIZOa)9CAeiGKijimlRxpC6MLPYBcjA1OOGde9mMQjINAp9J6SQY5G4GjkrlJaUZlcCwUCw6cDC7DaN9IZsiu5JEKiMaxQ5SxCM7GsOjixwsIqarZzpKZSTLnTg9Z5i4NdMoncuGladpVmB6SLn1kX3NUgrMkqcyAn6JFoy6u8ZbtF3f94SNsKqpLEdFX3ymTCrVydjsONsH4mkWFpNgbcijsccZY61d)9MLPYBcjA1OOGde9mMQjINAp9XCMHuvv2fsG4FIeKjrDAn6NZrWphmDAeOaxagEEz20zlBQvIVpDnImvGeW0A0h)CW0P4NdMQnI4ObavGmLEdFX3ymn0iIJgaubYukeNrb(750iqajrsqywwVE42YMLPYBcjA1OOGde9mMQjINApfZCM7GsOjixwsIqarZzp0AoZwMnN9IZos7RUuNfEeukEb2y3bLqtqUmqCgf4ZzusjN9yo7iTV6sDw4rqP4fyJDhucnb5YaXzuGpN9IZChucnb5YsseciAo7HwZzYXB5mmXzV4ShZzgsvvzxibI)jsqMe1P1OFohb)CW0PrGcCby45LztNTSPwj((01iYubsatRrF8ZbtNIFoyQvjOsIGXu6n8fFJXuFcQKiymLcXzuG)EonceqsKeeML1RhUT9SmvEtirRgffCGONXunr8u7PtRr)Coc(5GPtJaf4cWWZlZMoBztTs89PRrKPcKaMwJ(4NdMof)CW035LRK)Zz1hw3Xzwqn4MsVHV4BmMw8YvY)JDhw3f3OgCtPqCgf4VNtJabKejbHzz96HBNFwMkVjKOvJIcoq0ZyQMiEQ9udPQQmQOhbKyuvCBcXUdkHMGCzsu5SxCMHuvvwOrehnaOcKmjQC2lo7sTpkedcW5HaN9qo7bNwJ(5Ce8ZbtNgbkWfGHNxMnD2YMAL47txJitfibmTg9XphmDk(5GPVZJ1SfEbwo7jQ0tP3Wx8ngtlESMTWlWgBGk9ukeNrb(750iqajrsqywwVE42p4SmvEtirRgffCGONXunr8u7PFuNvvohehmrjAzeWDErGZYLZsxOJBVd4SxCwcHkF0JeXe4s90A0pNJGFoy60iqbUam88YSPZw2uReFF6AezQajGP1Op(5GPtXphm9Dx0JZEkrc9u6n8fFJX0Yf9InKiHEkfIZOa)9CAeiGKijimlRxpC73FwMkVjKOvJIcoq0ZyQMiEQ9udPQQmFcQKiyKjrLZEXzyMZWmN5oOeAcYLLKieq0CwUwZz5LXzyIZOKsoZqQQkZNGkjcgzeWDErGZEiNHzoZo7b4S3aNfOcLsS5fAGZEdCMHuvvMpbvsemYc9LOXzVzoZMZWeNHPP1OFohb)CW0PrGcCby45LztNTSPwj((01iYubsatRrF8ZbtNIFoyQCsqHMZutuI2u6n8fFJX0kck0XbtuI2ukeNrb(750iqajrsqywwVE42pWSmvEtirRgffCGONX0A0h)CW0P1OFohb)CW0PrGcCby45LztNTSPwj((01iYubsatXphmvolNd4m1eLOnvtep1EkM5m3bLqtqUSKeHaIMZY1AolVmo7fNzivvLbfWbI(kXvOKuitIkNHjo7fNHzoJaveiyEgfGZW0u6n8fFJX0QY5G4GjkrBk9eSHP9rWcDSVYAcurGG5zuGPuioJc83ZPrGasIKGWSSE9WTF7SmvEtirRgffCGONXunr8u7PgsvvzqYebHyuvCBcXyjW1XbjXhiEb2mjQC2lodZCM7GsOjixwsIqarZz5AnNzBBZzusjN9yo7iTV6sDw4rqP4fyJDhucnb5YaXzuGpN9IZChucnb5YsseciAolxR5m6ElNrjLCgixjpvQWpRnH4pKaFuGeInki0pM6LAo7fN5oOeAcYLLKieq0CwUCgDpaN9IZ6RaIo7QAGemrjAzG4mkWNZW00A0pNJGFoy60iqbUam88YSPZw2uReFF6AezQajGP1Op(5GPtXphmLIJ0MYv6ObtP3Wx8ngtHJ0MYv6ObtPqCgf4VNtJabKejbHzz96HBlhZYu5nHeTAuuWbIEpNwJ(4NdMoTgf1lWoC7P1OFohb)CW0PrGcCby45LztNTSPwj((01iYubsatXphmvojOqZzQjkrBQMiEQ9udPQQmFcQKiyKjrDk9g(IVXyAfbf64GjkrBk9eSHPouuVaR12tPqCgf4VNtJabKejbHzz96HBt3SmvEtirRgffCGONXunr8u7PyMZUu7JcXGaCEiWzwZz2CgLuYzGCL8uPc)mizIGqmQkUnHySe464GK4deValNHjo7fNHzoZDqj0eKlljriGO5SCTMZSTT5mkPKZEmNDK2xDPol8iOu8cSXUdkHMGCzG4mkWNZEXzUdkHMGCzjjcbenNLR1CgDVLZOKsodKRKNkv4N1Mq8hsGpkqcXgfe6ht9snN9IZ6RaIo7QAGemrjAzG4mkWNZEXzyMZChucnb5YsseciAolxoJUhGZEXzGCL8uPc)mizIGqmQkUnHySe464GK4deValNrjLCM7GsOjixwsIqarZz5YzYHmo7fNbYvYtLk8Zcou5deVaBSjCKMZWeNHPP1OFohb)CW0PrGcCby45LztNTSPwj((01iYubsatRrF8ZbtNIFoykfhPn5m1eLOnLEdFX3ymfosBghmrjAtPqCgf4VNtJabKejbHzz96HB)EZYu5nHeTAuuWbIEgt1eXtTNAivvLrGasCIee3OgCzeWDErGZEiNzlBAn6NZrWphmDAeOaxagEEz20zlBQvIVpDnImvGeW0A0h)CW0P4NdMAb1GJZQVqdemMsVHV4BmM2OgCXUl0abJPuioJc83ZPrGasIKGWSSE9WZlBwMkVjKOvJIcoq0ZyQMiEQ9udPQQmQOhbKyuvCBcXUdkHMGCzsu5SxC2LAFuigeGZdbo7HC2doTg9Z5i4NdMoncuGladpVmB6SLn1kX3NUgrMkqcyAn6JFoy6u8ZbtFNhRzl8cSC2tuPNsVHV4BmMw8ynBHxGn2av6PuioJc83ZPrGasIKGWSSE9WZBpltL3es0Qrrbhi6zmvtep1E6LAFuigeGZdbolxoZMZEXzxQ9rHyqaope4SC5m7P1OFohb)CW0PrGcCby45LztNTSPwj((01iYubsatRrF8ZbtNIFoy67UOhN9eo3u6n8fFJX0Yf9InGZnLcXzuG)EonceqsKeeML1RhE(8ZYu5nHeTAuuWbIEgt1eXtTNEP2hfIbb48qGZYLZS5SxC2LAFuigeGZdbolxoZEAn6NZrWphmDAeOaxagEEz20zlBQvIVpDnImvGeW0A0h)CW0P4NdMkV55fC278ynBHxGDk9g(IVXyAY88I4IhRzl8cStPqCgf4VNtJabKejbHzz96HN)bNLPYBcjA1OOGde9mMwJ(4NdMoTg9Z5i4NdMoncuGladpVmB6SLn1kX3NUgrMkqcyk(5GPVZJ1SfEbwo7jQ0tP3Wx8ngtlESMTWlWgBGk9ukeNrb(750iqajrsqywwVE45F)zzQ8MqIwnkk4arVNtRrF8ZbtNwJI6fyhU90A0pNJGFoy60iqbUam88YSPZw2uReFF6AezQajGP4NdMkNLZbCMAIs0MQjINApLaveiyEgfyk9g(IVXyAv5CqCWeLOnLEc2WuhkQxG1A730(iyHo2xznbQiqW8mkWukeNrb(750iqajrsqywwVE45FGzzQ8MqIwnkk4arVNtRrF8ZbtNwJI6fyhU90A0pNJGFoy60iqbUam88YSPZw2uReFF6AezQajGP4NdMsXrAtotnrjAtP3Wx8ngtHJ0MXbtuI2u6jydtDOOEbwRTNsH4mkWFpNgbcijsccZY61dp)BNLPYBcjA1OOGde9EoTg9XphmDAnkQxGD42tRr)Coc(5GPtJaf4cWWZlZMoBztTs89PRrKPcKaMIFoyQCwohWzQjkrBQMiEQ90(iyHo77d9jsaNLlN92P0B4l(gJPvLZbXbtuI2u6jydtDOOEbwRTNsH4mkWFpNgbcijsccZY61RN(MavNuP3ZP4NdMQEN8CgffWbI(kVrCwWlWwaoZxnncuGladpVS8V12oVCKzpvPcj)v8VXx7rIHN)T5xVb]] )

    storeDefault( [[SimC Elemental: AOE]], 'actionLists', 20261126.4, [[d4tykaGFs5GeXcjupurzIsPexurSrPuLHHGlR6KiPgTenkfjzMkQ6Me1oLQFkLk51eY5jGLIepfAQkv3wKTIKmoeX2rORRuMoWZvy5KSmI0EP(lI6qksQdlSyK6XkzYsAtisTzc6ZsXPKsvDAunCc0SKsfnBrTlPKDd63OCmjCCfP6zksyAsP4AsPcBtrfFtkvQVRiLZjLszDsPKwVukvZtrLUhIK9PirdMuTl8UrjlaNbhE39cVBKAyLVcatzeYG3iLNFmU7sjuqsbbJsO5zoqaJdatLe9l4vg7r6gratLe9l4vgLzvQcvps3OXjWGo)QfBuMv7r6gnoR8lrYmIpDiW0gP8bBtT(W7gyG7s9UrQHv(kamLridEJuE(X4UlLqbjfemkHMN5abmgJ1H1aUUXEKUrjJ1H1aUUrzwLQq1J0nACcmOZVAXgLz1EKUrJZk)sKmJ4thcmTrkFW2uRp8Ubg4(u4DJudR8vaykJqg8gP88JXDxkHcskiyucnpZbcymZN(gVsofnPGmGbEYyps3488PVXRA6Yrtk003zGNmkZQufQEKUrJtGbD(vl2OmR2J0nACw5xIKzeF6qGPns5d2MA9H3nWa3BJ3nsnSYxbGPmczWBKYZpg3DPekiPGGrj08mhiGrH5iDYJs2sKXEKUX2lhPRPJLSLiJYSkvHQhPB0OevZWiiunhqMlKuQlu9rzqNVXjWGo)QfBuMv7r6gnIlfxqGXPstpwaoXt(WN4FOPpxn92OPtAn9u88aOyPwRnL6qGM(usknDPe00BFnDsRPpvA6Qlu9rzqNVME7BCw5xIKzeF6qGPns5d2MA9H3nWa3BhE3i1WkFfaMYiKbVrkp)yC3LsOGKccgLqZZCGagFOaLtFleDJ9iDJtcfOC6BHOBuMvPku9iDJgNad68RwSrzwThPB04SYVejZi(0HatBKYhSn16dVBGbUphVBKAyLVcatzeYG3iLNFmU7sjuqsbbJsO5zoqaJ5GyqMEtnag7r6gNpigA6I3udGrzwLQq1J0nACcmOZVAXgLz1EKUrJ4sXfeySYaTeMJ0jpkzlrTupfC4qtFk10xXaqgWtxtN0A60Bcf2khedYJnvZBTjOMoP10NAnDqKpe0kZBkbqoSHSIvBDyqNFvtN0A6XcWjEYh(e)dn95QP3gJZk)sKmJ4thcmTrkFW2uRp8Ubg4E727gPgw5RaWugHm4ns55hJ7UucfKuqWOeAEMdeW4ZpDiiYKPZXayShPBCs(PdbrwtxCogaJYSkvHQhPB04eyqNF1InkZQ9iDJgXLIliW4uRPdI8HGwzEtjaYHnKvSARdd68RA6KwtpwaoXt(WN4FOPpxn92yCw5xIKzeF6qGPns5d2MA9H3nWa3jX7gPgw5RaWugHm4ns55hJ7UucfKuqWOeAEMdeWyoigKPFKm2J0noFqm00f)izuMvPku9iDJgLOAggbHQ5aYCHKQE6nHcBL5nLaih2qwXQTQSPbnobg05xTyJYSAps3OrCP4ccmwp9MqHTY8MsaKdBiRy1wv20GgNv(LizgXNoeyAJu(GTPwF4DdmW92M3nsnSYxbGPmczWBKYZpg3DPekiPGGrj08mhiGXCqmit)izShPBC(GyOPl(rYOmRsvO6r6gnobg05xTyJYSAps3OXzLFjsMr8PdbM2iLpyBQ1hE3adCVGG3nsnSYxbGPmczWBKYZpg3DPekiPGGrj08mhiGXvzWHKZ8MsaKdBm2J0noRm4qn955nLaih2yuMvPku9iDJgLOAggbHQ5aYCHKQE6nHcBL5nLaih2qwXQTQSPbnobg05xTyJYSAps3OrCP4ccmwp9MqHTY8MsaKdBiRy1wv20GgNv(LizgXNoeyAJu(GTPwF4DdmW9IcVBKAyLVcatzeYG3iLNFmU7sjuqsbbJsO5zoqaJRYGdjN5nLaih2yShPBCwzWHA6ZZBkbqoSXOmRsvO6r6gnobg05xTyJYSAps3OXzLFjsMr8PdbM2iLpyBQ1hE3adCVqQ3nsnSYxbGPmczWBKYZpg3DPekiPGGrj08mhiGXCqmitVPgaJ9iDJZhednDXBQbWOmRsvO6r6gnkr1mmMye5WgsvyCcmOZVAXgLz1EKUrJYmICyJ7fgNv(LizgXNoeyXgP8bBtT(W7gyG7ftH3nsnSYxbGPmczWBKYZpg3DPekiPGGrj08mhiGrH5iDYJs2sKXEKUX2lhPRPJLSLiJYSkvHQhPB0OevZWyIrKdBivr7eeQMdiZfsk1fQ(OmOZ34eyqNF1InkZQ9iDJgXLIliWO6cvFug05BuMrKdBCVW4SYVejZi(0Hal2iLpyBQ1hE3admWiLNFmU7sjiDoffsNtR2yShPBe5PzA6tYpDiiYTvnDjTRjgrb)IhzEBpaCg0DPZrQX2YfgBzGfBGna]] )

    storeDefault( [[SimC Elemental: single asc]], 'actionLists', 20261126.4, [[d8JDwaGFuUnLoic1cvv5Hevnrea6IiOnkQcxw5EuuDsrLgfc0OfyMiGUPQyNi68uuEnrzCeklvq9ustLISDbzRIkUofMUkpxOLJQLPQy4e0VHSxWFfXHqi5WswmrEmvnzPAtQQAZQsFMaNcH40u5viaAwevsnBPSlrz3qnmc5yI0XjQ4zevQPHa01qi12evLVjQI(UOkDoIkX6qaW6jQKmprv18vvAFeQgmsdPGjqj2FoeocMaYuWeO5I7oFDioOyeEGgETvXbKFeLkwQiqjwY1CNzGwr)W9c7hOKLDGsC0pCVW(b6dQNtXjl7afucXLuBD4hOpOozzhOGQEUt4bAhDzVTYUKyaYllJpB5WrgvCgvY49nRI(H7f2VSUbVohcZO)zucYONZogvCZz08jIr)(LrLmEFZKAiuVzeVmdHmkry0)mQhHADuEXzTkuLizWJxgF2YHJmQ4mQig9pJsumQKX7Bw8qCRSnHJNzieu5dMx2dk0SdFGeOHxezW9lcMGdoG8dyc0CXDNVoehumcpqdV2Q4aYpIsflveOel5AUZmqFBLDjXaKxgOKLDGMhTYogvdqEzG(G65uCYYoqbLqCj1wh(b6dQtw2bkOQN7eEGsum658YCybm63VmAhDzVTYUKyaYllJpB5Wrgn)MZOc8DqLpyEzpOqZo8bsGgErKb3Viyco4as5gmbAU4UZxhIdkgHhOHxBvCa5hrPILkcuILCn3zgOVTYUKyaYlduYYoqZJwzhJQbiVmqFq9CkozzhOGsiUKARd)a9b1jl7afu1ZDcpqT1AXJJSzEdoF4Jrf3Cg9Jig9pJYNTC4iJMFZzujJ33Sk6hUxy)Y6g86CimJ(Nr9iuRJYloRI(H7f2Vm(SLdhzucqgvY49nRI(H7f2VSUbVohcZO53CgTBWRZHWGkFW8YEqHMD4dKan8IidUFrWeCWbKeqWeO5I7oFDioOyeEGgETvXbKFeLkwQiqjwY1CNzGU2SdFvlrQvXduYYoqjSn7Wx1y0FTkEG(G65uCYYoqbLqCj1wh(b6dQtw2bkOYhmVShuOzh(ajqdViYG7xembhCajrdManxC35RdXbfJWd0WRTkoG8JOuXsfbkXsUM7md0v8lqogLSbkzzhOew8lqogLSb6dQNtXjl7afucXLuBD4hOpOozzhOGQEUt4bQKX7B28bOftqVjxWseWxDjrdCFChwqMHqg9pJsqgvY49nBf)cgojE8HfCbzgcz0VFzujJ33S5dqlMGEtUGLiGV6sIg4(4oSGSUbVohcZO53CgvUz0VFzuBTw84iBM3GZh(yuXnNrttZtgLim63VmkbzujJ33Sv8ly4K4XhwWfKziKr)(LrT1AXJJSzEdoF4Jrf3CgnvebKrjcJ(Nrl)5cTKHN1TiJkoJMYO)zuIIrNCmCcfUE28bOftqVjxWseWxDjrdCFChwaOYhmVShuOzh(ajqdViYG7xembhCaz(atGMlU781H4GIr4bA41wfhq(ruQyPIaLyjxZDMb6k(fKedqEzGsw2bkHf)cyuna5Lb6dQNtXjl7afucXLuBD4hOpOozzhOGQEUt4bkbzuBTw84iBM3GZh(yuXnNrttZtg97xgLOy0IFU3YFzX8UwZHfKyR1IhhzZgUKARZO)zuBTw84iBM3GZh(yuXnNrLlFyuIWO)zucYOL)CHwYWZ6wKrnNrtz0VFz0jhdNqHRNnFaAXe0BYfSeb8vxs0a3h3HfWOebu5dMx2dk0SdFGeOHxezW9lcMGdoGmpbtGMlU781H4GIr4bA41wfhq(ruQyPIaLyjxZDMbA8qCRSnHJdkzzhO6H4wzBchh0hupNItw2bkOeIlP26WpqFqDYYoqbv9CNWd0ZzhJkoJs0m6FgLOyujJ33Sk6hUxy)YmecQ8bZl7bfA2Hpqc0WlIm4(fbtWbhqkgyc0CXDNVoehumcpqdV2Q4aYpIsflveOel5AUZmqBo5y46j2sGTso0nlOKLDGsGo5y46m6tjWwmQj0nlOpOEofNSSduqjexsT1HFG(G6KLDGcQ65oHhOGkFW8YEqHMD4dKan8IidUFrWeCWbKYfWeO5I7oFDioOyeEGgETvXbKFeLkwQiqjwY1CNzG2CccoSdlirc1oqjl7aLaDccoSdlGr)HAhOpOEofNSSduqjexsT1HFG(G6KLDGcQ65oHhOsgVVzcr5D8e0BYfSeBTw84iBMHqg9pJkz8(Mfpe3kBt44zgcz0)mA5pxOLm8SUfz08ZOYnOYhmVShuOzh(ajqdViYG7xembhCazQiWeO5I7oFDioOyeEGgETvXbKFeLkwQiqjwY1CNzG2QqvIKbpEGsw2bkbwHkg9NbpEG(G65uCYYoqbLqCj1wh(b6dQtw2bkOQN7eEG2rx2BRSljgG8YY4ZwoCKrfNr9v8soNDm6FgLGmQhHADuEXj8v(Jr)(LrLmEFZQOF4EH9lZqiJseqLpyEzpOqZo8bsGgErKb3Viyco4aY0uWeO5I7oFDioOyeEGgETvXbKFeLkwQiqjwY1CNzG(2k7sIbiVmqjl7anpALDmQgG8Ya9b1ZP4KLDGckXCbrqVIlyxI71C(E5lgusTbkH4sQTo8d0huNSSduqvp3j8aLGmQTwlECKnZBW5dFmQ4MZOFeXO)zujJ33S1MD4RAjViVrmZqiJseg9pJsqgLVx(IbLuBmkrav(G5L9Gcn7WhibA4frgC)IGj4Gdit)aManxC35RdXbfJWd0WRTkoG8JOuXsfbkXsUM7md0v8lqogLSbkzzhOew8lqogLSb6dQNtXjl7afucXLuBD4hOpOozzhOGQEUt4bQKX7B28bOftqVjxWseWxDjrdCFChwqMHqg9pJsqg1wRfpoYM5n48HpgvCZz000ug97xgLOy0IFU3YFzX8UwZHfKyR1IhhzZgUKARZO)zuBTw84iBM3GZh(yuXnNrflFm63Vm6KJHtOW1ZUGL0NFUqJhtKAiupry5pg9pJAR1IhhzZ8gC(WhJkoJkgrZO)z0RAdFz17nEma5LLnCj1wNrjcOYhmVShuOzh(ajqdViYG7xembhCazQCdManxC35RdXbfJWd0WRTkoG8JOuXsfbkXsUM7md0v8lijgG8YaLSSducl(fWOAaYld0hupNItw2bkOeIlP26WpqFqDYYoqbv9CNWducYOL)CHwYWZ6wKrnNrtz0VFz0jhdNqHRNnFaAXe0BYfSeb8vxs0a3h3HfWOeHr)ZOeKrT1AXJJSzEdoF4Jrf3CgnnnLr)(LrjkgT4N7T8xwmVR1Cybj2AT4Xr2SHlP26m6Fg1wRfpoYM5n48HpgvCZzuXYhJ(9lJo5y4ekC9Slyj95Nl04XePgc1tew(Jr)ZOx1g(YQ3B8yaYllB4sQToJ(NrjiJAR1IhhzZ8gC(WhJkoJkgrZO)z0jhdNqHRNnFaAXe0BYfSeb8vxs0a3h3HfWOF)YO2AT4Xr2mVbNp8XOIZO5Pig9pJo5y4ekC9SOf16J7WcscwXpgLimkrav(G5L9Gcn7WhibA4frgC)IGj4GditjGGjqZf3D(6qCqXi8an8ARIdi)ikvSurGsSKR5oZa9q3Sj2kEJBgOKLDGAcDZYOpv8g3mqFq9CkozzhOGsiUKARd)a9b1jl7afu1ZDcpqLmEFZ4lIWf2VKdDZMXNTC4iJMFgnveJ(9lJsqgvY49nJVicxy)so0nBgF2YHJmA(zucYOsgVVzv0pCVW(L1n415qygLaKr9iuRJYloRI(H7f2Vm(SLdhzuIWO)zupc16O8IZQOF4EH9lJpB5Wrgn)mAkrZOebu5dMx2dk0SdFGeOHxezW9lcMGdoGmLObtGMlU781H4GIr4bA41wfhq(ruQyPIaLyjxZDMbARcvjsRSGsw2bkbwHkg93klOpOEofNSSduqjexsT1HFG(G6KLDGcQ65oHhOL)CHwYWZ6wKrfNrtz0)mA5pxOLm8SUfzuXz0uqLpyEzpOqZo8bsGgErKb3Viyco4aY08bManxC35RdXbfJWd0WRTkoG8JOuXsfbkXsUM7md0MtqWHDybjsO2bkzzhOeOtqWHDybm6pu7a9b1ZP4KLDGckH4sQTo8d0huNSSduqvp3j8avY49ntikVJNGEtUGLyR1IhhzZmeYO)z0YFUqlz4zDlYO5NrLBqLpyEzpOqZo8bsGgErKb3Viyco4aY08embAU4UZxhIdkgHhOHxBvCa5hrPILkcuILCn3zgO(GYHtAobbh2HfakzzhOYhuomJsGobbh2Hfa6dQNtXjl7afucXLuBD4hOpOozzhOGQEUt4bA5pxOLm8SUfzuXz0ug9pJw(ZfAjdpRBrgvCgnfu5dMx2dk0SdFGeOHxezW9lcMGdoGmvmWeO5I7oFDioOyeEGgETvXbKFeLkwQiqjwY1CNzG2CccoSdlirc1oqjl7aLaDccoSdlGr)HAhOpOEofNSSduqjexsT1HFG(G6KLDGcQ8bZl7bfA2Hpqc0WlIm4(fbtWbhqMkxatGMlU781H4GIr4bA41wfhq(ruQyPIaLyjxZDMb6BRSljgG8YaLSSd08Ov2XOAaYld0hupNItw2bkOeZfeb1Ic5WcmpvU(kUGDjUxZ57LVyqj1gOeIlP26WpqFqDYYoqbv9CNWdu(E5lgusTb6dkKdlaitbv(G5L9Gcn7Wh8d0WlIm4(fbtWbhq(reyc0CXDNVoehumcpqdV2Q4aYpIsflveOel5AUZmqxXVGKyaYlduYYoqjS4xaJQbiVmqFq9CkozzhOGsmxqeulkKdlW8uqjexsT1HFG(G6KLDGc6dkKdlaitbv(G5L9Gcn7Wh8d0WlIm4(fbtWbhq(jfmbAU4UZxhIdkgHhOHxBvCa5hrPILkcuILCn3zgOVTYUKyaYlduYYoqZJwzhJQbiVmqFq9CkozzhOGsmxqeulkKdlW8uqjexsT1HFG(G6KLDGcQ65oHhOxXfSlR7IxH9JrfNrZhOpOqoSaGmfu5dMx2dk0SdFWpqdViYG7xembhCWbA41wfhq(r0N8LM(jFzeqqjl7avDw5zucBZo8vncamA0Hf0gJwrpOQW5DvZjxvNdHbYp57dOea3Bz0o4hCaa]] )


    storeDefault( [[Enhancement Primary]], 'displays', 20180205.201220, [[da0)jaqlvvYUuvPmmk5ykYYiPEMqvtdPixJczBKe(MQkvJdPOwhsf3tOI6GkXcvupKqnrKkDrk1gfkFKc1ivvXjrvEjjjZevv3KKu7uWpb0qfYrfQilfPQNcnvuCvsI2Qqf6RcvYyfQG1kuP2R0Gvfhw0IvspgOjdWLPAZu0NjKrJsNMOxJuy2k1TrLDd63igobhxvvlNupxHPRY1rY2PGVRQmEuvopjwpsP9RkDNktrWu4Keymc8Wtz7fbQsg(5fSlcMcNKaJrGhkP1BysDrDcf5IzDqA05IRBjT0A8M811Ikannh(jofojboAWQiFannh(jofojboAWQ4FkNYbWdKarjTEdgzvKtcxSBi(I)PCkhG4u4Ke4OZf5trmbAW1NdOZf)tjbPbEkBVywmor5u(OmnmvMI2WCD7a6CXfWtsGVp8lhxruYj(9XgYMqqNZHhDEFe0oiHBnVIHKZlIsoXVp2q2ec6Co8OZ7JG2bjCR5vKEF75WBqT1KkMSSIVicQLcxXtY5XzREnOUmfTH562b05IlGNKaFF4xoUIOKt87JnKnHGoNdp68(aWntQ9vmKCEruYj(9XgYMqqNZHhDEFa4Mj1(ksVV9C4nO2AsftwwX3RxXbl5d)Khi7IDNloyjFluhPZf5s(qMgMkEPwKFlqqwIU4mqggGQMEEg)dtrfGMMd)wO0zdwfb47ujgbEfJyEFWeoEFcPwt(kYhqtZHFQAE0WurfGMMd)u18OHFPUOcqtZHF013Psdwf5dOP5Wp667uPbRIdwYhtQf53OZfPX6ceKLOlYamIEEg)dtrbTKl1k8ajW4sc4yBWiRI)PCkhapqcmUKao2gmYQ4GL8TqPtEqtsNlcs4wZlYGDxlkOLCPwHhib(JlfXEnyKvra(ovIrGhEkBViqvYWpVGDr66Mj1(6CXKsNlqqwIU4mqggGQMF7ymfLqasW8i6fiilrxKEEg)dtXl1I8lYquxlcMcNKaxGGSeDXzGmmavDXHGV3X25Gvmzt0LPy2WurDdtff1WuX1gM6vefCqzUL0MNKaBqTkIV4GL8HmDU4FkNYPRu7GNKalsppJ)HPiKIJhiboAGMkQk3fwgco4rFEssNlUUL0sRXBY3YE31Ikannh(XdcqcMhrpAWQ4GL8jofojbo6Cr(aAAo8BHsNnyvmP0jJIGxCLY0SiFannh(XdcqcMhrpAWQiaFNklqqwIUidWi(TJXuKl5BH6inyvm3cS5Y(lvgrgSByQyUfytKL8fzWUHPI5wGnft4wZlYGDdtfdjNx0gYMqqNZH37tKwYLALI)PCkhapqc8hxkI9AWiRI5(lvgrgI6CrASgJaVIrmVpychVpHuRjFfbtHtsGlBPiyrX2bgB6l(NscsJ4OCGNY2lMff0sUuRWdKarjTEdgzvuNqroJIGxmxLB5PumP0PQLqVZf)t5u(ceKLOlsppJ)HPinwJrGhkP1BysDXClWMIjCR5fziQHPIrAjxQvEFeNcNKaFFwO0zr8iAUvTekY1fhSKp667uPiJDCGPO23ffBhySPV4LAr(fJaVIrmVpychVpHuRjFfZTaBYKAr(fzWUHPI0yngbE4PS9Iavjd)8c2f)t5uoaEqasW8i6rNlQ0WVupzvKVg(fnRU4LAr(fJap8u2ErGQKHFEb7IQo5tYrX9(Wi58gI3Q4FkNYXtz7fPNNX)Wueb1sHRyXClWMl7VuzeziQHPI)PCkFzlfb5C4veSOGwYLALye4HsA9gMuxuq7GeU18wI4Vik5e)(ydztiOZ5WJoVpcAhKWTMxr69TNdVb1wt)ULkuR(3upPwfwgvKl5BXUbRIm52H37JXAcLqdwfVulYVid2DT4GL8PkxzvcbiHIgDU4GL8fziQZfb4Mj1(wI4Vik5e)(ydztiOZ5WJoVpaCZKAFfhSKVid2DUOb5qUk3YtHrrWlUwmsl5sTY7J4u4KeyXHopjP4qW37y7CW21IdwYhpiajyEe9OZfbihc7uHrrWlMfZ9xQmImy35ICs4c1rAWQ4GL8Ty35IGeU18Ime11I8b00C4htQf53ObRI5wGnzsTi)Ime1WuXClWMil5lYqudtf5KqKPbRIxQf5xmc8qjTEdtQl(NYP8fiilrd00C4xdgvemfojbgJaVIrmVpychVpHuRjFftkDIc(EZJUnO2AIMPjJkAdZ1TdOZfhsoHTVa0UH4lYFooXeObxpKeydQTMOzRPjA63IVOcqtZHFmPwKFJgSkoyjF4N8azxOosNlMu6Kh0KWOi4fxPmnlcW3Psmc8qjTEdtQlkbjquibLqrnyurtc8kUOL5(9jKAn5RyCtiCIjqdU(CaDUOeKaJBcHRH4Tk(NYPCaXiWdL06nmPUOyIGY7ddPOnKnHGoNdV3hucfT9FXKAr(v8pLt5au18OZfhSKp8tEGSlaT7CXKsNQekVIc7uX19Ab]] )

    storeDefault( [[Enhancement AOE]], 'displays', 20180205.201220, [[dau1jaqlHk1UeQYWeYXuflJq9mkKPjuvxtvsBdPKVrIiJJebRdPs3tOcDqr1cb0djKjIuXfPuBuO8rkuJuvItIkEjjkZevQBsIQDk4Namur5OKiQLIu1tHMkkUkjsBLeH(QqLmwHkyTcv0ELgSs1HvSyk5XanzvLlt1MPOptcJgLonrVgPuZwj3gvTBq)gXWj44iflNupxKPRY1rY2PGVRQA8OsopjTEvP2Vs5(uMIGJWjjWye4HN6YlcqPmCZjyxeCeojbgJapu(2B4rCr9av4IyDqAxGfPHYP88LubK3HxrWIQamnt(jAeojbMAiQinuoL)XbKaFXLkyVgmkQOGwYpAvoGeikF7ne)OI8syUDdgvKgkNY)encNKatfyrUufrGgC95FfyrvaMMj)ygTc)snevujt5uEQmn8uMI2WXA5FfyXCWtsGB7CltxruYlAB3gYoqqN3HhD32f0oiH3AUIHH3lIsErB72q2bc68o8O72UG2bj8wZvKEF5tYBqC0ZRr0kEIf)ueb1sHR4j594yuVgexMI2WXA5FfyXCWtsGB7CltxruYlAB3gYoqqN3HhD32)CZHADfddVxeL8I22THSde05D4r3T9p3COwxr69LpjVbXrpVgrR4jw8tVEftSKF8xEGS521QyIL8NtDKAvmXs(XF5bYMtDKcS4nAf(Ldbzj6IabWWaq50ZX4xykQ2qC)qRxlYvdXTsqCrvaMMj)OJVg1gIkYfatZKF0XxJAdrftSKFMrRWVubwK2w5qqwIUidGm65y8lmf5cGPzYVCk90quXpFnQXiWdLV9gEexCwcSt(6FutzgSB4PinuoL)PmGPcSOGwYpAvoGe4lUub71Grrf5cGPzYpLbm1qurAOCk)JdibgxYVJTHxJkou6jhcYs0fbcGHbGY52ogtrqcV1CzgSRvrABfJaVIzmB74atB7HrRj)fbhHtsG5qqwIUiqammauErAOCk)JdibIY3EdXpQik4GYzjFpNKaBqmTmQyIL8JmfyXpFnQXiWRygZ2ooW02Ey0AYFrifphqcm1q8lEJwHFzgYQvXel5pZqwbwmj4RvS1KyfrweDzkon8u0QHNIkA4POUHNEftSKFrJWjjWubwuzUlKNeCWJ(5KKcS4NBouRlpJ7IOKx02UnKDGGoVdp6UT)5Md16kMPL8JwDBx0iCscSyspNKuKF4czAiQi)Wvo1rAiQO1s((TXlYF(AvRIZsGDqwYFMb7gEkolb2reH3AUmd2n8uKoU5qTUcSyy49I2q2bc68o822ZbyxCw)JAkZqwbw0GmjTKl5PYOk4fTkcocNKaZxsfWIISdm20x8tMewJkJQGxeSOjbEfZ1YzTThgTM8x8ZxJAoeKLOlYaiJB7ymfhk9OCj0lWI0q5uEoeKLOlsphJFHPiTTIrGhkF7n8iUO2xffzhySPV4SeyhMrRWVmdzn8uCO0dhOjHrvWlArzAwmXs(PJVg1Im2XbMIjbFTITMeBTkolb2Hz0k8lZGDdpfNLa7iIWBnxMHSgEksBRye4HN6YlcqPmCZjyxCwcSdYs(ZmK1WtrjibIcdOeQOHxlEJwHFXiWdp1LxeGsz4MtWUOYhUK8u8B7msEVbJIksdLt54PU8I0ZX4xykIGAPWvmjHkwEXzjWo5R)rnLziRHNIwl573gVi)1QOGwYpA1ye4HY3EdpIlkODqcV1C5zCxeL8I22THSde05D4r3TDbTds4TMROiIG62odPOnKDGGoVdVT9Ca2f5hUYTBiQiZSC4TTBSMqj0quXB0k8lZGDTkQcW0m5NYaMAiQi9(YNK3G4OhLueTeloEIFetROxlEJwHFXiWRygZ2ooW02Ey0AYFXmTKF0QB7IgHtsGB75u6PiEenVLwcv46ICbW0m5hh4NeCoIo1quXel5p3UwfPHscsBLOmHN6YlAvmXs(5a)KGZr0PcSinuoL)Xb(jbNJOtfyXz9pQPmd2fyXHspmQcErlktZIjwYFMb7cSiiH3AUmdz1QOkatZKF5u6PHOIQamnt(Xb(jbNJOtnevmXs(vMRAjHFsOIubwKxcrMgmQ4nAf(fJapu(2B4rCrAOCkphcYs0amnt(1WRfbhHtsGXiWRygZ2ooW02Ey0AYFXHspOGVwCOtdrfTHJ1Y)kWIjjVWYZby3Grf5EsNic0GRtscSbXrpkHONN4hpXfLGeyCsi8nyuurUayAM8t0iCscm1quXel5pNspCGMKAvKlaMMj)ygTc)snevupqfoJQGxCSKl5PwKxcZPosdgvmojeEreObxF(xbw8ZxJAmc8WtD5fbOugU5eSlsdLt5FXiWdLV9gEexuc)KGZr05qqwIUi9Cm(fMIcAj)Ov5asGXL87yB41OI0q5uoDKAh8Keyr65y8lmfhk9OuO8kkSgvx3Rf]] )

    storeDefault( [[Elemental Primary]], 'displays', 20180205.200440, [[daeYjaqlvvv7sjrnmfCmfAzKONHqmnKQCnvvzBkj13uvvACkjP1PKe3tjbDqLyHkLhsLAIkPCrsAJujFKsQrQKQtIuEjLeZuvLBsjPDsv)ecdLkoQsc1srOEkyQi6Qiv1wvsiFvjrgRscSwvvf7vAWQIdlAXQspgjtgIUSWMPuFMegnHonrVgH0Sj1Tjy3O63qnCuCCey5u8CfnDvUoK2oL47QkJhPY5rP1JG2Vs1DSKfOsMtI5UW8dowDuab9j)rZRw4sJI4CS403cMKRiClgueTBfianqJfTubxi4xbQcSiSTNX5ozojMpRFOabObAGKgfMVEiviE1)3qbcqd0ajnkmhKeg1tVHctr83cQjPXTX9TabObAG0DYCsmF2Tc0X6gZTeMlq2TcSiSTNXrMgfXnRFOWkgnqJzjRFSKfu55Roq2TcluNeZ3F(jNxbq93(JQoec(L69hhtqHfEZRGpfIcG6V9hvDie8l17poMGcl8MxbIdDKZOELdJRECyGifakJK5kCsHyfo0RELLSGkpF1bYUvyH6Ky((Zp58kaQ)2Fu1HqWVuV)SwyNO6RGpfIcG6V9hvDie8l17pRf2jQ(kqCOJCg1RCyC1JddePaqzKmxHE9kmfXFWN8Oexu7wb6qyBpJJmnkIBw)qHPi(d(KhL4c6H7wHe1K042yswMOWlQTDHuZiMGi(ZXIt9JfyR))khhkqx9)FvvwGfHT9mU1cDYw)qb6qyBpJBTqNS1puykI)itJI4MDRarFx4uIytbseoetZ61jlqhcB7zClOMS(HcidDY6cZpqsyu)OYceGgObsRSn7wbwe22Z4SY2S()pwGXifsdlnkmF9qQq8Q)VHccs(c6HRFOqIAYfoLi2uydbjjcR(t1fzbcqd0ajnkmFLKipX6)BOGKJusLh2SWPeXMcetZ61jl8QLesO1A8xFlqLmNeZx4uIytHneKKiSAbhJuinS7pUtMtI5fU0OiUzbGjOKPwsyEsmVELRwzHPi(di7wbKHozDH5xbhY9hi5Z9hFAm4VcCubAuy(SE6vGkzojM7cZpqsyu)OYctr8NJfNUvyYeATlDofDJ1ytjlK1pwWu)ybf1pw4T(XEfMI4p3jZjX8z3kyLiywMmb1rCEsC3kGmStu9T48RaifCV)OQdHGFPEv2Fqg2jQ(kqCOJCg1RCy8Fhhv(3kRuj9iYWQl4tHOGQoec(L69hhJuinSfes6wqpC9dfE1scj0An(BrR7BHuZiMGi(ZXIA9JfsnJy6gl8MNJf16hlSwyNO6RBfSX8RWIrM69hFAm4VcP(lzNowC6wblYP8vQLhljltuilqLmNeZx0sf8cUv9KQexGaujfrxrYjCS6OqwGoe22Z4SY2S(XcidDYUWPeXMcKiC(P6ISqIAsRk5r3kqaAGglCkrSPaX0SEDYce91fMFGKWO(rLfmHUGBvpPkXfsnJysMgfX5yXP(XcPMrmDJfEZZXIt9JfMI4V1cDYwGuDfqwyYeATlDof7BHuZiMKPrrCowuRFSWLgfXTWPeXMcBiijryvIPz96KfianqdK04iLu5HnZUvykI)wqpC3kqHfEZZXIAFlCPrrCUW8dowDuab9j)rZRwWQjDsbuH9hsPquprgkqaAGgWXQJcetZ61jlaugjZvOqQzeZf9xYoDS4u)yb3yg29hsCbvDie8l17pliulWyKcPH1fMFGKWO(rLfymbfw4nVfNFfaPG79hvDie8l1RY(dJjOWcV5vGOVUW8dowDuab9j)rZRwqiPBrT(HcKPo43(J1gmkt9dfU0OiohlQ9TGKcZbMKsYvu)FfMI4pReSVsosjxXSBfU0Oioxy(vWHC)bs(C)XNgd(RarFDH5xbhY9hi5Z9hFAm4Vctr8NJf1UvWXifsd7(J7K5Ky((ZcQjluqsH5)dgluprgkmfXF04iLu5HnZUvqiPdiRFSqQ)s2PJf1Uvirnjjltu4f12UWue)TO2TcuyH38CS403c0HW2EghnosjvEyZS(HcSiSTNXTGAY6hkWIW2EghnosjvEyZS(Hccsoqw)qHlnkIZfMFGKWO(rLfianqJfoLi2GW2Egx9)vGkzojM7cZVcoK7pqYN7p(0yWFfsutcmHwtBT6hkOYZxDGSBfMsbgDSGqTELf(LZZnMBjmtjMxVYHXvDyCKERSYc0HW2EgN7K5Ky(S(HcmgPqAyPrH5GKWOE6nuqqYxuRNifmjxrqYYefYxPwESfsnJyUO)s2PJf16hlGuoz0jljltuil8pySGBm3syUaz3kGm0jRlm)GJvhfqqFYF08QfianqdKUW8dKeg1pQSabObASM0euNeZlqmnRxNSaJrkKgwAuy(kjrEI1)3qHPi(d(KhL4cc1Uvirnj95YRaJozdtVwa]] )

    storeDefault( [[Elemental AOE]], 'displays', 20180205.200440, [[daKLjaqlPs0UGuYWOQoMszzKONrKAAsL01qQQTHuLVbbQXbbSoiqUhKs1bLQwOQYdLkMie0fPsBKk8rQOgPuPojs5LejntiPBsfXoP4NkvdvkDuiLYsrQ8uWur0vjsSvQiPVsfPglvKyTsLWEfdwv6WkwSu8yKmzi6Ys2mv5ZeXOjQtt41qkMnLUnjTBu9BOgokooeA5K65kz6QCDe2oj8DvvJhs15rP1dj2VQ4SfYaudZjWChy(bhRTcSlfsuPzCdqnmNaZDG5hiqPIztza9WLuDKlk0KVanwbkO4Sf)NMaS7EER66mmNaZxX4ha9DpVvDDgMtG5Ry8dWOfQJMLgfMdcuQy6QFavbV3ngLbqKOikKDgMtG5R8faD2oyUIsFfY8fGD3ZBvh5OLu3kg)aOnIIOwHmMTqgWLpn2cz(c0tDcm)5fvX6Ibbcyg1ka4I6ZRRTul(n2N3wDrHvBMlaDLTMvfJs)n6T57lDaGslyUaNqTq7(5Irzid4YNgBHmFb6PobM)8IQyDXqVaMrTcaUO(86Al1IFJ95fHL3qyVa0v2Awvmk93O3MVV0O1waGslyUa5YfyjJ)HFXrj37MMaOV75TQJC0sQBfJFa1bDGmg)a3OLuxpNsgRd8TtsU7e6O5C3KbqF3ZBvNu)wX4hGD3ZBvNu)wX4hGD3ZBvhcl7WgJFa0398w1HWYoSX4hyjJ)jhTK6w5laAA65uYyDaY9w6O5C3Kby398w11tONy8dGSSdRdm)abkvmBkdiOWCGzOeCjXq)amAH6OzPrH5oTa5jhd99dWOfQJMLgfM3DjKiFXiTFGLm(h(fhLCpXHZxakSAZCTkCttaKLDyDG5hCS2kWUuirLMXnGGJuqnhw3ZPKX6a0rZ5UjdOk49ehogLbOgMtG59CkzSoW3oj5UtcGirruiuOlQtG5bOJMZDtgaykkXyfOmNaZJrj9ugyjJ)bY8fazzhwhy(fOL85fg(651mAn(paNqLgfMVIPRbeuyExGXQXiTFaPwft)IPOo6MtGZxa2DpVvD04ifuZH1Ry8dSKX)DgMtG5R8fa9DpVvD9e6jg)adHEizzQaneEEbqKOikK0OW8UlHe5lgP9dOqSencR4yjzzQanbuh07joCm(bqF3ZBvhnosb1Cy9kg)aJLrEaz8FRc3y2cmwg5PdwTzUwfUXSfaHL3qyV8fWmQvaxBPw8BSpV97Ubg7)WUAv0MVaOPXbMFbAjFEHHVEEnJwJ)dqnmNaZ7Tcj8aDCnKU0farcbfACQIfCS2kqtGB0sQRvrBAcGSSdBpNsgRdqU3IQRdYadHECIGx5laIefr1ZPKX6a0rZ5UjdGMghy(bcuQy2ugyjJ)ryzh2aKUofYaTAH6OzFE7mmNaZFE7j0tah2rTEEbzmfAcGMghy(bhRTcSlfsuPzCdOlBGoUgsx6cCJwsDoW8lql5Zlm81ZRz0A8FGXYipKJwsDTkCJzlWyzKNoy1M5Av0gZwaejkIcjnosb1Cy9kFbqKOiQERqcxT4xaQaSX0LB0J(bUrlPohy(bhRTcSlfsuPzCd4KbDHkH6ZlPqTIrA)aisuefCS2kaD0CUBYaaLwWCbwcUeBfySmYtV9FyxTkAJzlWqOhACpmjltfOHWZlaJwOoAwhy(bcuQy2ugGrxuy1M56Brnaiu7886Al1IFJfb98YOlkSAZCbwmL16Wol50eqDqV3ng)aKJT43ZRZAmbtm(bUrlPUwfUPjWsg)l1ITrWrk4sw5lqRwOoA2N3odZjW8a65e4alz8FRI28fyXuwRd7SK7GTyDidmXSfqhZwajXSfOjMTCbAScuqXzl(V3AttGLm(V3nnbglJ80B)h2vRc3y2cSKX)04ifuZH1R8faz5ne2RVf1aGqTZZRRTul(nwe0ZlYYBiSxGX(pSRwfU5lasXIXoSKSmvaQalz8FRc38fGcR2mxRI20ea9y6seqzGXYipKJwsDTkAJzlaDLTMvfJs)ne8MYnPrlLs7VPebcOk4azmkdCJwsDoW8deOuXSPmaIefr1ZPKX6DpVvDXq)audZjWChy(fOL85fg(651mAn(pWqOhGPSwAimg)aU8PXwiZxGLqLXw97UXiDauN11bZvu6LaZJrP)gc4VT1v0s6aisuefsAuyoiqPIPR(bwY4)Ec9qJ7HttGLm(VN4WPjGE4skswMkW0iSIJnGhMFb61IX(8AgTg)harIIOqsJcZDAbYtog67hOlWy1oyUIsFfY8fySmYdiJ)Bv0gZwaejkIcPdm)abkvmBkdme6PNtjJ1b(2jj3DcQUoidGirruiL63kFb6GzyFEjXbCTLAXVX(82V7gyi0Ju4IlaJDylDUe]] )


end
