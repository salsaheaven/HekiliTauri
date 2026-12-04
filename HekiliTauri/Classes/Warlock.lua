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

local addSetting = ns.addSetting
local addToggle = ns.addToggle


local ignoreCastOnReset = ns.ignoreCastOnReset

local registerCustomVariable = ns.registerCustomVariable
local registerInterrupt = ns.registerInterrupt

local removeResource = ns.removeResource

local setArtifact = ns.setArtifact
local setClass = ns.setClass
local setPotion = ns.setPotion
local setRegenModel = ns.setRegenModel
local setRole = ns.setRole
local setTalentLegendary = ns.setTalentLegendary


local RegisterEvent = ns.RegisterEvent
local RegisterUnitEvent = ns.RegisterUnitEvent

local storeDefault = ns.storeDefault


local PTR = ns.PTR or false

if (select(2, UnitClass('player')) == 'WARLOCK') then

    ns.initializeClassModule = function ()
    
        setClass( "WARLOCK" )
        --setSpecialization( "affliction" )

        -- Resources
        addResource( "mana", SPELL_POWER_MANA )
        addResource( "soul_shards", SPELL_POWER_SOUL_SHARDS, true )   
     
        state.seeds_of_corruption = setmetatable( {}, {
            __index = function( t, k, v )
                if k == 'count' then
                    t[ k ] = max( GetSpellCount( state.action.seed_of_corruption.id ), state.active_dot.seed_of_corruption )
                    return t[ k ]
                end
            end } )
            
        state.soul_shards = setmetatable( {
                actual = nil,
                max = 5,
                active_regen = 0,
                inactive_regen = 0,
                forecast = {},
                times = {},
                values = {},
                fcount = 0,
                regen = 0,
                regenerates = false,
            }, { __index = function( t, k )
                if k == 'count' or k == 'current' then
                    return t.actual

                elseif k == 'actual' then
                    -- HekiliTauri 0.2.7: Zerstörung nutzt Bruchstücke (10 je Splitter). Nur übernehmen, wenn der Client
                    -- plausible Werte liefert (ganzzahliger Anteil muss zum normalen Wert passen).
                    local whole = UnitPower( "player", SPELL_POWER_SOUL_SHARDS )
                    if state.spec.destruction then
                        local frac = UnitPower( "player", SPELL_POWER_SOUL_SHARDS, true )
                        if type( frac ) == "number" and frac >= whole * 10 and frac < ( whole + 1 ) * 10 then whole = frac / 10 end
                    end
                    t.actual = whole
                    return t.actual
                end
            end } )

        addMetaFunction( 'state', 'soul_shard', function () return soul_shards.current end )


        setRegenModel( {
            drain_soul = {
                resource = 'mana',

                spec = 'affliction',

                aura = 'drain_soul',
                debuff = true,

                last = function ()
                    local app = state.debuff.drain_soul.applied
                    local t = state.query_time

                    local tick_time = class.auras.drain_soul.tick_time

                    local since = t - app
                    local ticks = floor( since / class.auras.drain_soul.tick_time )

                    local last = ( app + ( ticks * tick_time ) )
                    local remains = state.debuff.drain_soul.remains

                    while ( remains >= 0 ) do
                        last = last + tick_time
                        remains = remains - tick_time
                    end

                    return app + ( ticks * tick_time )
                end,

                interval = function ( now, val )
                    return class.auras.drain_soul.tick_time end,

                stop = function( x )
                    return x < ( 0.03 * state.mana.max )
                end,

                value = function( x )
                    return - 0.03 * state.mana.max
                end,
            }
        } )


        addHook( 'timeToReady', function( wait, action )
            local ability = action and class.abilities[ action ]

            if ability and ability.spend_type == "soul_shards" and ability.spend > state.soul_shards.current then
                wait = 3600
            end

            return wait
        end )

        
        -- Talents
        --[[ Absolute Corruption: Corruption is now permanent and deals 25% increased damage. Duration reduced to 40 sec against players. ]]
        addTalent( "absolute_corruption", 196103 ) -- 21180

        --[[ Burning Rush: Increases your movement speed by 50%, but also damages you for 4% of your maximum health every 1 sec. Movement impairing effects may not reduce you below 100% of normal movement speed. Lasts until cancelled. ]]
        addTalent( "burning_rush", 111400 ) -- 19291

        --[[ Contagion: You deal 18% increased damage to targets affected by your Unstable Affliction. ]]
        addTalent( "contagion", 196105 ) -- 22044

        --[[ Dark Pact: Sacrifices 20% of your demon's current health to shield you for 400% of the sacrificed health for 20 sec. If you have no demon, your health is sacrificed instead. Usable while suffering from control impairing effects. ]]
        addTalent( "dark_pact", 108416 ) -- 19288

        --[[ Demon Skin: Your Soul Leech absorption now passively recharges at a rate of 1% of maximum health every 1 sec, and may now absorb up to 20% of maximum health. ]]
        addTalent( "demon_skin", 219272 ) -- 22047

        --[[ Demonic Circle: Summons a Demonic Circle for 15 min, allowing you to cast it again to teleport to its location and remove all movement slowing effects. Limit 1. ]]
        addTalent( "demonic_circle", 48018 ) -- 19280

        --[[ Empowered Life Tap: Life Tap increases your damage dealt by 10% for 20 sec. ]]
        addTalent( "empowered_life_tap", 235157 ) -- 22088

        --[[ Grimoire of Sacrifice: Sacrifice your demon to gain Demonic Power, causing your spells to sometimes also deal 9,346 Shadow damage to the target and other enemies within 8 yds. Lasts 1 |4hour:hrs; or until you summon a demon. ]]
        addTalent( "grimoire_of_sacrifice", 108503 ) -- 19295

        --[[ Grimoire of Service: Summons a second demon which fights for you for 25 sec and deals 100% increased damage. 1.5 min cooldown. The demon will immmediately use one of its special abilities when summoned:    Grimoire: Imp: Cleanses 1 harmful Magic effect from you.  Grimoire: Voidwalker Taunts its target.  Grimoire: Succubus Seduces its target.  Grimoire: Felhunter Interrupts its target. ]]
        addTalent( "grimoire_of_service", 108501 ) -- 19294

        --[[ Grimoire of Supremacy: You are able to maintain control over even greater demons indefinitely, allowing you to summon a Doomguard or Infernal as a permanent pet. ]]
        addTalent( "grimoire_of_supremacy", 152107 ) -- 21182

        --[[ Haunt: A ghostly soul haunts the target, dealing 149,717 Shadow damage and increasing your damage dealt to the target by 30% for 15 sec. If the target dies, Haunt's cooldown is reset. ]]
        addTalent( "haunt", 48181 ) -- 19290

        --[[ Howl of Terror: Let loose a terrifying howl, causing 5 enemies within 10 yds to flee in fear, disorienting them for 20 sec. Damage may cancel the effect. ]]
        addTalent( "howl_of_terror", 5484 ) -- 22476

        --[[ Malefic Grasp: While channeling Drain Soul, your damage over time effects deal 70% increased damage to the target. ]]
        addTalent( "malefic_grasp", 235155 ) -- 22040

        --[[ Mortal Coil: Horrifies an enemy target into fleeing, incapacitating for 3 sec and healing you for 20% of maximum health. ]]
        addTalent( "mortal_coil", 6789 ) -- 19285

        --[[ Phantom Singularity: Places a phantom singularity above the target, which consumes the life of all enemies within 25 yards, dealing 258,736 damage over 14.1 sec, healing you for 30% of the damage done. ]]
        addTalent( "phantom_singularity", 205179 ) -- 19281

        --[[ Siphon Life: Siphons the target's life essence, dealing 90,720 damage over 15 sec and healing you for 100% of the damage it deals. ]]
        addTalent( "siphon_life", 63106 ) -- 19279

        --[[ Soul Conduit: Every Soul Shard you spend has a 20% chance to be refunded. ]]
        addTalent( "soul_conduit", 215941 ) -- 19293

        --[[ Soul Effigy: Creates a Soul Effigy bound to the target, which is attackable only by you. 35% of all damage taken by the Effigy is duplicated on the original target. Limit 1. Lasts 10 min. ]]
        addTalent( "soul_effigy", 205178 ) -- 19284

        --[[ Soul Harvest: Increases your damage and your pets' damage by 20%. Lasts 15 sec, increased by 2 sec for each target afflicted by your Agony, up to a maximum of 35 sec. ]]
        addTalent( "soul_harvest", 196098 ) -- 22046

        --[[ Sow the Seeds: Seed of Corruption will now embed a demon seed in 2 additional nearby enemies. ]]
        addTalent( "sow_the_seeds", 196226 ) -- 19292

        --[[ Writhe in Agony: Agony's damage may now ramp up twice as high. ]]
        addTalent( "writhe_in_agony", 196102 ) -- 22090


        -- Traits
        addTrait( "compounding_horror", 199282 )
        addTrait( "concordance_of_the_legionfall", 239042 )
        addTrait( "crystalline_shadows", 221862 )
        addTrait( "degradation_of_the_black_harvest", 241257 )
        addTrait( "drained_to_a_husk", 199120 )
        addTrait( "fatal_echoes", 199257 )
        addTrait( "harvester_of_souls", 201424 )
        addTrait( "hideous_corruption", 199112 )
        addTrait( "inherently_unstable", 199152 )
        addTrait( "inimitable_agony", 199111 )
        addTrait( "long_dark_night_of_the_soul", 199214 )
        addTrait( "perdition", 199158 )
        addTrait( "reap_souls", 216698 )
        addTrait( "rend_soul", 238144 )
        addTrait( "seeds_of_doom", 199153 )
        addTrait( "shadows_of_the_flesh", 199212 )
        addTrait( "shadowy_incantations", 199163 )
        addTrait( "sinister_seeds", 238108 )
        addTrait( "soul_flame", 199471 )
        addTrait( "soulstealer", 214934 )
        addTrait( "sweet_souls", 199220 )
        addTrait( "winnowing", 238072 )
        addTrait( "wrath_of_consumption", 199472 )

        -- Auras
        addAura( "agony", 980, "duration", 18, "tick_time", 2 )
            modifyAura( "agony", "tick_time", function( x )
                return x * haste
            end )
        addAura( "banish", 710, "duration", 30 )
        addAura( "corruption", 146739, "duration", 14, "tick_time", 2 )
            modifyAura( "corruption", "tick_time", function( x )
                return x * haste
            end )

        addAura( "dark_pact", 108416, "duration", 20 )
        addAura( "deadwind_harvester", 216708, "duration", 60 )
        addAura( "demonic_circle", 48018, "duration", 900 )
        addAura( "demonic_power", 196099, "duration", 3600 )
        addAura( "drain_soul", 198590, "duration", 6, "tick_time", 1 )
            modifyAura( "drain_soul", "duration", function( x )
                return x * haste
            end )

            modifyAura( "drain_soul", "tick_time", function( x )
                return x * haste
            end )

        addAura( "empowered_life_tap", 235156, "duration", 20 )
        addAura( "enslave_demon", 1098, "duration", 300 )
        addAura( "eye_of_kilrogg", 126, "duration", 45 )
        addAura( "haunt", 48181, "duration", 10 )
        addAura( "mastery_potent_afflictions", 77215 )
        addAura( "phantom_singularity", 205179, "duration", 16 )
            modifyAura( "phantom_singularity", "duration", function( x )
                return x * haste
            end )

        addAura( "ritual_of_summoning", 698 )
        addAura( "seed_of_corruption", 27243, "duration", 18 )
        addAura( "sindorei_spite", 208868, "duration", 25 )
        addAura( "siphon_life", 63106, "duration", 15, "tick_time", 3 )
            modifyAura( "siphon_life", "tick_time", function( x )
                return x * haste
            end )

        addAura( "soul_effigy", 205178, "duration", 600 )
        addAura( "soul_harvest", 196098, "duration", 36 )
        addAura( "soul_leech", 108370 )
        addAura( "soulstone", 20707, "duration", 900 )
        addAura( "tormented_souls", 216695, "duration", 3600, "max_stack", 12 )
        addAura( "unending_resolve", 104773, "duration", 8 )
        addAura( "unending_breath", 5697, "duration", 600 )
        addAura( "unstable_affliction", 233490, "duration", 8, "tick_time", 2 )        
            modifyAura( "unstable_affliction", "duration", function( x ) return x * haste end )
            modifyAura( "unstable_affliction", "tick_time", function( x ) return x * haste end )
            class.auras.unstable_affliction_1 = class.auras.unstable_affliction

        addAura( "unstable_affliction_2", 233496, "duration", 8, "tick_time", 2 )
            modifyAura( "unstable_affliction_2", "duration", function( x ) return x * haste end )
            modifyAura( "unstable_affliction_2", "tick_time", function( x ) return x * haste end )

        addAura( "unstable_affliction_3", 233497, "duration", 8, "tick_time", 2 )
            modifyAura( "unstable_affliction_3", "duration", function( x ) return x * haste end )
            modifyAura( "unstable_affliction_3", "tick_time", function( x ) return x * haste end )

        addAura( "unstable_affliction_4", 233498, "duration", 8, "tick_time", 2 )
            modifyAura( "unstable_affliction_4", "duration", function( x ) return x * haste end )
            modifyAura( "unstable_affliction_4", "tick_time", function( x ) return x * haste end )

        addAura( "unstable_affliction_5", 233499, "duration", 8, "tick_time", 2 )
            modifyAura( "unstable_affliction_5", "duration", function( x ) return x * haste end )
            modifyAura( "unstable_affliction_5", "tick_time", function( x ) return x * haste end )


        -- Gear Sets
        addGearSet( 'tier21', 152174, 152177, 152172, 152176, 152173, 152175 )

        addGearSet( 'tier20', 147183, 147186, 147181, 147185, 147182, 147184 )

        addGearSet( 'tier19', 138314, 138323, 138373, 138320, 138311, 138317 )

        addGearSet( 'class', 139765, 139768, 139767, 139770, 139764, 139769, 139766, 139763 )
        
        addGearSet( 'ulthalesh_the_deadwind_harvester', 128942 )
        setArtifact( 'ulthalesh_the_deadwind_harvester' )

        addGearSet( 'amanthuls_vision', 154172 )
        addGearSet( 'hood_of_eternal_disdain', 132394 )
        addGearSet( 'norgannons_foresight', 132455 )
        addGearSet( 'pillars_of_the_dark_portal', 132357 )
        addGearSet( 'power_cord_of_lethtendris', 132457 )
        addGearSet( 'reap_and_sow', 144364 )
        addGearSet( 'sacrolashs_dark_strike', 132378 )
        addGearSet( 'sindorei_spite', 132379 )
        addGearSet( 'soul_of_the_netherlord', 151649 )
        addGearSet( 'stretens_sleepless_shackles', 132381 )
        addGearSet( 'the_master_harvester', 151821 )

        setTalentLegendary( 'soul_of_the_netherlord', 'affliction',     'deaths_embrace' )
        setTalentLegendary( 'soul_of_the_netherlord', 'destruction',    'eradication' )
        setTalentLegendary( 'soul_of_the_netherlord', 'demonology',     'grimoire_of_synergy' )


        --[[ local afflictions = {
            [233490] = true,
            [233496] = true,
            [233497] = true,
            [233498] = true,
            [233499] = true
        } ]]

        registerCustomVariable( 'unstable_afflictions', 
            setmetatable( {}, { __index = function( t, k )
                return  ( state.dot.unstable_affliction.up and 1 or 0 ) +
                        ( state.dot.unstable_affliction_2.up and 1 or 0 ) +
                        ( state.dot.unstable_affliction_3.up and 1 or 0 ) +
                        ( state.dot.unstable_affliction_4.up and 1 or 0 ) +
                        ( state.dot.unstable_affliction_5.up and 1 or 0 )
            end
        } ) )

        function state.applyUnstableAffliction( duration )
            if state.debuff.unstable_affliction.down then
                state.applyDebuff( 'target', 'unstable_affliction', duration or ( 8 * state.haste ) )

            else
                for i = 2, 5 do
                    local aura = "unstable_affliction_" .. i

                    if state.debuff[ aura ].down then
                        state.applyDebuff( 'target', aura, duration or ( 8 * state.haste ) )
                        break -- HekiliTauri 0.2.7: nur EIN freier Slot pro Zauber
                    end
                end
            end
        end


        local summons = {
            [18540] = true,
            [157757] = true,
            [1122] = true,
            [157898] = true,
        }

        local last_sindorei_spite = 0

        RegisterUnitEvent( "UNIT_SPELLCAST_SUCCEEDED", function( _, unit, spell, _, spellID )

            if not UnitIsUnit( unit, "player" ) then return end

            local now = GetTime()

            if summons[ spellID ] then
                if state.talent.grimoire_of_supremacy.enabled and now - last_sindorei_spite > 180 then
                    last_sindorei_spite = now
                elseif not state.talent.grimoire_of_supremacy.enabled and now - last_sindorei_spite > 25 then
                    last_sindorei_spite = now
                end
            end

        end )


        addHook( 'reset_precast', function ()

            state.soul_shards.actual = nil
            if ns.warlockResetPrecast then ns.warlockResetPrecast() end

            local now = GetTime()
            local icd = ( state.talent.grimoire_of_supremacy.enabled and 180 or 25 )

            if now - last_sindorei_spite < icd then
                state.cooldown.sindorei_spite_icd.applied = last_sindorei_spite
                state.cooldown.sindorei_spite_icd.expires = last_sindorei_spite + icd
                state.cooldown.sindorei_spite_icd.duration = icd
            end

        end )



        ignoreCastOnReset( "drain_soul" ) -- testing for breaking channels.
        setPotion( "prolonged_power" )

        -- Abilities

        -- Agony
        --[[ Inflicts increasing agony on the target, causing up to 116,867 Shadow damage over 18 sec. Damage starts low and increases over the duration. Refreshing Agony maintains its current damage level.    Agony damage sometimes generates 1 Soul Shard. ]]

        addAbility( "agony", {
            id = 980,
            spend = 0.03,
            min_cost = 24000,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 40,
            recheck = function ()
                return remains, remains - ( tick_time + gcd ), remains - ( duration * 0.3 )
            end
        } )

        addHandler( "agony", function ()
            applyDebuff( 'target', 'agony', 18, debuff.agony.stack or 1 )
        end )


        -- Banish
        --[[ Banishes an enemy Demon, Aberration, or Elemental, preventing any action for 30 sec. Limit 1. Casting Banish again on the target will cancel the effect. ]]

        addAbility( "banish", {
            id = 710,
            spend = 0.02,
            min_cost = 20000,
            spend_type = "mana",
            cast = 1.5,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 30,
        } )

        modifyAbility( "banish", "cast", function( x ) return x * haste end )

        addHandler( "banish", function ()
            applyDebuff( 'target', 'banish', 30 )
        end )


        -- Corruption
        --[[ Corrupts the target, causing 79,765 Shadow damage over 14 sec. ]]

        addAbility( "corruption", {
            id = 172,
            spend = 0.03,
            min_cost = 24000,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 40,
            recheck = function ()
                return remains, remains - ( tick_time + gcd ), remains - ( duration * 0.3 )
            end
        } )

        addHandler( "corruption", function ()
            applyDebuff( 'target', 'corruption', talent.absolute_corruption.enabled and 3600 or 14 )
        end )


        -- Create Healthstone
        --[[ Creates a Healthstone that can be consumed to restore 366,314 health. ]]

        addAbility( "create_healthstone", {
            id = 6201,
            spend = 0.05,
            min_cost = 40000,
            spend_type = "mana",
            cast = 3,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 0,
        } )

        modifyAbility( "create_healthstone", "cast", function( x ) return x * haste end )

        addHandler( "create_healthstone", function ()
            -- does nothing we care about, not really needed but /shrug.
        end )


        -- Create Soulwell
        --[[ Creates a Soulwell for 2 min. Party and raid members can use the Soulwell to acquire a Healthstone. ]]

        addAbility( "create_soulwell", {
            id = 29893,
            spend = 0.1,
            min_cost = 80000,
            spend_type = "mana",
            cast = 3,
            gcdType = "spell",
            cooldown = 120,
            min_range = 0,
            max_range = 30,
        } )

        addHandler( "create_soulwell", function ()
            -- proto
        end )


        -- Dark Pact
        --[[ Sacrifices 20% of your demon's current health to shield you for 400% of the sacrificed health for 20 sec. If you have no demon, your health is sacrificed instead. Usable while suffering from control impairing effects. ]]

        addAbility( "dark_pact", {
            id = 108416,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            talent = "dark_pact",
            cooldown = 60,
            min_range = 0,
            max_range = 100,
        } )

        addHandler( "dark_pact", function ()
            applyBuff( "dark_pact", 20 )
        end )


        -- Demonic Circle
        --[[ Summons a Demonic Circle for 15 min, allowing you to cast it again to teleport to its location and remove all movement slowing effects. Limit 1. ]]

        addAbility( "demonic_circle", {
            id = 48018,
            spend = 0.05,
            min_cost = 40000,
            spend_type = "mana",
            cast = 0.5,
            gcdType = "spell",
            talent = "demonic_circle",
            cooldown = 0,
            min_range = 0,
            max_range = 0,
        } )

        modifyAbility( "demonic_circle", "cast", function( x ) return x * haste end )

        addHandler( "demonic_circle", function ()
            applyBuff( "demonic_circle", 900 )
        end )


        -- Demonic Gateway
        --[[ Creates a demonic gateway between two locations. Activating the gateway transports the user to the other gateway. Each player can use a Demonic Gateway only once per 1.5 min. ]]

        addAbility( "demonic_gateway", {
            id = 111771,
            spend = 0.1,
            min_cost = 80000,
            spend_type = "mana",
            cast = 3,
            gcdType = "spell",
            cooldown = 10,
            min_range = 10,
            max_range = 40,
        } )

        modifyAbility( "demonic_gateway", "cast", function( x ) return x * haste end )

        addHandler( "demonic_gateway", function ()
            -- proto
        end )


        -- Drain Soul
        --[[ Drains the target's soul, causing 139,272 Shadow damage over 5.3 sec, and healing you for 200% of the damage done.  Generates 1 Soul Shard if the target dies during this effect. ]]

        addAbility( "drain_soul", {
            id = 198590,
            spend = 0,
            min_cost = 0,
            spend_type = "mana",
            cast = 6,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 40,
            aura = 'drain_soul',

            channeled = true,
            prechannel = true, -- run the ability's handler at the start.
            breakable = true,
            breakchannel = function ()
                removeDebuff( "target", "drain_soul" )
            end,
        } )

        modifyAbility( "drain_soul", "cast", function( x ) return x * haste end )        

        addHandler( "drain_soul", function ()
            applyDebuff( "target", "drain_soul", 6 * haste )
            applyBuff( "casting", 6 * haste )
            channelSpell( "drain_soul" )
        end )


        -- Enslave Demon
        --[[ Enslaves the target demon up to level 108, forcing it to do your bidding for 5 min. ]]

        addAbility( "enslave_demon", {
            id = 1098,
            spend = 0.05,
            min_cost = 40000,
            spend_type = "mana",
            cast = 3,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 30,
        } )

        modifyAbility( "enslave_demon", "cast", function( x ) return x * haste end )

        addHandler( "enslave_demon", function ()
            applyDebuff( "target", "enslave_demon", 300 )
        end )


        -- Eye of Kilrogg
        --[[ Summons an Eye of Kilrogg and binds your vision to it. The eye is stealthed and moves quickly but is very fragile. ]]

        addAbility( "eye_of_kilrogg", {
            id = 126,
            spend = 0.04,
            min_cost = 32000,
            spend_type = "mana",
            cast = 2,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 50000,
        } )

        modifyAbility( "eye_of_kilrogg", "cast", function( x ) return x * haste end )

        addHandler( "eye_of_kilrogg", function ()
            -- Does nothing we're concerned about for DPS.
            applyBuff( "eye_of_kilrogg", 45 )
        end )


        -- Fear
        --[[ Strikes fear in the enemy, disorienting for 20 sec. Damage may cancel the effect. Limit 1. ]]

        addAbility( "fear", {
            id = 5782,
            spend = 0.1,
            min_cost = 80000,
            spend_type = "mana",
            cast = 1.7,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 30,
        } )

        modifyAbility( "fear", "cast", function( x ) return x * haste end )

        addHandler( "fear", function ()
            applyDebuff( "target", "fear", 20 )
        end )


        -- Grimoire of Service: Felhunter

        addAbility( "grimoire_felhunter", {
            id = 111897,
            known = 108501,
            spend = 1,
            spend_type = "soul_shards",
            cast = 0,
            gcdType = "spell",
            cooldown = 90,
            talent = 'grimoire_of_service'
        } )

        addHandler( "grimoire_felhunter", function ()
            summonPet( "grimoire_felhunter", 25 )
        end )

        class.abilities.service_pet = class.abilities.grimoire_felhunter


        -- Grimoire of Sacrifice

        addAbility( "grimoire_of_sacrifice", {
            id = 108503,
            spend = 0,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 30,
            talent = 'grimoire_of_sacrifice',
            usable = function () return pet.up end,
        } )

        addHandler( "grimoire_of_sacrifice", function ()
            dismissPet( 'imp' )
            dismissPet( 'voidwalker' )
            dismissPet( 'felhunter' )
            dismissPet( 'succubus' )
            applyBuff( "demonic_power" )
        end )


        addAbility ( "haunt", {
            id = 48181,
            spend = 0.05,
            spend_type = 'mana',
            cast = 1.5,
            gcdType = 'spell',
            cooldown = 25,
            talent = 'haunt',
            velocity = 30,
        } )

        modifyAbility( "haunt", "cast", function( x )
            return x * haste
        end )

        addHandler( "haunt", function ()
            applyDebuff( 'target', 'haunt', 10 )
        end )


        -- Health Funnel
        --[[ Sacrifices 24% of your maximum health to heal your summoned Demon for twice as much over 5.3 sec. ]]

        addAbility( "health_funnel", {
            id = 755,
            spend = 0,
            cast = 6,
            channeled = true,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 45,
        } )

        modifyAbility( "health_funnel", "cast", function( x ) return x * haste end )

        addHandler( "health_funnel", function ()
            -- I don't remember if it buffs you and debuffs pet, one or the other, both...  Doesn't matter.
        end )


        -- Life Tap
        --[[ Restores 30% of your maximum mana, at the cost of 10% of your maximum health. ]]

        addAbility( "life_tap", {
            id = 1454,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 0,
            aura = 'empowered_life_tap',
            recheck = function ()
                if talent.empowered_life_tap.enabled then
                    return buff.empowered_life_tap.remains, buff.empowered_life_tap.remains - gcd
                end
            end
        } )

        addHandler( "life_tap", function ()
            gain( mana.max * 0.3, "mana" )
            spend( health.max * 0.1, "health" )
            if talent.empowered_life_tap.enabled then applyBuff( "empowered_life_tap", 20 + buff.empowered_life_tap.remains ) end
        end )


        -- Phantom Singularity

        addAbility( "phantom_singularity", {
            id = 205179,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 40,
        } )

        addHandler( "phantom_singularity", function ()
            applyDebuff( "target", "phantom_singularity" )
        end )


        -- Meteor Strike -- Infernal Pet?
        --[[ The infernal releases a powerful burst of flames, dealing 9,116 Fire damage to nearby targets, and stunning them for 2 sec. ]]

        --[[ addAbility( "meteor_strike", {
            id = 171152,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 1,
            min_range = 0,
            max_range = 50000,
        } )

        addHandler( "meteor_strike", function ()
            -- Probably belongs to the pet?
        end ) ]]


        -- Reap Souls
        --[[ Consume all Tormented Souls collected by Ulthalesh, increasing your damage by 10% and doubling the effect of all of Ulthalesh's other traits for 5 sec per soul consumed.
             Ulthalesh collects Tormented Souls from each target you kill and occasionally escaped souls it previously collected. ]]

        addAbility( "reap_souls", {
            id = 216698,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 5,
            min_range = 0,
            max_range = 0,
            buff = 'tormented_souls',
            equipped = 'ulthalesh_the_deadwind_harvester',
            toggle = 'artifact',
            recheck = function ()
                return buff.deadwind_harvester.remains
            end
        } )

        addHandler( "reap_souls", function ()
            removeBuff( 'tormented_souls' )
            applyBuff( "deadwind_harvester", buff.tormented_souls.stack * 5 )
        end )


        -- Ritual of Summoning
        --[[ Begins a ritual to create a summoning portal, requiring the caster and 2 allies to complete. This portal can be used to summon party and raid members. ]]

        --[[ addAbility( "ritual_of_summoning", {
            id = 698,
            spend = 0.04,
            min_cost = 0,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 120,
            min_range = 0,
            max_range = 30,
        } )

        addHandler( "ritual_of_summoning", function ()
            -- proto
        end ) ]]


        -- Seed of Corruption
        --[[ Embeds a demon seed in the enemy target that will explode after 15.9 sec, dealing 41,985 Shadow damage to all enemies within 10 yards and applying Corruption to them.    The seed will detonate early if the target is hit by other detonations, or takes 52,704 damage from your spells. ]]

        addAbility( "seed_of_corruption", {
            id = 27243,
            spend = 1,
            min_cost = 1,
            spend_type = "soul_shards",
            cast = 2.5,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 40,
            recheck = function ()
                return dot.corruption.remains - ( cast_time + travel_time )
            end
        } )

        modifyAbility( "seed_of_corruption", "cast", function( x ) return x * haste end )

        addHandler( "seed_of_corruption", function ()
            applyDebuff( "target", "seed_of_corruption", 18 )
            if active_enemies > 1 then
                active_dot.seed_of_corruption = min( active_enemies, active_dot.seed_of_corruption + 2 )
            end
        end )


        -- Siphon Life
        --[[ Siphons the target's life essence, dealing 90,720 damage over 15 sec and healing you for 100% of the damage it deals. ]]

        addAbility( "siphon_life", {
            id = 63106,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            talent = "siphon_life",
            cooldown = 0,
            min_range = 0,
            max_range = 40,
            recheck = function ()
                return remains, remains - ( tick_time + gcd ), remains - ( duration * 0.3 )
            end
        } )

        addHandler( "siphon_life", function ()
            applyDebuff( "target", "siphon_life", 15 )
        end )


        -- Soul Effigy
        --[[ Creates a Soul Effigy bound to the target, which is attackable only by you. 35% of all damage taken by the Effigy is duplicated on the original target. Limit 1. Lasts 10 min. ]]

        addAbility( "soul_effigy", {
            id = 205178,
            spend = 0,
            cast = 1.5,
            gcdType = "spell",
            talent = "soul_effigy",
            cooldown = 0,
            min_range = 0,
            max_range = 40,
        } )

        modifyAbility( "soul_effigy", "cast", function( x ) return x * haste end )

        addHandler( "soul_effigy", function ()
            applyDebuff( "target", "soul_effigy", 600 )
            summonPet( "soul_effigy", 600 )
        end )


        -- Soul Harvest

        addAbility( "soul_harvest", {
            id = 196098,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            talent = "soul_harvest",
            cooldown = 120,
            toggle = "cooldowns",
            recheck = function () return buff.soul_harvest.remains - 8 end,
        } )

        addHandler( "soul_harvest", function ()
            local n = spec.demonology and active_dot.doom or ( spec.destruction and active_dot.immolate or active_dot.agony )
            applyBuff( "soul_harvest", min( 36, 12 + ( n * 4 ) ) )
        end )


        -- Soulstone
        --[[ Stores the soul of the target party or raid member, allowing resurrection upon death. Also castable to resurrect a dead target. Targets resurrect with 60% health and 20% mana. ]]

        addAbility( "soulstone", {
            id = 20707,
            spend = 0.05,
            min_cost = 40000,
            spend_type = "mana",
            cast = 3,
            gcdType = "spell",
            cooldown = 600,
            min_range = 0,
            max_range = 40,
        } )

        modifyAbility( "soulstone", "cast", function( x ) return x * haste end )

        addHandler( "soulstone", function ()
            applyBuff( "soulstone", 900 )
        end )


        -- Summon Doomguard
        --[[ Summons a Doomguard under the command of the Warlock.    The Doomguard deals strong damage to a single target at a time. ]]

        addAbility( "summon_doomguard", {
            id = 18540,
            spend = 1,
            min_cost = 1,
            spend_type = "soul_shards",
            cast = 2.5,
            gcdType = "spell",
            cooldown = 180,
            min_range = 0,
            max_range = 0,
            usable = function ()
                if talent.grimoire_of_supremacy.enabled then return not pet.alive end
                return true
            end,
        }, 157757 )

        modifyAbility( "summon_doomguard", "cast", function( x )
            if talent.grimoire_of_supremacy.enabled then return x * haste end
            return 0
        end )

        modifyAbility( "summon_doomguard", "cooldown", function( x )
            if talent.grimoire_of_supremacy.enabled then return 0 end
            return x
        end )

        modifyAbility( "summon_doomguard", "toggle", function( x )
            if not talent.grimoire_of_supremacy.enabled then return 'cooldowns' end
            return x
        end )

        addHandler( "summon_doomguard", function ()
            summonPet( "doomguard", talent.grimoire_of_supremacy.enabled and 3600 or 25 )
            if equipped.sindorei_spite then
                applyBuff( "sindorei_spite", 25 )
                setCooldown( "sindorei_spite_icd", talent.grimoire_of_supremacy.enabled and 180 or 25 )
            end
            removeBuff( "demonic_power" )
        end )


        -- Summon Infernal
        --[[ Summons an Infernal under the command of the Warlock.    The Infernal deals strong area of effect damage. ]]

        addAbility( "summon_infernal", {
            id = 1122,
            spend = 1,
            min_cost = 1,
            spend_type = "soul_shards",
            cast = 2.5,
            gcdType = "spell",
            cooldown = 180,
            min_range = 0,
            max_range = 0,
            usable = function ()
                if talent.grimoire_of_supremacy.enabled then return not pet.alive end
                return true
            end,
        }, 157898 )

        modifyAbility( "summon_infernal", "cast", function( x )
            if talent.grimoire_of_supremacy.enabled then return x * haste end
            return 0
        end )

        modifyAbility( "summon_infernal", "cooldown", function( x )
            if talent.grimoire_of_supremacy.enabled then return 0 end
            return x
        end )

        modifyAbility( "summon_infernal", "toggle", function( x )
            if not talent.grimoire_of_supremacy.enabled then return 'cooldowns' end
            return x
        end )

        addHandler( "summon_infernal", function ()
            summonPet( "infernal", talent.grimoire_of_supremacy.enabled and 3600 or 25 )
            if equipped.sindorei_spite then
                applyBuff( "sindorei_spite", 25 )
                setCooldown( "sindorei_spite_icd", talent.grimoire_of_supremacy.enabled and 180 or 25 )
            end
            removeBuff( "demonic_power" )
        end )


        -- Summon Imp

        addAbility( "summon_imp", {
            id = 688,
            spend = 1,
            spend_type = "soul_shards",
            cast = 2.5,
            gcdType = "spell",
            cooldown = 0,
            usable = function ()
                return not pet.alive and buff.demonic_power.down
            end,
        } )

        modifyAbility( "summon_imp", "cast", function( x ) return x * haste end )

        addHandler( "summon_imp", function ()
            summonPet( "imp" )
        end )


        -- Summon Voidwalker

        addAbility( "summon_voidwalker", {
            id = 697,
            spend = 1,
            spend_type = "soul_shards",
            cast = 2.5,
            gcdType = "spell",
            cooldown = 0,
            usable = function ()
                return not pet.alive and buff.demonic_power.down
            end,
        } )

        modifyAbility( "summon_voidwalker", "cast", function( x ) return x * haste end )

        addHandler( "summon_voidwalker", function ()
            summonPet( "voidwalker" )
        end )


        -- Summon Felhunter

        addAbility( "summon_felhunter", {
            id = 691,
            spend = 1,
            spend_type = "soul_shards",
            cast = 2.5,
            gcdType = "spell",
            cooldown = 0,
            usable = function ()
                return not pet.alive and buff.demonic_power.down
            end,
        } )

        modifyAbility( "summon_felhunter", "cast", function( x ) return x * haste end )

        addHandler( "summon_felhunter", function ()
            summonPet( "felhunter" )
        end )

        class.abilities.summon_pet = class.abilities.summon_felhunter


        -- Summon Succubus

        addAbility( "summon_succubus", {
            id = 712,
            spend = 1,
            spend_type = "soul_shards",
            cast = 2.5,
            gcdType = "spell",
            cooldown = 0,
            usable = function ()
                return not pet.alive and buff.demonic_power.down
            end,
        } )

        modifyAbility( "summon_succubus", "cast", function( x ) return x * haste end )

        addHandler( "summon_succubus", function ()
            summonPet( "succubus" )
        end )


        addAbility( "sindorei_spite_icd", {
            id = -90,
            name = "Sindorei Spite ICD",
            spend = 0,
            spend = "mana",
            cast = 0,
            gcdType = "off",
            cooldown = 25,
            hidden = true,
            usable = function () return false end
        } )

        modifyAbility( "sindorei_spite_icd", "cooldown", function( x )
            if talent.grimoire_of_supremacy.enabled then return 180 end
            return x
        end )


        -- Unending Breath
        --[[ Allows an ally to breathe underwater and increases swim speed by 20% for 10 min. ]]

        addAbility( "unending_breath", {
            id = 5697,
            spend = 0.02,
            min_cost = 16000,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 30,
        } )

        addHandler( "unending_breath", function ()
            applyBuff( "unending_breath", 600  )
        end )


        -- Unending Resolve
        --[[ Hardens your skin, reducing all damage you take by 40% and granting immunity to interrupt and silence effects for 8 sec. ]]

        addAbility( "unending_resolve", {
            id = 104773,
            spend = 0.1,
            min_cost = 80000,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 180,
            min_range = 0,
            max_range = 0,
        } )

        addHandler( "unending_resolve", function ()
            applyBuff( "unending_resolve", 8 )
        end )


        -- Unstable Affliction
        --[[ Afflicts the target with 106,864 Shadow damage over 7.0 sec. You may afflict a target with up to 5 Unstable Afflictions at once.  If dispelled, deals 106,864 damage to the dispeller and silences them for 4 sec.  Refunds 1 Soul Shard if the target dies while afflicted. ]]

        addAbility( "unstable_affliction", {
            id = 30108,
            spend = 1,
            min_cost = 1,
            spend_type = "soul_shards",
            cast = 1.5,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 40,
            aura = 'unstable_affliction',
            recheck = function ()
                return dot.unstable_affliction.remains - cast_time, dot.unstable_affliction_2.remains - cast_time, dot.unstable_affliction_3.remains - cast_time, dot.unstable_affliction_4.remains - cast_time, dot.unstable_affliction_5.remains - cast_time
            end
        } )

        modifyAbility( "unstable_affliction", "cast", function( x ) return x * haste end )

        addHandler( "unstable_affliction", function ()
            applyUnstableAffliction( 8 * haste )
            -- applyDebuff( "target", "unstable_affliction", 8 * haste, min( 5, debuff.unstable_affliction.stack + 1 ) )
        end )

        class.abilities.unstable_affliction_1 = class.abilities.unstable_affliction
        -- TODO: Check action.unstable_affliction_1.tick_time


        -- =====================================================================================
        -- HekiliTauri 0.2.7: Dämonologie und Zerstörung
        -- Werte geprüft gegen SimC legion-dev (7.3.5) Spelldaten und sc_warlock.cpp.
        -- =====================================================================================

        -- Talente (Abgleich per Name über die Spell-ID)
        addTalent( "deaths_embrace", 234876 )
        addTalent( "shadowfury", 30283 )
        -- Zerstörung
        addTalent( "backdraft", 196406 )
        addTalent( "roaring_blaze", 205184 )
        addTalent( "shadowburn", 17877 )
        addTalent( "reverse_entropy", 205148 )
        addTalent( "eradication", 196412 )
        addTalent( "cataclysm", 152108 )
        addTalent( "fire_and_brimstone", 196408 )
        addTalent( "wreak_havoc", 196410 )
        addTalent( "channel_demonfire", 196447 )
        -- Dämonologie
        addTalent( "shadowy_inspiration", 196269 )
        addTalent( "shadowflame", 205181 )
        addTalent( "demonic_calling", 205145 )
        addTalent( "impending_doom", 196270 )
        addTalent( "improved_dreadstalkers", 196272 )
        addTalent( "implosion", 196277 )
        addTalent( "hand_of_doom", 196283 )
        addTalent( "power_trip", 196605 )
        addTalent( "grimoire_of_synergy", 171975 )
        addTalent( "summon_darkglare", 205180 )
        addTalent( "demonbolt", 157695 )

        -- Artefakt-Eigenschaften (IDs nötig: ohne Zuordnung entstehen auf deutschen Clients deutsche Schlüssel)
        addTrait( "lord_of_flames", 224103 )
        addTrait( "conflagration_of_chaos", 219195 )
        addTrait( "fire_and_the_flames", 196222 )
        addTrait( "dimensional_rift", 196586 )
        addTrait( "dimension_ripper", 219415 )
        addTrait( "cry_havoc", 238110 )
        addTrait( "flame_rift", 238146 )
        addTrait( "flames_of_the_pit", 215183 )
        addTrait( "soulsnatcher", 196236 )
        addTrait( "chaotic_instability", 196217 )
        addTrait( "residual_flames", 196227 )
        addTrait( "fire_from_the_sky", 196258 )
        addTrait( "impish_incineration", 215273 )
        addTrait( "master_of_disaster", 196211 )
        addTrait( "burning_hunger", 196432 )
        addTrait( "devourer_of_life", 196301 )
        addTrait( "planeswalker", 196675 )
        addTrait( "eternal_struggle", 196305 )
        addTrait( "flames_of_the_black_harvest", 241253 )
        addTrait( "flames_of_sargeras", 238074 )
        addTrait( "thalkiels_consumption", 211714 )
        addTrait( "thalkiels_ascendance", 238145 )
        addTrait( "thalkiels_discord", 211720 )
        addTrait( "the_doom_of_azeroth", 211106 )
        addTrait( "breath_of_thalkiel", 221882 )
        addTrait( "sharpened_dreadfangs", 211123 )
        addTrait( "legionwrath", 211126 )
        addTrait( "dirty_hands", 211105 )
        addTrait( "doom_doubled", 218572 )
        addTrait( "infernal_furnace", 211119 )
        addTrait( "the_expendables", 211219 )
        addTrait( "maw_of_shadows", 211099 )
        addTrait( "open_link", 211144 )
        addTrait( "stolen_power", 211530 )
        addTrait( "imperator", 211158 )
        addTrait( "summoners_prowess", 211108 )
        addTrait( "thalkiels_lingering_power", 214935 )
        addTrait( "swarms_of_the_black_harvest", 241252 )
        addTrait( "left_hand_of_darkness", 238073 )
        addTrait( "jaws_of_shadow", 238109 )

        -- Ausrüstung
        addGearSet( 'scepter_of_sargeras', 128941 )
        setArtifact( 'scepter_of_sargeras' )
        addGearSet( 'skull_of_the_manari', 128943 )
        setArtifact( 'skull_of_the_manari' )
        addGearSet( 'lessons_of_spacetime', 144369 )
        addGearSet( 'wilfreds_sigil_of_superior_summoning', 132369 )
        addGearSet( 'feretory_of_souls', 132456 )
        addGearSet( 'odr_shawl_of_the_ymirjar', 132375 )
        addGearSet( 'kazzaks_final_curse', 132374 )
        addGearSet( 'recurrent_ritual', 132393 )
        addGearSet( 'wakeners_loyalty', 144385 )

        -- Auren: gemeinsam / Gebrechen-Ergänzungen
        addAura( "concordance_of_the_legionfall", 242586, "duration", 10 )
            class.auras[ 242583 ] = class.auras.concordance_of_the_legionfall
            class.auras[ 242584 ] = class.auras.concordance_of_the_legionfall
            class.auras[ 243096 ] = class.auras.concordance_of_the_legionfall
        addAura( "tormented_agony", 252938, "duration", 8 )
        addAura( "lord_of_flames", 226802, "duration", 600 )

        -- Auren: Zerstörung
        addAura( "immolate", 157736, "duration", 18, "tick_time", 3 )
            modifyAura( "immolate", "tick_time", function( x ) return x * haste end )
        addAura( "havoc", 80240, "duration", 10 )
        addAura( "active_havoc", -80240, "duration", 10 ) -- Pseudo-Buff: Chaos auf einem anderen Ziel aktiv
        addAura( "backdraft", 117828, "duration", 10, "max_stack", 4 )
        addAura( "roaring_blaze", 205690, "duration", 30, "max_stack", 100 )
        addAura( "eradication", 196414, "duration", 7 )
        addAura( "shadowburn", 17877, "duration", 5 )
        addAura( "conflagration_of_chaos", 196546, "duration", 20 )
        addAura( "lessons_of_spacetime", 236176, "duration", 5 )
        addAura( "embrace_chaos", 212019, "duration", 4 )
        addAura( "channel_demonfire", 196447, "duration", 3 )

        -- Auren: Dämonologie
        addAura( "doom", 603, "duration", 20, "tick_time", 20 )
            modifyAura( "doom", "duration", function( x ) return ( x - ( talent.impending_doom.enabled and 3 or 0 ) ) * haste end )
            modifyAura( "doom", "tick_time", function( x ) return ( x - ( talent.impending_doom.enabled and 3 or 0 ) ) * haste end )
        addAura( "shadowflame", 205181, "duration", 8, "tick_time", 2, "max_stack", 3 )
            modifyAura( "shadowflame", "tick_time", function( x ) return x * haste end )
        addAura( "shadowy_inspiration", 196606, "duration", 15 )
        addAura( "demonic_calling", 205146, "duration", 20 )
        addAura( "demonic_synergy", 171982, "duration", 15 )
        addAura( "demonwrath", 193440, "duration", 3 )


        -- ---------------------------------------------------------------------------------
        -- Dämonen-Verfolgung über das Kampflog (Wildwichtel, Pirscher, Dunkler Blick,
        -- Verdammniswache/Höllenbestie ohne Vorherrschaft, Grimoire-Dämonen) inkl. Dämonischer Ermächtigung.
        -- Definitionen wie SimC: *_count = aktive Dämonen, *_remaining_duration = kürzeste Restdauer (-1 wenn keiner),
        -- *_no_de = aktive Dämonen ohne Dämonische Ermächtigung, pet_count = alle Hexer-Dämonen inkl. Hauptdiener.
        -- ---------------------------------------------------------------------------------
        local demonByNPC = {
            [55659] = "wild_imp", [99737] = "wild_imp",
            [98035] = "dreadstalker",
            [103673] = "darkglare",
            [11859] = "doomguard",
            [89] = "infernal",
        }
        local serviceBySpell = {
            [111859] = "service_imp", [111895] = "service_voidwalker", [111896] = "service_succubus",
            [111897] = "service_felhunter", [111898] = "service_felguard",
        }
        local demonDuration = { wild_imp = 12, dreadstalker = 12, darkglare = 12, doomguard = 25, infernal = 25, service = 27 }

        local realDemons = {}           -- GUID -> { t = Typ, pet = Name für pet.X, expires, de }
        local lastDreadstalkers = 0
        local lastHavoc = 0
        local strsplit, tonumber, pairs, ipairs, wipe = strsplit, tonumber, pairs, ipairs, wipe
        local G = _G -- WoW-API zur Laufzeit nachschlagen (Handler laufen in der state-Umgebung)

        local function npcFromGUID( guid )
            if type( guid ) ~= "string" then return nil end
            local unitType, _, _, _, _, npcID = strsplit( "-", guid )
            if unitType ~= "Creature" and unitType ~= "Pet" and unitType ~= "Vehicle" then return nil end
            return tonumber( npcID )
        end
        ns.warlockNPCFromGUID = npcFromGUID

        local function addRealDemon( guid, kind, petName, duration, now )
            realDemons[ guid ] = { t = kind, pet = petName or kind, expires = now + duration, de = 0 }
        end

        RegisterEvent( "COMBAT_LOG_EVENT_UNFILTERED", function( event, _, subtype, _, sourceGUID, _, _, _, destGUID, _, _, _, spellID )
            local me = state.GUID
            if not me then return end
            local now = GetTime()

            if subtype == "SPELL_SUMMON" and sourceGUID == me then
                local service = serviceBySpell[ spellID ]
                if service then
                    addRealDemon( destGUID, "service", service, demonDuration.service, now )
                    return
                end
                local kind = demonByNPC[ npcFromGUID( destGUID ) ]
                if not kind and state.talent.improved_dreadstalkers.enabled and now - lastDreadstalkers < 1 then
                    kind = "wild_imp" -- Wichtel aus Verbesserte Schreckenspirscher (falls andere NPC-ID)
                end
                if kind then
                    local dur = demonDuration[ kind ]
                    if kind == "dreadstalker" and state.set_bonus.tier19_4pc > 0 and state.spec.demonology then dur = dur + 2.5 end
                    addRealDemon( destGUID, kind, kind, dur, now )
                end
                return
            end

            if subtype == "SPELL_CAST_SUCCESS" and sourceGUID == me then
                if spellID == 104316 then lastDreadstalkers = now
                elseif spellID == 80240 then lastHavoc = now
                elseif spellID == 196277 then
                    for g, d in pairs( realDemons ) do
                        if d.t == "wild_imp" then realDemons[ g ] = nil end
                    end
                end
                return
            end

            if spellID == 193396 and sourceGUID == me and realDemons[ destGUID ] then
                if subtype == "SPELL_AURA_APPLIED" or subtype == "SPELL_AURA_REFRESH" then
                    realDemons[ destGUID ].de = now + 12
                elseif subtype == "SPELL_AURA_REMOVED" then
                    realDemons[ destGUID ].de = 0
                end
                return
            end

            if ( subtype == "UNIT_DIED" or subtype == "UNIT_DESTROYED" or subtype == "SPELL_INSTAKILL" ) and realDemons[ destGUID ] then
                realDemons[ destGUID ] = nil
            end
        end )

        -- Vorhersage-Kopie: wird bei jedem Reset aus den echten Daten neu aufgebaut, Handler fügen hinzu.
        state.warlock_demons = {}
        local demonPool = {}

        local function newDemon()
            local d = table.remove( demonPool ) or {}
            return d
        end

        local function addDemon( kind, petName, spawn, duration, de )
            local d = newDemon()
            d.t = kind
            d.pet = petName or kind
            d.spawn = spawn
            d.expires = spawn + duration
            d.de = de or 0
            table.insert( state.warlock_demons, d )
            return d
        end
        state.addWarlockDemon = addDemon

        local function demonActive( d, t )
            return d.spawn <= t and d.expires > t
        end

        local function countDemons( kind, needNoDE )
            local t, n = state.query_time, 0
            for _, d in ipairs( state.warlock_demons ) do
                if ( kind == nil or d.t == kind ) and demonActive( d, t ) and ( not needNoDE or d.de <= t ) then n = n + 1 end
            end
            return n
        end
        state.countWarlockDemons = countDemons

        local function remainingDemons( kind )
            local t, r = state.query_time, 5000
            for _, d in ipairs( state.warlock_demons ) do
                if d.t == kind and demonActive( d, t ) and d.expires - t < r then r = d.expires - t end
            end
            return r == 5000 and -1 or r
        end

        addMetaFunction( 'state', 'wild_imp_count', function () return countDemons( "wild_imp" ) end )
        addMetaFunction( 'state', 'dreadstalker_count', function () return countDemons( "dreadstalker" ) end )
        addMetaFunction( 'state', 'darkglare_count', function () return countDemons( "darkglare" ) end )
        addMetaFunction( 'state', 'doomguard_count', function () return countDemons( "doomguard" ) end )
        addMetaFunction( 'state', 'infernal_count', function () return countDemons( "infernal" ) end )
        addMetaFunction( 'state', 'service_count', function () return countDemons( "service" ) end )
        addMetaFunction( 'state', 'wild_imp_no_de', function () return countDemons( "wild_imp", true ) end )
        addMetaFunction( 'state', 'dreadstalker_no_de', function () return countDemons( "dreadstalker", true ) end )
        addMetaFunction( 'state', 'darkglare_no_de', function () return countDemons( "darkglare", true ) end )
        addMetaFunction( 'state', 'doomguard_no_de', function () return countDemons( "doomguard", true ) end )
        addMetaFunction( 'state', 'infernal_no_de', function () return countDemons( "infernal", true ) end )
        addMetaFunction( 'state', 'service_no_de', function () return countDemons( "service", true ) end )
        addMetaFunction( 'state', 'wild_imp_remaining_duration', function () return remainingDemons( "wild_imp" ) end )
        addMetaFunction( 'state', 'dreadstalker_remaining_duration', function () return remainingDemons( "dreadstalker" ) end )
        addMetaFunction( 'state', 'darkglare_remaining_duration', function () return remainingDemons( "darkglare" ) end )
        addMetaFunction( 'state', 'doomguard_remaining_duration', function () return remainingDemons( "doomguard" ) end )
        addMetaFunction( 'state', 'infernal_remaining_duration', function () return remainingDemons( "infernal" ) end )
        addMetaFunction( 'state', 'pet_count', function ()
            return countDemons( nil ) + ( ( G.UnitExists( "pet" ) and not G.UnitIsDead( "pet" ) ) and 1 or 0 )
        end )

        ns.warlockResetPrecast = function ()
            local now = GetTime()
            local list = state.warlock_demons

            for i = #list, 1, -1 do
                demonPool[ #demonPool + 1 ] = list[ i ]
                list[ i ] = nil
            end

            for g, d in pairs( realDemons ) do
                if d.expires <= now then
                    realDemons[ g ] = nil
                else
                    addDemon( d.t, d.pet, 0, d.expires, d.de )
                    -- pet.X.active / pet.X.remains für die Listen
                    state.summonPet( d.pet, d.expires - now )
                end
            end

            -- Chaos auf einem anderen Ziel (Zerstörung)
            local hv = lastHavoc + ( 10 )
            if hv > now then
                state.buff.active_havoc.name = class.abilities.havoc.name
                state.buff.active_havoc.count = 1
                state.buff.active_havoc.applied = lastHavoc
                state.buff.active_havoc.expires = hv
                state.buff.active_havoc.caster = 'player'
            end
        end

        -- Hauptdiener und Grimoire je Spezialisierung (wie SimC: summon_pet / service_pet)
        local function setSpecPets()
            if state.spec.demonology then
                class.abilities.summon_pet = class.abilities.summon_felguard
                class.abilities.service_pet = class.abilities.grimoire_felguard
            elseif state.spec.destruction then
                class.abilities.summon_pet = class.abilities.summon_imp
                class.abilities.service_pet = class.abilities.grimoire_imp
            else
                class.abilities.summon_pet = class.abilities.summon_felhunter
                class.abilities.service_pet = class.abilities.grimoire_felhunter
            end
        end
        ns.warlockSetSpecPets = setSpecPets

        addHook( 'specializationChanged', function ()
            setSpecPets()
        end )


        -- ---------------------------------------------------------------------------------
        -- Fähigkeiten: Zerstörung
        -- ---------------------------------------------------------------------------------
        local function shardGain( amount )
            -- Splitter-Bruchstücke (nur Zerstörung); gain() begrenzt auf 5.
            if amount > 0 then state.gain( amount, "soul_shards" ) end
        end
        state.warlockShardGain = shardGain

        addAbility( "incinerate", {
            id = 29722,
            spend = 0.05,
            spend_type = "mana",
            cast = 2,
            gcdType = "spell",
            cooldown = 0,
            known = function () return spec.destruction end,
        } )

        modifyAbility( "incinerate", "cast", function( x )
            x = x * ( 1 - 0.02 * artifact.fire_and_the_flames.rank )
            if buff.backdraft.up then x = x * 0.7 end
            return x * haste
        end )

        addHandler( "incinerate", function ()
            warlockShardGain( 0.2 * ( talent.fire_and_brimstone.enabled and max( 1, active_enemies ) or 1 ) )
            if buff.backdraft.up then removeStack( "backdraft" ) end
        end )


        addAbility( "chaos_bolt", {
            id = 116858,
            spend = 2,
            spend_type = "soul_shards",
            cast = 3,
            gcdType = "spell",
            cooldown = 0,
            known = function () return spec.destruction end,
        } )

        modifyAbility( "chaos_bolt", "cast", function( x )
            if buff.backdraft.up then x = x * 0.7 end
            if buff.embrace_chaos.up then x = x * 0.6 end
            return x * haste
        end )

        addHandler( "chaos_bolt", function ()
            if buff.backdraft.up then removeStack( "backdraft" ) end
            removeBuff( "embrace_chaos" )
            if talent.eradication.enabled then applyDebuff( "target", "eradication", 7 ) end
        end )


        addAbility( "conflagrate", {
            id = 17962,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 12,
            charges = 2,
            recharge = 12,
            known = function () return spec.destruction and not talent.shadowburn.enabled end,
        } )

        modifyAbility( "conflagrate", "charges", function( x ) return x + ( set_bonus.tier19_4pc > 0 and 1 or 0 ) end )
        modifyAbility( "conflagrate", "cooldown", function( x ) return ( x - ( set_bonus.tier19_4pc > 0 and 2 or 0 ) ) * haste end )
        modifyAbility( "conflagrate", "recharge", function( x ) return ( x - ( set_bonus.tier19_4pc > 0 and 2 or 0 ) ) * haste end )

        addHandler( "conflagrate", function ()
            warlockShardGain( 0.5 )
            if talent.backdraft.enabled then addStack( "backdraft", 10 * haste, 2 ) end
            if talent.roaring_blaze.enabled and dot.immolate.up then
                applyDebuff( "target", "roaring_blaze", 30, min( 100, debuff.roaring_blaze.stack + 1 ) )
            end
            removeBuff( "conflagration_of_chaos" )
        end )


        addAbility( "shadowburn", {
            id = 17877,
            spend = 0.02,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 12,
            charges = 2,
            recharge = 12,
            talent = "shadowburn",
        } )

        modifyAbility( "shadowburn", "charges", function( x ) return x + ( set_bonus.tier19_4pc > 0 and 1 or 0 ) end )
        modifyAbility( "shadowburn", "cooldown", function( x ) return ( x - ( set_bonus.tier19_4pc > 0 and 2 or 0 ) ) * haste end )
        modifyAbility( "shadowburn", "recharge", function( x ) return ( x - ( set_bonus.tier19_4pc > 0 and 2 or 0 ) ) * haste end )

        addHandler( "shadowburn", function ()
            warlockShardGain( 0.5 )
            if talent.backdraft.enabled then addStack( "backdraft", 10 * haste, 2 ) end
            applyDebuff( "target", "shadowburn", 5 )
            removeBuff( "conflagration_of_chaos" )
        end )


        addAbility( "immolate", {
            id = 348,
            spend = 0.06,
            spend_type = "mana",
            cast = 1.5,
            gcdType = "spell",
            cooldown = 0,
            known = function () return spec.destruction end,
        } )

        modifyAbility( "immolate", "cast", function( x ) return x * haste end )

        addHandler( "immolate", function ()
            local carry = min( debuff.immolate.remains, 18 * 0.3 )
            applyDebuff( "target", "immolate", 18 + carry )
            removeDebuff( "target", "roaring_blaze" )
        end )


        addAbility( "rain_of_fire", {
            id = 5740,
            spend = 3,
            spend_type = "soul_shards",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            known = function () return spec.destruction end,
        } )


        addAbility( "havoc", {
            id = 80240,
            spend = 0.08,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 45,
            known = function () return spec.destruction end,
            usable = function () return debuff.havoc.down end,
        } )

        modifyAbility( "havoc", "cooldown", function( x ) return x - ( talent.wreak_havoc.enabled and 20 or 0 ) end )

        addHandler( "havoc", function ()
            applyBuff( "active_havoc", 10 )
        end )


        addAbility( "dimensional_rift", {
            id = 196586,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 45,
            charges = 3,
            recharge = 45,
            known = function () return spec.destruction and equipped.scepter_of_sargeras end,
        } )

        addHandler( "dimensional_rift", function ()
            warlockShardGain( 0.3 )
            if equipped.lessons_of_spacetime then applyBuff( "lessons_of_spacetime", 5 ) end
        end )


        addAbility( "channel_demonfire", {
            id = 196447,
            spend = 0.048,
            spend_type = "mana",
            cast = 3,
            channeled = true,
            gcdType = "spell",
            cooldown = 25,
            talent = "channel_demonfire",
            usable = function () return dot.immolate.up end,
        } )

        modifyAbility( "channel_demonfire", "cast", function( x ) return x * haste end )
        modifyAbility( "channel_demonfire", "cooldown", function( x ) return x * haste end )

        addHandler( "channel_demonfire", function ()
            applyBuff( "casting", 3 * haste )
            channelSpell( "channel_demonfire" )
        end )


        addAbility( "cataclysm", {
            id = 152108,
            spend = 0,
            cast = 2.5,
            gcdType = "spell",
            cooldown = 30,
            talent = "cataclysm",
        } )

        modifyAbility( "cataclysm", "cast", function( x ) return x * haste end )

        addHandler( "cataclysm", function ()
            applyDebuff( "target", "immolate", 18 + min( debuff.immolate.remains, 18 * 0.3 ) )
            active_dot.immolate = max( active_dot.immolate, active_enemies )
        end )


        addAbility( "grimoire_imp", {
            id = 111859,
            spend = 1,
            spend_type = "soul_shards",
            cast = 0,
            gcdType = "spell",
            cooldown = 90,
            talent = "grimoire_of_service",
        } )

        addHandler( "grimoire_imp", function ()
            summonPet( "service_imp", 27 )
            addWarlockDemon( "service", "service_imp", query_time, 27 )
        end )


        -- ---------------------------------------------------------------------------------
        -- Fähigkeiten: Dämonologie
        -- ---------------------------------------------------------------------------------
        addAbility( "shadow_bolt", {
            id = 686,
            spend = 0.06,
            spend_type = "mana",
            cast = 2,
            gcdType = "spell",
            cooldown = 0,
            known = function () return spec.demonology and not talent.demonbolt.enabled end,
        } )

        modifyAbility( "shadow_bolt", "cast", function( x )
            if buff.shadowy_inspiration.up then return 0 end
            return x * haste
        end )

        addHandler( "shadow_bolt", function ()
            gain( 1, "soul_shards" )
            removeBuff( "shadowy_inspiration" )
        end )


        addAbility( "demonbolt", {
            id = 157695,
            spend = 0.048,
            spend_type = "mana",
            cast = 2,
            gcdType = "spell",
            cooldown = 0,
            talent = "demonbolt",
        } )

        modifyAbility( "demonbolt", "cast", function( x )
            if buff.shadowy_inspiration.up then return 0 end
            return x * haste
        end )

        addHandler( "demonbolt", function ()
            gain( 1, "soul_shards" )
            removeBuff( "shadowy_inspiration" )
        end )


        addAbility( "hand_of_guldan", {
            id = 105174,
            spend = 1,
            spend_type = "soul_shards",
            cast = 1.5,
            gcdType = "spell",
            cooldown = 0,
            known = function () return spec.demonology end,
            usable = function () return soul_shards.current >= 1 end,
        } )

        -- Verbraucht alle Splitter bis maximal 4 (mindestens 1).
        modifyAbility( "hand_of_guldan", "spend", function( x ) return max( 1, min( 4, soul_shards.current ) ) end )
        modifyAbility( "hand_of_guldan", "cast", function( x ) return x * haste end )

        addHandler( "hand_of_guldan", function ()
            local imps = max( 1, min( 4, floor( soul_shards.current ) ) )
            -- Wichtel erscheinen nach der Flugzeit (0,7 s) und leben 12 s.
            for i = 1, imps do addWarlockDemon( "wild_imp", "wild_imp", query_time + 0.7, 12 ) end
            if talent.hand_of_doom.enabled then
                applyDebuff( "target", "doom", ( 20 - ( talent.impending_doom.enabled and 3 or 0 ) ) * haste )
            end
        end )


        addAbility( "call_dreadstalkers", {
            id = 104316,
            spend = 2,
            spend_type = "soul_shards",
            cast = 2,
            gcdType = "spell",
            cooldown = 15,
            known = function () return spec.demonology end,
        } )

        modifyAbility( "call_dreadstalkers", "spend", function( x ) return buff.demonic_calling.up and 0 or x end )
        modifyAbility( "call_dreadstalkers", "cast", function( x ) return x * haste end )

        addHandler( "call_dreadstalkers", function ()
            local dur = 12 + ( set_bonus.tier19_4pc > 0 and 2.5 or 0 )
            addWarlockDemon( "dreadstalker", "dreadstalker", query_time, dur )
            addWarlockDemon( "dreadstalker", "dreadstalker", query_time, dur )
            if talent.improved_dreadstalkers.enabled then
                addWarlockDemon( "wild_imp", "wild_imp", query_time, dur )
                addWarlockDemon( "wild_imp", "wild_imp", query_time, dur )
            end
            removeBuff( "demonic_calling" )
        end )


        addAbility( "demonic_empowerment", {
            id = 193396,
            spend = 0.06,
            spend_type = "mana",
            cast = 1.5,
            gcdType = "spell",
            cooldown = 0,
            known = function () return spec.demonology end,
        } )

        modifyAbility( "demonic_empowerment", "cast", function( x ) return x * haste end )

        addHandler( "demonic_empowerment", function ()
            -- Ermächtigt alle zu diesem Zeitpunkt aktiven Dämonen für 12 s.
            local t = query_time
            for _, d in ipairs( warlock_demons ) do
                if d.spawn <= t and d.expires > t then d.de = t + 12 end
            end
            if talent.shadowy_inspiration.enabled then applyBuff( "shadowy_inspiration", 15 ) end
        end )


        addAbility( "doom", {
            id = 603,
            spend = 0.02,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            known = function () return spec.demonology end,
        } )

        addHandler( "doom", function ()
            local base = ( 20 - ( talent.impending_doom.enabled and 3 or 0 ) ) * haste
            applyDebuff( "target", "doom", base + min( debuff.doom.remains, base * 0.3 ) )
        end )


        addAbility( "implosion", {
            id = 196277,
            spend = 0.06,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            talent = "implosion",
            usable = function () return wild_imp_count > 0 end,
        } )

        addHandler( "implosion", function ()
            local t = query_time
            for _, d in ipairs( warlock_demons ) do
                if d.t == "wild_imp" and d.expires > t then d.expires = t end
            end
        end )


        addAbility( "shadowflame", {
            id = 205181,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 14,
            charges = 2,
            recharge = 14,
            talent = "shadowflame",
        } )

        addHandler( "shadowflame", function ()
            gain( 1, "soul_shards" )
            applyDebuff( "target", "shadowflame", 8, min( 3, debuff.shadowflame.stack + 1 ) )
        end )


        addAbility( "demonwrath", {
            id = 193440,
            spend = 0,
            cast = 3,
            channeled = true,
            gcdType = "spell",
            cooldown = 0,
            known = function () return spec.demonology end,
        } )

        modifyAbility( "demonwrath", "cast", function( x ) return x * haste end )

        addHandler( "demonwrath", function ()
            applyBuff( "casting", 3 * haste )
            channelSpell( "demonwrath" )
        end )


        addAbility( "summon_darkglare", {
            id = 205180,
            spend = 1,
            spend_type = "soul_shards",
            cast = 0,
            gcdType = "spell",
            cooldown = 24,
            talent = "summon_darkglare",
        } )

        addHandler( "summon_darkglare", function ()
            addWarlockDemon( "darkglare", "darkglare", query_time, 12 )
            summonPet( "darkglare", 12 )
        end )


        addAbility( "thalkiels_consumption", {
            id = 211714,
            spend = 0,
            cast = 2,
            gcdType = "spell",
            cooldown = 45,
            known = function () return spec.demonology and equipped.skull_of_the_manari end,
        } )

        modifyAbility( "thalkiels_consumption", "cast", function( x ) return x * haste end )


        addAbility( "summon_felguard", {
            id = 30146,
            spend = 1,
            spend_type = "soul_shards",
            cast = 2.5,
            gcdType = "spell",
            cooldown = 0,
            known = function () return spec.demonology end,
            usable = function () return not pet.alive and buff.demonic_power.down end,
        } )

        modifyAbility( "summon_felguard", "cast", function( x ) return x * haste end )

        addHandler( "summon_felguard", function ()
            summonPet( "felguard" )
        end )


        addAbility( "grimoire_felguard", {
            id = 111898,
            spend = 1,
            spend_type = "soul_shards",
            cast = 0,
            gcdType = "spell",
            cooldown = 90,
            talent = "grimoire_of_service",
        } )

        addHandler( "grimoire_felguard", function ()
            summonPet( "service_felguard", 27 )
            addWarlockDemon( "service", "service_felguard", query_time, 27 )
        end )

        -- Grimoire: Teufelsjäger (Gebrechen) zählt ebenfalls als Grimoire-Dämon.
        addHandler( "grimoire_felhunter", function ()
            summonPet( "grimoire_felhunter", 27 )
            summonPet( "service_felhunter", 27 )
            addWarlockDemon( "service", "service_felhunter", query_time, 27 )
        end )

        -- Verdammniswache / Höllenbestie: ohne Vorherrschaft als zeitlich begrenzte Dämonen zählen;
        -- Herr der Flammen (Artefakt) legt beim Beschwören der Höllenbestie den Sperr-Buff (600 s) an.
        addHandler( "summon_doomguard", function ()
            summonPet( "doomguard", talent.grimoire_of_supremacy.enabled and 3600 or 25 )
            if not talent.grimoire_of_supremacy.enabled then addWarlockDemon( "doomguard", "doomguard", query_time, 25 ) end
            if equipped.sindorei_spite and cooldown.sindorei_spite_icd.remains == 0 then
                applyBuff( "sindorei_spite", 25 )
                setCooldown( "sindorei_spite_icd", talent.grimoire_of_supremacy.enabled and 180 or 25 )
            end
            removeBuff( "demonic_power" )
        end )

        addHandler( "summon_infernal", function ()
            summonPet( "infernal", talent.grimoire_of_supremacy.enabled and 3600 or 25 )
            if not talent.grimoire_of_supremacy.enabled then addWarlockDemon( "infernal", "infernal", query_time, 25 ) end
            if artifact.lord_of_flames.rank > 0 and buff.lord_of_flames.down then applyBuff( "lord_of_flames", 600 ) end
            if equipped.sindorei_spite and cooldown.sindorei_spite_icd.remains == 0 then
                applyBuff( "sindorei_spite", 25 )
                setCooldown( "sindorei_spite_icd", talent.grimoire_of_supremacy.enabled and 180 or 25 )
            end
            removeBuff( "demonic_power" )
        end )

        setSpecPets()


        class.abilities.potion.elem.recheck = function ()
            if talent.haunt.enabled then return cooldown.haunt.remains end
            return 0
        end

    end


    storeDefault( [[SimC Affliction: default]], 'actionLists', 20180107.172146, [[dCdXdaGEIG2fvyBqs1mLQ0SbnFiXnrH7kvX3ik2jkTxLDRQ9d0Oicnmk63egmGHRI6GOQtre1XOklKO0sPswmv1YvPhkvEkYJH65qmrIatLcMmQmDHlsKCArxM01PqhwYwLQQntPTRcAzevNNi1NPI(oKK1rL62sz0OONre5KQaVvQkxdsk3tfYFHuVwfQfPI88MHrs9Lpu5M)i6SIZcMsyfP4hRCuh1gjbQTmcJj7ixkuleDSYn9KXZ0Z0HCtpj5nIW38CmAeposXJmdJ1Bggj1x(qLBYoIW38CmkkO(HJwbvBIr78wiNDOF5dvUr8(jmdPhHlieDHJu8OHjsm6GNlXviUJEXRJyi46VUSvthnITA6iuWwRPjgBT91vqiiaposXdc0BIe9GYDe)1jYOVA6rNOS1bcWBTWehP4Ddc0CEAKlfQfIow5MEY4zoYLIimEXkYmSyuhtfFmdXHAt)y(Jyi4yRMoIYwhiaV1ctCKI3niqZ5IXkFggj1x(qLBYoIW38CmkkO(HduDZGPIoF0LtXlTd9lFOYnI3pHzi9iCbHOlCKIhnmrIrh8CjUcXD0lEDedbx)1LTA6OrSvthHc2AnnXyRTVUccbb4XrkEqGEtKOhuUGas0tYJ4Vorg9vtp6eLToqaERfM4ifVBqauDZGPEAKlfQfIow5MEY4zoYLIimEXkYmSyuhtfFmdXHAt)y(Jyi4yRMoIYwhiaV1ctCKI3niaQUzWuxmwjndJK6lFOYnzhr4BEogffu)WbZY4ho0V8Hk3iE)eMH0JWfeIUWrkE0WejgDWZL4ke3rV41rmeC9xx2QPJgXwnDekyR10eJT2(6kieeGhhP4bb6nrIEq5ccir5sEe)1jYOVA6rNOS1bcWBTWehP4DdcWSm(XPrUuOwi6yLB6jJN5ixkIW4fRiZWIrDmv8XmehQn9J5pIHGJTA6ikBDGa8wlmXrkE3GamlJFSyXi2QPJOS1bcWBTWehP4DdcWP2YimwSb]] )

    storeDefault( [[SimC Affliction: precombat]], 'actionLists', 20180107.172146, [[d0d6gaGEsK0Mef2fv12if0(ifyMui1SP08PqCtL0DffvFdP0PrStq2R0Ub2punksKAykXVvCyHHsIidgjdxuDqLsNIevogvzzIslKuQLsblMKwokpKuYtjEmvwhjIAIKOyQKWKfz6qUiPOZRuCzvxNI2ijc2kfQndQTJu8rse6ZkvMMOO8DsHoKOipJcjJgPYFjvNePQBJQRrIQUhjk9ALQEouEljsC9QIkAccv7tvTIKFhjSeLAGidOqz1qLVIYC4W0IQ2vmC7dSxOSlE06T4T4NDXZO8QiogjhvPYwhImaSQOqEvrfnbHQ9PQDfXXi5OkzcNcf2dq(7ye(qyxFG1XmZzNhUn(heQ2NWPYaNsPXPYeofkShG83Xi8HWU(aRJfogbM4U)bHQ9jCkJyeCkvtyy)05dG40ZhnEMFA0iaNs5QSvLyjOnvWm58bOdFlDMa0zvOhKiUanSkGb8kRtY4Gbf8xPcuWFfXKZhaoLs4w6mbOZQy42hyVqzx8O1BPIHJnMm3XQIIQOfD3TFDO58dqvTY6KGc(RuuHYwfv0eeQ2NQ2vehJKJQGc7bi)DmcFiSRpW6yM5SZd3g)dcv7t4uzGtfmeboCiF7Ws6dSoSn4hZNfG94uAao1sLTQelbTPcMjNpaDca(mqyRqpirCbAyvad4vwNKXbdk4VsfOG)kIjNpaCk6bWNbcBfd3(a7fk7IhTElvmCSXK5owvuufTO7U9RdnNFaQQvwNeuWFLIkKrvfv0eeQ2NQ2vehJKJQGc7bi)DmcFiSRpW6yM5SZd3g)dcv7t4uzGtfoeHMRFW5KJHtPb4uEv2QsSe0MkyMC(a0ja4ZaHTc9GeXfOHvbmGxzDsghmOG)kvGc(RiMC(aWPOhaFgiS4ukTNYvXWTpWEHYU4rR3sfdhBmzUJvffvrl6UB)6qZ5hGQAL1jbf8xPOcLzvrfnbHQ9PQDfXXi5OkOWEaYFhJWhc76dSoMzo78WTX)Gq1(eovg4uHdrO56hCo5y4ukloLhovg4ubdrGdhY3oSK(aRdBd(X8zbypoLYItTuzRkXsqBQGzY5dqpndFNzWsvOhKiUanSkGb8kRtY4Gbf8xPcuWFfXKZhaoLYmdFNzWsvmC7dSxOSlE06TuXWXgtM7yvrrv0IU72Vo0C(bOQwzDsqb)vkQqkFvurtqOAFQAxrCmsoQckShG83Xi8HWU(aRJfogbM4U)bHQ9PkBvjwcAtLDmcFiSRpW6yHJrGjUxHEqI4c0WQagWRSojJdguWFLkqb)vuImcFiSJtnW4us4yeyI7vmC7dSxOSlE06TuXWXgtM7yvrrv0IU72Vo0C(bOQwzDsqb)vkQqAyvurtqOAFQAxrCmsoQckShG8ppF04zpPBjWxhf5(heQ2NWPYaNkt4uQMWW(NNpA8SN0Te4RJICFZ8kBvjwcAtflb(6OiVc9GeXfOHvbmGxzDsghmOG)kvGc(Ry0e4JtPiYRy42hyVqzx8O1BPIHJnMm3XQIIQOfD3TFDO58dqvTY6KGc(RuuHOTkQOjiuTpvTRSvLyjOnvYhezavOhKiUanSkGb8kRtY4Gbf8xPcuWFfJ4GHxwCoyyLIsAqKbK5gHvXWTpWEHYU4rR3sfdhBmzUJvffvrl6UB)6qZ5hGQAL1jbf8xPOIQaf8xriCTWP2cdBjoezakzCQC2Ddxnqf1c]] )

    storeDefault( [[SimC Affliction: haunt]], 'actionLists', 20261204.2, [[dGKkYaqiuO6skQkytQkgfjXPijTkbKxrOQMfku4weQsTlkzye0XuKLPO8mfuttrvUgkKTHcL(MamocvX5uuv16uuvuZJq6EeW(uu5GQkTqc0djetuaLUOGQnQOQuFurvrgPIQkDsbLzkGQBII2jjgkHQKLkipLQPssDvbuSvfK3QOQI7QOQK9I8xuAWQCyjlMuESqtwvUmyZk0NPugnLQtd1RrbZwk3wQ2nKFJQHRQ64OqrlNINt00fDDs12fOVtOY5vG1ROQqZNqz)knnrQj)BmXCKKutktKAY9Ob)NKZ47PPpoA9G6jom6XAVmbbzcgl9)9(SxI7WEZThJ27ZEQSNM(4OvYnDaLWJvY1BslduXCV5eypgTNyITxwgBqAL4oWMC2hg2tub2ttFC0k5MoGs4Xk56nPLbQyUxG2tL9y0EI)EtwmAVaTNeswnosxAzG6NTqpwjxC7P6EI)EQSNM(4O1dQN4WOhR9YeeKjySmqVWi5EbApv2Jr7j(7nzXO9c0Esiz14iDPLbQF2c9yLCXTNQ7nFyVPz7fO9uzpgTN4V3KfJ2lq7jHKvJJ0LwgO(zl0JvYf3EQUNQ7Pk5HJkTg8ibjNj)PuDGCY)QHB4Ca5gO(zLC9MKCLQdKhcQ)9CUEtsEiqY1nrqsQPKCrSdrgyYdcDaLKg5HHE4yLCd5iociNj)nuzuQoqo5HGgusGuMjCkGjHuskZi1K7rd(pj)bA6JJw2lDuAP)V3N9y8900hhTEq9ehg9yTxMGGmbJL(p5HJkTg8ibjNj)PuDGCY)QHB4Ca5gO(zLC9MKCLQdKhcQ)9CUEtUNktQsEiqY1nrqsQPKCrSdrgyYdcDaLKg5HHE4yLCd5iociNj)nuzuQoqo5HGgusGuMjCkGjHuskdtQj3Jg8FsEftCqGfqqhdY9MBVP9(ShJVNM(4O1dQN4WOhR9YeeKjyS0)37ZEjUd7n3EmAVp7j56nwP9Y82BU9eU3N9uzpv2lRgGsljxCSPDGvcWtAbOsRbV9(SxftCqGfqqhdY9MtG9gEpv3tmX2RIjoiWciOJb5EZjWEmApvjpCuP1Ghji5m5pLQdKt(xnCdNdi3a1pRKR3KKRuDG8qq9VNZ1BY9uzMQKhcKCDteKKAkjxe7qKbM8GqhqjPrEyOhowj3qoIJaYzYFdvgLQdKtEiObLeiLzcNcysiLKY8i1KlYGyduxgBqkjbjxP6a5FTXrdipCuP1Ghji5m5pLQdKt(xnCdNdiVSXrdipei56Miij1usEyOhowj3qoIJaY9Ob)NKBGEHrY9evG9sCKb2e3H9e)9SfFK)1ytsECqSbSzzSbPuGjYfXoezGjpi0busAKZK)gQmkvhiN8qqdkjqkZeofWKqkjfgrQjxKbXgOUm2GuscsUs1bYdSMcJ2Z56nYdhvAn4rcsot(tP6a5K)vd3W5aYFMcJyLC9g5Hajx3ebjPMsYdd9WXk5gYrCeqUhn4)K8Sm2G0kXDGn5SpmSNOcSNT4BVaT3S9(SNKR3yL2lZBpr3JrK)1ytsECqSbSzzSbPuGjYfXoezGjpi0busAKZK)gQmkvhiN8qqdkjqkZeofWKqkjfglPMCpAW)j5pEAf5gJ(FI5ild0lmsU3N9E80QSXrdSmqVWij5HJkTg8ibjNj)PuDGCY)QHB4Ca52m4ohBa2rOzxhLGHCLQdKpFYG7CSb2B(gA21rjyipei56Miij1usUi2Hidm5bHoGssJ8WqpCSsUHCehbKZK)gQmkvhiN8qqdkjqkZeofWKqkjLai1K7rd(pjNX3lRgGslBgCNJnalFKvQ)BGEfhybOsRbV9(SxftCqGfqqhdY9evG9MT3N9uzVSm2G0kXDGn5SpmS3C7njEeUNyITxwgBqAzhQwA36pM7jQa7nt4EIj2EzzSbPvI7aBYzFyypr3ByH7Pk5HJkTg8ibjNj)PuDGCY)QHB4Ca5s9ENJyFCE3MEzEKRuDGCxV35O9cSCE3MEzEKhcKCDteKKAkjxe7qKbM8GqhqjPrEyOhowj3qoIJaYzYFdvgLQdKtEiObLeiLzcNcysiLKI4HutUhn4)KCgFVSAakTSzWDo2aS8rwP(Vb6vCGfGkTg827ZEvmXbbwabDmi3BU9MrE4OsRbpsqYzYFkvhiN8VA4gohqUuV35iwmAemOQrUs1bYD9ENJ2lm0iyqvJ8qGKRBIGKutj5IyhImWKhe6akjnYdd9WXk5gYrCeqot(BOYOuDGCYdbnOKaPmt4uatcPKuM)KAY9Ob)NKNvdqPLndUZXgGLpYk1)nqVIdSauP1G3EF2RIjoiWciOJb5EcS30EF2dym1X))WZsIrpUbWSYFCc79zpgFViN3ECXHSKy0JBamR8hNalo(SmqVWi5EZTNqYdhvAn4rcsot(tP6a5K)vd3W5aYL69ohX(48Un9Y8ixP6a5UEVZr7fy58Un9Y82tLjvjpei56Miij1usUi2Hidm5bHoGssJ8WqpCSsUHCehbKZK)gQmkvhiN8qqdkjqkZeofWKqkjLjHKAY9Ob)NKNvdqPLndUZXgGLpYk1)nqVIdSauP1G3EF2RIjoiWciOJb5EZT30EF2dym1X))WZsIrpUbWSYFCc79zpgFViN3ECXHSKy0JBamR8hNalo(SmqVWi5EZTNqYdhvAn4rcsot(tP6a5K)vd3W5aYL69ohXIrJGbvnYvQoqUR37C0EHHgbdQA7PYKQKhcKCDteKKAkjxe7qKbM8GqhqjPrEyOhowj3qoIJaYzYFdvgLQdKtEiObLeiLzcNcysiLKY0ePMCpAW)j5)giiRT4ZAYshjZsRbS14ydhtmhTNyITNM(4OLKR3yTxMGGmTmqVWi5EZjWEtcjpCuP1Ghji5m5pLQdKt(xnCdNdixdmsWWagzJCLQdKliyKGHbmYg5Hajx3ebjPMsYfXoezGjpi0busAKhg6HJvYnKJ4iGCM83qLrP6a5KhcAqjbszMWPaMesjPmnJutUs1bYfSX5V9MV1ndipCuP1Ghji5m5pLQdKt(xnCdNdixRX5p2rDZaYdbsUUjcssnLKlIDiYatEqOdOK0ipm0dhRKBihXra5m5VHkJs1bYjpe0GscKYmHtbmjKsszAysn5E0G)tY10hhTKC9gR9YeeKPLb6fgj3tub2t8S3N90rYS0AaBno2WXeZrslzwrg2Bob2BAVp7vXeheybe0XGCV52BI8WrLwdEKGKZK)uQoqo5F1WnCoGCjxVXAVmbbzsUs1bYDUEBV53YeeKj5Hajx3ebjPMsYfXoezGjpi0busAKhg6HJvYnKJ4iGCM83qLrP6a5KhcAqjbszMWPaMesjPmnpsn5E0G)tYz89YQbO0sY1BS2ltqqMwaQ0AWBVp7PYEPbJyasRFdpAvObw6)7jMy7LgmIbiTKzfzaJSX(B4rRcnWs)FpXeBVSm2G0kXDGn5SpmSNOcSxac3tmX2thjZsRbS14ydhtmhjTKzfzyV52B2EQsE4OsRbpsqYzYFkvhiN8VA4gohq(ppXCe5kvhixS44OqHX4448J4fpXC08LygYdbsUUjcssnLKlIDiYatEqOdOK0ipm0dhRKBihXra5m5VHkJs1bYjpe0GscKYmHtbmjKsszIrKAY9Ob)NKNvdqPLKR3yTxMGGmTauP1G3EF2ttFC0sY1BS2ltqqMw6)79zpv2lnyedqA9B4rRcnWs)FpXeBV0GrmaPLmRidyKn2FdpAvObw6)7jMy7LLXgKwjUdSjN9HH9evG9cq4EIj2Em(EroV94IdzzV0rPLb6fgj3BU9eUNyITNosMLwdyRXXgoMyosAjZkYWEZT3S9uL8WrLwdEKGKZK)uQoqo5F1WnCoG8FEI5iYvQoqUyXXrHcJXXX5hXlEI5O5lXm7PYKQKhcKCDteKKAkjxe7qKbM8GqhqjPrEyOhowj3qoIJaYzYFdvgLQdKtEiObLeiLzcNcysiLKYeJLutUidInqDzSbPKeKCLQdK74F7C0EboEeipCuP1Ghji5m5pLQdKt(xnCdNdixI)TZrSn8iqEiqY1nrqsQPK8WqpCSsUHCehbK7rd(pj3a9cJK7jQa7L4idSjUd7j(7zl(i)RXMK84GydyZYydsPatKlIDiYatEqOdOK0iNj)nuzuQoqo5HGgusGuMjCkGjHusktbqQjxKbXgOUm2GuscsUs1bYfHBm6)jMJipCuP1Ghji5m5pLQdKt(xnCdNdipYng9)eZrKhcKCDteKKAkjpm0dhRKBihXra5E0G)tYnqVWi5EIkWEjoYaBI7WEI)E2IV9(SNk7vXeheybe0XGCpr3B49(SxwnaLwsU4yt7aReGN0cqLwdE7jMy7vXeheybe0XGCpr3Jr7Pk5Fn2KKhheBaBwgBqkfyICrSdrgyYdcDaLKg5m5VHkJs1bYjpe0GscKYmHtbmjKsszs8qQj3Jg8FsUk7PPpoA9G6jom6XAVmbbzcgld0lmsUN4VNM(4OvYnDaLWJvY1BslduXCVaTNk7XO9e)9KqYQXr6sldu)Sf6Xk5IBpv3t19MtG9uzVPz7fO9uzpgTN4V3KfJ2lq7jHKvJJ0LwgO(zl0JvYf3EQUNQKhoQ0AWJeKCM8Ns1bYj)RgUHZbKBG6NvY1BsYvQoqEiO(3Z56n5EQmSQKhcKCDteKKAkjxe7qKbM8GqhqjPrEyOhowj3qoIJaYzYFdvgLQdKtEiObLeiLzcNcysiLKY08NutUhn4)K8SAakTG(pxCGbESn8iWM1VfGkTg827ZEA6JJwq)NloWap2gEeyZ63Ya9cJK7jQa7zl(ipCuP1Ghji5m5pLQdKt(xnCdNdiVHhb2S(jxP6a5boEe2tD9tEiqY1nrqsQPKCrSdrgyYdcDaLKg5HHE4yLCd5iociNj)nuzuQoqo5HGgusGuMjCkGjHuskZesQjxP6a5Ix2luY775yKn9wzW5aYdhvAn4rcsot(tP6a5K)vd3W5aY)TxOK3zLyKn9wzW5aYdbsUUjcssnLKlIDiYatEqOdOK0ipm0dhRKBihXra5m5VHkJs1bYjpe0GscKYmHtbmjKssz2ePMCLQdKp)w6OK8WrLwdEKGKZK)uQoqo5F1WnCoGC7Lokjpei56Miij1usUi2Hidm5bHoGssJ8WqpCSsUHCehbKZK)gQmkvhiN8qqdkjqkZeofWKqkjLzZi1KlYGyduxgBqkjbjxP6a5FTXrd2tLjvjpCuP1Ghji5m5pLQdKt(xnCdNdiVSXrdipei56Miij1usEyOhowj3qoIJaY9Ob)NKBGEHrY9evG9E6MkXC0EbApHwdV3N9YYydsRe3b2KZ(WWEZjWEgOxyKK8VgBsYJdInGnlJniLcmrUi2Hidm5bHoGssJCM83qLrP6a5KhcAqjbszMWPaMesjPmBysn5E0G)tYZQbO0c6)CXbg4X2WJaBw)waQ0AWBVp7PPpoAb9FU4ad8yB4rGnRFld0lmsUNO790nvI5O9c0EcTgEpXeBVSAakT6vdgXrwBMs(BbOsRbV9(SxwgBqAL4oWMC2hg2BU9My0EF2RxOY6pM7j6EtcjpCuP1Ghji5m5pLQdKt(xnCdNdiVHhb2S(jxP6a5boEe2tD9VNktQsEiqY1nrqsQPKCrSdrgyYdcDaLKg5HHE4yLCd5iociNj)nuzuQoqo5HGgusGuMjCkGjHuskZMhPMCpAW)j5gOxyKCprfyVNUPsmhTxG2tO1W79zVSm2G0kXDGn5SpmS3CcSNb6fgjjpCuP1Ghji5m5pLQdKt(xnCdNdixI)TZrSn8iqUs1bYD8VDoAVahpc7PYKQKhcKCDteKKAkjxe7qKbM8GqhqjPrEyOhowj3qoIJaYzYFdvgLQdKtEiObLeiLzcNcysiLKYmgrQjxKbXgOUm2GuscsUs1bYD8VDoAVahpc7PYmvjpCuP1Ghji5m5pLQdKt(xnCdNdixI)TZrSn8iqEiqY1nrqsQPK8WqpCSsUHCehbK7rd(pj3a9cJK7jQa790nvI5O9c0EcTgEVp7LLXgKwjUdSjN9HH9MtG9mqVWi5EF27bA6JJw2lDuAzGEHrY9MtG9QyI5ilDKmlTgWwJJnCmXCe7KvIJmWM4oSxG2JXU3N9EGM(4OL9shLwgOxyKCV5eyVkMyoYshjZsRbS14ydhtmhXozL4idSjUd7fO9Mh5Fn2KKhheBaBwgBqkfyICrSdrgyYdcDaLKg5m5VHkJs1bYjpe0GscKYmHtbmjKsszgJLutUhn4)K8SAakTKCXXM2bwjapPfGkTg827ZEvmXbbwabDmi3Bob2B49etS9QyIdcSac6yqU3CcShJ2tmX2RIjoiWciOJb5EZjWEdV3N9E80kYng9)eZrwgOxyKCprfyVyjt2e3H9e)9stfeASjUdKhoQ0AWJeKCM8Ns1bYj)RgUHZbKlb4XYhzJCJr)pXCe5kvhi3b4ThFCpr4gJ(FI5iYdbsUUjcssnLKlIDiYatEqOdOK0ipm0dhRKBihXra5m5VHkJs1bYjpe0GscKYmHtbmjKsszwaKAY9Ob)NKBGEHrY9evG9E6MkXC0EbApHwdV3N9YYydsRe3b2KZ(WWEZjWEgOxyKK8WrLwdEKGKZK)uQoqo5F1WnCoG8i3y0)tmhrUs1bYfHBm6)jMJ2tLjvjpei56Miij1usUi2Hidm5bHoGssJ8WqpCSsUHCehbKZK)gQmkvhiN8qqdkjqkZeofWKqkjLzIhsn5Imi2a1LXgKssqYvQoqUiCJr)pXC0EQmtvYdhvAn4rcsot(tP6a5K)vd3W5aYJCJr)pXCe5Hajx3ebjPMsYdd9WXk5gYrCeqUhn4)KCd0lmsUNOcS3t3ujMJ2lq7j0A49(SxwgBqAL4oWMC2hg2Bob2Za9cJK79zVhOPpoAzV0rPLb6fgj3Bob2RIjMJS0rYS0AaBno2WXeZrStwjoYaBI7WEbApg7EF27bA6JJw2lDuAzGEHrY9MtG9QyI5ilDKmlTgWwJJnCmXCe7KvIJmWM4oSxG2BEK)1ytsECqSbSzzSbPuGjYfXoezGjpi0busAKZK)gQmkvhiN8qqdkjqkZeofWKqkjLzZFsn5E0G)tYvzpgFVSAakTKCXXM2bwjapPfGkTg82tmX2RIjoiWciOJb5EIU3W7P6EF2RIjoiWciOJb5EIUhJ27ZEQSNk7j56nwP9Y82Bob2BE79zpgFVSAakTICuw2WCKfGkTg82t19etS9KC9gR0EzE7nNa7XO9etS9YYydsRe3b2KZ(WWEIU3Wc3tvYdhvAn4rcsot(tP6a5K)vd3W5aY1rYS0AaBno2WXeZrKRuDG8adsMLwd2774ydhtmhrEiqY1nrqsQPKCrSdrgyYdcDaLKg5HHE4yLCd5iociNj)nuzuQoqo5HGgusGuMjCkGjHuskdlKutUidInqDzSbPKeKCLQdKhyqYS0AWEFhhB4yI5O9uzsvYdhvAn4rcsot(tP6a5K)vd3W5aY1rYS0AaBno2WXeZrKhcKCDteKKAkjpm0dhRKBihXra5E0G)tYRyIdcSac6yqU3C7nT3N9uzpgFVSAakTKCXXM2bwjapPfGkTg82tmX2RIjoiWciOJb5EIU3W7P6EF2tY1BSs7L5T3CcS3827ZEz1auAf5OSSH5ilavAn4T3N9ICE7XfhYYEPJsld0lmsUNO7nXO9(S3JNw6izwAnGTghB4yI5i2jld0lmsUNO7flzYM4oS3N9E80shjZsRbS14ydhtmhXoZYa9cJK7j6EXsMSjUd79zVhpT0rYS0AaBno2WXeZrSdBzGEHrY9eDVyjt2e3H9(S3JNw6izwAnGTghB4yI5i25zzGEHrY9eDVyjt2e3H9(S3JNw6izwAnGTghB4yI5iwgzzGEHrY9eDVyjt2e3bY)ASjjpoi2a2Sm2GukWe5IyhImWKhe6akjnYzYFdvgLQdKtEiObLeiLzcNcysiLKYWtKAYfzqSbQlJniLKGKRuDG8adsMLwd2774ydhtmhTNkZuL8WrLwdEKGKZK)uQoqo5F1WnCoGCDKmlTgWwJJnCmXCe5Hajx3ebjPMsYdd9WXk5gYrCeqUhn4)K8kM4GalGGogK7n3Et79zpv2JX3lRgGsljxCSPDGvcWtAbOsRbV9etS9QyIdcSac6yqUNO7n8EQU3N9uzpGXuh))dplzAGeqswzdG)giLSs7vKHgi3tmX2dym1X))WZ6NloWWg5MhlFKTbP9eqpdwUNQ79zViN3ECXHSSx6O0Ya9cJK7j6EtmAVp794PLosMLwdyRXXgoMyoIDYYa9cJK7j6EXsMSjUd79zVhpT0rYS0AaBno2WXeZrSZSmqVWi5EIUxSKjBI7WEF27XtlDKmlTgWwJJnCmXCe7WwgOxyKCpr3lwYKnXDyVp794PLosMLwdyRXXgoMyoIDEwgOxyKCpr3lwYKnXDyVp794PLosMLwdyRXXgoMyoILrwgOxyKCpr3lwYKnXDG8VgBsYJdInGnlJniLcmrUi2Hidm5bHoGssJCM83qLrP6a5KhcAqjbszMWPaMesjPm8msn5E0G)tYvzpgFVSAakTKCXXM2bwjapPfGkTg82tmX2RIjoiWciOJb5EIU3W7P6EF2RIjoiWciOJb5EIUhJ27ZEz1auAf5OSSH5ilavAn4T3N9KC9gR0EzE7nNa7nV9(S3JNw6izwAnGTghB4yI5i2jld0lmsUNO7flzYM4oS3N9E80shjZsRbS14ydhtmhXoZYa9cJK7j6EXsMSjUd79zVhpT0rYS0AaBno2WXeZrSdBzGEHrY9eDVyjt2e3H9(S3JNw6izwAnGTghB4yI5i25zzGEHrY9eDVyjt2e3H9(S3JNw6izwAnGTghB4yI5iwgzzGEHrY9eDVyjt2e3bYdhvAn4rcsot(tP6a5K)vd3W5aY1rYS0AaBno2WXeZrKRuDG8adsMLwd2774ydhtmhTNkdRk5Hajx3ebjPMsYfXoezGjpi0busAKhg6HJvYnKJ4iGCM83qLrP6a5KhcAqjbszMWPaMesjPm8WKAY9Ob)NKRYEm(Ez1auAj5IJnTdSsaEslavAn4TNyITxftCqGfqqhdY9eDVH3t19(SxftCqGfqqhdY9eDpgT3N9EGM(4OL9shLwgOxyKCV5eyVkMyoYshjZsRbS14ydhtmhXozL4idSjUd7fO9MrE4OsRbpsqYzYFkvhiN8VA4gohqUosMLwdyRXXgoMyoICLQdKhyqYS0AWEFhhB4yI5O9uzEQsEiqY1nrqsQPKCrSdrgyYdcDaLKg5HHE4yLCd5iociNj)nuzuQoqo5HGgusGuMjCkGjHuskdppsn5E0G)tYz8900hhTEq9ehg9yTxMGGmbJL()EF2tL90rYS0AaBno2WXeZrslzwrg2BU9M2tmX2tL9(nqqwBXN1KLosMLwdyRXXgoMyoAVp7PPpoALCthqj8yLC9M0Yavm3BU9M2t19uL8WrLwdEKGKZK)uQoqo5F1WnCoGCdu)SsUEtsUs1bYdb1)EoxVj3tL5Pk5Hajx3ebjPMsYfXoezGjpi0busAKhg6HJvYnKJ4iGCM83qLrP6a5KhcAqjbszMWPaMesjPmmJi1K7rd(pjVxOY6pM7jQa7njK8WrLwdEKGKZK)uQoqo5F1WnCoG8gEeyZ6NCLQdKh44ryp11)EQmtvYdbsUUjcssnLKlIDiYatEqOdOK0ipm0dhRKBihXra5m5VHkJs1bYjpe0GscKYmHtbmjKsszyglPMCpAW)j5)giiRT4ZAYQHhb2S(37ZE6izwAnGTghB4yI5iPLmRid7jWEc37ZE9cvw)XCpr3JrcjpCuP1Ghji5m5pLQdKt(xnCdNdiVHhb2S(jxP6a5boEe2tD9VNkdRk5Hajx3ebjPMsYfXoezGjpi0busAKhg6HJvYnKJ4iGCM83qLrP6a5KhcAqjbszMWPaMesjPmCaKAYvQoqEG1uy0EoxVTNktQsE4OsRbpsqYzYFkvhiN8qGKRBIGKutj5F1WnCoG8NPWiwjxVrUi2Hidm5bHoGssJ8VgBsYJ2lmsGjgdmkbJr)pfyI8WqpCSsUHCehbKZK)gQmkvhiN8qqdkjqkZeofWKqkjLHfpKAYvQoqEGJhH9ux)7PY8uL8WrLwdEKGKhg6HJvYnKJ4iG8VA4gohqEdpcSz9totEqmYgPmrEiqY1nrqsQPKCpAW)j59cvw)XCpr3t8iKCrSdrgyYdcDaLKGK)1ytsENheJSjWe5m5pLQdKtot(BOYOuDGCYdbnOKaPmt4uatcPKugE(tQjxKbXgOUm2GuscsUs1bY)AJJgSNkZuL8WrLwdEKGKhg6HJvYnKJ4iGCM8GyKnszI8VgBsY78GyKnbMymIdInGnlJniLcmr(xnCdNdiVSXrdi3Jg8FsUb6fgj3tub27PBQeZr7jEVNk7n8EbAVehzGnXDypvjpei56Miij1usUi2Hidm5bHoGssqYzYFkvhiNCM83qLrP6a5KhcAqjbszMWPaMesjPmpHKAYfzqSbQlJniLKGKRuDGCh)BNJ2lWXJWEQmSQKhoQ0AWJeK8WqpCSsUHCehbKZKheJSrktK)1ytsENheJSjWeJrCqSbSzzSbPuGjY)QHB4Ca5s8VDoITHhbY9Ob)NKBGEHrY9evG9E6MkXC0EI37PYEdVxG2lXrgytCh2tvYdbsUUjcssnLKlIDiYatEqOdOKeKCM8Ns1bYjNj)nuzuQoqo5HGgusGuMjCkGjHuskZBIutUidInqDzSbPKeKCLQdKlc3y0)tmhTNkdRk5HJkTg8ibjpm0dhRKBihXra5m5bXiBKYe5Fn2KK35bXiBcmXyeheBaBwgBqkfyI8VA4gohqEKBm6)jMJi3Jg8FsUb6fgj3tub27PBQeZr7jEVNk7n8EbAVehzGnXDypvjpei56Miij1usUi2Hidm5bHoGssqYzYFkvhiNCM83qLrP6a5KhcAqjbszMWPaMesjPmVzKAYvQoqEGJhH9ux)7PcJuL8WrLwdEKGKhg6HJvYnKJ4iG8VgBsY78GyKnbesEiqY1nrqsQPKCM8GyKnsri5F1WnCoG8gEeyZ6NCrSdrgyYdcDaLKGKZK)uQoqo5m5VHkJs1bYjpe0GscKYmHtbmjKskjpWcJLEljbjxP6a5oUlYEFhhB4yI5O5Z7zV0rj5HJkTg8inY9Ob)NKtU)drC1WZhReZrKYmglJipe0GscKYmHZyStZeopRzusea]] )

    storeDefault( [[SimC Affliction: mg]], 'actionLists', 20261204.2, [[dK0RPaqiQsYLiqH2erLrrqofb1QOkXROsuZIkrClQej7sunmKYXeLLPeEMGQPrGQRrGSnLi8nQKghbkDoLiL1rLiL5jiDpLQ2NsuhuPYcrs9qcyIuLuUOGyJeOGpsvsfJKQKkDsQsntLi6MkLDsKHsGIwkvLNszQeLRQePARckVvjs0DvIe2RQ)sObd6Wswmv8yHMScxgAZkPpJunAQQonIxJKmBfDBr2nQ(nkdhjoovjvTCsEoPMUuxxGTtL67ujmELiPZtvSEQePA(evTFGF2LDZOGrsnjU0RMW4xAXsiOB(WjwA8slOTyjYwqtWZxCtQs4nJKeaa3TUojXMW4U0aWe9BwurO03UfcVCM44o38A4Afm7t9TDXMW46l7szx2Tn2iSsjvj82nPkH38Hffa0ybt9Tq4LZehN6B(qnlqfr9L9(MpCILgV0cAzUMr7Ma(XivBm3yc59DUTZHmjTNBkSOiQzbt9nV5dsSAM6gNXXBwurO038ka0jyDnFG1Wfe(q0FPCJ6gv5buaq5aWMKqaCzauqaOCaOqaOqaOtW6AEZujK34quZcM6CfwXgaxEpak4aOldGvSjUrrKJjcQbq5LhaDcwxZBMkH8ghIAwWuNRWk2a4Y7bWLgakmakV8ayxk6yN3Kek2mXbbbWq3dGobRR5ntLqEJdrnlyQZvyfBa0laOqaOGaqxgaZYfea6fauJTOdJhOZvyrrS4drnZfaOWaOldGcbGobRR5dSgUGWhI(lLBu3OkxHPIW1aOxaqHaqbbGUmaMLlia0laOgBrhgpqNRWIIyXhIAMlaqHbqbJay2ca0laOqaOGaqxgaZYfea6fauJTOdJhOZvyrrS4drnZfaOWaOWaOW32ydPkH3EFPfx2Tn2iSsjvj82nPkH32rNX9CleE5mXXP(MpCILgV0cAzUMr7Ma(XivBm3yc59DU5d1Save1x27B7u013IEItuSlfDS17ZCjPAPkg9eNOyxk6yR3lOBwurO036AI8oxZcMI(lLBu35iVCM4aaLdaJm2CWCbpxZcMI(lLBu35kmveUgadfaJLUfBscbqVaGlbakhaQWur4Aam09a4iqvnHXbqVaG0YdhaLda7srh78MKqXMjoiiaU8EauHPIW1aOCaytsOyZeheeaxgaBsKkXMKqa0lay4325qMK2ZTIoJ75MaEItuwPOJT(uFZB(GeRMPUXzC82wTujPGKSsrhB9nbDBJnKQeE79Lc)YUTXgHvkPkH3Ujvj82o6mUhauOmHVfcVCM44uFZhoXsJxAbTmxZODta)yKQnMBmH8(o38HAwGkI6l79TDk66BrpXjk2LIo269zUKuTufJEItuSlfDS17f8BwurO03uyQiCnag6EauiaSjrQeBscbqxgaPhhaOW325qMK2ZTIoJ75MaEItuwPOJT(uFZB(GeRMPUXzC82wTujPGKSsrhB9nb)2gBivj827lj4x2Tn2iSsjvj82nPkH3mehaiBfafGPubuAcJFleE5mXXP(MpuZcuruFzVV5dNyPXlTGwMRz0UjGFms1gZnMqEFNB7Cits75MgXHiBvmYuQaknHXV5nFqIvZu34moEZIkcL(wxtK35AMleB)OOgXHoh5LZehaOCayfBIBue5yIGAaC59ay4aOCaOMfmf1(l1aa3dGc62gBivj827ljOl72gBewPKQeE7MuLWBlDUUlNjcG7wxNKyty8BHWlNjoo138HAwGkI6l79nF4elnEPf0YCnJ2nb8JrQ2yUXeY77CBNdzsAp3c46UCMOyTUojXMW438MpiXQzQBCghVzrfHsFtZcMIA)LAaG7bqbDBJnKQeE79LwIl72gBewPKQeE7MuLWBEnvr4aOXcM3cHxotCCQV5dNyPXlTGwMRz0U5d1Save1x27B7u013IEItuSlfDS17ZUzrfHsFRlfDSZBscfBM4GGayOai94aa9caUaaLda1SGPO2FPgayOaOGUTZHmjTNBdvr4IAwW8MaEItuwPOJT(uFZB(GeRMPUXzC82gBivj82nb8JrQ2yUXeY778(sUEz32yJWkLuLWB3KQeEBjjRiakROCleE5mXXP(MpuZcuruFzVV5dNyPXlTGwMRz0UjGFms1gZnMqEFNB7Cits752KSIIDr5M38bjwntDJZ44nlQiu6BDnrENJjkmxGkCiojROyxuYrE5mXbakha6eSUMJjkmxGkCiojROyxuYvyQiCnag6EaKECCBJnKQeE79LeSx2Tn2iSsjvj82nPkH386OijgrHaOGbC6pG3O6wi8YzIJt9nFOMfOIO(YEFZhoXsJxAbTmxZODta)yKQnMBmH8(o325qMK2Zn6ksIruO4ko9hWBuDZB(GeRMPUXzC8Mfvek9TbRZJmLkGsty8CfMkcxdGYbGdwNx0zCp5kmveU(2gBivj827lT0USBBSryLsQs4TBsvcVzbPeJdGEnglrpOuJBHWlNjoo138HAwGkI6l79nF4elnEPf0YCnJ2nb8JrQ2yUXeY77CBNdzsAp30bPeJloySe9GsnU5nFqIvZu34moEZIkcL(MxbGDnrENtxrsmIcfzRI6akkmvrp5iVCM4aaLdaRytCJIihteudGHUhaxaGYbGcbGDPOJDEtsOyZeheeaxgaZeS0aq5Lha7srh7C)ynB)5uInag6EaCbnauE5bWUu0XoVjjuSzIdccGHcGHtdaf(2gBivj827lLr7YUTXgHvkPkH3Ujvj8MfKsmoa6nFfv8AEleE5mXXP(MpuZcuruFzVV5dNyPXlTGwMRz0UjGFms1gZnMqEFNB7Cits75MoiLyCrcFfv8AEZB(GeRMPUXzC8Mfvek9nVca7AI8oNUIKyefkYwf1buuyQIEYrE5mXbakhawXM4gfroMiOgaxgaxCBJnKQeE79LYYUSBBSryLsQs4TBsvcVzbPeJdGEnglrpOudauOmHVfcVCM44uFZhQzbQiQVS338HtS04LwqlZ1mA3eWpgPAJ5gtiVVZTDoKjP9CthKsmU4GXs0dk14M38bjwntDJZ44nlQiu6BDnrENtxrsmIcfzRI6akkmvrp5iVCM4aaLdaRytCJIihteudG7bWmauoae96diuOGJCnHpykKiQPqAeaLda9kamYyZbZf8CnHpykKiQPqAuKeh5kmveUgaxgaPDBJnKQeE79LYwCz32yJWkLuLWB3KQeEZcsjgha9MVIkEnbqHYe(wi8YzIJt9nFOMfOIO(YEFZhoXsJxAbTmxZODta)yKQnMBmH8(o325qMK2ZnDqkX4Ie(kQ418M38bjwntDJZ44nlQiu6BDnrENtxrsmIcfzRI6akkmvrp5iVCM4aaLdaRytCJIihteudGldGzaOCai61hqOqbh5AcFWuirutH0iakha6vayKXMdMl45AcFWuirutH0OijoYvyQiCnaUmas72gBivj827lLf(LDBJncRusvcVDtQs4nQrLgvur40VfcVCM44uFZhQzbQiQVS338HtS04LwqlZ1mA3eWpgPAJ5gtiVVZTDoKjP9CZbvAurfHt)M38bjwntDJZ44nlQiu6BuuOBr6XrEwEax3LZefR11jj2eghaLxEa0jyDnxZcMI(lLBu35kmveUgaxEpaMr72gBivj827lLj4x2Tn2iSsjvj82nPkH3OEYydauWqGYZTq4LZehN6B(qnlqfr9L9(MpCILgV0cAzUMr7Ma(XivBm3yc59DU5nFqIvZu34moEBNdzsAp3CMm2qCnq552gBivj827lLjOl72gBewPKQeE7MuLWBgHIFghaxsYkEleE5mXXP(MpCILgV0cAzUMr7MpuZcuruFzVVTtrxFl6jorXUu0XwVp7Mfvek9nfMkcxdGHUhafcaBsKkXMKqa0Lbq6Xbakmakha2LIo25njHIntCqqaCzaSjrQeBscbqVaGHFBNdzsAp30ek(zCXjzfVjGN4eLvk6yRp138MpiXQzQBCghVTXgsvcVDta)yKQnMBmH8(oVVu2sCz32yJWkLuLWB3KQeEtaMsfqPjm(Tq4LZehN6B(WjwA8slOL5AgTB(qnlqfr9L9(2ofD9TON4ef7srhB9(SBwurO03eca9kaSRjY7CnZfITFuuJ4qNJ8YzIdauE5bWk2e3OiYXeb1ayOay4aOWaOCayfBIBue5yIGAamuauqaOCaOctfHRbWq3dGcbGnjsLytsia6Yai94aafgaLda7srh78MKqXMjoiiaUma2KivInjHaOxaWWVTZHmjTNBrMsfqPjm(nb8eNOSsrhB9P(M38bjwntDJZ44Tn2qQs4TBc4hJuTXCJjK3359LYC9YUTXgHvkPkH3Ujvj8MGP)I3SeaAeo9GzPiTNBHWlNjoo138HAwGkI6l79nF4elnEPf0YCnJ2nb8JrQ2yUXeY77CZB(GeRMPUXzC82ohYK0EUrXFXBwsut40dMLI0EUTXgsvcV9(szc2l72gBewPKQeE7MuLWBglycGEDlLBu33cHxotCCQV5d1Save1x27B(WjwA8slOL5AgTBc4hJuTXCJjK3352ohYK0EUPzbtr)LYnQ7BEZhKy1m1noJJ3SOIqPVfW1D5mrXADDsInHX156UIubGldGzaOCaOtW6AUMfmf9xk3OUZvyQiCnag6EauWcGYbGcbGEfa21e5D(aR2VwetoQkI5iVCM4aaLxEaSlfDSZBscfBM4GGa4Y7bWSWxcauE5bWUu0XoVjjuSzIdccGHUhafCAaOW32ydPkH3EFPSL2LDBJncRusvcVDtQs4n5JRR0OfJRRlLcMSMW4lfYRUfcVCM44uFZhQzbQiQVS338HtS04LwqlZ1mA3eWpgPAJ5gtiVVZTDoKjP9CJcRjm(nV5dsSAM6gNXXBwurO036srh78MKqXMjoiiag6Ea0vA32ydPkH3EFPf0USBBSryLsQs4TBsvcVjFCDLgTyCDDPuWK1egFPqEfakuMW3cHxotCCQV5d1Save1x27B(WjwA8slOL5AgTBc4hJuTXCJjK3352ohYK0EUrH1eg)M38bjwntDJZ44nlQiu6BcbGEfa21e5DUMfmf9xk3OUZrE5mXbakV8aOtW6AUMfmf9xk3OUZvyQiCnaUmaMTaafgaLdad46UCMOyTUojXMW46CDxrQaWL3dGlUTXgsvcV9(slYUSBBSryLsQs4TBsvcVTJoJ7bafAHW3cHxotCCQV5dNyPXlTGwMRz0U5d1Save1x27B7u013IEItuSlfDS17ZUzrfHsFtHPIW1ayO7bqHaWrGQAcJdGEbaPLhoakmakha2LIo25njHIntCqqaC59aOctfHRbq5aqHaWaUUlNjkwRRtsSjmUox3vKkaCpasdaLxEaKIcDlspoYZYl6mUhau4B7Cits75wrNX9CtapXjkRu0XwFQV5nFqIvZu34moEBJnKQeE7Ma(XivBm3yc59DEFPflUSBBSryLsQs4TBsvcVzek(zCaCjjRiakuMW3cHxotCCQV5dNyPXlTGwMRz0U5d1Save1x27B7u013IEItuSlfDS17ZUzrfHsFtHPIW1ayO7bqHaWrGQAcJdGEbaPLhoakmakha2LIo25njHIntCqqaC59aOctfHRbq5aqHaWaUUlNjkwRRtsSjmUox3vKkaCpasdaLxEaKIcDlspoYZY1ek(zCXjzfbqHVTZHmjTNBAcf)mU4KSI3eWtCIYkfDS1N6BEZhKy1m1noJJ32ydPkH3UjGFms1gZnMqEFN3xAr4x2Tn2iSsjvj82nPkH3eGPubuAcJdGcLj8Tq4LZehN6B(WjwA8slOL5AgTB(qnlqfr9L9(2ofD9TON4ef7srhB9(SBwurO03eca9kaSRjY7CnZfITFuuJ4qNJ8YzIdauE5bWk2e3OiYXeb1ayOay4aOWaOCayfBIBue5yIGAamuauqaOCaOctfHRbWq3dGcbGJav1egha9caslpCauyauoaSlfDSZBscfBM4GGa4Y7bqfMkcxdGYbGcbGbCDxotuSwxNKytyCDUURiva4EaKgakV8aiff6wKECKNLhzkvaLMW4aOW325qMK2ZTitPcO0eg)MaEItuwPOJT(uFZB(GeRMPUXzC82gBivj82nb8JrQ2yUXeY778(sle8l72gBewPKQeE7MuLWBljzfbqzffauOmHVfcVCM44uFZhQzbQiQVS338HtS04LwqlZ1mA3eWpgPAJ5gtiVVZTDoKjP9CBswrXUOCZB(GeRMPUXzC8Mfvek9TUMiVZXefMlqfoeNKvuSlk5iVCM4aaLdaDcwxZXefMlqfoeNKvuSlk5kmveUgadfahbQQjmoa6faKwE4aO8YdGDnrENNQjUsII0vLMsoYlNjoaq5aWUu0XoVjjuSzIdccGldGzccaLdatfVYPeBamuamJ2Tn2qQs4T3xAHGUSBBSryLsQs4TBsvcVzioaq2kakatPcO0eghafkt4BHWlNjoo138HAwGkI6l79nF4elnEPf0YCnJ2nb8JrQ2yUXeY77CBNdzsAp30ioezRIrMsfqPjm(nV5dsSAM6gNXXBwurO03eca7AI8oxZCHy7hf1io05iVCM4aaLdaRytCJIihteudGlVhadhafgaLxEauiaSInXnkICmrqnaU8EauqaOCa4G15rMsfqPjmEUctfHRbWq3dGXs3InjHaOldGTQCJtXMKqau4BBSHuLWBVV0IL4YUTXgHvkPkH3Ujvj82sNR7YzIa4U11jj2eghafkt4BHWlNjoUZnFOMfOIO(YEFZhoXsJxAbTmxZODZIkcL(MdtRbq5aWUu0XoVjjuSzIdccGHcGHt7Ma(XivBm3yc59DUTZHmjTNBbCDxotuSwxNKyty8BEZhKy1m1noJJ32ydPkH3Uz(zUyJniReuPVZ7lTW1l72gBewPKQeE7MuLWBlDUUlNjcG7wxNKytyCauOfcFleE5mXXP(MpuZcuruFzVV5dNyPXlTGwMRz0UjGFms1gZnMqEFNB7Cits75wax3LZefR11jj2eg)M38bjwntDJZ44nlQiu6BvSjUrrKJjcQbWLbWmauoauZcMIA)LAaGlVhaf8BBSHuLWBVV0cb7LDBJncRusvcVDtQs4TLox3LZebWDRRtsSjmoaku4cFleE5mXXP(MpuZcuruFzVV5dNyPXlTGwMRz0UjGFms1gZnMqEFNB7Cits75wax3LZefR11jj2eg)M38bjwntDJZ44nlQiu6BcbGbCDxotuSwxNKytyCDUURiva4EaKgakV8aOqaOxbGuuOBr6XrE45bCDxotuSwxNKytyCauoaKIcDlspoYZYd46UCMOyTUojXMW4aOWaOWaOCa4G15fDg3tUctfHRbWLbWyPBXMKqa0LbqHaWLixqaOxaqnfCof9x6gbqHVTXgsvcV9(slwAx2Tn2iSsjvj82nPkH38Hffa0ybtnakuMW3cHxotCCQV5d1Save1x27B(WjwA8slOL5AgTBc4hJuTXCJjK3352ohYK0EUPWIIOMfm138MpiXQzQBCghVzrfHsFZjyDnFG1Wfe(q0FPCJ6gv5kmveUgadfahSopGR7YzII166KeBcJlMLRWur4AauE5bqNG118bwdxq4dr)LYnQBuLRWur4AamuaCW68aUUlNjkwRRtsSjmU4ICfMkcxdGYlpa6eSUMpWA4ccFi6VuUrDJQCfMkcxdGHcGdwNhW1D5mrXADDsInHXfdpxHPIW1aO8YdGobRR5dSgUGWhI(lLBu3OkxHPIW1ayOa4G15bCDxotuSwxNKytyCrbpxHPIW1aO8YdGobRR5dSgUGWhI(lLBu3OkxHPIW1ayOa4G15bCDxotuSwxNKytyCrbLRWur4AauoamGR7YzII166KeBcJRZ1DfPcaxgaZUTXgsvcV9(sHt7YUTXgHvkPkH3Ujvj82sswrauwrbafAHW3cHxotCCQV5d1Save1x27B(WjwA8slOL5AgTBc4hJuTXCJjK3352ohYK0EUnjROyxuU5nFqIvZu34moEZIkcL(wQ4voLydGHUhaZODBJnKQeE79Lcp7YUTXgHvkPkH3Ujvj82sswrauwrbafkCHVfcVCM44uFZhQzbQiQVS338HtS04LwqlZ1mA3eWpgPAJ5gtiVVZTDoKjP9CBswrXUOCZB(GeRMPUXzC8Mfvek9nkk0Ti94iplFswrXUOaGYbGbCDxotuSwxNKytyCDUURiva4EaKgakhaMkELtj2ayOaOGODBJnKQeE79LcFXLDBJncRusvcVDtQs4nVMQiCa0ybtauOmHVfcVCM44uFZhQzbQiQVS338HtS04LwqlZ1mA3eWpgPAJ5gtiVVZTDoKjP9CBOkcxuZcM38MpiXQzQBCghVTXgsvcVDBNIU(w0Fr47ZCjeEJkvaLEF27lfE4x2Tn2iSsjvj82nPkH3wsYkcGYkkaOqcUW3cHxotCCQVzrfHsFlv8kNsSbWqbqblTB(qnlqfr9L9(2ofD9TeZnHtFF2nb8JrQ2yUXeY7t9TDoKjP9CBswrXUOCZhoXsJxAbTmxZODZB(GeRMPUXzC82gBivj82TnMBcN(LYEFPWf8l72gBewPKQeE7MuLWB7OZ4EaqHcx4BHWlNjoo13SOIqPVPWur4AamuaCeOQMW4aOlfakeagoa6faSjrQeBscbqHVTXCt40Vu2nFOMfOIO(YEFBNIU(wI5MWPVpZLe9eNOyxk6yR3NDZhoXsJxAbTmxZODta)yKQnMBmH8(uFtapXjkRu0XwFQV5nFqIvZu34moEBNdzsAp3k6mUNBBSHuLWBVVu4c6YUTXgHvkPkH3Ujvj8MrO4NXbWLKSIaOqle(wi8YzIJt9nlQiu6BkmveUgadfahbQQjmoa6sbGcbGHdGEbaBsKkXMKqau4BBm3eo9lLDZhQzbQiQVS332PORVLyUjC67ZCjrpXjk2LIo269z38HtS04LwqlZ1mA3eWpgPAJ5gtiVp13eWtCIYkfDS1N6BEZhKy1m1noJJ325qMK2ZnnHIFgxCswXBBSHuLWBVVu4lXLDBJncRusvcVDtQs4nbykvaLMW4aOqle(wi8YzIJt9nlQiu6BkmveUgadfahbQQjmoa6sbGcbGHdGEbaBsKkXMKqau4BBm3eo9lLDZhQzbQiQVS332PORVLyUjC67ZCjrpXjk2LIo269z38HtS04LwqlZ1mA3eWpgPAJ5gtiVp13eWtCIYkfDS1N6BEZhKy1m1noJJ325qMK2ZTitPcO0eg)2gBivj827lfURx2Tn2iSsjvj82nPkH3wsYkcGYkkaOqcs4BHWlNjoo138HAwGkI6l79nF4elnEPf0YCnJ2TDoKjP9CBswrXUOCta)yKQnMBmH8(uFBJnKQeE7M38bjwntDJZ44TnMBcN(LODBNIU(wI5MWPVN273V)b]] )

    storeDefault( [[SimC Affliction: writhe]], 'actionLists', 20261204.2, [[dKeu2aqiuu6skvaTjuKrriofH0Qes8kuumlcQQBPubAxuYWiuhtrTmfXZuKAAcjDnuuTnLkQVrP04iOkNJGk16uQGQ5Pi5Euk2NsLoOsvlKaEibAIkvKUOeXgvQa8rcQGgjbvGtkKAMkvOBIc7KedvPcYsfkpLQPsbxvPIyRsKElbvu3LGk0Eb)fLgSQoSulMKESGjRKlJSzj8zk0OPuDAiVwIA2s62kSBu9BOgUs54eurworpNutx01POTlu9DckJNGk58cX6vQGY8ji7xLHzWa47uQOnRjia4EqI2sWbxPhe4oAi497lkQOqIW8D43lmjkTtGhJQuRjqzI4j788eXr1Ac4LWB1kTavW9nkG6kAhwNimhuMSZmh89HeH5AWaOmdgapgPXMYaPbdqcE08fk0jwcohZjWJrvQ1eOmr8STZIbFVkQIYiGlPEJvJnRAWv6bbEmQ3U3XMvn4mWRsBPspiWbNbEP0dcCWlH3QvAbcaUG2Pqzg440G4jOcUhKOTeCM9EvZIcRf1lHH4lw7TmoPtsAzUDpt3NObD)U3Z87z6ErUx1SOWkXYbXtAXQXMvTLK6qE)U2CpZVxiHUpBPrkTs0Gytm7cr3pLn3RAwuyLy5G4jTy1yZQ2ssDiVpk3lY9m)EM5(zlMFFuUxtjRkMBQTKuVX28fRglS7f9EM5ErUx1SOWAr9syi(I1ElJt6KKwsA0iU((OCVi3Z87zM7NTy(9r5EnLSQyUP2ss9gBZxSASWUx073bE)8K7JY9ICpZVNzUF2I53hL71uYQI5MAlj1BSnFXQXc7ErVx07ffsqzcya8yKgBkdKgmaj4rZxOqNyj4CmNapgvPwtGYeXZ2olg89QOkkJaUK6nwn2SQbxPhe4XOE7EhBw13lYSOGZaVkTLk9GahCg4LspiWbVeERwPfia4cANcLzGJtdINGk4EqI2sWz27vnlkSwuVegIVyT3Y4KojPL529mDFIg097EpZVNP7f5EvZIcln2SYAVLXjDAjPrJ46731M7f5EMFpZC)SfZVpk3RPKvfZn1wsQ3yB(IvJf29IEpt3BY1zRwj2UOOIcjcZ1w6SdLVF37NVxiHUx1SOWkG5bSC18aXIlyt7eBLmIW8IUwTm3UxiHUpLiEzkT2K4GfINuTsH0YC7EHe6(uI4LP0sNDOmIBKDtIdwiEs1kfslZT7fsO7tjIxMsRnjoynADsYiwMB3lKq3NseVmLw6SdLrCJSBsCWA06KKrSm3UxiHUpLiEzkT2K4GvqIslZT7fsO7tjIxMslD2HYiUr2njoyfKO0YC7EHe6(uI4LP0AtIdwXjPUtufLrSm3UxiHUpLiEzkT0zhkJ4gz3K4GvCsQ7evrzelZT7fsO7tjIxMsRnjoyP3OALDdlmsAzUDVqcDFkr8YuAPZougXnYUjXbl9gvRSByHrslZT7ffsqzAWa4Xin2uginyasWJMVqHoXsW5yobEmQsTMaLjINTDwm47vrvugb82iMhbCLEqGV3iMhbCg4vPTuPhe4GZaVu6bbo4LWB1kTabaxq7uOmdCCAq8eub3ds0wcUKgnIRVFkBUprHYSjAq3Zm3BmSGeuIkyaCbJeQKHwAKsnia4Xin2uginyasWz0cxOH5WqlnsPgCMdE08fk0jwcohZjWJrvQ1eOmr8STZIbNbEvAlv6bbo4mWlLEqGdUspiW3BeZJCViZIcUhKOTe8SRepT0yZkR9wgN0PfXB1kTUNP7dyCDHfg3sJnRS2BzCsNwsA0iU((PUp06Knrd6(OC)oFpt3lPrJ467NYM7xMYory(9r5EXwtFpt3NT0iLwjAqSjMDHO731M7L0OrC99mDFIgeBIzxi6(DVprHYSjAq3hL7Ng89sJAWdrcvInBPrk12ml8hTWfBisOsSzlnsP2gMdEj8wTslqaWf0ofkZahNgepbvW3RIQOmc4TrmpcKGcZbdGlyKqLm0sJuQbbapgPXMYaPbdqcoJw4cnmhgAPrk1Gpn4rZxOqNyj4CmNapgvPwtGYeXZ2olgCg4vPTuPhe4GZaVu6bbo4k9GaFVrmpY9ImruW9GeTLGlPrJ467NYM7tuOmBIg09mZ9gdR7z6(eni2eZUq097EFIcLzt0GUpk3pn47Lg1GhIeQeB2sJuQTzw4pAHl2qKqLyZwAKsTntdEj8wTslqaWf0ofkZahNgepbvW3RIQOmc4TrmpcKGYodgapgPXMYaPbdqcE08fk0jwcohZjWJrvQ1eOmr8STZIbFVkQIYiGRjAXIlydyP0Clryo4k9Ga3jADpU4EbXsP5wIWCWzGxL2sLEqGdod8sPhe4GxcVvR0ceaCbTtHYmWXPbXtqfCpirBj4zxjEAPXcJnTtSAIwAlI3QvADpt33HefNyjonqK((DT5(PVNP71yZkR2Elx3BZ9mhsqXwWa4Xin2uginyasWJMVqHoXsW5yobEmQsTMaLjINTDwm47vrvugbCtUoB1kX2ffvuiryo4k9GaFNW1zRwP73xuurHeH5GZaVkTLk9GahCg4LspiWbVeERwPfia4cANcLzGJtdINGk4EqI2sW1yZkR2Elx3BZ9m)EHe6ErUprdInXSleD)u2CVi3lY9ltzNim)EM5(qRt2enO7f9(OCVgBwz12B56ErVxuibfHhya8yKgBkdKgmaj47vrvugb8LSrCwn2ScE08fk0jwcohZjWJrvQ1eOmr8STZIbNbEvAlv6bbo4cgjujdT0iLAqaWv6bb(ov2i(9o2Scod8sPhe4GVxAudEisOsSzlnsP2MzWlH3QvAbcaUG2Pqzg440G4jOcUhKOTe8SLgP0krdInXSleD)u2CVXW6(OC)K7z6En2SYQT3Y19tDpZHeueUbdGhJ0ytzG0GbibpA(cf6elbNJ5e4XOk1AcuMiE22zXGVxfvrzeWROcIn7nWv6bb(oIkO7n0BGZaVkTLk9GahCg4LspiWbVeERwPfia4cANcLzGJtdINGk4EqI2sWZUs80IgByHrsAXwrfeB2BweVvR06EMUx1SOWIgByHrsAXwrfeB2BwsA0iU((PS5EJHfKGYSyWa4Xin2uginyasWJMVqHoXsW5yobEmQsTMaLjINTDwm47vrvugbCJs0aJKeBbvTBYtscUspiWfouIgyKKUFhavTBYtscod8Q0wQ0dcCWzGxk9Gah8s4TALwGaGlODkuMbooniEcQG7bjAlbFHtRawkn3seMBjPrJ467z6(foTAJyEeljnAexdjOmpdgapgPXMYaPbdqcE08fk0jwcohZjWJrvQ1eOmr8STZIbFVkQIYiGRnhdmNDHXdJMTCbUspiWDZXaZVFNIXdJMTCbod8Q0wQ0dcCWzGxk9Gah8s4TALwGaGlODkuMbooniEcQG7bjAlbNzVp7kXtlJs0aJKelUGvBUjPrhIyr8wTsR7z6(oKO4elXPbI03pLn3p5EMUxK7ZwAKsReni2eZUq097E)SWt89cj09zlnsPLDQRPDRTqE)u2C)eX3lKq3NT0iLwjAqSjMDHO7N6(PfFVOqckZtadGhJ0ytzG0GbibpA(cf6elbNJ5e4XOk1AcuMiE22zXGVxfvrzeW1MJbMZI4fKK3vWv6bbUBogy(9rZlijVRGZaVkTLk9GahCg4LspiWbVeERwPfia4cANcLzGJtdINGk4EqI2sWz27ZUs80YOenWijXIly1MBsA0HiweVvR06EMUVdjkoXsCAGi997E)eibL5PbdGhJ0ytzG0GbibpA(cf6elbNJ5e4XOk1AcuMiE22zXGVxfvrzeW1MJbMZUW4HrZwUaxPhe4U5yG53VtX4HrZwUUxKzrbNbEvAlv6bbo4mWlLEqGdEj8wTslqaWf0ofkZahNgepbvW9GeTLGNDL4PLrjAGrsIfxWQn3K0OdrSiERwP19mDFhsuCIL40ar67T5(57z6Es4KjABJwwAeFHLeIvVHs6EMUNzVpGX1fwyClnIVWscXQ3qjXIclljnAexF)U3lgsqzoQGbWJrASPmqAWaKGhnFHcDILGZXCc8yuLAnbktepB7SyW3RIQOmc4AZXaZzr8csY7k4k9Ga3nhdm)(O5fKK317fzwuWzGxL2sLEqGdod8sPhe4GxcVvR0ceaCbTtHYmWXPbXtqfCpirBj4zxjEAzuIgyKKyXfSAZnjn6qelI3QvADpt33HefNyjonqK((DVF(EMUNeozI22OLLgXxyjHy1BOKUNP7z27dyCDHfg3sJ4lSKqS6nusSOWYssJgX13V79IHeuMzoya8yKgBkdKgmaj4rZxOqNyj4CmNapgvPwtGYeXZ2olg89QOkkJaUkj1KSmIBeCLEqGlaj1KSmIBeCg4vPTuPhe4GZaVu6bbo4LWB1kTabaxq7uOmdCCAq8eub3ds0wc(MKIZAmSSMTm56SvReBxuurHeH53lKq3RAwuyPXMvw7TmoPtljnAexF)U2C)SyibL5DgmaEmsJnLbsdgGe8O5luOtSeCoMtGhJQuRjqzI4zBNfdod8sPhe4GR0dcCbQy86(DaMYiGZaVkTLk9Gah8s4TALwGaGlODkuMbooniEcQGVxfvrzeWvRy8ITWugbsqz2wWa4Xin2uginyasWJMVqHoXsW5yobEmQsTMaLjINTDwm47vrvugbCn2SYAVLXjDcUspiWDSz9EHdAzCsNGZaVkTLk9GahCg4LspiWbVeERwPfia4cANcLzGJtdINGk4EqI2sWvnlkS0yZkR9wgN0PLKgnIRVFkBUx4Dpt33HefNyjonqK((DVF(EMUxK7n56SvReBxuurHeH5AlD2HY3VRn3p5EHe6(oKO4elXPbI03V79tFVO3Z09ICpZEF2vINwlQt7AwAOk7azr8wTsR7fsO7t0Gytm7cr3V79ZteFVqcDFIgeBIzxi6(PUFAX3lkKGYSWdmaEmsJnLbsdgGe8O5luOtSeCoMtGhJQuRjqzI4zBNfd(EvufLraFdNimhCLEqGluOOqS4qOOq48oeoryUWrHKGZaVkTLk9GahCg4LspiWbVeERwPfia4cANcLzGJtdINGk4EqI2sWZwAKsReni2eZUq09tzZ92kgsqzw4gmaEmsJnLbsdgGe8O5luOtSeCoMtGhJQuRjqzI4zBNfd(EvufLraFdNimhCLEqGluOOqS4qOOq48oeoryUWrHK3lYSOGZaVkTLk9GahCg4LspiWbVeERwPfia4cANcLzGJtdINGk4EqI2sWf5EM9(SRepT0yZkR9wgN0PfXB1kTUxiHUx1SOWsJnRS2BzCsNwsA0iU((DVFEY9IEpt3lY9PeXltP1MehSAEelZT7fsO7tjIxMslD2HYiUr2njoy18iwMB3lKq3BY1zRwj2UOOIcjcZ1w6SdLVFxBUFY9IcjOmrmya8yKgBkdKgmaj47vrvugbCnAZoMZwrfe4rZxOqNyj4CmNapgvPwtGYeXZ2olgCg4vPTuPhe4GlyKqLm0sJuQbbaxPhe4oAZoMF)oIkiWzGxk9Gah89sJAWdrcvInBPrk12mdEj8wTslqaWf0ofkZahNgepbvW9GeTLGlPrJ467NYM7tuOmBIg09mZ9gdR7z6(eni2eZUq097EFIcLzt0GUpk3pbsqzYmya8yKgBkdKgmaj47vrvugb8awkn3seMdE08fk0jwcohZjWJrvQ1eOmr8STZIbNbEvAlv6bbo4cgjujdT0iLAqaWv6bbUGyP0Clryo4mWlLEqGd(EPrn4HiHkXMT0iLABMbVeERwPfia4cANcLzGJtdINGk4EqI2sWL0OrC99tzZ9jkuMnrd6EM5EJH19mDVi3lY9DirXjwItdePVFQ7N(EMUp7kXtlnwySPDIvt0sBr8wTsR7f9EHe6(oKO4elXPbI03p19m)ErVNP7t0Gytm7cr3V79jkuMnrd6(OC)eibLjtadGhJ0ytzG0GbibpA(cf6elbNJ5e4XOk1AcuMiE22zXGVxfvrzeWROcIn7nWv6bb(oIkO7n0B3lYSOGZaVkTLk9GahCg4LspiWbVeERwPfia4cANcLzGJtdINGk4EqI2sWhnVT2c59tDFufFpt3lY9MCD2QvITlkQOqIWCTLo7q57N6(57fsO7z27vnlkSwuVegIVyT3Y4KojPL529IcjOmzAWa4Xin2uginyasWJMVqHoXsW5yobEmQsTMaLjINTDwm47vrvugbCj1BSASzvdUspiWJr929o2SQVxKjIcod8Q0wQ0dcCWzGxk9Gah8s4TALwGaGlODkuMbooniEcQG7bjAlbxK7vnlkSwuVegIVyT3Y4KojPLKgnIRVNzUx1SOWkXYbXtAXQXMvTLK6qEFuUxK7z(9mZ9AkzvXCtTLK6n2MVy1yHDVO3l697AZ9IC)8K7JY9ICpZVNzUF2I53hL71uYQI5MAlj1BSnFXQXc7ErVxuibLjrfmaEmsJnLbsdgGe8O5luOtSeCoMtGhJQuRjqzI4zBNfdod8sPhe4GR0dc8Di7npXJ7De3OzTLOmc4mWRsBPspiWbVeERwPfia4cANcLzGJtdINGk47vrvugb8n7npXdwnIB0S2sugbsqzcZbdGhJ0ytzG0GbibpA(cf6elbNJ5e4XOk1AcuMiE22zXGVxfvrzeW1eTyXfSbSuAULimhCLEqG7eTUhxCVGyP0Clry(9Imlk4mWRsBPspiWbNbEP0dcCWlH3QvAbcaUG2Pqzg440G4jOcUhKOTeCrUp7kXtlnwySPDIvt0sBr8wTsR7z6(oKO4elXPbI03VRn3p99IEVqcDVi33HefNyjonqK((DVF67z6(foTcyP0ClryULKkKK2ERwP7ffsqzYodgapgPXMYaPbdqcE08fk0jwcohZjWJrvQ1eOmr8STZIbFVkQIYiGBY1zRwj2UOOIcjcZbxPhe47eUoB1kD)(IIkkKim)ErMffCg4vPTuPhe4GZaVu6bbo4LWB1kTabaxq7uOmdCCAq8eub3ds0wcE2vINwbmpBJim3I4TALw3Z09lCAzY1zRwj2UOOIcjcZzNTK0OrC99tDFO1jBIg09mD)cNwMCD2QvITlkQOqIWC2jwsA0iU((PUp06Knrd6EMUFHtltUoB1kX2ffvuiryo70wsA0iU((PUp06Knrd6EMUFHtltUoB1kX2ffvuiryoBuTK0OrC99tDFO1jBIg09mD)cNwMCD2QvITlkQOqIWCwMBjPrJ467N6(qRt2eniibLj2cgapgPXMYaPbdqcE08fk0jwcohZjWJrvQ1eOmr8STZIbFVkQIYiGBY1zRwj2UOOIcjcZbxPhe47eUoB1kD)(IIkkKim)ErMik4mWRsBPspiWbNbEP0dcCWlH3QvAbcaUG2Pqzg440G4jOcUhKOTe8SRepTAvnUAMeBalLMBjcZTiERwP19mDVMswvm3uBLisozMnQBH739EX3Z09ls1SOWkXYbXtAX2gX8iwsA0iU((PS5(qRt2eniibLjcpWa4Xin2uginyasW3RIQOmc4MCD2QvITlkQOqIWCWJMVqHoXsW5yobEmQsTMaLjINTDwm4mWRsBPspiWbxWiHkzOLgPudcaUspiW3jCD2Qv6(9ffvuiry(9ImTOGZaVu6bbo47Lg1GhIeQeB2sJuQTzw4NT0iLSOcBunlkSwuVegIVyT3Y4KojPLKgnIR31MLPSteMZmHwNSjAqmTWPLjxNTALy7IIkkKimND2ssJgX1tfADYMObX0cNwMCD2QvITlkQOqIWC2jwsA0iUEQqRt2eniMw40YKRZwTsSDrrffseMZoTLKgnIRNk06KnrdIPfoTm56SvReBxuurHeH5Sr1ssJgX1tfADYMObX0cNwMCD2QvITlkQOqIWCwMBjPrJ46PcTozt0GaVeERwPfia4cANcLzGJtdINGk4EqI2sWvnlkSwuVegIVyT3Y4KojPLKgnIRVFxBUFzk7eH53Zm3hADYMObDpt3VWPLjxNTALy7IIkkKimND2ssJgX13p19HwNSjAq3Z09lCAzY1zRwj2UOOIcjcZzNyjPrJ467N6(qRt2enO7z6(foTm56SvReBxuurHeH5StBjPrJ467N6(qRt2enO7z6(foTm56SvReBxuurHeH5Sr1ssJgX13p19HwNSjAq3Z09lCAzY1zRwj2UOOIcjcZzzULKgnIRVFQ7dTozt0GGeuMiCdgapgPXMYaPbdqcE08fk0jwcohZjWJrvQ1eOmr8STZIbFVkQIYiGBY1zRwj2UOOIcjcZbxPhe47eUoB1kD)(IIkkKim)ErIQOGZaVkTLk9GahCg4LspiWbVeERwPfia4cANcLzGJtdINGk4EqI2sWvnlkSwuVegIVyT3Y4KojPLKgnIRVF37tuOmBIg09r5(j3Z09ICpZEVMswvm3uBLisozMnQBH739EX3lKq3NDL4PvaZZ2icZTiERwP19cj09ASzLvBVLR739(57f9EMUxK7z27ZUs80kG5zBeH5weVvR06EHe6En2SYQT3Y197E)89cj09QMffwASzL1ElJt60YC7ErVNP7f5(foTm56SvReBxuurHeH5SZwjkugXnEpZC)cNwMCD2QvITlkQOqIWC2jwjkugXnEpZC)cNwMCD2QvITlkQOqIWC2PTsuOmIB8EM5(foTm56SvReBxuurHeH5Sr1krHYiUX7zM7x40YKRZwTsSDrrffseMZYCRefkJ4gVFQ7z(9IcjOmTyWa4Xin2uginyasWJMVqHoXsW5yobEmQsTMaLjINTDwm47vrvugbCj1BSASzvdUspiWJr929o2SQVxKPffCg4vPTuPhe4GZaVu6bbo4LWB1kTabaxq7uOmdCCAq8eub3ds0wcoZEVQzrH1I6LWq8fR9wgN0jjTm3UNP7n56SvReBxuurHeH5AlD2HY3V79ZqcktpdgapgPXMYaPbdqcE08fk0jwcohZjWJrvQ1eOmr8STZIbFVkQIYiGlPEJvJnRAWv6bbEmQ3U3XMv99IevrbNbEvAlv6bbo4mWlLEqGdEj8wTslqaWf0ofkZahNgepbvW9GeTLGZS3RAwuyTOEjmeFXAVLXjDsslZT7z6(njfN1yyznBzY1zRwj2UOOIcjcZVNP7vnlkSsSCq8KwSASzvBjPoK3V79ZqcktpbmaEmsJnLbsdgGe8O5luOtSeCoMtGhJQuRjqzI4zBNfd(EvufLraVIki2S3axPhe47iQGU3qVDVitefCg4vPTuPhe4GZaVu6bbo4LWB1kTabaxq7uOmdCCAq8eub3ds0wcE2vINw0ydlmssl2kQGyZEZI4TALw3Z09QMffw0ydlmssl2kQGyZEZssJgX13p19ltzNim)(OCVyRPVNP7f5EM9EvZIcRf1lHH4lw7TmoPtsAzUDVqcDVjxNTALy7IIkkKimxBPZou((PUF(ErHeuMEAWa4Xin2uginyasWJMVqHoXsW5yobEmQsTMaLjINTDwm47vrvugb82iMhbCLEqGV3iMh5ErMwuWzGxL2sLEqGdod8sPhe4GxcVvR0ceaCbTtHYmWXPbXtqfCpirBj4sQqsA7TALUNP7t0Gytm7cr3VRn3lPrJ4AibLPJkya8yKgBkdKgmaj4rZxOqNyj4CmNapgvPwtGYeXZ2olg89QOkkJaUgTzhZzROccCLEqG7On7y(97iQGUxKzrbNbEvAlv6bbo4mWlLEqGdEj8wTslqaWf0ofkZahNgepbvW9GeTLGlPcjPT3Qv6EMUprdInXSleD)U2CVKgnIRHeuMM5GbWJrASPmqAWaKGhnFHcDILGZXCc8yuLAnbktepB7SyW3RIQOmc4bSuAULimhCLEqGliwkn3seMFViZIcod8Q0wQ0dcCWzGxk9Gah8s4TALwGaGlODkuMbooniEcQG7bjAlbxsfssBVvR09mDFIgeBIzxi6(DT5EjnAexdjOm9odgapgPXMYaPbdqc(EvufLraVnI5rapA(cf6elbNJ5e4XOk1AcuMiE22zXGZaVkTLk9GahCbJeQKHwAKsnia4k9GaFVrmpY9IevrbNbEP0dcCW3lnQbpejuj2SLgPuBZm4LWB1kTabaxq7uOmdCCAq8eub3ds0wcEIgeBIzxi6(DVprHYSjAq3hL7N(EMUNzVx1SOWAr9syi(I1ElJt6KKwMB3Z09sQqsA7TALGeuM2wWa4Xin2uginyasW3RIQOmc4A0MDmNTIkiWJMVqHoXsW5yobEmQsTMaLjINTDwm4mWRsBPspiWbxWiHkzOLgPudcaUspiWD0MDm)(Devq3lYerbNbEP0dcCW3lnQbpejuj2SLgPuBZm4LWB1kTabaxq7uOmdCCAq8eub3ds0wcEIgeBIzxi6(DVprHYSjAq3hL7N(EMUNzVx1SOWAr9syi(I1ElJt6KKwMB3Z09sQqsA7TALGeuMw4bgapgPXMYaPbdqc(EvufLrapGLsZTeH5GhnFHcDILGZXCc8yuLAnbktepB7SyWzGxL2sLEqGdUGrcvYqlnsPgeaCLEqGliwkn3seMFVitefCg4LspiWbFV0Og8qKqLyZwAKsTnZGxcVvR0ceaCbTtHYmWXPbXtqfCpirBj4jAqSjMDHO739(efkZMObDFuUF67z6EM9EvZIcRf1lHH4lw7TmoPtsAzUDpt3lPcjPT3QvcsqzAHBWa4Xin2uginyasWJMVqHoXsW5yobEmQsTMaLjINTDwm47vrvugb8kQGyZEdCLEqGVJOc6Ed929ImTOGZaVkTLk9GahCg4LspiWbVeERwPfia4cANcLzGJtdINGk4EqI2sWhnVT2c59tzZ9ZIHeuIQyWa4Xin2uginyasWJMVqHoXsW5yobEmQsTMaLjINTDwm47vrvugb8kQGyZEdCLEqGVJOc6Ed929IevrbNbEvAlv6bbo4mWlLEqGdEj8wTslqaWf0ofkZahNgepbvW9GeTLGVjP4SgdlRzRkQGyZE7EMU3KRZwTsSDrrffseMRT0zhkFVn3l(EMUF082AlK3p19mxmKGsuNbdGZaVkTLk9Gah8O5luOtSeCoMtGhJQuRjqzI4zBNfd(EvufLraFjBeNvJnRGR0dc8DQSr87DSz9ErMff8yKgBkdKgmaj47Lg1GhS3iUnZcFepjP0ClTzg8s4TALwGaGlODkuMbooniEcQGZaVu6bboKGsuNagaNbooIBeuMbpgPXMYaPbdqcE08fk0jwcohZjWJrvQ1eOmr8STZIbNbEvAlv6bbo47vrvugb8kQGyZEdCLEqGVJOc6Ed929IWCrb3ds0wc(O5T1wiVFQ7fEIbFV0Og8booIB0MzWlH3QvAbcaUG2Pqzg440G4jia4mWlLEqGdjOe1PbdGZahhXnckZGhJ0ytzG0GbibxWiHkzOLgPudcaE08fk0jwcohZjWJrvQ1eOmr8STZIbNbEvAlv6bbo4mWlLEqGdUspiW3BeZJCVimxuW9GeTLGlPrJ467NYM7xMYory(97G3lY9tFFuUprHYSjAq3lk47Lg1GpWXrCJ2ml8drcvInBPrk12mdEj8wTslqaWf0ofkZahNgepbbaFVkQIYiG3gX8iqckrnQGbWzGJJ4gbLzWJrASPmqAWaKGlyKqLm0sJuQbbapA(cf6elbNJ5e4XOk1AcuMiE22zXGZaVkTLk9GahCg4LspiWbxPhe4oAZoMF)oIkO7fzArb3ds0wcUKgnIRVFkBUFzk7eH53VdEVi3p99r5(efkZMObDVOGVxAud(ahhXnAZSWpejuj2SLgPuBZm4LWB1kTabaxq7uOmdCCAq8eea89QOkkJaUgTzhZzROccsqjQmhmaodCCe3iOmdEmsJnLbsdgGeCbJeQKHwAKsnia4rZxOqNyj4CmNapgvPwtGYeXZ2olgCg4vPTuPhe4GZaVu6bbo4k9GaxqSuAULim)ErMwuW9GeTLGlPrJ467NYM7xMYory(97G3lY9tFFuUprHYSjAq3lk47Lg1GpWXrCJ2ml8drcvInBPrk12mdEj8wTslqaWf0ofkZahNgepbbaFVkQIYiGhWsP5wIWCibLOUZGbWzGJJ4gbfXGhJ0ytzG0GbibpA(cf6elbNJ5e4XOk1AcuMiE22zXGZaVu6bbo4k9GaFhrf09g6T7fzNffCg4vPTuPhe4GVxAud(ahhXnAJyWlH3QvAbcaUG2Pqzg440G4jia47vrvugb8kQGyZEdsiHeaa]] )


    storeDefault( [[Affliction Primary]], 'displays', 20180107.172146, [[dSJ4gaGEf4LKc2LQKQTPkPmtvjMTuDtuHoSKBROETuKDsP9k2nH9tu9tfzyQIXPkv6zQsvdfvnyIYWr0bjPpJGJrvDCurlukTusrlMelNkpuk8uWJHQ1HqXevLKPcLjJknDLUOcDveQUmKRJuBKuARKc1MvvBhj(OuuNgLPrkKVtvgjQGLPGgnrgpc5KiPBHqPRPkLZtQEofRvvQ43QC8dwa8ICzNq7jwy17Oateh7fQ2XaB5iGwEk8rjGReeqnKq4nL2aCsJOrQDgbXmsSbWdOp9)g02Oix2jmX(eGOP)3G2gf5YoHj2NaKo2C50PIFcGnaf7BpbMzc1XyFFaoPr0iUnkYLDctAdOp9)g0IvocO1e7taJ05bESfxsDmTbmsNNk9EPnGr68ap2IlPsVxAdSLJaAvf4sNlq7eg2eh1KAZCalGESe7q)Naef7taJ05HvocO1K2anPOkWLoxaSjEnP2mhWcWeCz41EovbU05cOj1M5awa8ICzNqvGlDUaTtyytCmqJJuxUmSlG6)3z4l7eYLPongWiDEawAdWjnIg9kMdHVSteqtQnZbSac6zQ4NWeRgfWqI6DT9Yi146NlybQy9d4I1paHy9dOeRF2agPZRrrUStyIsaIM(FdAvPDvSpbkAxHPtIcOq))bMlIuP3l2NakD2Gbn3pp1EpkbQoPubsNhpLXy9duDsPQXnRulpLXy9d8k0VO7BAduDVs3WtHpTbOWmmfwNT6y6KOakbWlYLDc1oJGiqJrl2OMb4YmK9shtNefGBaxjiGW0jrbkfwNT6bkAxXrMaL2anPO9elWgGI1FyGQtkvyLJaA5PWhRFahQhOXOfBuZagsuVRTxgPOeO6Ksfw5iGwEkJX6hGtAenIlvbxgETNZK2aajcNvD2GAzNi2HV2Bb4I(fDFv5FjaWMBixM6)3z4l7eeJCzCr)IUVb2YraTApXcREhfyI4yVq1ogyMjuP3l2Na6t)VbTAO1elX6hGOP)3Gwn0AI1pq1jLk1UxPB4PWhRFGQtkvG05XtHpw)aKo2C501EIfydqX6pmaPdHFZk1QY)saGn3qUm1)VZWx2jig5YiDi8BwP2aZfrawS(bMlIuhJ9jGr684PWN2aB5iGwEkJrjGMOoQmOyh(4)Up(pA0Rp03F47FlGr680asxHj4YeemPna(nRulpLXOeaVix2j0EIfydqX6pmq1jLk1UxPB4PmgRFGMu0EInapMCzqjmYLzlN78cOp9)g0Qs7QyFcyKopQcUm8ApNjTbmsNNkTROk(xucuDVs3WtzmTbmsNN6yAdyKopEkJPna(nRulpf(OeO6KsvJBwPwEk8X6hOODLQax6CbANWWM44lJAXcu0UIQ4Fy6KOak0)FGzMaWI9jWwocOv7jwGnafR)WaCsZWBsJzgy17Oava8ICzNq7j2a8yYLbLWixMTCUZlqr7kGe17uFvSpbgfLshXnTbmSzYosDAm2HbiA6)nOfRCeqRj2NaB5iGwTNydWJjxgucJCz2Y5oVa6t)VbTufCz41EotSpbiA6)nOLQGldV2ZzI9jGsNnyqZ9Zlkb4KgrJ4sf)eaBak23Ec8pXgGhtUmOeg5YSLZDEby4NailCMGqSVfGHFI35U5yh(eGtAenIR2tSaBakw)HbAsr7jwy17Oateh7fQ2XaCsJOrC1qRjTbS1mkG6)3z4l7eYLX7yZLtpqr7kIlyBaYEPJCzta]] )

    storeDefault( [[Destruction Primary]], 'displays', 20261204.1, [[dSd4gaGFIQdsPwOu8qQktKQQUOu1gjv9rQQmssfojs6LiuntPKUjsHDsLFQOgkrwkPspfmvv1vrkARQIKRdLFRYAjvupNKHJOPR0EfNNsgmr5WswmP8yOAYivxgYMrPpJGrJItJQTJeVwkXTivKBRi7MWWuLoMu54iLEMQi10qO4AQIyBQIQVPkk9DQY4riRdHsRxk1YPyzQc7svumBfoD5hqx0avkuCpEF88UhVeZZ0fqXCE2yMIQG9IwGTmeqR(tSbK(YLbLqjxMRmMZlqlA6pXc82O46EeaVix(j0FIfwRbkWmn)Ts11hWAMLvHwQc6C8ApJkU3akMZtIsFAcqAq43KwT2sTga4t(KlZFKAny4l)eeRCzKge(nPvBaGeHZRbVDT8te3JN)Sb6fL2arpnbQbjtbmNNefP46cWXpbqw4CbH4Esa8IC5NWEWjic4R3971nqHzkBboZzc0m))Z0O1E9)a(osl5Y(xaBw2bhF5NqUm75(a0IXXB5P4kyTgOavaR40PhDVbumNh8ttGcZuFlsuanmw2a0IHWq0PkOZXR9mQ0eyldb0krPpAbOfdHHOt8gvAcqhXwyJ1wQ1aaFYNCz(JuRbdF5NGyLlJoITWgBGPIi4hxxafZ5z3NMa4f5YpH(tSbK(YLbLqjxMRmMZlG1mlRcT(kYLFcvCVbQbjt57M0QvIIuCDbmLGaYhdcVL0eGOzwwfA9vKl)eQ4Ed0IMTaN5mb(Zs6s1pD8dudVYsjrrknbWVjTALO0hTa1GKPShELLsIIuCDbkmtbKOXGQ)X9gWvtOa(JuRbdF5NqUmjdFQmwbArt)jwyTgOaZ083kvxFGAqYu(UjTALO0hxxab2ev8tOIJycGxKl)e2cCMZeOz()NPrafZ5zJTxAcqlgcdrNk(jaEBuCp5naTyimeD9NybEBuCDpcWXpHoF3uCpEd0IM(tSbK(YLbLqjxMRmMZla7j2asF5YGsOKlZvgZ5fGwmegIUVIC5NqLMaAdE72(noVOfGOzwwfAPkOZXR9mQ4EdynZYQq7VmeqRkU3aenZYQq7VmeqRkU3ak(e5azp3h3JafMPOPGVbihLfYeqrIgd9JsX47gNj)avCDbmX1fGqCDb0IRlBGAqYu2dVYsjrPpUUaBziGw9NyH1AGcmtZFRuD9biAMLvHwBmtf3BaRzwwfATXmvCVbM4c4h3BGcZuufS33IefqdJLnGI58(LHaAvPjWexy3h3thOgELLsIsFAcOyopQc6C8ApJknb8hXwyJnnbQbjtbmNNeL(46cOirJH(rPyIwaII7nWwgcO1wGZCManZ))mn0LQF64hyldb0krrkAbumNNVIC5NqfTakMZtIIuAcykbb03IefO04d(AfyQiYUpU3afMPObxGsta8IC5Nq)jwG3gfx3Jau4kUgFWxRVfjkGwaRzwwfAjEJkoDQlaDUICuwFlsua6b4c6C8ApJTaN5mb0LQF64hG0WNkJfv8ta82O4EYBafZ5bE8fNXUpnbin8PYyP)elWBJIR7rafZ5rCKLgxqNliOstadAeWxV73RBGTmeqR(tSaVnkUUhbMkISX2lU3akMZd84loJn2EPjaTyimK9GtqmHeBa8a1GKP(LHaALOifxxGAqYu)YqaTsu6JRla(nPvRefPOfGwmegYFUbHV8teqxQ(PJFaTbVDB)gNN9yeTaenZYQqlXBuX1fyIlSX2lU3Sj]] )

    storeDefault( [[Demonology Primary]], 'displays', 20261204.1, [[dOt3gaGFs4Gu0cLspKQYevGUOISrk0hvaJuvvDse8skGzsvLBIuyNu6NkQHIslLc6PGPcLRIu0wvfj)wP1QkkMUkhtHEMQi1EfxhrdMeDyjlMKEmsMms1LHSzu5ZQsJgfNMOZJQEnvvDlvvXUufL2nHHPQmCO64iLwovMMQO6AQIyBuG2oc9DQY4vvzDQQsRxb9CsTmvHBlfZwQoJblGAxoC4a91ZS3JAaQc)KRW4kUaSykucLqRqPTCU1laUt2uoEcuRaKdrX(KVaAM1JL4uAdyRguGbrnRy77lVcLSozt54d0ifMtX(0bUY9IotbfZ6c0oJHntddjmW)yb0mRh4jpkgZP0gqsTINz3MyF8fqZSEyL7fD60g43mhNgDee0Lu1ToDSFb4N540OJGGUKQU1PJ9lGgh17g7LMjQbCOEaFtwSjdd0ifMK3g7xGFZCCA0zGwDSJbme1rLgf7JVhgC8X3ZF2XavhNPm7EfVML4uSJb0mRNbq8QsbDP4vN2a)M540OZK0vX(fGFMJtJotsxf7xa)vnUIdKdrXo(iqr6kAifO0gOiDfGJ6Dcdg7xanZ6zoL2aAM1JLiBAdCL7fDgxXbhFhfyMMy(rWofGOulvLD5XJXJJcOgGwsejIUVc)KRqN2aAM1dWsBGbrCfz)sBaAjrKi6gOvN2a(RACfhC8DuGzAI5hb7uaAjrKi6gxXbYHOyhFea3jBkhVXvCGCik2XhbKuRaWlkP4n2NeGwsejYSlFfniXfGkGgh17g7LMX32xxWc4IDmWBSJbuJDmqf7yUa(wCEfkX2aMCCDj1jxHcLMZtb4wXfGftHsOeAfkTLZTEbOk8tUcJR4a5quSJpcqljIerNa1ka5quSp5lWvUx0XsKnQbksxrtH8cG3lEKlGGSHa1k0X(8a4oe12OwNjRFbazJpfkhe1SITVV8)vHsChIABuRlaDPgVx8y84Oa0d4kXlcJhhfOuLD5XhGwsjL)pLudhFhfOc8BMJtJoSY9IoDSFbQoot5BBuRJLiBSJb0Yg8oYCEk2hb4J9ppg)cCL7fDgxXfGftHsOeAfkTLZTEbUY9IoJR4a5quSJpc0ifawSFbksxzkOywxG2zmSzA43KrSafPRii4wmECuavsoUa0sIir0jiOlPQBD60gWvIxKpgeL)PnGMz98v4NCf6OgGQWp5km7YxraFtwSjddCL7fDSeNIAGQJZuaZ6XsKn2XaQD5WHd0xVOgWFvtbfZ6cGnZAiHb(hlq19kEnlXP0gO64mfWSESeNIDmWVy)cqTnQ1XsCkQbOLerIgu6quNCfbmKWa)JfOiDfgpokGkjhxGQJZu(2g16yjof7yGFZCCA05RWp5k0X(fGFMJtJoSY9IoDSFbQootHvUx0XsCk2XaAM1d8KhfJj5TPnaGJOKvxoSo5kI9HbnyaQc)KRWuqXSUaTZyyZ0iGuqxsv36mfumRlGHeg4FSa0rCfz)mz9laiB8Pq5GOMvS99L)VkushXvK9lq19kEnlr20gOP(zsEBSFbMeLAhrpTb4N540OZxHFYvOJ9lqt9ZCk2VaAM1ZK820gGQWp5kmUIdo(okWmnX8JGDkq1XzkSY9IowISXogGABuRJLiBudOzwpcc6sQ6wNoTbQootz29kEnlr2yhdWpZXPrNbA1X(NXaAM1ZK0veeCBud4VQXvCbyXuOekHwHsB5CRxGM6hGf7yUea]] )

    storeDefault( [[Affliction AOE]], 'displays', 20180107.172146, [[dWt4gaGEjQxsKYUisvVwrXmLinBj9yO6MeHUTQ4BebnnfLStkTxXUjSFsXpvOHPk9BvEofdLOgmjmCeDqs60O6yKQZreyHkYsPsSyuSCQ6HuPEkyzkQwhcKjsLKPcLjtIMUsxubxLiYLHCDKAJKsBvrPSzv12rIpkrSneO(mc9DjmsIOEgrQmAuA8iOtIKUfvsDneW5PIdl1AvuQoorYrpybWBYLFcTNyH1PIcmkjSsPAhcG3Kl)eApXc8YOy1NhW3cIi3Si8zYuaPOr0i1kNO4bj2a4bCg)FdAD3Kl)eMyFdq44)BqR7MC5NWe7Basp)P9ouXpbWlJIDwVbE4c1HyLUasrJOrkD3Kl)eMmfWz8)nOfR9erRj23ag2Rak4loR6qycyyVcv69ctad7vaf8fNvLEVmfyBpr0QkWzpFGPrmSrj6c1sKmwach)FdAL2Kjw9aoJ)VbTsBYeRR1dyyVcS2teTMmfyggvbo75dGnk7c1sKmwaUqjhV3ZRkWzpFaxOwIKXcG3Kl)eQcC2ZhyAedBuIbCFKoAuGDbu))khF5NqJc1XHag2RaWYuaPOr0ixX9i8LFIaUqTejJfqq)qf)eMy1dyir1Q2AByDF1ZhSaDS6byIvpaXy1d4JvpBad7v4Ujx(jmHjaHJ)VbTQ0(o23anTVXCirbyO))apnHQ07f7BaMkVC5sQxHATgMaDLKTb2RqMYqS6b6kjB7(Ey6vMYqS6bCf6301ntb6Ar7yKPiNPau4godVYxhmhsuaMa4n5YpHALtueW9GfBWLak5gYA7G5qIcGhW3cIimhsuGMHx5RtGM23sKlqzkWmmApXc8YOy1NhORKSnw7jIwzkYXQhWJQbCpyXgCjGHevRARTHnmb6kjBJ1EIOvMYqS6bKIgrJusvOKJ375nzkaqIW5DLxUx(jIDobtGa2(bfq9)RC8LFcnkuhhcSTNiA1EIfwNkkWOKWkLQDiWdxOsVxSVbMHr7jwyDQOaJscRuQ2HaoX6656Vb6kjBRwlAhJmf5y1dWXpXSF3tS6eiaPN)0EhTNybEzuS6Zdq6r43dtVQYLga4pU1Oq9)RC8LFccsJcspc)Ey6nah)eazJZfeJLabEAcvhI9nW)eBazmnkGwy0OW2E)veyBpr0ktzimbKIgrJusf)eaVmk2z9gWWEfYuKZuaMkVC5sQxrycq44)BqlvHsoEVN3e7BaNX)3GwQcLC8EpVj23aB7jIwTNydiJPrb0cJgf227VIaeo()g0I1EIO1e7Bad7vqvOKJ375nzkGH9kuP9nvX)ctGUw0ogzkdzkGH9kKPmKPag2RqDimbWVhMELPihManTVbsuTs1vX(gOP9TQaN98bMgXWgLyPdAXcifnhFMzJBG1PIcWe4HlaSyFdSTNiA1EIf4LrXQppqt7BQI)H5qIcWq))bWBYLFcTNydiJPrb0cJgf227VIaDLKTDFpm9ktrow9adIMPIuMPag(dzfPooe78aoJ)VbTQ0(o23aZWO9eBazmnkGwy0OW2E)veORKSTATODmYugIvpW2EIOvMICycGFpm9ktzimbmSxH0qomCHsUGOjtbCbvrTbf78xDjuF(Rei9VsabKWzrWbEAcbSy1d0vs2gyVczkYXQhqkAensP2tSaVmkw95bimwxRlDeiGu0iAKsPnzYuaLOFtxxv5sda8h3AuO()vo(YpbbPrHs0VPRBGM23ssW3aK12b5ZMa]] )

    storeDefault( [[Destruction AOE]], 'displays', 20261204.1, [[dSZ3gaGFs0bPOfQOEOuyIsrDrPYgjP(OusJKa5KiPxsantPe3Ka1oP0pLQgkHwkb1tbtfkxLaSvfrz4i68uyTiu4wsrCnPi9CsTxX1HQbtchwYIrQhdPjtsUSQ2mk(menAu60eTDK41kcZwHDPiQ2nQggcogvzzkspdHsttrKPR02qOQVHqrFNQA8iK1HqL1lLA5u54eKFRYTHWXlyb0SNVjUROYzUqhG09Ohc6AnfBjair0qPIMF96Wrx5XjoLkiDp6HGU2afUROYzomdYpanodtajxLeT2ZzYrzpxaHP2QGWcud)YqlsPlZbqlYvECtok75cm3JH1l4a1GKTWkhYFfPigRxaHWF8xLaN1zoGrpdJ(xboRJTjEbiQNHr)RaN1X6fqIECGSqLCKX20aKojIYzO(4liB)X6nnGW)4l9h7uctjEVPeM0K7fOgKSL5WVm0Iu6I1lGq4p(BoKi5iE(ganGM98bF5IYAIVxMdqupdJ(3gf5kpUowcbC)iqJolwNWb44iOIECDSEbkCxHzq(bOXzycOzpFZUqhaiFuznKTRvE8yNs8eZaOf5kpU6JVGS9hR30aAYFmupknBOduds2QXHGUwrkIX6fqt(JH6rPzBCJZfSaUy9cuX6fGowVaiJ1lBGjOvF8fKT)y9MgGEiB3U1X5BogHoGM98BuKR846qharrKj(EXsiqZptHp2mhqZE(M47f6a1GKTa2ZxKsxSEbqlYvECZHejpqJolwNWbQbjBHvoK)ksPlwVafURaYFmO2CSecmbT6JVbeXuQakUwPcB5CNFGc3vcwY)mhylhYFfP0f6ae1ZWO)1e3vXsiGrpdJ(xtCxflHaikIaSy9cSLd5VQp(cRX4d0laSwOA7cu4UYKJYEUaZ9yy9cULo1ybQbjBbSNVifXy9c4koYhZG8du0YHCncO6zk8XAk2saqIOHsfn)61HJUYJtCkvO6zk8XgGOyBIhX20amhFdiIPubuCTsf2Y5o)acH)4Vk1hFbz7pwVPbkCxjaUCdqokJ3fOXrAOub2fWKHzirx5XvQWSVlGrpdJ(xSYH8xDSec0Xl6XRkZbqpe01ksrm0b2YH8xrkIHoafPwslhY1aZG8dqhqZE(yLd5V6mhWvCKFd2hDImhOgKSvJdbDTIu6I1laPtIOCgurpoiB)XojcbmITjt9ieqlrqoEZ(UyNgqZE(c8nOLCvsosDMdmbTjhL9CbW6ffMARccla6HGUwrkDHoWwoK)Q(4liB)X6nnGrpdJ(3gf5kpUowcb0SNpGL5acHlrNyYKAyngFa6a0dz72Too)qhaTix5XvF8nGiMsfqX1kvylN78dOzpFrkDzoGM98PYvjrR9C6mhqIECIXDiI1RPbqi5MDXsSbm6zy0)sLRsIw750Xsiar9mm6FXkhYF1XsiWwoK)Q(4BarmLkGIRvQWwo35hGOEgg9Vu5QKO1EoDSecie(J)QOYvjrR9C6mhylhYFn5OSNlWCpgwVGfMARcclGM98bF5IYA2f6acH)4VQgf5kpUoZbQHFzOfPiM5aQKAYrzGzq(bqdGwKR84Qp(cRX4d0laSwOA7cie(J)nlDp6kpEaHP2QGWcGqYbSyjeqi8h)vrf94GS9h7KieqZE(IueZCaefrMDXsiWe0Qp(cRX4d0laSwOA7cGqYnX3lwcbSfIpqZVED4OR84kvy23fOgKSL5WVm0IueJ1lBc]] )

    storeDefault( [[Demonology AOE]], 'displays', 20261204.1, [[dOd3gaGFc6GuXcvfpucMOevxubBKu6JseJekvNebVKaAMsKUjbyNu6NkQHsOLsk6PGPQQUkPGTcLcdhQwlukAzksddkUMek7vCDKmyI4WsTyK6XiAYePldzZO0NvLgnkonjNNOETeLBjH0UifQDJQFR0XivhNa9msHmnjunDv2MeITJqFNknEOK1bLsRxr8CkwovDBfA2s6ONFabPuKLHnug4KROa0bU2)IorIIHoqHfxwOK)gWHLTQip1YfkXzEiqxXz6c7iDFIefJvpazJFQLRD5hOMGIvFAGR9VOt7YpqnbfR(0aYZSSg0vOXp1YnXIjazJFQLRD5hCYvuGzn8lLGDiqxXzAGzDfjoeREaSMzznORqJFQLBIftaYDKUprIIHoGIC5aEtQ4VXwSagM1LaxQISV1BYta6QAYKsQRBOdiifIcvUYJip1YdOjHsW(pqz0oCsM1h4plQjHsW(pqt57VmokanflBa5zwwd6iWLQi7B9MyXeqEML1Gob(yITO6bWAML1GocCPkY(wVjwmbU2)IoTl)GtUIcmRHFPeSdb8OAGcd2)GMbU2)IorIdHoWyJLd1TXIjqxXzAGzDfjkgREGYO1U8dutqXQpnG8mlRbD)2)IotSycugT2LFWjxrbM1WVuc2HacsHOqsf4JjpbORQjtkPUUo1AOdiifIcjLa5Yb1euSfhtGMY3AGRUa41wg5d0v3w2isumpbKIyBQ65iwAaqnwqOKYrJlFR7Rm2kuIueBtvVaJkUZqSAuGYrSnv9YtaCVAS9YeixoOMGIT4yc0u(gWr1kHYJftaf5YXM7ogREXcG7vJTxw7YpqnbfR(0aJnwWpw9agM1vGizAfxQI)AYtanrvuBqXofZ0IOpftX1y9aK7iDFIehcDadZ6cUQJKXzi0b4uJeixUjw9anLVjWz3VmokanflBaJAeVICMhIDAadZ6c)8eqqkefsAHg)ul3KNanLVfGIJYtafxQISV17WjzwFanjuc2)b6kot7uDBzJiXHy1da4isvxvt6tT8yNwKIeaRzwwd6CO8DSycipZYAqNdLVJfta5yl6uDmbkJw7YVaIFHsGMBekX2E)6gyG30vK08eqQYGxB5VmokazGU62YgrId5ja7YVaIFHsGMBekX2E)6gWGJQvT12We6ayfBr11OIfyuXHFSycG7rK7iDFoILgauJfekPC04Y36(kJTcLG7rK7iDFb6kot)B)l6ejoeREaIkJIwvvN8xghfGoazJFQL7uvV8afgS)bnd4B(lQadISS8eySXYziwmbeKcrHKQD5hOMGIvFAadZ66me6aJkUd1TXIjGHzDfjoKNagM11H62qhWWSUou(MaNDdDadZ6ksumpbWAML1GUF7FrNjwmbmmR7V9VOZKNaKn(PwUdNKz9bEM))zbeqqkefYPQE5Ji(fGmqxXz6c7iDFIehIvpqxXzANQBlBejkgREadZ6wOXp1YnHoazJFQLRD5xaXVqjqZncLyBVFDdCT)fDAx(fq8luc0CJqj227x3agM1fCvhjJd1T5jW1(x05WjzwFGN5)FwaAsOeS)d4B(l6lJJc00QQ6Kdy7ruGYrJlFR7RSqjoZdbAkF7WjzwFGN5)FwaLoO9hOR4m9V9VOtKOyS6bWAML1Gob(yIvpGbhvRARTHPWwxF(b6y1dqhREG3y1d4JvpxabPquiPe4svK9TEtEYLa]] )

    storeDefault( [[SimC Destruction: default]], 'actionLists', 20261204.3, [[duutQaqieuBcrmkseNcvsRIeP8kkvQBrIuv7IuggH6ysvltQ4ziitdvIRHkOTrPs(gQaghPQoNKuTosKQmpjH7jjzFOcDqsvwijQhIkAIssPlsPQnsIu5JOcKgjQaXjrLAMOcu3eH2jb)uskQHkjfXsPuEkvtLsCvjPiTvjr7f6VK0GbDyHfJQESitwkxw1MruFMsA0eYPr51isZwIBtXUr63knCs44ssHLt0Zf10vCDj12jv(oLkoVuP1tIK5Ja7hyShTGUTxEKpk0rCh7QVJyUOri0DfpXIctPIHTuuOJDXbqximhDNz4eaR2NhzDAylvPha2o5OUmORxAylnJwqHE0c62E5r(OqhX963lgDo7Mk3siT(jJkJUqyo6CBmBjMJUEsRz0tDtLRoH06NCv9OtCBvgsHWC0rNtrprkXv3nNoip62EERLPNrl4GUE8ScB6IoZy2smhDpjzkg0J0W0D1tVH9mawfa2bajbaNOC6Oj3qYOwv5lHsDTtd(YBaijaiHbW0UL2AhQMOq3M0K3emAga5iakgajbaB7OXmMTeZ1K3emAgaROkaKVMmzTinmDxvuOBtATAzmSLIU90GV8gQm6CtBSumReD6sp6e3Mqyo64GcDqlOB7Lh5JcDe3RFVy0fcZrNdsOBtORN0Ag9jKw)uvh0jUTkdPqyo6OZPONiL4Q7MthKhDBpV1Y0ZOfCq3EAWxEdvgDpjzkg0J0W0D1tVH9maYraShajbavcagPHP7QNEd7zaScaKlaibeaGtuoD0SJ8bPQIcDBs70GV8gascagPHP7QNEd7zaSca0UaqUcGKaGegaBNVMmznrHUnPvRaDIBtimhD01JNvytx0ff62e6CtBSumRe9u3u54GcecTGUTxEKpk0rCV(9Irximh9QLzonZwAuaqBmYd6e3wLHuimhD05u0tKsC1DZPdYJUTN3Az6z0coOBpn4lVHkJUNKmfd6jrH06ZayvaiHqN42ecZrhD94zf20f9gZCAMT0OOkzKh05M2yPywj60LECqbUGwq32lpYhf6iUx)EXOleMJoNXePs3SbDIBRYqkeMJo6Ck6jsjU6U50b5r32ZBTm9mAbh0TNg8L3qLr3tsMIb9inmDx90BypdGCSkaKqOtCBcH5OJUE8ScB6IEkMiv6MnOZnTXsXSs0Pl94GcCiAbDBV8iFuOJ4E97fJUqyo6CBmBjMJoXTvzifcZrhDof9ePexD3C6G8OB75TwMEgTGd62td(YBOYO7jjtXGUsaWinmDx90BypdGvaGCiasabaiHbWjkNoAKzYRg0MkVKzYZsV2PbF5naKRaijaO8MGrZayfvbGdlrQ6WmhDIBtimhD01JNvytx0zgZwI5OZnTXsXSs0Pl94Gc2fAbDBV8iFuOJ4E97fJoNDtLBjKw)KrLrximhDUnMTeZrxpP1m6PUPYvNqA9tUQE0jUTkdPqyo6OZPONiL4Q7MthKhDBpV1Y0ZOfCqxpEwHnDrNzmBjMJUNKmfd6kbaJ0W0D1tVH9mawbaYHaibeaGegaNOC6OrMjVAqBQ8sMjpl9ANg8L3aqUcGKaGkbajmaor50rlftKkDZgTtd(YBaibeaGPDlT1ouTumrQ0nB0K3emAga5yvayKg2s1ygZwI5APipQdZCauPbGrAy6U6P3WEga5kascagPHP7QNEd7zaKJaypascakVjy0mawrva4WsKQomZbqsaqLaGegaNOC6Oj3qYOwv5lHsDTtd(YBaibeaGkbajma2oFnzYAYnKmQvv(sOuxRwbascagPHTuT0sjxcRYyUwsuiT(mawba2baTBam)rLFP1zTHDzF1v5IIeaYvaKROBpn4lVHkJo30glfZkrNU0JoXTjeMJooOahaTGUTxEKpk0rCV(9IrximhDUnMTeZrN42QmKcH5OJoNIEIuIRUBoDqE0T98wltpJwWbD7PbF5nuz09KKPyqFIYPJMCdjJAvLVek11on4lVbGKaGYBcgndGvufa2QLXWwkascasyaSD(AYK1KBizuRQ8LqPUwTcaKeaCcP1pAdZC1zvBSdGCea7fdGKaGkbaJ0WwQwAPKlHvzmxljkKwFgaRca7aG2naM)OYV06S2WUSV6QCrrcajGaaujayKg2s1slLCjSkJ5AjrH06ZaihRca7bq7gaZFu5xADwByx2xDvUOibGKaGrAylvlTuYLWQmMRjFsuiTE1HzoawbaMI8OomZbq7gaTMAaixbqciaaNqA9J2WmxDw1g7ayfayhUaGCfDIBtimhD01JNvytx0zgZwI5OZnTXsXSs0Pl94Gc6Jwq3EAWxEdvgDHWC0v(Y8LKYOwrN42QmKcH5OJoNIEIuIRUBoDqE0T98wltpJwWbD94zf20fD(lZxskJAfDIBtimhD0T9YJ8rHoI71Vxm6CtBSumReD6spoOq1rlOBpn4lVHkJUqyo6kx2TbGkD1YUOtCBvgsHWC0rNtrprkXv3nNoip62EERLPNrl4GUE8ScB6IoFz3Mk5Azx0jUnHWC0r32lpYhf6iUx)EXOZnTXsXSs0Pl94Gc9IrlOBpn4lVHkJUqyo6vtZha5EUjJoXTvzifcZrhDof9ePexD3C6G8OB75TwMEgTGd66XZkSPl615RYMBYOtCBcH5OJUTxEKpk0rCV(9IrNBAJLIzLOtx6Xbf67rlOB7Lh5JcDe3RFVy0fcZrVAYoSLIoXTvzifcZrhDof9ePexD3C6G8OB75TwMEgTGd62td(YBOYO7jjtXGUsaq(AYK1YBDrvui198OvRaajGaaCKmkPF0ui3Kwq7QvRaajGaaCcP1pAdZC1zvBSdGvufaYfoea5k6e3Mqyo6ORhpRWMUORyh2srNBAJLIzLOtx6Xbf67Gwq32lpYhf6iUx)EXOleMJUlkARD4RLu0jUTkdPqyo6OZPONiL4Q7MthKhDBpV1Y0ZOfCq3EAWxEdvgDpjzkg0ZBDrnlkKnaScaKlaijaiFnzYAPLsUewLXWwQ6swnjk2SM8MGrZayfvbGrAylvljk2Sk)wgTuKh1Hzo6e3Mqyo6ORhpRWMUONffT1o81sk6CtBSumReD6spoOqpHqlOB7Lh5JcDe3RFVy0fcZr3ffT1o81sk6e3wLHuimhD05u0tKsC1DZPdYJUTN3Az6z0coOBpn4lVHkJUNKmfd6kbatIcP1NbWQaWEa0UbW8hv(LwN1g2L9vxLlksaijaO8jrH06vhM5ayfayKg2s1sIInRYVLrlf5rDyMdGeqaaMefsRpdGvbGDaq7gaZFu5xADwByx2xDvUOibGCfajbaZBDrnlkKnaScaKdrN42ecZrhD94zf20f9SOOT2HVwsrNBAJLIzLOtx6Xbf65cAbDBV8iFuOJ4E97fJUqyo6CUuYLWQmMJoXTvzifcZrhDof9ePexD3C6G8OB75TwMEgTGd62td(YBOYO7jjtXG(eLthn5gsg1QkFjuQRDAWxEdajbavcaMefsRpdGvbGDaq7gaZFu5xADwByx2xDvUOibGeqaaQeamjkKwFga5yvaypaA3ay(Jk)sRZAd7Y(QRYffjaKeau(KOqA9QdZCaSca0AQbGCfajGaaCcP1pAdZC1zvBSdGvaGD4caYv0jUnHWC0rxpEwHnDrpTuYLWQmMJo30glfZkrNU0Jdk0ZHOf0T9YJ8rHoI71Vxm6cH5OZ5sjxcRYyo6e3wLHuimhD05u0tKsC1DZPdYJUTN3Az6z0coOBpn4lVHkJUNKmfd6tuoD0KBizuRQ8LqPU2PbF5naKeaSD(AYK1KBizuRQ8LqPUwEIePaihbqXaijayBhnMXSLyUM8MGrZaihbW2oAmJzlXCTwTmg2sbqLgakwJqaijaOsaWinmDx90BypdGvbG9aibeaG5TUOMffYgawbasiaKRaijayERlQzrHSbGvaGCi6e3Mqyo6ORhpRWMUONwk5syvgZrNBAJLIzLOtx6Xbf6Tl0c62E5r(OqhX963lgDHWC05CPKlHvzmhDIBRYqkeMJo6Ck6jsjU6U50b5r32ZBTm9mAbh0TNg8L3qLr3tsMIbDcdGtuoD0KBizuRQ8LqPU2PbF5naKeaKVMmzn(irAtgKhT8ejsbWkaqcbGKaGkbatIcP1NbWQaWEa0UbW8hv(LwN1g2L9vxLlksaijaO8jrH06vhM5ayfayKg2s1sIInRYVLrlf5rDyMdGeqaaMefsRpdGvbGDaq7gaZFu5xADwByx2xDvUOibGCfajbaZBDrnlkKnaScaKdrN42ecZrhD94zf20f90sjxcRYyo6CtBSumReD6spoOqphaTGUTxEKpk0rCV(9IrximhDoyg5dGwcfOtCBvgsHWC0rNtrprkXv3nNoip62EERLPNrl4GU90GV8gQm6EsYumOpr50r7gfRDU8n1cJ8vNqH2PbF5naKeaKVMmzTBuS25Y3ulmYxDcfAYBcgndGvufaAn1qN42ecZrhD94zf20f9cJ8vNqb6CtBSumReD6spoOqV(Of0T9YJ8rHoI71Vxm6cH5OxTmZPz2sJcaAJrEqN42QmKcH5OJoNIEIuIRUBoDqE0T98wltpJwWbD7PbF5nuz09KKPyq)vJAMcfVP1ZfUqi7Q6aijaiHbq(AYK1kpNxAwDjRMvePpmZ1QvaGKaGkba5RjtwlV1fvrHu3ZJwTcaKacaqfF0YxQJLUkZOqlsdt3bqciaajmaor50rZQKzwM8Qlz1CTc5nrQR2PbF5naKeaujaOIpATDnwRdztlsdt3bqciaav8rJrjFjnkArAy6oaYvaKROtCBcH5OJUE8ScB6IEJzonZwAuuLmYd6CtBSumReD6spoOqF1rlOBpn4lVHkJUqyo6CqLmZYKha52OaDIBRYqkeMJo6Ck6jsjU6U50b5r32ZBTm9mAbh01JNvytx0TkzMLjVkZOaDIBtimhD0T9YJ8rHoI71Vxm6CtBSumReD6spoOqhXOf0T9YJ8rHoI71Vxm6cH5O71gZsbqUPKVKgf0jUTkdPqyo6OZPONiL4Q7MthKhDBpV1Y0ZOfCq3EAWxEdvgDpjzkg0d5WihPrRSYM6swLCjmpRjdkPaihbqXaijaiHbq(AYK1kRSPUKvjxcZZA1kqN42ecZrhD94zf20f9CTXSuvgL8L0OGo30glfZkrNU0Jdk0PhTGUTxEKpk0rCV(9IrximhDV2ywkawT7ASwhYg6e3wLHuimhD05u0tKsC1DZPdYJUTN3Az6z0coOBpn4lVHkJUNKmfd6egaNOC6OzvYmltE1LSAUwH8Mi1v70GV8gascagPHP7QNEd7zaSIQaWoaijaOsaWjKw)OnmZvNvTXoaYraSxFXaibeaGtiT(rt0JYistrAaWkQca7igajGaaCcP1pAdZC1zvBSdGvaGesmaYv0jUnHWC0rxpEwHnDrpxBmlvTTRXADiBOZnTXsXSs0Pl94GcD6Gwq32lpYhf6iUx)EXOleMJUxBmlfa5Ms(sAuqN42QmKcH5OJoNIEIuIRUBoDqE0T98wltpJwWbD7PbF5nuz09KKPyqNWa4eLthnRsMzzYRUKvZ1kK3ePUANg8L3aqsaWinmDx90BypdGCea7GoXTjeMJo66XZkSPl65AJzPQmk5lPrbDUPnwkMvIoDPhhuOdHqlOB7Lh5JcDe3RFVy0fcZr3RnMLcGv7UgR1HSHoXTvzifcZrhDof9ePexD3C6G8OB75TwMEgTGd62td(YBOYO7jjtXG(eLthnRsMzzYRUKvZ1kK3ePUANg8L3aqsaWinmDx90BypdGvbG9aijayihg5inALv2uxYQKlH5znzqjfa5iakgajba5RjtwRSYM6swLCjmpRvRaajbajmaQ4JwBxJ16q20I0W0D0jUnHWC0rxpEwHnDrpxBmlvTTRXADiBOZnTXsXSs0Pl94GcD4cAbDBV8iFuOJ4E97fJUqyo6ETXSuaSA31yToKn0jUTkdPqyo6OZPONiL4Q7MthKhDBpV1Y0ZOfCq3EAWxEdvgDpjzkg0NOC6OzvYmltE1LSAUwH8Mi1v70GV8gascagPHP7QNEd7zaSkaShajbaF1OMPqXBA9eQdH4avhajbajmaM2T0w7q1YmABLNPMvWMRYsnn5nbJMbqocGIrN42ecZrhD94zf20f9CTXSu12UgR1HSHo30glfZkrNU0Jdk0HdrlOB7Lh5JcDe3RFVy0fcZr3RnMLcGCtjFjnkOtCBvgsHWC0rNtrprkXv3nNoip62EERLPNrl4GU90GV8gQm6EsYumOpr50rZQKzwM8Qlz1CTc5nrQR2PbF5naKeamsdt3vp9g2ZaihbWEaKea8vJAMcfVP1tOoeIduDaKeaKWayA3sBTdvlZOTvEMAwbBUkl10K3emAga5iakgDIBtimhD01JNvytx0Z1gZsvzuYxsJc6CtBSumReD6spoOqh7cTGUTxEKpk0rCV(9IrximhDFRlaihKqQ75bDIBRYqkeMJo6Ck6jsjU6U50b5r32ZBTm9mAbh0TNg8L3qLr3tsMIbDcdG81KjRL36IQOqQ75rRwb6e3Mqyo6ORhpRWMUON36IQOqQ75bDUPnwkMvIoDPhhuOdhaTGUTxEKpk0rCV(9IrximhDoffBgavEld6e3wLHuimhD05u0tKsC1DZPdYJUTN3Az6z0coOBpn4lVHkJUNKmfd6rAy6U6P3WEgaRaa5cascaYxtMSwKgMURkk0Tjn5nbJMbqocGPipQdZC0jUnHWC0rxpEwHnDrpjk2Sk)wg05M2yPywj60LECqHo6Jwq32lpYhf6iUx)EXOleMJoNIck9faSAVzPKzYJoXTvzifcZrhDof9ePexD3C6G8OB75TwMEgTGd62td(YBOYO7jjtXGEBhnMXSLyUM8MGrZaihbWuKh1HzoascaQeamsdt3vp9g2ZayvaypasabaiFnzYArAy6UQOq3M0K3emAgaRaaJ0WwQwsuSzv(TmAPipQdZCaKROtCBcH5OJUE8ScB6IEsuqPVO2UzPKzYJo30glfZkrNU0Jdk0P6Of0T9YJ8rHoI71Vxm6cH5OBlyuaSAMmaQ0XKhDIBRYqkeMJo6Ck6jsjU6U50b5r32ZBTm9mAbh0TNg8L3qLr3tsMIb9inmDx90BypdGCSkaKqOtCBcH5OJUE8ScB6IUmyu1LSkzM8OZnTXsXSs0Pl94GcesmAbDBV8iFuOJ4E97fJUqyo62cgfaRMjdGkDm5rN42QmKcH5OJoNIEIuIRUBoDqE0T98wltpJwWbD7PbF5nuz09KKPyqpsdt3vp9g2ZaihRcaTlaKeaCIYPJMDKpivvuOBtANg8L3qN42ecZrhD94zf20fDzWOQlzvYm5rNBAJLIzLOtx6XbfiupAbDBV8iFuOJ4E97fJUqyo6vlZCAMT0OaG2yKh0jUTkdPqyo6OZPONiL4Q7MthKhDBpV1Y0ZOfCq3EAWxEdvgDpjzkg0NqA9J2WmxDw1g7ayfvbGeQdasabaiHbWxnQzku8Mwpx4cHSRQdGeqaaMefsRpdGCea7bqciaavcasya8vJAMcfVP1ZfUqi7Q6aijaOsaqcdGtuoD0SkzMLjV6swnFPow6ANg8L3aqciaaLpjkKwV6WmhaRaat7wARDOAwLmZYKxLzuOjVjy0maYvaKeaujaiHbWjkNoA5TUOkkK6EE0on4lVbGeqaakFsuiTE1HzoawbaM2T0w7q1YBDrvui198OjVjy0maYvaKeaujaiHbWjkNoAwLmZYKxDjRMRviVjsD1on4lVbGeqaakFsuiTE1HzoawbaM2T0w7q1Y1gZsvB7ASwhYMM8MGrZaixbqUIoXTjeMJo66XZkSPl6nM50mBPrrvYipOZnTXsXSs0Pl94GceQdAbDBV8iFuOJ4E97fJUqyo6CWmYhaTekqN42QmKcH5OJoNIEIuIRUBoDqE0T98wltpJwWbD7PbF5nuz09KKPyqFIYPJ2nkw7C5BQfg5RoHcTtd(YBaijaiFnzYA3OyTZLVPwyKV6ek0K3emAgaRaaB1YyylfavAaOyncHoXTjeMJo66XZkSPl6fg5RoHc05M2yPywj60LECqbcri0c62td(YBOYOleMJoNXePs3SbDIBRYqkeMJo6Ck6jsjU6U50b5r32ZBTm9mAbh01JNvytx0tXePs3SbDIBtimhD0T9YJ8rHoI71Vxm6CtBSumReD6spoOaH4cAbDBV8iFuOJ4E97fJUqyo6Ckk2maQ8wg0jUTkdPqyo6OZPONiL4Q7MthKhDBpV1Y0ZOfCq3EAWxEdvgDpjzkg0J0W0D1tVH9mawbasiaKeaujayA3sBTdvtuOBtAYBcgndGCea77aGKaGPDlT1ounrHUnPjVjy0maYraumasabayKgMURE6nSNbWQaWEaKacaW8wxuZIczda5yvaihcGk9bWinmDx90BypdGknaSxJdbqciaaNqA9J2WmxDw1g7ayfvbG9IbqUIoXTjeMJo66XZkSPl6jrXMv53YGo30glfZkrNU0JdkqioeTGU90GV8gQm6cH5O7II2Ah(AjfDIBRYqkeMJo6Ck6jsjU6U50b5r32ZBTm9mAbh01JNvytx0ZII2Ah(AjfDIBtimhD0T9YJ8rHoI71Vxm6CtBSumReD6spoOaHSl0c62E5r(OqhX963lgDHWC05CPKlHvzmhDIBRYqkeMJo6Ck6jsjU6U50b5r32ZBTm9mAbh0TNg8L3qLr3tsMIbDcdGtuoD0KBizuRQ8LqPU2PbF5naKeaKVMmzn(irAtgKhT8ejsbWkaqcHoXTjeMJo66XZkSPl6PLsUewLXC05M2yPywj60LECqbcXbqlOB7Lh5JcDe3RFVy05SBQClH06NmQm6cH5OZTXSLyo66jTMrp1nvU6esRFYv1JoXTvzifcZrhDof9ePexD3C6G8OB75TwMEgTGd66XZkSPl6mJzlXC09KKPyqxjayKgMURE6nSNbWkaqoeajGaaKWa4eLthnYm5vdAtLxYm5zPx70GV8gaYvaKeaujaiHbWjkNoAPyIuPB2ODAWxEdajGaamTBPT2HQLIjsLUzJM8MGrZaihRcaJ0WwQgZy2smxlf5rDyMdGknamsdt3vp9g2ZaixbqsaqcdGtuoD0KBizuRQ8LqPU2PbF5naKeauEtWOzaSIQaWwTmg2sbqLgakwJqOBpn4lVHkJo30glfZkrNU0JoXTjeMJooOaH0hTGU90GV8gQm6cH5OZnnXOxgZrN42QmKcH5OJoNIEIuIRUBoDqE0T98wltpJwWbD94zf20fDgnXOxgZrN42ecZrhDBV8iFuOJ4E97fJo30glfZkrNU0JdkqOQJwq3EAWxEdvgDHWC05GzKpaAjuGoXTvzifcZrhDof9ePexD3C6G8OB75TwMEgTGd66XZkSPl6fg5RoHc0jUnHWC0r32lpYhf6iUx)EXOZnTXsXSs0Pl94Gd6v7jh1Lbvgheba]] )

    storeDefault( [[SimC Destruction: precombat]], 'actionLists', 20261204.3, [[dWJrhaGFKCqOQwiuYdbstuPixKc6JKuItQuAxkQlRAMKus3usTta)uPOAOkfL5tHKLssEkXuHkxNI2kfy0aX6iPO(TuJdQY3iPspJKsnDq7v8xs1GrQdt1IjXJLyYkSjLcBMugfjfCkskYPrmnsQQxduMnLUnk7gYWGIHRiltsSCu9CLCnsk02Oqz7avFNcXXuQoVK06PqQpdL6EKuL9rsfhIcvN9GlcGZEeHWaLIEtFb5MfiPrQzk6j(lntXHruD791dqfmvm2EfmQ)SAhrMEH4wIr7qsJcqfJPUrWVajnAfCbyp4Ia4ShrmzSgrrVLnfr1T3xpavWSJ3oMi19aWzpse8viwcSAKLjJ1iDcBkcOG8cy1n4NDemkru9vBYlFfCbgzlAqkoS5rqn6rKcNmbJyCkAOBpcoJnNWAc)6TM(YCIFMxQoFKRy)GIEdkA1afTXPOHU9i4m2CcRj8R3A6lVWjAKYNpYvSFqrBugffTIPM284Sgrk6tTroFE0gbrrRMIyiYvSFeSIu3ddCoGZEKadqLGlcGZEeXKXAef9wK25i3gr1T3xpavWSJ3oMi19aWzpse8viwcSAKLjJ1iDcs7CKBJakiVawDd(zhbJsevF1M8YxbxGr2IgKIdBEeuJEePWjtWiq3EeCgBoH1e(1Bn9L5e)mVuD(ixX(bf9gu0ohs08cC228HERPRzD2xZChbgfT6qrJjIHixX(rWksDpmW5ao7rcmaQDWfbWzpIyYynIIEls7CKBJO627RhGky2XBhtK6Ea4Shjc(kelbwnYYKXAKobPDoYTrafKxaRUb)SJGrjIQVAtE5RGlWiBrdsXHnpcQrpIu4KjyeOBpcoJnNWAc)6TM(YCIFMxQoFKRy)GIEdkAVajGF9JoJ8ffT6qrVhXqKRy)iyfPUhg4CaN9ibga1p4Ia4ShrmzSgrrVPUzyB68rev3EF9aubZoE7yIu3daN9irWxHyjWQrwMmwJ0hDZW205JiGcYlGv3GF2rWOer1xTjV8vWfyKTObP4WMhb1OhrkCYemc0ThbNXMtynHF9wtFzoXpZlvNpYvSFqrVbfTxGeWV(rNr(IIw9OO3PO3GI25qIMxGZ2Mp0BnDnRZ(AM7iWOOvpkAmrme5k2pcwrQ7HbohWzpsGbqngCraC2JOw4ewt4NIEZ1OOfVWjAKYJO627RhGky2XBhtK6Ea4Shjc(kelbwnc2CcRj8R3A6lVWjAKYJakiVawDd(zhbJsevF1M8YxbxGr2IgKIdBEeuJEePWjtWiq3EeCgBoH1e(1Bn9Lx4ens5Zh5k2pIyiYvSFeSIu3ddCoGZEKadGXcUiao7ruReTtrJZNIO627RhGky2XBhtK6Ea4Shjc(kelbwnILODDOpfbuqEbS6g8ZocgLiQ(Qn5LVcUaJSfnifh28iOg9isHtMGrGU9i48ztTro)dDlr76qFA(ixX(bf9gu0gNIwXutB(SP2iN)HULODDOpnBofXqKRy)iyfPUhg4CaN9ibga1n4Ia4ShzZAiPrruD791dqfm74TJjsDpaC2JebFfILaRgzQHKgfPUhg4CaN9iru9vBYlFfCbgzlAqkoS5rqn6rme5k2pcwrafKxaRUb)SJGrjWaGxWfbWzpcOG49IIgR2cJO627RhGky2XBhtK6Ea4Shjc(kelbwnsbeVx6kTfgPUhg4CaN9iru9vBYlFfCbgzlAqkoS5rqn6rme5k2pcwrafKxaRUb)SJGrjWaJSPR5MwyWkWea]] )

    storeDefault( [[SimC Demonology: default]], 'actionLists', 20261204.4, [[dy08VaqicvTjPOrrOCkcQvrOc6veQaMLeb2LeggOCmvPLjL6zsHMMeHUgiW2KiY3KiQXrv05iurRtIGQ5bcDpsj7dKCqsPwivKhsvyIGGUOePnsOsYhLiiJKqLYjPIAMeQqUjOANKQFsOc1qjubAPsjpvyQsuxLqLuBvkyVi)vQgSIdlAXuPhRQMmkxgAZGOptfgnHCAsEnvPztXTP0Ub(TkdxvCCcvILt0ZL00r11PQ2oP47GuJNqLQZtqwVebL5tG9R00lvMc90IuekRh7aHO9aN5Ciuj8DyiKPVHtbeIqM(go5efA)5QduPYK(lvMcNbm1p5NKcWbqkGFSgsPEArkOi(s1dNcOvgwxzF6s0MkGc4OZ8LjxDGDGOw7KFU6afvrj7GU7EgEbkUJFFo25klUtZDeBhxFiHSGH2dO(9Qqau6qOc)NDeiyhEAqaVOE(M()amFfVabPRbz7iqWoITJ43HNgeWlQNVP)paZxXlqq6Aq2on3j)CLgSJa0QW6oqTZ7ocVJab7aTYW6k7t)F(a(oquRDkXDeMcTDvgfxiku2hZvvhGc90Iu4S9XCv1bOWdr43l8tdAraNCPOfAWSIKEByVE(cJIsbPRbzKtua)y6PfPGIwy98LFSsLjoXj92uzkCgWu)KFskahaPa(XAiL6PfPGlsIy3QaueFP6Htb7oRd)uY6GRZWDGAhy7iqWokaKOeKMo46mChO2bgfA7QmkUquOjLQ01GuONwKIgsPkDnifEic)EHFAqlc4KlfTqdMvK0Bd71ZxyuOT0rLcqArT4IKi2TkqjqtA8rTy3zD4NswhCDgcfmbcuairjinDW1ziuWOa(X0tlsbxKeXUvbOOfwpF5hRuzItrPG01GmYjIt6nsLPWzat9t(jPaCaKc4hRHuQNwKcW1z4lfXxQE4uWKyYQ804fLDW1z4oqTdSDeiyhwk96WKsSdUod3bQDGTJab7WUZ6WpLSo46mChO2b2oceSJcajkbPPdUod3bQDGTJab7urPg1h7GRZWDGAhyuOTRYO4crHMuQsxdsHEArkAiLQ01Gu4Hi87f(PbTiGtUu0cnywrsVnSxpFHrH2shvkaPf1cCDg(wc0KgFulMetwLNgVOSdUodHcMabSu61HjLyhCDgcfmbcy3zD4NswhCDgcfmbcuairjinDW1ziuWeiOIsnQp2bxNHqbJc4htpTifGRZWxkAH1Zx(XkvM4uukiDniJCI4KEjsLPWzat9t(jPaCaKc4hRHuQNwKcW1zyBkIVu9WPqSD0Ksv6AWcUijIDRcStZDQOuJ6JDW1z4oqTdSDeEhbc2rSD0Ksv6AWcUijIDRcStZDGwzyDL9PdUod3bQDGTJW7iqWoITJMuQsxdwWfjrSBvGDAUdtIjRYtJxu2bxNH7a1oW2r4DeiyhX2PIsnQp2bxNH7a1oW2P5omjMSkpnErzhCDgUdu7aBhH3rGGDeBNkk1O(yhCDgUdu7aBNM7aTYW6k7thCDgUdu7aBhH3rGGDeBhMetwLNgVOSdUod3bQDGTtZDGwzyDL9PdUod3bQDGTJW7iqWoITZJe10D8zfVfIsaRFq2D4ByjyNM7OjLQ01GfGRZW3DeMcTDvgfxik0Ksv6Aqk0tlsrdPuLUgKcpeHFVWpnOfbCYLIwObZks6TH965lmk0w6OsbiTOwGRZW2LanPXh1smnPuLUgSGlsIy3QanROuJ6JDW1ziuWewGaX0Ksv6AWcUijIDRc0eALH1v2No46mekyclqGyAsPkDnybxKeXUvbAYKyYQ804fLDW1ziuWewGaXQOuJ6JDW1ziuWAYKyYQ804fLDW1ziuWewGaXQOuJ6JDW1ziuWAcTYW6k7thCDgcfmHfiqmMetwLNgVOSdUodHcwtOvgwxzF6GRZqOGjSabI9irnDhFwXBHOeW6hKDh(gwcAQjLQ01GfGRZWxHPa(X0tlsb46mSnfTW65l)yLktCkkfKUgKrorCshcOYu4mGP(j)Kuaoasb8J1qk1tlsbfXxQE4u8irnDhFwXBHOeW6hKDh(gwc2P5oITJy7aTYW6k7txI2ubuahDMVm5QdSde1ANg3P5oU(qczbdThq97vHaO0Hqf(p7i8oceSJy7aTYW6k7txI2ubuahDMVm5QdSde1ANsCNM7KFUsd2raAvyDhO2P9ocVJWuOTRYO4crHY(yUQ6auONwKcNTpMRQoafEic)EHFAqlc4KlfTqdMvK0Bd71ZxyuukiDniJCIc4htpTifu0cRNV8JvQmXjoPxsuzkCgWu)KFskahaPa(XAiL6PfPGI4lvpCkeBhg66djKfvrj7GgstAXIkp)E3bQDGTtZDKOnvG6oqCN8ZvhOOkkzh0D3ZWl(zL35klUJ4a7WLPg005klUJW70CN8ZvAWocqRcR7aXDGak02vzuCHOOkkzh0qAslsHEArkcrj7GgstArk8qe(9c)0GweWjxkAHgmRiP3g2RNVWOOuq6Aqg5efWpMEArkOOfwpF5hRuzItCsVKPYu4mGP(j)Kuaoasb8J1qk1tlsbfXxQE4ui2oIFhEAqaVWHuzpLe7hK9Q)JeT5xOceKUgKTtZDYpxPb7iaTkSUdu70EhH3P5oO4IV65bzfVn2UXssCsH2UkJIlefvFR9aDfasucsdf6PfPi8T2dSJZairjinu4Hi87f(PbTiGtUu0cnywrsVnSxpFHrrPG01GmYjkGFm90IuqrlSE(YpwPYeN4KUNuzkCgWu)KFskahaPa(XAiL6PfPGI4lvpCke)o80GaEHdPYEkj2pi7v)hjAZVqfiiDniBNM7KFUsd2raAvyDhiQ1oT3P5oO4IV65bzfVn2UXssCsH2UkJIlefvFR9aD2Dwh(PKrHEArkcFR9a7aH3zD4NsgfEic)EHFAqlc4KlfTqdMvK0Bd71ZxyuukiDniJCIc4htpTifu0cRNV8JvQmXjoPloPYu4mGP(j)Kuaoasb8J1qk1tlsbfXxQE4ui2oITJ43HNgeWlQ(w7b6Su61HjLybcsxdY2rGGD4Pbb8INdAu25s1tbcsxdY2r4DAUJy7KFUsd2raAvyDhiUtJ7iqWoIFhEAqaVqzFmxvDGceKUgKTJW7i8on3r87i2o1Z30RIsjBhT2bc2P5oU(qczbdThq97)0yuahf(p7imfA7QmkUqu8tJPZKyYQ804fLvk0tlsHhPXSdekXKv5PXlkRu4Hi87f(PbTiGtUu0cnywrsVnSxpFHrrPG01GmYjkGFm90IuqrlSE(YpwPYeN4K(lmQmfodyQFYpjfGdGu4HqFdwoLoqELCII4lvpCkeBhXVdpniGxikbS(bzNDNTabPRbz70ChEkDG8cUYID(1zkChO2H5ltU6a70ChX2r87WvFVkGJDeiyhjAtfOUde3H5ltU6a7ioChyfnUJW7i8on3r87i2oAsPkDnyb46m8Dhbc25rIA6o(SI3crjG1pi7o8nSeSJWuOTRYO4crb7olf6PfPacVZsb8JPNwKck8qe(9c)0GweWjxkAHgmRiP3g2RNVWOOuq6Aqg5efAlDuP4l03GDEkDG8QwVua)ynKs90IuqrlSE(YpwPYeN4K(7lvMcNbm1p5NKcWbqkGFSgsPEArkOi(s1dNcX25lkLoW6oATt7DAUt98n9QOuY2bI7ab7i8on3j)CLgSJa0QW6oqChiyNM7i(D0Ksv6AWcW1z4lfA7QmkUquufLSdAinPfPqpTifHOKDqdPjTifEic)EHFAqlc4KlfTqdMvK0Bd71ZxyuukiDniJCIc4htpTifu0cRNV8JvQmXjoP)2MktHZaM6N8tsb4aifWpwdPupTifuOTRYO4crHdPYEkj2Heno8tjJc90Iuucjv2tjXDexHgh(PKrHhIWVx4Ng0Iao5srl0Gzfj92WE98fgfLcsxdYiNOOfwpF5hRuzItb8JPNwKcIt6VnsLPWzat9t(jPaCaKc4hRHuQNwKckIVu9WPq87Wtdc4foKk7PKy)GSx9FKOn)cvGG01GSDAUt(5knyhbOvH1DGOw70ENM7i2o8u6a5fCLf78RZu4oqTZRNW2rGGD4P0bYleHPHlQ45Z3bIATtBy7iqWo8u6a5fCLf78RZu4oqCNgHTJWuOTRYO4crr13ApqNDN1HFkzuONwKIW3ApWoq4Dwh(PKrHhIWVx4Ng0Iao5srl0Gzfj92WE98fgfLcsxdYiNOa(X0tlsbfTW65l)yLktCIt6VLivMcNbm1p5NKcWbqkGFSgsPEArkOi(s1dNcXVdpniGx4qQSNsI9dYE1)rI28lubcsxdY2P5o5NR0GDeGwfw3bQDAtH2UkJIlefvFR9aDfasucsdf6PfPi8T2dSJZairjinu4Hi87f(PbTiGtUu0cnywrsVnSxpFHrrPG01GmYjkGFm90IuqrlSE(YpwPYeN4K(leqLPWzat9t(jPaCaKc4hRHuQNwKckIVu9WPGNgeWlCiv2tjX(bzV6)irB(fQabPRbz70CN8ZvAWocqRcR7O1oV70ChuCXx98GSI3gB3yjlo3P5oIFN)Dg2bnOOQaStIQE9rXXU6ZkKOnvG6oqTdmk02vzuCHOO6BThOZUZ6WpLmk0tlsr4BThyhi8oRd)uYOWdr43l8tdAraNCPOfAWSIKEByVE(cJIsbPRbzKtua)y6PfPGIwy98LFSsLjoXj93sIktHZaM6N8tsb4aifWpwdPupTifueFP6HtbpniGx4qQSNsI9dYE1)rI28lubcsxdY2P5o5NR0GDeGwfw3bQDE3P5oO4IV65bzfVn2UXswCUtZDe)o)7mSdAqrvbyNev96JIJD1NvirBQa1DGAhyuOTRYO4crr13ApqxbGeLG0qHEArkcFR9a74masucsdfEic)EHFAqlc4KlfTqdMvK0Bd71ZxyuukiDniJCIc4htpTifu0cRNV8JvQmXjoP)wYuzkCgWu)KFskahaPa(XAiL6PfPGI4lvpCkC9HeYIQOKDqluxbQpkzYvhOW)zNM7upFtVkkLSDG4oqWon3r878irnDhFwXBb7o7on3r87OjLQ01GfGRZW2uOTRYO4crrvuYoO7UNHtHEArkcrj7GEhNodNcpeHFVWpnOfbCYLIwObZks6TH965lmkkfKUgKrorb8JPNwKckAH1Zx(XkvM4eN0F9KktHZaM6N8tsb4aifWpwdPupTifueFP6HtXJe10D8zfVfIsaRFq2D4Byjyhbc25rIA6o(SI3IFAmDMetwLNgVOSUJab7Wtdc4fph0OSZLQNceKUgKrH2UkJIlefvFR9aDwk96WKsKc90Iue(w7b2bctPxhMuIu4Hi87f(PbTiGtUu0cnywrsVnSxpFHrrPG01GmYjkGFm90IuqrlSE(YpwPYeN4K(R4KktHZaM6N8tsb4aifWpwdPupTifueFP6HtX)od7Ggu8tJPZKyYQ804fL1cjAtfOUdu7ab70CN65B6vrPKTde3Prk02vzuCHOO6BThOZsPxhMuIuONwKIW3ApWoqyk96WKsKcpeHFVWpnOfbCYLIwObZks6TH965lmkkfKUgKrorb8JPNwKckAH1Zx(XkvM4eN0BdJktHZaM6N8tsb4aifWpwdPupTifueFP6HtX)od7Ggu8tJPZKyYQ804fL1cjAtfOUde1AN8ZvhOO6BThOZsPxhMuIf)SY7CLf3P5oITt98n9QOuY2bkT2PXDeiyN65B6vrPKTduATZ7on3X1hsilyO9aQF)NgJc4OW)zhHPqBxLrXfIIQV1EGolLEDysjsHEArkcFR9a7aHP0Rdtkrk8qe(9c)0GweWjxkAHgmRiP3g2RNVWOOuq6Aqg5efWpMEArkOOfwpF5hRuzItCsV9lvMcNbm1p5NKcWbqkGFSgsPEArkOi(s1dNcEAqaVO6BThOZsPxhMuIfiiDniBNM7i2o5NR0GDeGwfw3bI704oceSJ43HNgeWlu2hZvvhOabPRbz7i8on3rSD(3zyh0GIQV1EGolLEDysjwirBQa1DGAN27iqWopsut3XNv8wu9T2d0zP0RdtkXDeiyN)Dg2bnOO6BThOZsPxhMuIfs0MkqDhiQ1o5NRoqXpnMotIjRYtJxuwl(zL35klUtZDQNVPxfLs2oqP1onUJab78VZWoObfvFR9aDwk96WKsSqI2ubQ7arT2j)C1bk(PX0zsmzvEA8IYAXpR8oxzXDAUt98n9QOuY2bkT25DNM746djKfm0Ea1V)tJrbCu4)SJWuOTRYO4crXpnMotIjRYtJxuwPqpTifEKgZoqOetwLNgVOSsHhIWVx4Ng0Iao5srl0Gzfj92WE98fgfLcsxdYiNOa(X0tlsbfTW65l)yLktCIt6TBtLPWzat9t(jPaCaKc4hRHuQNwKckIVu9WPOE(MEvukz7aLw7uI70ChX2rSDeBhXVJy7OjLQ01GfGRZW3DeiyNhjQP74ZkEleLaw)GS7W3WsWocVtZDeBNhK3)NpGVduATZBJ70ChXVdpniGxufLSdAH6kq9rjtU6afiiDniBhbc25b59)5d47aLw7us70ChEAqaVOkkzh0c1vG6JsMC1bkqq6Aq2ocVJW7iqWoIFhnPuLUgSaCDg2Ehbc2PE(MEvukz7O1oqWocVtZD4Pbb8INdAu25s1tbcsxdY2ryk02vzuCHOqucy9dYUdFdlbuONwKcXTeW2rCmK7uc5ByjGcpeHFVWpnOfbCYLIwObZks6TH965lmkkfKUgKrorb8JPNwKckAH1Zx(XkvM4eN0B3ivMcNbm1p5NKcWbqkGFSgsPEArkOi(s1dNcX2PE(MEvukz7aLw704on35rIA6o(SI3IFAmDMetwLNgVOSUtZDe)oPKRGm)8cUO04vHMApRFeWsWhlKjW7oqTdSDeEhbc2PE(MEvukz7aLw7ab7iqWoITt98n9QOuY2bkT2Pe3P5o)7mSdAqr13ApqNLsVomPelKOnvG6oqTt7DeMcTDvgfxikeLaw)GS7W3Wsaf6PfPqClbSDehd5oLq(gwcOWdr43l8tdAraNCPOfAWSIKEByVE(cJIsbPRbzKtua)y6PfPGIwy98LFSsLjoXj92LivMcNbm1p5NKcWbqkGFSgsPEArkOi(s1dNcX2rSDeBhEAqaV45GgLDUu9uGG01GSDAUJy7i(D4Pbb8cL9XCv1bkqq6Aq2oceSt(5knyhbOvH1DGOw78UJW7i8oceSJ43HNgeWlu2hZvvhOabPRbz7iqWoITdpniGxOSpMRQoqbcsxdY2P5oIFhEAqaVOE(M()amFfVabPRbz70CN8ZvAWocqRcR7arT2PXDeEhH3P5oITd0kdRRSpDW1z4oqTtJ7iqWopsut3XNv8wikbS(bz3HVHLGDeEhH3rGGDeBNhjQP74ZkEleLaw)GS7W3WsWon3bALH1v2No46mChT2b2on3bALH1v2NUeTPcOao6mFzYvhyhiQ1oW2r4DeiyhX25rIA6o(SI3cL9XCv1b2P5oqRmSUY(0bxNH7a1oW2ryk02vzuCHOGH2dO(D0(CqJslc4uONwKcieThq93Pu7ZbnkTiGtHhIWVx4Ng0Iao5srl0Gzfj92WE98fgfLcsxdYiNOa(X0tlsbfTW65l)yLktCIt6THaQmfodyQFYpjfGdGua)ynKs90Iuqr8LQhofAsPkDnyb46m8Dhbc25rIA6o(SI3crjG1pi7o8nSeqH2UkJIlefm0Ea1VJ2NdAuAraNc90IuaHO9aQ)oLAFoOrPfbCk8qe(9c)0GweWjxkAHgmRiP3g2RNVWOOuq6Aqg5efWpMEArkOOfwpF5hRuzItCsVDjrLPWzat9t(jPaCaKc4hRHuQNwKck02vzuCHOWVIDfhTvk0tlsH46kUJZC0wPWdr43l8tdAraNCPOfAWSIKEByVE(cJIsbPRbzKtu0cRNV8JvQmXPa(X0tlsbXj92LmvMcNbm1p5NKcWbqkGFSgsPEArkOqBxLrXfIcxuwrPxfWbf6PfPWjuwrPxfWbfEic)EHFAqlc4KlfTqdMvK0Bd71ZxyuukiDniJCIIwy98LFSsLjofWpMEArkioP32tQmfodyQFYpjfGdGua)ynKs90IuqH2UkJIlefUM7yDi9LcrHEArkCYChBhXv(sHOWdr43l8tdAraNCPOfAWSIKEByVE(cJIsbPRbzKtu0cRNV8JvQmXPa(X0tlsbXj92ItQmfodyQFYpjfGdGua)ynKs90Iuqr8LQhofIFhxFiHSOE(MUOuQbR8c)hk02vzuCHOOE(MUOuQbRCk0tlsrC(MDe3sPgSYPWdr43l8tdAraNCPOfAWSIKEByVE(cJIsbPRbzKtua)y6PfPGIwy98LFSsLjoXj9gHrLPWzat9t(jPaCaKc4hRHuQNwKIh5zoGdK1FoOrjfXxQE4u46djKf1Z30fLsnyLx4)SJab7WtPdKxWvwSZVotH7arT2PKHTJab7WLkGxKx8iVFrceQW)HcTDvgfxikEoU6auONwKcXbpU6au4Hi87f(PbTiGtUu0cnywrsVnSxpFHrH2shvkaPf16rEMd4az9NdAusb8JPNwKIh5zoGdK1FoOrjfTW65l)yLktCkkfKUgKrorCsVXxQmfodyQFYpjfGdGua)ynKs90Iuqr8LQhofFrP0bw3rRDAVtZDYpxPb7iaTkSUde3bcOqBxLrXfIIQOKDqdPjTif6PfPieLSdAinPfPWdr43l8tdAraNCPOfAWSIKEByVE(cJIsbPRbzKtua)y6PfPGIwy98LFSsLjoXj9gBtLPWzat9t(jPaCaKc4hRHuQNwKckIVu9WPqSDysmzvEA8IYUeTPcOao6mFzYvhyhO2bf3XVph7CLf3rGGD4Pbb8cL9XCv1bkqq6Aq2on3j)CLgSJa0QW6oqP1onUJW70ChX2bALH1v2N()8b8DGANg3P5omjMSkpnErz)F(a(oquRDAVJab7aTYW6k7t)F(a(oqTdeSJW70ChOvgwxzF6s0MkGc4OZ8LjxDGDGAhuCh)(CSZvwKcTDvgfxik4IsJxfAQ9)bQ(2hU6auONwKIYIsJxfAQ74XbQ(2hU6au4Hi87f(PbTiGtUu0cnywrsVnSxpFHrrPG01GmYjkGFm90IuqrlSE(YpwPYeN4KEJnsLPWzat9t(jPaCaKc4hRHuQNwKckIVu9WPWMGS45Z3bIATZleSJab7i2o2eKfpF(oquRDkjiyNM7i2oITZ)od7Ggu8tJPZKyYQ804fL1cjAtfOUde1AhyfLmeStZDQNVPxfLs2oqP1oT3r4DeiyhX2rSD(3zyh0GIFAmDMetwLNgVOSwirBQa1DG4oo(SDehUt7DeENM7i2o)7mSdAqr13ApqNDN1HFkzfs0MkqDhiQ1oWkkziyhbc25FNHDqdkCiv2tjXoKOXHFkzfs0MkqDhiQ1oWkkziyhH3P5o1Z30RIsjBhO0ANg3r4DeEhHPqBxLrXfIcJcsSZZhk0tlsH4ifK4oLZhk8qe(9c)0GweWjxkAHgmRiP3g2RNVWOOuq6Aqg5efWpMEArkOOfwpF5hRuzItCsVXsKktHZaM6N8tsb4aifWpwdPupTifueFP6Htr(5knyhbOvH1DGsRDAKcTDvgfxikyO9aqltUik0tlsbeI2daTm5IOWdr43l8tdAraNCPOfAWSIKEByVE(cJcTLoQu8fLkGwVLafGJsP)dxRxkGFm90IuqrlSE(YpwPYeNIsbPRbzKteN0BecOYu4mGP(j)Kuaoasb8tJc4G0FPa(XAiL6PfPGI4lvpCkSNgfWbfA7QmkUquWq7bGwMCruONwKcieThaAzYfrHhIWVx4Ng0Iao5efTqdMvK0Bd71ZxyuukiDniJCIIwy98LFSsLjofAlDuPWEAuahA9wc(IsfqR3sGcWrP0)HR1lfWpMEArkioP3yjrLPWzat9t(jPaCaKc4hRHuQNwKck02vzuCHOGH2d4Egof6PfPacr7bCpdNcpeHFVWpnOfbCYLIwObZks6TH965lmkkfKUgKrorrlSE(YpwPYeNc4htpTifeN0BSKPYu4mGP(j)Kuaoasb8J1qk1tlsbfXxQE4u46djKfvrj7GwOUcuFuYKRoqH)dfA7QmkUquufLSd6U7z4uONwKIquYoO3XPZWPWdr43l8tdAraNCPOfAWSIKEByVE(cJIsbPRbzKtua)y6PfPGIwy98LFSsLjoXj9g9KktHZaM6N8tsb4aifWpwdPupTifueFP6Htrk5kiZpVGlknEvOP2Z6hbSe8Xczc8Udu7aBNM7Wtdc4fph0OSZLQNceKUgKTtZDe)o80GaEbdThW9m8ceKUgKTtZD4Pbb8IQOKDqluxbQpkzYvhOabPRbzuOTRYO4crbdThq97O95GgLweWPqpTifqiApG6VtP2NdAuAraNcpeHFVWpnOfbCYLIwObZks6TH965lmkkfKUgKrorb8JPNwKckAH1Zx(XkvM4eN0BuCsLPWzat9t(jPaCaKc4hRHuQNwKck02vzuCHOOkkzh0D3ZWPqpTifHOKDqVJtNHtHhIWVx4Ng0Iao5srl0Gzfj92WE98fgfLcsxdYiNOOfwpF5hRuzItb8JPNwKcIt6LimQmfodyQFYpjfGdGua)ynKs90IuqH2UkJIlefgfKyNNpuONwKcXrkiXDkNpu4Hi87f(PbTiGtUu0cnywrsVnSxpFHrrPG01GmYjkAH1Zx(XkvM4ua)y6PfPG4eNIwObZks6TH1UKEBdRelkrkIh8RsJQewYvhG0BxsLeXjca]] )

    storeDefault( [[SimC Demonology: precombat]], 'actionLists', 20261204.3, [[dOJ0gaGFcDqeyHaQhIGMia6IGQ2iIu6Ka0ZqQOBsP2PIUSQHIifZhPsTuKYtrnveAya1wjfgnqADis42qghIy7aX2qQQPd1Ef)vQmycoSKfJKhRWKLYMaGndkJcrsDkePQttYZb51aYSPyxiQDR0VPA4KslJu1YjAAiv4AisLRtjFdrI(oPOJjvDEsL1JijFgu5EivX(qQshcPso9Hyyw7hQYOivfw5BM6Pp9dt7Mxqpt9G1t)E9GPdY0z4zHEywHiuuaGh5RBC40rkef0k)WrufomapSYYGdWHjyGv(cfIz2hIHje0paY2b5OV4qf22BZc9WHPDi3soouigC4zHEy2cH8vuG0EdCwLSfg(TOmVfGdtaLYOW6cdzHq(2b7g4SkzlmTBEb9m1dUNKEWH5HuPfhMUefWL5lMmCsfYvY35W6GS0kpQg6i)TOmVjkaarbsTOaDjkGlZxmz4KkKRKVZH1bvdPcMACYFlkZBIc0nDlkqzbdg52r(QgDADnVKCZ1Cffi9HbCBQrHDz413h22BAuYzHE4GZuFigMqq)aiBhKJ(IdvyBVnl0dhM2HCl54qHyWHNf6HzleYxrbaxyxULjm8BrzElahMakLrH1fgYcH8TtTWUCltyA38c6zQhCpj9GdZdPslomUmFXKHtQqUs(ohwhKLw5r1qh5VfL5nrbaikusScwnWKnUS15W6Gzk0HilRfirb6vuaCya3MAuyxgE99HT9MgLCwOho4mPZqmmHG(bq2oih9fhQW2EBwOhomTd5wYXHcXGdpl0dZwiKVIcaUWUClty43IY8waombukJcRlmKfc5BNAHD5wMW0U5f0Zup4Es6bhMhsLwCyCz(IjdNuHCL8DoSoilTYJQHoYFlkZBIcaquOgyfiV77rQdjkqVIc9HbCBQrHDz413h22BAuYzHE4GZKocXWec6haz7GC0xCOcB7TzHE4W0oKBjhhkedo8SqpmBHq(kkaq3rWzvYwy43IY8waombukJcRlmKfc5BxZDeCwLSfM2nVGEM6b3tsp4W8qQ0IdJlZxmz4KkKRKVZH1bzPvEun0r(BrzEtuaaIc1aRa5DFpsDirb6ruOxuaaIcLeRGvdmzJlBDoSoyMcDiYYAbsuGEefahgWTPgf2LHxFFyBVPrjNf6HdotsxigMqq)aiBhKJ(IdvyBVnl0dhM2HCl54qHyWHNf6Hjnow5By43IY8waombukJcRlSwhR8nmTBEb9m1dUNKEWHbCBQrHDz413h22BAuYzHE4GZK(Hyycb9dGSDqo6louHT92SqpCyAhYTKJdfIbhEwOhgGh5RAikapsRR5LOV4WWVfL5TaCycOugfwx42r(QgDhP118s0xCyA38c6zQhCpj9Gdd42uJc7YWRVpST30OKZc9WbNjPmedtiOFaKTdYrFXHkST3Mf6Hdt7qULCCOqm4WZc9Wa8iFPCdom8BrzElahMakLrH1fUDKVuUbhM2nVGEM6b3tsp4WaUn1OWUm867dB7nnk5SqpCWzssigMqq)aiBhKJ(IdvyBVnl0dhM2HCl54qHyWHNf6HzqRMRPOaWUbhg(TOmVfGdtaLYOW6cdbA1Cn7OCdomTBEb9m1dUNKEWHbCBQrHDz413h22BAuYzHE4Gdo4ea]] )



end
