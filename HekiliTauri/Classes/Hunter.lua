-- Hunter.lua
-- January 2017

local addon, ns = ...
local Hekili = _G[ addon ]

local class = ns.class
local state = ns.state

local addAbility = ns.addAbility
local addAura = ns.addAura
local addCastExclusion = ns.addCastExclusion
local addGearSet = ns.addGearSet
local addGlyph = ns.addGlyph
local addHandler = ns.addHandler
local addHook = ns.addHook
local addCooldownMetaFunction = ns.addCooldownMetaFunction
local addMetaFunction = ns.addMetaFunction
local addResource = ns.addResource
local addSetting = ns.addSetting
local addStance = ns.addStance
local addTalent =  ns.addTalent
local addToggle = ns.addToggle
local addTrait = ns.addTrait
local modifyAbility = ns.modifyAbility
local modifyAura = ns.modifyAura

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

local retireDefaults = ns.retireDefaults
local storeDefault = ns.storeDefault


local PTR = ns.PTR


if select( 2, UnitClass( 'player' ) ) == 'HUNTER' then

    local function HunterInit()
        setClass( 'HUNTER' )
        addResource( 'focus', SPELL_POWER_FOCUS )

        setRegenModel( {
            volley = {
                resource = 'focus',

                aura = 'volley',

                last = function ()
                    local swing = state.swings.mainhand
                    local t = state.query_time

                    return swing + ( floor( ( t - swing ) / state.swings.mainhand_speed ) * state.swings.mainhand_speed )
                end,

                interval = 'mainhand_speed',

                value = -3
            },

            spitting_cobra = {
                resource = 'focus',

                spec = 'survival',
                talent = 'spitting_cobra',
                aura = 'spitting_cobra',

                last = function ()
                    local app = state.buff.spitting_cobra.applied
                    local t = state.query_time

                    return app + floor( t - app )
                end,

                stop = function( x )
                    return x < 3
                end,

                interval = 1,
                value = 3,
            },


            -- Dire Beast uses the same spell ID for multiple applications.
            -- We're going to need to feign auras on successful Dire Beast casts, but it can wait.

            aspect_of_the_wild = {
                resource = 'focus',

                spec = 'beast_mastery',
                aura = 'aspect_of_the_wild', -- HekiliTauri 0.3.2: typo 'spect_of_the_wild' meant AotW focus was never forecast

                last = function ()
                    local app = state.buff.aspect_of_the_wild.applied
                    local t = state.query_time

                    return app + floor( t - app )
                end,

                interval = 1,
                value = 10,
            },

            -- HekiliTauri 0.3.2: Dire Beast focus (spell 120694, 3 focus per 2 s, +3 with Dire Stable). Every beast has its own
            -- buff with the same ID, so up to three are tracked as dire_beast_1..3 (sorted by expiration).
            dire_beast_1 = {
                resource = 'focus',

                spec = 'beast_mastery',
                aura = 'dire_beast_1',

                last = function ()
                    local app = state.buff.dire_beast_1.applied
                    local t = state.query_time

                    return app + floor( ( t - app ) / 2 ) * 2
                end,

                interval = 2,
                value = function () return state.talent.dire_stable.enabled and 6 or 3 end,
            },

            -- HekiliTauri 0.3.2: Dire Beast focus (spell 120694, 3 focus per 2 s, +3 with Dire Stable). Every beast has its own
            -- buff with the same ID, so up to three are tracked as dire_beast_1..3 (sorted by expiration).
            dire_beast_2 = {
                resource = 'focus',

                spec = 'beast_mastery',
                aura = 'dire_beast_2',

                last = function ()
                    local app = state.buff.dire_beast_2.applied
                    local t = state.query_time

                    return app + floor( ( t - app ) / 2 ) * 2
                end,

                interval = 2,
                value = function () return state.talent.dire_stable.enabled and 6 or 3 end,
            },

            -- HekiliTauri 0.3.2: Dire Beast focus (spell 120694, 3 focus per 2 s, +3 with Dire Stable). Every beast has its own
            -- buff with the same ID, so up to three are tracked as dire_beast_1..3 (sorted by expiration).
            dire_beast_3 = {
                resource = 'focus',

                spec = 'beast_mastery',
                aura = 'dire_beast_3',

                last = function ()
                    local app = state.buff.dire_beast_3.applied
                    local t = state.query_time

                    return app + floor( ( t - app ) / 2 ) * 2
                end,

                interval = 2,
                value = function () return state.talent.dire_stable.enabled and 6 or 3 end,
            },

            dire_frenzy_1 = {
                resource = 'focus',

                spec = 'beast_mastery',
                talent = 'dire_frenzy',
                aura = 'dire_frenzy_1', 

                last = function ()
                    local app = state.buff.dire_frenzy_1.applied
                    local t = state.query_time

                    return app + floor( ( t - app ) / 2 ) * 2 -- HekiliTauri 0.3.2: ticks every 2 s
                end,

                interval = 2,
                value = function () return state.talent.dire_stable.enabled and 9 or 6 end,
            },

            dire_frenzy_2 = {
                resource = 'focus',

                spec = 'beast_mastery',
                talent = 'dire_frenzy',
                aura = 'dire_frenzy_2',

                last = function ()
                    local app = state.buff.dire_frenzy_2.applied
                    local t = state.query_time

                    return app + floor( ( t - app ) / 2 ) * 2 -- HekiliTauri 0.3.2: ticks every 2 s
                end,

                interval = 2,
                value = function () return state.talent.dire_stable.enabled and 9 or 6 end,
            },

            dire_frenzy_3 = {
                resource = 'focus',

                spec = 'beast_mastery',
                talent = 'dire_frenzy',
                aura = 'dire_frenzy_3',

                last = function ()
                    local app = state.buff.dire_frenzy_3.applied
                    local t = state.query_time

                    return app + floor( ( t - app ) / 2 ) * 2 -- HekiliTauri 0.3.2: ticks every 2 s
                end,

                interval = 2,
                value = function () return state.talent.dire_stable.enabled and 9 or 6 end,
            },
            
            dire_frenzy_4 = {
                resource = 'focus',

                spec = 'beast_mastery',
                talent = 'dire_frenzy',
                aura = 'dire_frenzy_4',

                last = function ()
                    local app = state.buff.dire_frenzy_4.applied
                    local t = state.query_time

                    return app + floor( ( t - app ) / 2 ) * 2 -- HekiliTauri 0.3.2: ticks every 2 s
                end,

                interval = 2,
                value = function () return state.talent.dire_stable.enabled and 9 or 6 end,
            },
            
            dire_frenzy_5 = {
                resource = 'focus',

                spec = 'beast_mastery',
                talent = 'dire_frenzy',
                aura = 'dire_frenzy_5',

                last = function ()
                    local app = state.buff.dire_frenzy_5.applied
                    local t = state.query_time

                    return app + floor( ( t - app ) / 2 ) * 2 -- HekiliTauri 0.3.2: ticks every 2 s
                end,

                interval = 2,
                value = function () return state.talent.dire_stable.enabled and 9 or 6 end,
            },
            
        } )


        addTalent( 'a_murder_of_crows', 206505 ) -- MM, 131894
        addTalent( 'animal_instincts', 204315 )
        addTalent( 'aspect_of_the_beast', 191384 )
        addTalent( "barrage", 120360 ) -- 22002
        addTalent( 'bestial_fury', 194306 )
        addTalent( 'big_game_hunter', 204308 )
        addTalent( "binding_shot", 109248 ) -- 22284
        addTalent( "black_arrow", 194599 ) -- 22497
        addTalent( 'blink_strikes', 130392 )
        addTalent( 'butchery', 212436 )
        addTalent( 'caltrops', 194277 )
        addTalent( 'camouflage', 199483 )
        addTalent( "careful_aim", 53238 ) -- 22289
        addTalent( 'chimaera_shot', 53209 )
        addTalent( 'dire_frenzy', 217200 )
        addTalent( 'dire_stable', 193532 )
        addTalent( 'disengage', 781 )
        addTalent( 'dragonsfire_grenade', 2194855 )
        addTalent( 'expert_trapper', 199543 )
        addTalent( "explosive_shot", 212431 ) -- 22267
        addTalent( "farstrider", 199523 ) -- 19348
        addTalent( 'guerrilla_tactics', 236698 )
        addTalent( 'intimidation', 19577 )
        addTalent( 'killer_cobra', 199532 )
        addTalent( "lock_and_load", 194595 ) -- 22495
        addTalent( "lone_wolf", 155228 ) -- 22279
        addTalent( 'mortal_wounds', 201075 )
        addTalent( 'one_with_the_pack', 199528 )
        addTalent( "patient_sniper", 234588 ) -- 21998
        addTalent( "piercing_shot", 198670 ) -- 22308
        addTalent( 'posthaste', 109215 )
        addTalent( 'rangers_net', 200108 )
        addTalent( "sentinel", 206817 ) -- 22286
        addTalent( 'serpent_sting', 87935 )
        addTalent( "sidewinders", 214579 ) -- 22274
        addTalent( 'snake_hunter', 201078 )
        addTalent( 'spitting_cobra', 194407 )
        addTalent( 'stampede', 201430 )
        addTalent( "steady_focus", 193533 ) -- 22501
        addTalent( 'steel_trap', 162488 )
        addTalent( 'sticky_bomb', 191241 )
        addTalent( 'stomp', 199530 )
        addTalent( 'throwing_axes', 200163 )
        addTalent( 'trailblazer', 199921 )
        addTalent( "trick_shot", 199522 ) -- 22288
        addTalent( "true_aim", 199527 ) -- 22498
        addTalent( "volley", 194386 ) -- 22287
        addTalent( 'way_of_the_cobra', 194397 )
        addTalent( 'way_of_the_moknathal', 201082 )
        addTalent( "wyvern_sting", 19386 ) -- 22276

        addTrait( "acuity_of_the_unseen_path", 241114 )
        addTrait( "aspect_of_the_skylord", 203755 )
        addTrait( "bird_of_prey", 224764 )
        addTrait( "bullseye", 204089 )
        addTrait( "call_of_the_hunter", 191048 )
        addTrait( "called_shot", 190467 )
        addTrait( "concordance_of_the_legionfall", 239042 )
        addTrait( "critical_focus", 191328 )
        addTrait( "cyclonic_burst", 238124 )
        addTrait( "deadly_aim", 190449 )
        addTrait( "eagles_bite", 203757 )
        addTrait( "echoes_of_ohnara", 238125 )
        addTrait( "embrace_of_the_aspects", 225092 )
        addTrait( "explosive_force", 203670 )
        addTrait( "feet_of_wind", 238088 )
        addTrait( "ferocity_of_the_unseen_path", 241115 )
        addTrait( "fluffy_go", 203669 )
        addTrait( "fury_of_the_eagle", 203415 )
        addTrait( "gust_of_wind", 190567 )
        addTrait( "healing_shell", 190503 )
        addTrait( "hellcarver", 203673 )
        addTrait( "hunters_bounty", 203749 )
        addTrait( "hunters_guile", 203752 )
        addTrait( "iron_talons", 221773 )
        addTrait( "jaws_of_the_mongoose", 238053 )
        addTrait( "lacerating_talons", 203578 )
        addTrait( "legacy_of_the_windrunners", 190852 )
        addTrait( "mark_of_the_windrunner", 204219 )
        addTrait( "marked_for_death", 190529 )
        addTrait( "my_beloved_monster", 203577 )
        addTrait( "precision", 190520 )
        addTrait( "quick_shot", 190462 )
        addTrait( "rapid_killing", 191339 )
        addTrait( "raptors_cry", 203638 )
        addTrait( "sharpened_fang", 203566 )
        addTrait( "slithering_serpents", 238051 ) -- BM trait
        addTrait( "wilderness_expert", 197038 ) -- HekiliTauri 0.3.2: +1 s Aspect of the Wild per rank
        addTrait( "survival_of_the_fittest", 190514 )
        addTrait( "talon_bond", 238089 )
        addTrait( "talon_strike", 203563 )
        addTrait( "terms_of_engagement", 203754 )
        addTrait( "unerring_arrows", 238052 )
        addTrait( "voice_of_the_wild_gods", 214916 )
        addTrait( "wind_arrows", 214826 )
        addTrait( "windburst", 204147 )
        addTrait( "windflight_arrows", 214915 )
        addTrait( "windrunners_guidance", 190457 )

        -- Buffs/Debuffs
        addAura( 'a_murder_of_crows', 206505, 'duration', 15 )
            modifyAura( 'a_murder_of_crows', 'id', function( x )
                if not spec.survival then return 131894 end -- Murder of Crows is the same for BM and MM
                return x
            end )
            class.auras[ 131894 ] = class.auras[ 206505 ]

        -- Auras: SV + Generic Hunter
        addAura( 'aspect_of_the_cheetah', 186258, 'duration', 12 )
        addAura( 'aspect_of_the_cheetah_sprint', 186257, 'duration', 3 )
        addAura( 'aspect_of_the_eagle', 186289, 'duration', 10 )
        addAura( 'aspect_of_the_turtle', 186265, 'duration', 8 )
        addAura( 'butchers_bone_apron', 236446, 'duration', 30, 'max_stack', 10 )
        addAura( 'caltrops', 194279, 'duration', 6 )
        addAura( 'camouflage', 199483, 'duration', 60 )
        addAura( 'cyclonic_burst', 242712, 'duration', 5 )
        addAura( 'dragonsfire_grenade', 194858, 'duration', 8 )
        addAura( 'explosive_trap', 13812, 'duration', 10 )
        addAura( "exposed_flank", 252094, "duration", 20 )
            class.auras.t21_exposed_flank = class.auras.exposed_flank
            class.auras.t21_2p_exposed_flank = class.auras.exposed_flank -- HekiliTauri: SimC-Name
        addAura( 'feign_death', 5384, 'duration', 360 )
        addAura( 'freezing_trap', 3355, 'duration', 60 )
        addAura( 'harpoon', 190927, 'duration', 3 )
        addAura( 'helbrine_rope_of_the_mist_marauder', 213154, 'duration', 10 )
        addAura( "in_for_the_kill", 252095, "duration", 15, "max_stack", 6 )
        addAura( 'lacerate', 185855, 'duration', 12 )
        addAura( 'moknathal_tactics', 201081, 'duration', 10, 'max_stack', 4 )
        addAura( 'mongoose_fury', 190931, 'duration', 14, 'max_stack', 6 )
        addAura( 'mongoose_power', 211362, 'duration', 10 )
        addAura( 'on_the_trail', 204081, 'duration', 12 )
        addAura( 'posthaste', 118922, 'duration', 5 )
        addAura( 'rangers_net', 206755, 'duration', 15 )
        addAura( 'rangers_net_root', 200108, 'duration', 3 )
        addAura( 'serpent_sting', 118253, 'duration', 15 )
        addAura( 'spitting_cobra', 194407, 'duration', 30 )
        addAura( 'survivalist', 164856, 'duration', 10 )
        addAura( 'tar_trap', 135299, 'duration', 60 )
        addAura( 'trailblazer', 231390, 'duration', 3600 )

        -- Auras: MM
        addAura( "bombardment", 35110, "duration", 5 )
        addAura( "binding_shot", 117405, "duration", 10 )
        addAura( "binding_shot_stun", 117526, "duration", 5 )
        addAura( "black_arrow", 194599, "duration", 8 )
        addAura( "bullseye", 204090, "duration", 6, "max_stack", 30 )
        addAura( "bursting_shot", 224729, "duration", 4 )
        addAura( "careful_aim", 63648, "duration", 8 )
        addAura( "concussive_shot", 5116, "duration", 6 )
        -- addAura( "eagle_eye", 6197 )
        addAura( "feet_of_wind", 240777, "duration", 12 )
        addAura( "hunters_mark", 185365, "duration", 12 )
        -- addAura( "hunting_party", 212658 )
        addAura( "lock_and_load", 194594, "duration", 15, "max_stack", 2 )
        addAura( "marking_targets", 223138, "duration", 15 )
        -- addAura( "marksmans_focus", 231554 )
        -- addAura( "mastery_sniper_training", 193468 )
        addAura( "sentinels_sight", 208913, "duration", 20, "max_stack", 20 )
        addAura( "steady_focus", 193534, "duration", 12 )
        -- addAura( "t20_2p_critical_aimed_damage" ) -- need aura ID.
        addAura( "trick_shot", 227272, "duration", 15 )
        addAura( "trueshot", 193526, "duration", 15 )
        addAura( "volley", 194386, "duration", 3600 )
        addAura( "vulnerable", 187131, "duration", 7 )
            class.auras.vulnerability = class.auras.vulnerable
        addAura( "true_aim", 199803, "duration", 10, "max_stack", 10 )
        addAura( "wyvern_sting", 19386, "duration", 30 ) -- Remove when hit.
    
        -- Auras: BM
        addAura( 'aspect_of_the_wild', 193530, 'duration', 10 ) -- HekiliTauri 0.3.2: 10 s (+1 s per Wilderness Expert rank), was 14
        -- HekiliTauri 0.3.2: Dire Beast focus buffs (one per beast, all spell 120694), see the regen model.
        local G, tsort = _G, table.sort -- upvalues: the feign function runs with the state as environment
        local function feignDireBeast( n )
            return function ()
                local buff = state.buff
                local exp = {}
                local i = 1
                while true do
                    local name, _, _, _, _, duration, expires, _, _, _, spellID = G.UnitBuff( "player", i )
                    if not name then break end
                    if spellID == 120694 and expires and expires > 0 then exp[ #exp + 1 ] = { expires, duration } end
                    i = i + 1
                end
                tsort( exp, function( a, b ) return a[1] < b[1] end )
                local e = exp[ n ]
                local b = buff[ 'dire_beast_' .. n ]
                b.name = 'Dire Beast'
                b.count = e and 1 or 0
                b.expires = e and e[1] or 0
                b.applied = e and ( e[1] - e[2] ) or 0
                b.caster = 'player'
            end
        end
        addAura( 'dire_beast_1', -110, 'name', 'Dire Beast', 'duration', 8, 'feign', feignDireBeast( 1 ) )
        addAura( 'dire_beast_2', -111, 'name', 'Dire Beast', 'duration', 8, 'feign', feignDireBeast( 2 ) )
        addAura( 'dire_beast_3', -112, 'name', 'Dire Beast', 'duration', 8, 'feign', feignDireBeast( 3 ) )
        addAura( 'bestial_ferocity', 191413, 'duration', 6 )
            addMetaFunction( 'state', 'bestial_ferocity', function () return buff.bestial_ferocity end )

        addAura( 'bestial_wrath', 19574, 'duration', 15 )
        addAura( 'intimidation', 24394, 'duration', 5 )
        addAura( 'dire_frenzy_1', 246152, 'duration', 8 )
        addAura( 'dire_frenzy_2', 246851, 'duration', 8 )
        addAura( 'dire_frenzy_3', 246852, 'duration', 8 )
        addAura( 'dire_frenzy_4', 246853, 'duration', 8 )
        addAura( 'dire_frenzy_5', 246854, 'duration', 8 )

        addAura( 'dire_frenzy', 217200, 'duration', 8, 'max_stack', 8, 'feign', function ()
            -- This is a real aura, but it is applied to our pet.
            local up, _, _, count, _, duration, expires, caster, _, _, spellID, _, _, _, _, timeMod, v1, v2, v3 = UnitBuff( "pet", class.abilities.dire_frenzy.name )

            buff.dire_frenzy.name = up or class.abilities.dire_frenzy.name
            buff.dire_frenzy.count = up and count or 0
            buff.dire_frenzy.expires = up and expires or 0
            buff.dire_frenzy.applied = up and ( expires - duration ) or 0
            buff.dire_frenzy.caster = up and caster or "player"
        end )

        addAura( 'titans_thunder', 207094, 'duration', 30, 'feign', function ()
            -- This is a real aura, but it is applied to our pet.
            local i, found = 1, false
            local up, count, duration, expires, caster, spellID, timeMod, v1, v2, v3
            while( true ) do
                up, _, _, count, _, duration, expires, caster, _, _, spellID, _, _, _, _, timeMod, v1, v2, v3 = UnitBuff( "pet", i )

                if not up then break end

                if spellID == 207094 then
                    found = true
                    break
                end
                
                i = i + 1
            end

            buff.titans_thunder.name = class.abilities.titans_thunder.name
            buff.titans_thunder.count = found and count or 0
            buff.titans_thunder.expires = found and expires or 0
            buff.titans_thunder.applied = found and ( expires - duration ) or 0
            buff.titans_thunder.caster = found and caster or "player"
        end )
        
        addAura( 'titans_frenzy', 218638, 'duration', 10, 'name', "Titan's Frenzy", 'feign', function ()
            -- This is a real aura, but it is applied to our pet.
            local i, found = 1, false
            local up, count, duration, expires, caster, spellID, timeMod, v1, v2, v3
            while( true ) do
                up, _, _, count, _, duration, expires, caster, _, _, spellID, _, _, _, _, timeMod, v1, v2, v3 = UnitBuff( "pet", i )

                if not up then break end

                if spellID == 218638 then
                    found = true
                    break
                end

                i = i + 1
            end

            buff.titans_frenzy.name = "Titan's Frenzy"
            buff.titans_frenzy.count = found and count or 0
            buff.titans_frenzy.expires = found and expires or 0
            buff.titans_frenzy.applied = found and ( expires - duration ) or 0
            buff.titans_frenzy.caster = found and caster or "player"
        end )


        -- Gear Sets
        addGearSet( 'tier19', 138342, 138347, 138368, 138339, 138340, 138344 )
        addGearSet( 'tier20', 147142, 147144, 147140, 147139, 147141, 147143 )
            addAura( "pre_t20_2p_critical_aimed_damage", -102, "duration", 3600, "feign", function ()
                local up = set_bonus.tier20 > 1 and prev_gcd[1].aimed_shot

                buff.pre_t20_2p_critical_aimed_damage.name = "Pre-T20 2p Critical Aimed Damage"
                buff.pre_t20_2p_critical_aimed_damage.count = up and 1 or 0
                buff.pre_t20_2p_critical_aimed_damage.expires = up and ( now + 3600 ) or 0
                buff.pre_t20_2p_critical_aimed_damage.applied = up and ( now ) or 0
                buff.pre_t20_2p_critical_aimed_damage.caster = "player"
            end )                   
            addAura( "t20_2p_critical_aimed_damage", 242243, "duration", 6 )
        addGearSet( 'tier21', 152133, 152135, 152131, 152130, 152132, 152134 )
            
        -- SV artifact
        addGearSet( 'talonclaw', 128808 )
        setArtifact( 'talonclaw' )

        -- MM artifact
        addGearSet( 'thasdorah_legacy_of_the_windrunners', 128826 )
        setArtifact( 'thasdorah_legacy_of_the_windrunners' )

        -- BM artifact
        addGearSet( 'titanstrike', 128861 )
        setArtifact( 'titanstrike' )
    
        addGearSet( 'butchers_bone_apron', 144361 )
        addGearSet( 'call_of_the_wild', 137101 )
        addGearSet( 'celerity_of_the_windrunners', 151803 )
            addAura( "celerity_of_the_windrunners", 248088, "duration", 6 )
        addGearSet( 'frizzos_fingertrap', 137043 )
        addGearSet( 'helbrine_rope_of_the_mist_marauder', 137082 )
        addGearSet( 'kiljaedens_burning_wish', 144259 )
        addGearSet( 'magnetized_blasting_cap_launcher', 141353 )
        addGearSet( "mkii_gyroscopic_stabilizer", 144303 )
            addAura( "gyroscopic_stabilization", 235712, "duration", 3600 )
        addGearSet( 'nesingwarys_trapping_threads', 137034 )
        addGearSet( 'parsels_tongue', 151805 )
            addAura( 'parsels_tongue', 248085, 'duration', 8, 'max_stack', 4 )
        addGearSet( 'prydaz_xavarics_magnum_opus', 132444 )
        addGearSet( 'qapla_eredun_war_order', 137227 )
        addGearSet( 'roar_of_the_seven_lions', 137080 )
        addGearSet( 'roots_of_shaladrassil', 132466 )
        addGearSet( 'sephuzs_secret', 132452 )
        addGearSet( 'soul_of_the_huntmaster', 151641 )
        addGearSet( 'the_apex_predators_claw', 137382 )
        addGearSet( 'the_mantle_of_command', 144326 )
            addAura( 'the_mantle_of_command', 247993, 'duration', 8 )
        addGearSet( 'the_shadow_hunters_voodoo_mask', 137064 )
        addGearSet( "ullrs_feather_snowshoes", 137033 )
        addGearSet( 'unseen_predators_cloak', 151807 )
        addGearSet( "war_belt_of_the_sentinel_army", 137081 )
            addAura( "sentinels_sight", 208913, "duration", 20, "max_stack", 20 )
        addGearSet( "zevrims_hunger", 137055 )
    
        
        setTalentLegendary( 'soul_of_the_huntmaster', 'survival', 'serpent_sting' )
        setTalentLegendary( 'soul_of_the_huntmaster', 'marksmanship', 'lock_and_load' )
        setTalentLegendary( 'soul_of_the_huntmaster', 'beast_mastery', 'bestial_wrath' )


        addHook( 'specializationChanged', function ()
            if state.spec.survival then addTalent( 'a_murder_of_crows', 206505 )
            else addTalent( 'a_murder_of_crows', 131894 ) end
            setPotion( 'old_war' ) -- true for Sv, anyway.
            setRole( 'attack' )
        end )


        addHook( 'reset_precast', function( x )
            rawset( state.pet, 'ferocity', IsSpellKnown( 55709, true ) )
            rawset( state.pet, 'tenacity', IsSpellKnown( 53478, true ) )
            rawset( state.pet, 'cunning', IsSpellKnown( 53490, true ) )
        end )


        local floor = math.floor



        -- fake some stuff for Beast Cleave
        registerCustomVariable( 'last_multishot', 0 )
        
        -- register when I cast multishot
        RegisterUnitEvent( "UNIT_SPELLCAST_SUCCEEDED", function( _, unit, spell, _, spellID )

            if unit ~= 'player' then return end

            if spell == class.abilities[ 'multishot' ].name then
                state.last_multishot = GetTime()
            end
        
        end )
                
        -- create a fake aura
        addAura( 'beast_cleave', -101, 'name', 'Beast Cleave', 'duration', 4, 'feign', function ()
                local up = query_time < last_multishot + 4
                buff.beast_cleave.name = 'Beast Cleave'
                buff.beast_cleave.count = up and 1 or 0
                buff.beast_cleave.expires = up and last_multishot + 4 or 0
                buff.beast_cleave.applied = up and last_multishot or 0
                buff.beast_cleave.caster = 'player'
            end )
    
        addSetting( 'moknathal_padding', true, {
            name = "Way of the Mok'Nathal Padding",
            type = "toggle",
            desc = "If checked, the addon will save an internal buffer of 25 Focus to spend on Raptor Strike for Mok'Nathal Tactics stacks.",
            width = "full"
        } )

        addSetting( 'refresh_padding', 0.5, {
            name = "Survival: Buff/Debuff Refresh Window",
            type = "range",
            desc = "The default action list has some criteria for refreshing Mok'Nathal Tactics or Serpent Sting when they have less than 1 global cooldown remaining on their durations.  If adhering strictly to this criteria, it is easy " ..
                "for the buff/debuff to fall off.  Adding a small time buffer (the default is |cFFFFD1000.5 seconds|r) will tell the addon to recommend refreshing these a little bit sooner, to prevent losing uptime.",
            min = 0,
            max = 1.5,
            step = 0.01,
            width = "full"
        } )


        addMetaFunction( 'state', 'refresh_window', function()
            return gcd + settings.refresh_padding
        end )

        addMetaFunction( 'state', 'rebuff_window', function ()
            return gcd + settings.refresh_padding
        end )

        addMetaFunction( 'state', 'active_mongoose_fury', function ()
            return buff.mongoose_fury.remains > latency * 2
        end )

        registerCustomVariable( 'last_sentinel', 0 )

        RegisterUnitEvent( "UNIT_SPELLCAST_SUCCEEDED", function( _, unit, spell, _, spellID )
            if unit ~= 'player' then return end

            if spellID == class.abilities.sentinel.id then
                state.last_sentinel = GetTime()
            end

        end )

        addAura( 'sentinel', -100, 'name', 'Sentinel', 'duration', 18, 'feign', function ()
            local up = last_sentinel + duration < query_time

            buff.sentinel.name = "Sentinel"
            buff.sentinel.count = up and 1 or 0
            buff.sentinel.expires = up and ( last_sentinel + 18 ) or 0
            buff.sentinel.applied = up and last_sentinel or 0
            buff.sentinel.caster = "player"
        end )

        addMetaFunction( "state", "marks_next_gcd", function ()
            if buff.sentinels_sight.up and cooldown.global_cooldown.remains > 0 then
                local r = buff.sentinels_sight.remains
                local t = 1 + floor( r / 6 )
                local n = 1 + floor( ( r - global_cooldown.remains ) / 6 )

                if n < t then return active_enemies end
            end
            return active_dot.hunters_mark
        end )

        -- This is not technically what we want, but we don't track aura duration on non-primary targets.
        state.lowest_vuln_within = setmetatable( {}, {
            __index = function( t, k, v )
                return state.debuff.vulnerable.remains
            end
        } )

        addMetaFunction( "state", "vuln_casts", function ()
            return action.aimed_shot.vuln_casts
        end )

        local function genericHasteMod( x )
            return x * haste
        end
        setfenv( genericHasteMod, state )

        
        -- Beast Mastery Stuff (keeping it separate for the moment)
    
        addAbility( 'aspect_of_the_wild', {
            id = 193530,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'off',
            cooldown = 120,
            toggle = 'cooldowns',
        } )

        modifyAbility( 'aspect_of_the_wild', 'cooldown', function( x )
            if equipped.call_of_the_wild then return x * 0.65 end
            return x
        end )

        addHandler( 'aspect_of_the_wild', function ()
            applyBuff( 'aspect_of_the_wild', 10 + artifact.wilderness_expert.rank )
        end )
        
        
        addAbility( 'bestial_wrath', {
            id = 19574,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'off',
            cooldown = 90,
            recheck = function () return buff.bestial_wrath.remains end,
            toggle = 'cooldowns',
        } )
        

        addHandler( 'bestial_wrath', function ()
            applyBuff( 'bestial_wrath', 15 )
        end )

        
        addAbility( 'chimaera_shot', {
            id = 53209,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            cooldown = 15,
            talent = 'chimaera_shot'
         } )

        modifyAbility( 'chimaera_shot', 'cooldown', genericHasteMod )

        addHandler( 'chimaera_shot', function ()
            gain( min( 20, active_enemies * 10 ), 'focus' )
        end )

        
        addAbility( 'cobra_shot', {
            id = 193455,
            spend = 40,
            spend_type = 'focus',
            cast = 0,
            gcd_type = 'spell',
            recheck = function () return buff.bestial_wrath.remains - ( gcd * 2 ), buff.parsels_tongue.remains - ( gcd * 2 ) end,
            cooldown = 0,
        } )
        
        modifyAbility( 'cobra_shot', 'spend', function( x )
            if equipped.roar_of_the_seven_lions and buff.bestial_wrath.up then x = x * 0.85 end
            return x - ( 2 * artifact.slithering_serpents.rank )
        end )
        
        addHandler( 'cobra_shot', function()
            if talent.killer_cobra.enabled and buff.bestial_wrath.up then
                setCooldown( 'kill_command', 0 )
            end

            if equipped.parsels_tongue then addStack( 'parsels_tongue', 8, 1 ) end
        end)

        
        addAbility( 'dire_beast', {
            id = 120679,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            charges = 2,
            recharge = 12,
            cooldown = 12,
            notalent = 'dire_frenzy',
            recheck = function () return full_recharge_time - gcd end,
            gcdType = 'spell',
        })
        
        modifyAbility( 'dire_beast', 'recharge', genericHasteMod )
        modifyAbility( 'dire_beast', 'cooldown', genericHasteMod )

        --[[ addCooldownMetaFunction( "dire_beast", "full_recharge_time", function( x )
            if talent.dire_frenzy.enabled then return 0 end
            return ( cooldown.dire_beast.max_charges - cooldown.dire_beast.charges_fractional ) * cooldown.dire_beast.recharge
        end ) ]]
        
        addHandler( 'dire_beast', function()
            cooldown.bestial_wrath.expires = max( state.time, cooldown.bestial_wrath.expires - 12 )

            if equipped.qapla_eredun_war_order then
                cooldown.kill_command.expires = max( state.time, cooldown.kill_command.expires - 3 )
            end

            if equipped.the_mantle_of_command then applyBuff( 'the_mantle_of_command' ) end

            -- HekiliTauri 0.3.2: focus buff of the new beast (regen model dire_beast_1..3).
            for i = 1, 3 do
                if buff[ 'dire_beast_' .. i ].down then
                    applyBuff( 'dire_beast_' .. i, 8 )
                    break
                end
            end
        end )
        
    	addAbility( 'dire_frenzy', {
            id = 217200,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            charges = 2,
            recharge = 12,
            cooldown = 12,
            talent = 'dire_frenzy',
            recheck = function () return buff.dire_frenzy.remains - ( gcd * 1.2 ), full_recharge_time - gcd end,
            gcdType = 'spell',
        })
        
        modifyAbility( 'dire_frenzy', 'recharge', genericHasteMod )
        modifyAbility( 'dire_frenzy', 'cooldown', genericHasteMod )

        --[[ addCooldownMetaFunction( "dire_frenzy", "full_recharge_time", function( x )
            if not talent.dire_frenzy.enabled then return 0 end
            return ( cooldown.dire_frenzy.max_charges - cooldown.dire_frenzy.charges_fractional ) * cooldown.dire_frenzy.recharge
        end) ]]
        
        addHandler( 'dire_frenzy', function()
            cooldown.bestial_wrath.expires = max( state.time, cooldown.bestial_wrath.expires - 12 )

            if equipped.qapla_eredun_war_order then
                cooldown.kill_command.expires = max( state.time, cooldown.kill_command.expires - 3 )
            end

            if equipped.the_mantle_of_command then applyBuff( 'the_mantle_of_command' ) end

            addStack( 'dire_frenzy', 8, 1 )

            -- player focus regen auras.
            for i = 1, 5 do
                if buff[ 'dire_frenzy_' .. i ].down then
                    applyBuff( 'dire_frenzy_' .. i )
                    break
                end
            end
        end )

        
        addAbility( 'intimidation', {
            id = 19577,
            spend = 0,
            cast = 0,
            gcdType = 'spell',
            cooldown = 60,
            talent = 'intimidation',
        } )

        addHandler( 'intimidation', function ()
            applyDebuff( 'target', 'intimidation', 5 )
        end )


        addAbility( 'kill_command', {
            id = 34026,
            spend = 30,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'spell',
            recheck = function () return buff.dire_frenzy.remains end,
            cooldown = 7.5,
        } )

        modifyAbility( 'kill_command', 'spend', function( x )
            if equipped.roar_of_the_seven_lions and buff.bestial_wrath.up then x = x * 0.85 end
            return x
        end )
        
        modifyAbility( 'kill_command', 'cooldown', genericHasteMod )
        
        addHandler( 'kill_command', function()
            if set_bonus.tier21_4pc > 0 then
                cooldown.aspect_of_the_wild.expires = max( state.time, cooldown.aspect_of_the_wild.expires - 3 )
            end
            if pet.ferocity then applyDebuff( 'target', 'bestial_ferocity', 6 ) end
        end )


        addAbility( 'stampede', {
            id = 201430,
            spend = 0,
            cast = 0,
            gcdType = 'spell',
            cooldown = 180,
            toggle = 'cooldowns',
            recheck = function ()
                return cooldown.bestial_wrath.remains - 2
            end,
            talent = 'stampede',
        } )       

        -- Will want to check APLs to see if there's a hidden buff or totem to track for uptime.

                
        addAbility( 'titans_thunder', {
            id = 207068,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'spell',
            cooldown = 60,
            toggle = 'artifact',
        } )

        addHandler( 'titans_thunder', function ()
            applyBuff( 'titans_thunder' )
            applyBuff( 'titans_frenzy' )
        end )

    
        -- Abilities.

        addAbility( "aimed_shot", {
            id = 19434,
            spend = 50,
            min_cost = 50,
            spend_type = "focus",
            cast = 2,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 47.171875,
            velocity = 100,
            vuln_casts = function ()
                local rem = debuff.vulnerable.remains
                if talent.sidewinders.enabled then rem = min( cooldown.sidewinders.full_recharge_time, rem ) end

                local casts = 0
                if buff.lock_and_load.up then 
                    casts = min( buff.lock_and_load.stack, floor( rem / gcd ) )
                    local lnl_rem = rem - ( gcd * casts )
                    casts = casts + floor( rem / ( 2 * haste ) )
                else
                    local cast = max( gcd, action.aimed_shot.cast )
                    casts = floor( rem / cast )
                end
                if casts == 0 then return 0 end
                
                local regen = focus.current + ( focus.regen * rem )
                return min( casts, floor( regen / ( action.aimed_shot.cost > 0 and action.aimed_shot.cost or 50 ) ) )
            end,
            in_flight = function () return prev.aimed_shot end,
        } )

        modifyAbility( 'aimed_shot', 'cast', function( x )
            if buff.lock_and_load.up then return 0 end
            return x * haste
        end )

        modifyAbility( 'aimed_shot', 'spend', function( x )
            if buff.lock_and_load.up then return 0 end
            return x
        end )

        addHandler( "aimed_shot", function ()
            removeStack( 'lock_and_load' )
            removeBuff( "trick_shot" )
            if active_dot.vulnerable == 0 or ( active_dot.vulnerable == 1 and debuff.vulnerable.up ) then
                applyBuff( "trick_shot" )
            end
            if talent.true_aim.enabled then
                applyDebuff( "target", "true_aim", 10, debuff.true_aim.stack + 1 )
            end
            if set_bonus.tier20 > 1 then
                if prev_gcd[1].aimed_shot then
                    applyBuff( "t20_2p_critical_aimed_damage" )
                    removeBuff( "pre_t20_2p_critical_aimed_damage" )
                else
                    applyBuff( "pre_t20_2p_critical_aimed_damage" )
                end
            end
            if equipped.mkii_gyroscopic_stabilizer then
                if buff.gyroscopic_stabilization.up then removeBuff( "gyroscopic_stabilization" )
                else applyBuff( "gyroscopic_stabilization" ) end
            end
            removeBuff( "sentinels_sight" )
            if equipped.ullrs_feather_snowshoes and cooldown.trueshot.expires > 0 then cooldown.trueshot.expires = cooldown.trueshot.expires - 0.8 end
        end )


        -- Arcane Shot
        --[[ A quick shot that causes 98,146 Arcane damage.    Generates 8 Focus. ]]

        addAbility( "arcane_shot", {
            id = 185358,
            spend = -8,
            spend_type = "focus",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            notalent = "sidewinders",
            velocity = 70,
            min_range = 0,
            max_range = 47.171875,
        } )

        modifyAbility( "arcane_shot", "spend", function( x )
            if set_bonus.tier21 > 1 then return x * 1.25 end
            return x
        end )

        addHandler( "arcane_shot", function ()
            if buff.trueshot.up or buff.marking_targets.up then
                applyDebuff( "target", "hunters_mark" )
                removeBuff( "marking_targets" )
            end
            if talent.steady_focus.enabled and ( prev_gcd[1].arcane_shot or prev_gcd[1].multishot ) then
                applyBuff( "steady_focus" )
            end
            if talent.true_aim.enabled then
                applyDebuff( "target", "true_aim", 10, debuff.true_aim.stack + 1 )
            end
            if equipped.ullrs_feather_snowshoes and cooldown.trueshot.expires > 0 then cooldown.trueshot.expires = cooldown.trueshot.expires - 0.8 end
        end )


        addAbility( "aspect_of_the_chameleon", {
            id = 61648,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 180,
            min_range = 0,
            max_range = 0,
        } )

        modifyAbility( 'aspect_of_the_chameleon', 'cooldown', function( x )
            if equipped.call_of_the_wild then return x * 0.65 end
            return x
        end )

        addHandler( "aspect_of_the_chameleon", function ()
            applyBuff( "aspect_of_the_chameleon" )
        end )
        

        addAbility( 'aspect_of_the_cheetah', {
            id = 186257,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'off',
            cooldown = 180,
        } )

        modifyAbility( 'aspect_of_the_cheetah', 'cooldown', function ()
            if equipped.call_of_the_wild then return x * 0.65 end
            return x
        end )

        addHandler( 'aspect_of_the_cheetah', function( x )
            applyBuff( 'aspect_of_the_cheetah_sprint', 3 )
            applyBuff( 'aspect_of_the_cheetah', 12 )
            if artifact.feet_of_wind.enabled then applyBuff( "feet_of_wind" ) end
        end )


        addAbility( 'aspect_of_the_eagle', {
            id = 186289,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'off',
            cooldown = 120,
            toggle = 'cooldowns',
            recheck = function () return buff.mongoose_fury.remains - 11, buff.mongoose_fury.remains end,
        } )

        modifyAbility( 'aspect_of_the_eagle', 'cooldown', function( x )
            if equipped.call_of_the_wild then return x * 0.65 end
            return x
        end )

        addHandler( 'aspect_of_the_eagle', function ()
            applyBuff( 'aspect_of_the_eagle', 10 )
            stat.mod_crit_pct = stat.mod_crit_pct + 20
        end )

        
        addAbility( 'aspect_of_the_turtle', {
            id = 186265,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'off',
            cooldown = 180,
        } )

        modifyAbility( 'aspect_of_the_turtle', 'cooldown', function( x )
            if equipped.call_of_the_wild then return x * 0.65 end
            return x
        end )

        addHandler( 'aspect_of_the_turtle', function ()
            applyBuff( 'aspect_of_the_turtle', 8 )
            setCooldown( 'global_cooldown', 8 )
        end )


        -- Barrage
        --[[ Rapidly fires a spray of shots for 2.6 sec, dealing an average of 674,082 Physical damage to all enemies in front of you. Usable while moving. ]]

        addAbility( "barrage", {
            id = 120360,
            spend = 60,
            min_cost = 60,
            spend_type = "focus",
            cast = 3,
            channeled = true,
            gcdType = "spell",
            talent = "barrage",
            cooldown = 20,
            min_range = 0,
            max_range = 47.171875,
        } )

        modifyAbility( "barrage", "spend", function ()
            if spec.marksmanship and set_bonus.tier19 > 3 then return x * 0.85 end
            return x
        end )

        modifyAbility( "barrage", "cast", genericHasteMod )

        addHandler( "barrage", function ()
            if equipped.ullrs_feather_snowshoes and cooldown.trueshot.expires > 0 then cooldown.trueshot.expires = cooldown.trueshot.expires - 0.8 end
        end ) 


        -- Binding Shot
        --[[ Fires a magical projectile, tethering the enemy and any other enemies within 5 yards for 10 sec, stunning them for 5 sec if they move more than 5 yards from the arrow. Player targets are stunned for a shorter duration. ]]

        addAbility( "binding_shot", {
            id = 109248,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            talent = "binding_shot",
            cooldown = 45,
            min_range = 0,
            max_range = 35.37890625,
        } )

        addHandler( "binding_shot", function ()
            -- proto
        end )


        addAbility( "black_arrow", {
            id = 194599,
            spend = 10,
            cast = 0, 
            gcdType = "spell",
            talent = "black_arrow",
            cooldown = 15,
            velocity = 60,
        } )

        modifyAbility( "black_arrow", "cooldown", genericHasteMod )

        addHandler( "black_arrow", function ()
            applyDebuff( "target", "black_arrow" )
            if equipped.ullrs_feather_snowshoes and cooldown.trueshot.expires > 0 then cooldown.trueshot.expires = cooldown.trueshot.expires - 0.8 end
        end )


        -- Bursting Shot
        --[[ Fires an explosion of bolts at all enemies in front of you, knocking them back, disorienting them for 4 sec, and dealing 33,704 Physical damage. ]]

        addAbility( "bursting_shot", {
            id = 186387,
            spend = 10,
            min_cost = 10,
            spend_type = "focus",
            cast = 0,
            gcdType = "spell",
            cooldown = 30,
            min_range = 0,
            max_range = 0,
        } )

        modifyAbility( "bursting_shot", "cooldown", function( x )
            return ( 1 - ( 0.05 * artifact.gust_of_wind.rank ) ) * x
        end )
        
        addHandler( "bursting_shot", function ()
            applyDebuff( "target", "bursting_shot", 4 )
            if equipped.ullrs_feather_snowshoes and cooldown.trueshot.expires > 0 then cooldown.trueshot.expires = cooldown.trueshot.expires - 0.8 end
        end )
                

        addAbility( 'butchery', {
            id = 212436,
            spend = 40,
            spend_type = 'focus',
            ready = 40,
            cast = 0,
            charges = 3,
            recharge = 12,
            cooldown = 12,
            velocity = 20,
            talent = 'butchery',
            recheck = function ()
                local pool_goal = 90 - ( cooldown.flanking_strike.remains * focus.regen )
                local pool_time = focus[ "time_to_" .. pool_goal ]
                return dot.lacerate.remains - ( dot.lacerate.duration * 0.3 ), dot.lacerate.remains, dot.serpent_sting.remains - ( dot.serpent_sting.duration * 0.3 ), dot.serpent_sting.remains, pool_time
            end
        } )

        modifyAbility( 'butchery', 'ready', function( x )
            if not talent.way_of_the_moknathal.enabled or not settings.moknathal_padding then
                return x
            end

            local ticks = floor( ( buff.moknathal_tactics.remains - refresh_window ) / focus.tick_rate )
            return x + max( 0, 25 - floor( focus.regen * ticks * focus.tick_rate ) ), "focus"
        end )

        modifyAbility( 'butchery', 'recharge', genericHasteMod )
        modifyAbility( 'butchery', 'cooldown', genericHasteMod )

        addHandler( 'butchery', function ()
            -- if settings.moknathal_padding and talent.way_of_the_moknathal.enabled then gain( max( 0, 25 - focus.regen * max( 0, buff.moknathal_tactics.remains - gcd ) ), 'focus', true ) end
            removeBuff( 'butchers_bone_apron' )
            if equipped.frizzos_fingertrap and active_dot.lacerate > 0 then
                active_dot.lacerate = active_dot.lacerate + 1
            end
        end )

        
        addAbility( 'summon_pet', {
            id = 883,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'spell',
            cooldown = 0,
            passive = true,
            texture = 'Interface\\ICONS\\Ability_Hunter_BeastCall',
            usable = function () return not talent.lone_wolf.enabled and not pet.exists end
        } )

        addHandler( 'summon_pet', function ()
            summonPet( 'made_up_pet', 3600, 'ferocity' )
        end )


        addAbility( 'caltrops', {
            id = 194277,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'spell',
            cooldown = 15,
            passive = true,
            talent = 'caltrops',
            aura = 'caltrops',
            recheck = function () return dot.caltrops.remains - ( dot.caltrops.duration * 0.3 ), dot.caltrops.remains end,
        } )

        -- addHandler() -- Maybe for the snare?


        addAbility( 'camouflage', {
            id = 199483,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'off',
            passive = true,
            talent = 'camouflage',
        } )

        addHandler( 'camouflage', function ()
            applyBuff( 'camouflage', 60 )
        end )


        addAbility( 'carve', {
            id = 187708,
            spend = 40,
            spend_type = 'focus',
            ready = 40,
            cast = 0,
            gcdType = 'melee',
            cooldown = 0,
            velocity = 60,
            notalent = 'butchery',
            recheck = function ()
                local pool_goal = 90 - ( cooldown.flanking_strike.remains * focus.regen )
                local pool_time = focus[ "time_to_" .. pool_goal ]
                return dot.lacerate.remains - ( dot.lacerate.duration * 0.3 ), dot.lacerate.remains, dot.serpent_sting.remains - ( dot.serpent_sting.duration * 0.3 ), dot.serpent_sting.remains, pool_time
            end
        } )

        modifyAbility( 'carve', 'ready', function( x )
            if not talent.way_of_the_moknathal.enabled or not settings.moknathal_padding then
                return x
            end

            local ticks = floor( ( buff.moknathal_tactics.remains - refresh_window ) / focus.tick_rate )
            return x + max( 0, 25 - floor( focus.regen * ticks * focus.tick_rate ) ), "focus"
        end )

        addHandler( 'carve', function ()
            removeBuff( 'butchers_bone_apron' )

            if talent.serpent_sting.enabled then
                applyDebuff( 'target', 'serpent_sting', 15 )
                active_dot.serpent_sting = active_enemies
            end 

            if equipped.frizzos_fingertrap and active_dot.lacerate > 0 then
                active_dot.lacerate = min( active_enemies, active_dot.lacerate + 1 )
            end
        end )


        -- Concussive Shot
        --[[ Dazes the target, slowing movement speed by 50% for 6 sec. ]]

        addAbility( "concussive_shot", {
            id = 5116,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 5,
            min_range = 0,
            max_range = 47.171875,
        } )

        addHandler( "concussive_shot", function ()
            applyDebuff( "target", "concussive_shot", 6 )
        end )


        -- Counter Shot
        --[[ Interrupts spellcasting, preventing any spell in that school from being cast for 3 sec. ]]

        addAbility( "counter_shot", {
            id = 147362,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 24,
            min_range = 0,
            max_range = 47.171875,
            toggle = "interrupts",
            usable = function () return target.casting end,
        } )

        addHandler( "counter_shot", function ()
            interrupt()
        end )


        addAbility( 'disengage', {
            id = 781,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'off',
            cooldown = 20
        } )

        addHandler( "disengage", function ()
            if talent.posthaste.enabled then applyBuff( "posthaste" ) end 
        end )


        addAbility( 'dragonsfire_grenade', {
            id = 194855,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'spell',
            cooldown = 30,
            velocity = 20,
            passive = true, -- since it could be in the air I guess.
            talent = 'dragonsfire_grenade',
        } )

        addHandler( 'dragonsfire_grenade', function ()
            applyDebuff( 'target', 'dragonsfire_grenade', 8 )
        end )


        addAbility( 'exhilaration', {
            id = 109304,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'off',
            cooldown = 120,
            passive = true,
        } )

        addHandler( 'exhilaration', function ()
            health.actual = min( health.max, health.actual + ( health.max * 0.3 ) )
        end )


        -- Explosive Shot
        --[[ Fires a slow-moving munition directly forward. Activating this ability a second time detonates the Shot, dealing up to 683,411 Fire damage to all enemies within 8 yds, damage based on proximity. ]]

        addAbility( "explosive_shot", {
            id = 212431,
            spend = 20,
            min_cost = 20,
            spend_type = "focus",
            cast = 0,
            gcdType = "spell",
            talent = "explosive_shot",
            cooldown = 30,
            min_range = 0,
            max_range = 47.171875,
        } )

        addHandler( "explosive_shot", function ()
            if equipped.ullrs_feather_snowshoes and cooldown.trueshot.expires > 0 then cooldown.trueshot.expires = cooldown.trueshot.expires - 0.8 end
        end )


        addAbility( 'feign_death', {
            id = 5384,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'off',
            cooldown = 30,
            passive = true,
        } )

        addHandler( 'feign_death', function ()
            applyBuff( 'feign_death', 360 )
            if equipped.the_shadow_hunters_voodoo_mask then health.actual = min( health.max, health.actual + ( health.max * 0.2 ) ) end
        end )
        

        addAbility( 'flanking_strike', {
            id = 202800,
            spend = 50,
            spend_type = 'focus',
            ready = 50,
            cast = 0,
            gcdType = 'melee',
            cooldown = 6,
            velocity = 60,
            known = function () return pet.exists end,
        } )

        modifyAbility( 'flanking_strike', 'ready', function( x )
            if not talent.way_of_the_moknathal.enabled or not settings.moknathal_padding then
                return x
            end

            local ticks = floor( ( buff.moknathal_tactics.remains - refresh_window ) / focus.tick_rate )
            return x + max( 0, 25 - floor( focus.regen * ticks * focus.tick_rate ) ), "focus"
        end )

        addHandler( 'flanking_strike', function ()
            -- if settings.moknathal_padding and talent.way_of_the_moknathal.enabled then gain( max( 0, 25 - focus.regen * max( 0, buff.moknathal_tactics.remains - gcd ) ), 'focus', true ) end
            if talent.aspect_of_the_beast.enabled then
                if pet.ferocity then

                elseif pet.tenacity then

                elseif pet.cunning then

                end
            end
        end )


        addAbility( 'fury_of_the_eagle', {
            id = 203415,
            spend = 0,
            spend_type = 'focus',
            cast = 4,
            gcdType = 'melee',
            cooldown = 45,
            velocity = 60,
            equipped = 'talonclaw',
            toggle = 'artifact',
            channeled = true,
            recheck = function () return buff.aspect_of_the_eagle.remains end,
        } )

        modifyAbility( 'fury_of_the_eagle', 'cast', genericHasteMod )

        addHandler( 'fury_of_the_eagle', function ()
            if buff.mongoose_fury.up then
                buff.mongoose_fury.expires = buff.mongoose_fury.expires + ( 4 * haste )
            end
        end )
        

        addAbility( 'harpoon', {
            id = 190925,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'melee',
            cooldown = 20,
            velocity = 40,
            usable = function () return target.minR >= 8 and target.maxR <= 40 end,       
        } )

        addHandler( 'harpoon', function ()
            setDistance( 0, 5 )
            applyDebuff( 'target', 'on_the_trail', 12 )
            if talent.posthaste.enabled then
                applyBuff( 'posthaste', 5 )
            end

            if equipped.helbrine_rope_of_the_mist_marauder then
                applyDebuff( 'target', 'helbrine_rope_of_the_mist_marauder', 10 )
            end
        end )


        addAbility( 'hatchet_toss', {
            id = 193265,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'melee',
            cooldown = 0,
            velocity = 40,
        } )


        addAbility( 'lacerate', {
            id = 185855,
            spend = 35,
            spend_type = 'focus',
            ready = 35,
            cast = 0,
            gcdType = 'melee',
            cooldown = 0,
            velocity = 60,
            recheck = function () 
                local pool_goal = 85 - ( cooldown.flanking_strike.remains * focus.regen )
                local pool_time = focus[ "time_to_" .. pool_goal ]

                return dot.lacerate.remains - 14, dot.lacerate.remains - ( dot.lacerate.duration * 0.3 ), dot.lacerate.remains, pool_time
            end,
        } )

        modifyAbility( 'lacerate', 'ready', function( x )
            if not talent.way_of_the_moknathal.enabled or not settings.moknathal_padding then
                return x
            end

            local ticks = floor( ( buff.moknathal_tactics.remains - refresh_window ) / focus.tick_rate )
            return x + max( 0, 25 - floor( focus.regen * ticks * focus.tick_rate ) ), "focus"
        end )

        addHandler( 'lacerate', function ()
            -- if settings.moknathal_padding and talent.way_of_the_moknathal.enabled then gain( max( 0, 25 - focus.regen * max( 0, buff.moknathal_tactics.remains - gcd ) ), 'focus', true ) end
            applyDebuff( 'target', 'lacerate', 12 + ( set_bonus.tier20_2pc == 1 and 6 or 0 ) )
        end )


        -- Marked Shot
        --[[ Rapidly fires shots at all targets with your Hunter's Mark, dealing 509,789 Physical damage and making them Vulnerable for 7 sec.     Vulnerable  Damage taken from Aimed Shot increased by 30% for 7 sec. ]]

        addAbility( "marked_shot", {
            id = 185901,
            spend = 25,
            min_cost = 25,
            spend_type = "focus",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 47.171875,            
            usable = function () return active_dot.hunters_mark > 0 end,
            velocity = 60
        } )

        addHandler( "marked_shot", function ()
            if debuff.hunters_mark.up then
                applyDebuff( "target", "vulnerable" )
                removeDebuff( "target", "hunters_mark" )
            end
            active_dot.vulnerable = active_dot.hunters_mark
            active_dot.hunters_mark = 0
            if equipped.ullrs_feather_snowshoes and cooldown.trueshot.expires > 0 then cooldown.trueshot.expires = cooldown.trueshot.expires - 0.8 end
        end )


        addAbility( 'mongoose_bite', {
            id = 190928,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'melee',
            charges = 3,
            recharge = 12,
            cooldown = 12,
            velocity = 20,
            recheck = function ()
                local next_charge = ( 1 - ( charges_fractional % 1 ) ) * recharge

                if charges == 0 then
                    return next_charge, next_charge + recharge, next_charge + recharge * 2
                elseif charges == 1 then
                    return next_charge, next_charge + recharge
                elseif charges == 2 then
                    return next_charge
                end
            end,
        } )

        modifyAbility( 'mongoose_bite', 'recharge', genericHasteMod )
        modifyAbility( 'mongoose_bite', 'cooldown', genericHasteMod )

        addHandler( 'mongoose_bite', function ()
            if equipped.butchers_bone_apron then
                addStack( 'butchers_bone_apron', 3600, 1 )
            end

            if buff.mongoose_fury.stack == 5 and set_bonus.tier19_4pc == 1 then
                applyBuff( 'mongoose_power', 10 )
            end

            if set_bonus.tier21_4pc > 0 then
                applyBuff( "in_for_the_kill", 15, buff.in_for_the_kill.stack + 1 )
            end

            applyBuff( 'mongoose_fury', buff.mongoose_fury.remains > 0 and buff.mongoose_fury.remains or 14, min( 6, buff.mongoose_fury.stack + 1 ) )

        end )
        

        -- Multi-Shot
        --[[ Fires several missiles, hitting your current target and all enemies within 8 yards for 55,452 Physical damage.    Generates 3 Focus per target hit. ]]

        addAbility( "multishot", {
            id = 2643,
            spend = -3,
            min_cost = 0,
            spend_type = "focus",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            notalent = "sidewinders",
            min_range = 0,
            max_range = 47.171875,
            recheck = function () return buff.beast_cleave.remains - gcd, buff.beast_cleave.remains end,
            velocity = 50,
        } )

        modifyAbility( "multishot", "spend", function( x )
            if spec.beast_mastery then
                x = 40
                if equipped.roar_of_the_seven_lions and buff.bestial_wrath.up then x = x * 0.85 end
                return x
            end
            if set_bonus.tier21 > 1 then x = x * 1.25 end
            return x * active_enemies
        end )

        addHandler( "multishot", function ()
            if spec.beast_mastery then
                if active_enemies > 1 then applyBuff( "beast_cleave" ) end
                return
            end
            -- Marksmanship.
            if buff.marking_targets.up or buff.trueshot.up then
                applyDebuff( "target", "hunters_mark" )
                removeBuff( "marking_targets" )
                active_dot.hunters_mark = active_enemies
            end
            if talent.steady_focus.enabled and ( prev_gcd[1].arcane_shot or prev_gcd[1].multishot ) then
                applyBuff( "steady_focus" )
            end
            if equipped.war_belt_of_the_sentinel_army then
                addStack( "sentinels_sight", 20, active_enemies )
            end
            if equipped.ullrs_feather_snowshoes and cooldown.trueshot.expires > 0 then cooldown.trueshot.expires = cooldown.trueshot.expires - 0.8 end
        end )


        addAbility( 'muzzle', {
            id = 187707,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'melee',
            cooldown = 15,
            velocity = 60,
            toggle = 'interrupts',
            usable = function () return target.casting end,
        } )

        addHandler( 'muzzle', function ()
            interrupt()
        end )

        registerInterrupt( 'muzzle' )


        -- Piercing Shot
        --[[ A powerful shot which deals up to 1.3 million Physical damage to the target and up to 653,017 Physical damage to all enemies between you and the target. Damage increased against targets with Vulnerable. ]]

        addAbility( "piercing_shot", {
            id = 198670,
            spend = 20,
            spend_type = "focus",
            cast = 0,
            gcdType = "spell",
            talent = "piercing_shot",
            cooldown = 30,
            min_range = 0,
            max_range = 47.171875,
            recheck = function ()
                return focus.time_to_86, focus.time_to_101, focus.time_to_106
            end,
            velocity = 100,
        } )

        addHandler( "piercing_shot", function ()
            spend( min( focus.current, 80 ), "focus" )
            if equipped.ullrs_feather_snowshoes and cooldown.trueshot.expires > 0 then cooldown.trueshot.expires = cooldown.trueshot.expires - 0.8 end
        end )


        addAbility( 'rangers_net', {
            id = 200108,
            spend = 30,
            spend_type = 'focus',
            ready = 30,
            cast = 0,
            gcdType = 'spell',
            cooldown = 1,
            velocity = 40,
        } )

        modifyAbility( 'rangers_net', 'ready', function( x )
            if not talent.way_of_the_moknathal.enabled or not settings.moknathal_padding then
                return x
            end

            local ticks = floor( ( buff.moknathal_tactics.remains - refresh_window ) / focus.tick_rate )
            return x + max( 0, 25 - floor( focus.regen * ticks * focus.tick_rate ) ), "focus"
        end )

        addHandler( 'rangers_net', function ()
            -- if settings.moknathal_padding and talent.way_of_the_moknathal.enabled then gain( max( 0, 25 - focus.regen * max( 0, buff.moknathal_tactics.remains - gcd ) ), 'focus', true ) end
            applyDebuff( 'target', 'rangers_net_root', 3 )
            applyDebuff( 'target', 'rangers_net', 15 )
        end )


        addAbility( 'raptor_strike', {
            id = 186270,
            spend = 25,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'melee',
            cooldown = 0,
            recheck = function ()
                local pool_goal = 75 - ( gcd * focus.regen )
                local pool_time = focus[ "time_to_" .. pool_goal ]

                if talent.way_of_the_moknathal.enabled then
                    return buff.moknathal_tactics.remains - gcd * 4, buff.moknathal_tactics.remains - rebuff_window, buff.moknatha_tactics.remains - gcd, buff.moknathal_tactics.remains, pool_time
                end
                return pool_time
            end
        } )

        addHandler( 'raptor_strike', function ()
            if talent.way_of_the_moknathal.enabled then
                addStack( 'moknathal_tactics', 10, 1 )
            end

            if talent.serpent_sting.enabled then
                applyDebuff( 'target', 'serpent_sting', 15 )
            end

            removeBuff( "exposed_flank" )
            removeBuff( "in_for_the_kill" )
        end )

        -- Sentinel
        --[[ Your Sentinel watches over the target area for 18 sec, applying Hunter's Mark to all enemies every 6 sec. ]]

        addAbility( "sentinel", {
            id = 206817,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            talent = "sentinel",
            cooldown = 60,
            min_range = 0,
            max_range = 47.171875,
        } )

        addHandler( "sentinel", function ()
            applyBuff( "sentinel" )
        end )


        -- Sidewinders
        --[[ Launches Sidewinders that travel toward the target, weaving back and forth and dealing 251,866 Nature damage to each target they hit. Cannot hit the same target twice. Applies Vulnerable to all targets hit.    Generates 35 Focus. ]]

        addAbility( "sidewinders", {
            id = 214579,
            spend = -40,
            spend_type = "focus",
            cast = 0,
            gcdType = "spell",
            talent = "sidewinders",
            cooldown = 12,
            charges = 2,
            recharge = 12,
            min_range = 0,
            max_range = 47.171875,
            -- velocity = 18,
        } )

        modifyAbility( "sidewinders", "spend", function( x )
            if set_bonus.tier21 > 1 then return x * 1.25 end
            return x
        end )

        modifyAbility( "sidewinders", "cooldown", genericHasteMod )
        modifyAbility( "sidewinders", "recharge", genericHasteMod )

        --[[ addCooldownMetaFunction( "sidewinders", "full_recharge_time", function( x )
            if not talent.sidewinders.enabled then return 0 end
            return ( cooldown.sidewinders.max_charges - cooldown.sidewinders.charges_fractional ) * cooldown.sidewinders.recharge
        end ) ]]

        addHandler( "sidewinders", function ()
            if buff.marking_targets.up or buff.trueshot.up then
                applyDebuff( "target", "hunters_mark" )
                active_dot.hunters_mark = active_enemies
                removeBuff( "marking_targets" )
            end
            if talent.steady_focus.enabled then
                applyBuff( "steady_focus" )
            end
            if equipped.ullrs_feather_snowshoes and cooldown.trueshot.expires > 0 then cooldown.trueshot.expires = cooldown.trueshot.expires - 0.8 end
        end )
        

        addAbility( 'spitting_cobra', {
            id = 194407,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'spell',
            cooldown = 60,
            toggle = 'cooldowns',
            talent = 'spitting_cobra'
        } )

        addHandler( 'spitting_cobra', function ()
            summonPet( 'spitting_cobra', 30 )
            applyBuff( 'spitting_cobra', 30 )
            -- focus.regen = focus.regen + 3
        end )


        addAbility( 'snake_hunter', {
            id = 201078,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'off',
            cooldown = 120,
            talent = 'snake_hunter',
            toggle = 'cooldowns',
        } )

        addHandler( 'snake_hunter', function ()
            gainCharges( 'mongoose_bite', 3 )
        end )


        addAbility( 'freezing_trap', {
            id = 187650,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'spell',
            cooldown = 30,
            passive = true,
            notalent = 'steel_trap',
        } )


        addAbility( 'explosive_trap', {
            id = 191433,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'spell',
            cooldown = 30,
            velocity = 10,
            passive = true
        } )

        addHandler( 'explosive_trap', function ()
            gain( 25, 'focus' )
        end )


        addAbility( 'tar_trap', {
            id = 187698,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'spell',
            cooldown = 30,
            passive = true,
            notalent = 'caltrops'
        } )


        addAbility( 'steel_trap', {
            id = 162488,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'spell',
            cooldown = 60,
            passive = true,
            talent = 'steel_trap'
        } )

        addHandler( 'steel_trap', function ()
            gain( 25, 'focus' )
        end )



        addAbility( 'sticky_bomb', {
            id = 191241,
            spend = 0,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'spell',
            cooldown = 25,
            velocity = 20,
            talent = 'sticky_bomb'
        } )


        addAbility( 'throwing_axes', {
            id = 200163,
            spend = 15,
            spend_type = 'focus',
            cast = 0,
            gcdType = 'melee',
            cooldown = 15,
            charges = 2,
            recharge = 15,
            velocity = 40,
            talent = 'throwing_axes'
        } )

        modifyAbility( 'throwing_axes', 'cooldown', genericHasteMod )
        modifyAbility( 'throwing_axes', 'recharge', genericHasteMod )

        
        -- Trueshot
        --[[ Increases haste by 40% and causes Arcane Shot and Multi-Shot to always apply Hunter's Mark. Lasts 15 sec. ]]

        addAbility( "trueshot", {
            id = 193526,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 180,
            min_range = 0,
            max_range = 0,
            toggle = "cooldowns"
        } )

        local ts_qs_ranks = { 10, 20, 30, 38, 45, 52, 58 }

        modifyAbility( "trueshot", "cooldown", function( x )
            return x - ( ts_qs_ranks[ artifact.quick_shot.rank ] or 0 )
        end )

        addCooldownMetaFunction( 'trueshot', 'duration_guess', function ()
            return cooldown.trueshot.duration * 0.7
        end )

        addCooldownMetaFunction( 'trueshot', 'remains_guess', function ()
            return cooldown.trueshot.remains * 0.7
        end )

        addHandler( "trueshot", function ()
            applyBuff( "trueshot" )
        end )


        -- Volley
        --[[ While active, your auto attacks spend 3 Focus to also launch a volley of shots that hit the target and all other nearby enemies, dealing 76,542 additional Physical damage. ]]

        addAbility( "volley", {
            id = 194386,
            spend = 0,
            cast = 0,
            gcdType = "off", -- HekiliTauri 0.2.8: Volley löst laut Spelldaten keinen GCD aus
            talent = "volley",
            cooldown = 1.5,
            min_range = 0,
            max_range = 0,
            nobuff = "volley"
        } )

        -- HekiliTauri 0.2.8: Abklingzeit 1,5 s ist nicht tempoabhängig

        addHandler( "volley", function ()
            if buff.volley.down then
                applyBuff( "volley" )
            elseif buff.volley.up then
                removeBuff( "volley" )
            end
        end )


        -- Windburst
        --[[ Focuses the power of Wind through Thas'dorah, dealing 674,083 Physical damage to your target, and leaving behind a trail of wind for 5 sec that increases the movement speed of allies by 50%. ]]

        addAbility( "windburst", {
            id = 204147,
            spend = 20,
            min_cost = 20,
            spend_type = "focus",
            cast = 1.5,
            gcdType = "spell",
            cooldown = 20,
            min_range = 0,
            max_range = 47.171875,
            toggle = "artifact",
            in_flight = function () return prev_gcd[1].windburst end,
            velocity = 50,
        } )

        modifyAbility( "windburst", "cast", genericHasteMod )

        addHandler( "windburst", function ()
            if equipped.celerity_of_the_windrunners then applyBuff( "celerity_of_the_windrunners" ) end
            if equipped.ullrs_feather_snowshoes and cooldown.trueshot.expires > 0 then cooldown.trueshot.expires = cooldown.trueshot.expires - 0.8 end
            if artifact.mark_of_the_windrunner.enabled then applyDebuff( "target", "vulnerable" ) end
        end )


        -- Wyvern Sting
        --[[ A stinging shot that puts the target to sleep, incapacitating them for 30 sec. Damage will cancel the effect. Usable while moving. ]]

        addAbility( "wyvern_sting", {
            id = 19386,
            spend = 0,
            cast = 1.5,
            gcdType = "spell",
            talent = "wyvern_sting",
            cooldown = 45,
            min_range = 0,
            max_range = 47.171875,
        } )

        modifyAbility( "wyvern_sting", "cast", genericHasteMod )

        addHandler( "wyvern_sting", function ()
            applyDebuff( "target", "wyvern_sting" )
        end )


        addAbility( 'a_murder_of_crows', {
            id = 206505,
            spend = 30,
            spend_type = 'focus',
            ready = 30,
            cast = 0,
            gcdType = 'spell',
            cooldown = 60,
            velocity = 60,
            recheck = function ()
                if spec.beast_mastery then return cooldown.bestial_wrath.remains - 3 end
            end,
            talent = 'a_murder_of_crows'
        }, 131894 )

        modifyAbility( 'a_murder_of_crows', 'id', function( x )
            if not spec.survival then return 131894 end
            return x
        end )

        modifyAbility( 'a_murder_of_crows', 'ready', function( x )
            if spec.survival then
                if not talent.way_of_the_moknathal.enabled or not settings.moknathal_padding then
                    return x
                end

                local ticks = floor( ( buff.moknathal_tactics.remains - refresh_window ) / focus.tick_rate )
                return x + max( 0, 25 - floor( focus.regen * ticks * focus.tick_rate ) ), "focus"
            end
        end )

        addHandler( 'a_murder_of_crows', function ()
            -- if settings.moknathal_padding and talent.way_of_the_moknathal.enabled then gain( max( 0, 25 - focus.regen * max( 0, buff.moknathal_tactics.remains - gcd ) ), 'focus', true ) end
            applyDebuff( 'target', 'a_murder_of_crows', 15 )
        end )

    end


    storeDefault( [[SimC Survival: CDs]], 'actionLists', 20171128.180630, [[d0Z8faGEqjAtuPAxuyBKs0(aLQVrqMnqZhuXnb0Pv42GCzv7ek7vA3eTFHgfPKgguzCksL7rkLHQiLgSGHtfhIkLCkQuCmk6WkTqfvlLuSyeTCsEiOQvPifltr8CQAIGsAQeyYiz6qUib16OsPEgOsxhHnckHTsQ0MrQTROmnsj8BrFgGVtkvJurQ6POgnu18aLYjjv8ykDnfjNNu1Fj0RPsoiO4AwbLH1tVeGOoVm2c9Y8ac(yGjuZgZwq3ogGhw9L1CWV(xSj4mfY0CY0zyc3P0ctZYSvnCqLldJfnsPVckMzfuwy5scEQoVmBvdhuz60s4nSek1LOya20wmaxCLHHCaoq6lVk7kVikvQlrL1rsnSlkvLLP8LbMu6UkSf6LlJTqVmmk7kFmiivQlrL1CWV(xSj4mfYexzn3Nek79vqrLHh)TUaMZo0LOswgysHTqVCrfBsfuwy5scEQoVmBvdhuzscAAJ17ClsmPfr4V4xaG3GWPmmKdWbsFzYR8x5Aibuwhj1WUOuvwMYxgysP7QWwOxUm2c9YZVYFLRHeqznh8R)fBcotHmXvwZ9jHYEFfuuz4XFRlG5SdDjQKLbMuyl0lxuXGBfuwy5scEQoVmBvdhuzscAAJ17ClsmPfr4V4xaG3GWPmmKdWbsFzsWmPePju6lRJKAyxuQklt5ldmP0Dvyl0lxgBHE55GzsfdWccL(YAo4x)l2eCMczIRSM7tcL9(kOOYWJ)wxaZzh6sujldmPWwOxUOIPfvqzHLlj4P68YSvnCqLjjOPnwVZTiXKweH)IFbaEdcNyW9yqRXajbnTb5v(RCnKamiCIb4aNyGKGM2GemtkrAcLEdcNyWnLHHCaoq6l7KOrklRJKAyxuQklt5ldmP0Dvyl0lxgBHE5PnrJuwwZb)6FXMGZuitCL1CFsOS3xbfvgE836cyo7qxIkzzGjf2c9YfvSPQGYclxsWt15LzRA4GkBZeKk1U0akLaY0FrYb6gw8RcW9XG2IbCXG7XajbnTbukbKP)I0ek9gQdTdPpgG9yaUXW0edaSuXG7XGwJbBMGuP2LgR35wKyslIWFXVaaVH6q7q6JbypgMkgCpgCRyGKGM2y9o3IetAre(l(fa4niCIb3uggYb4aPVSxUUUiEcj6QY6iPg2fLQYYu(YatkDxf2c9YLXwOxMLRRhdtpHeDvznh8R)fBcotHmXvwZ9jHYEFfuuz4XFRlG5SdDjQKLbMuyl0lxuX0YkOSWYLe8uDEz2QgoOYRfnMDrOucit)fPju6Jb3JbTgd2mbPsTlnGsjGm9xKCGUHf)QaCFmOTyaxmah4edKe00gqPeqM(lstO0BOo0oK(ya2IbtZyWnLHHCaoq6lVENBrIjTic)f)ca8L1rsnSlkvLLP8LbMu6UkSf6LlJTqVmmENBrXqshdi8pgeEba(YAo4x)l2eCMczIRSM7tcL9(kOOYWJ)wxaZzh6sujldmPWwOxUOIkZo3owWbSCrJuwSjtnvrTa]] )

    storeDefault( [[SimC Survival: AOE]], 'actionLists', 20171128.180630, [[dCJpdaGEOeTjjPSlLKxRKAFss1Sf18Hk1nf42k1oLyVu7gv7NO(jucddkghekdMidxqhusCkOsogIwiPYsHOfJslNKhIIEkyzi06Gq1eHqmvLyYqA6kUiPQNl0LvDDu4BqWwHQSzOuTDj1HLAAqP8zjjNMWHGq6zqfgnPy8qjDse0Jf5AiW5jL(ns)fQQrbv0M0lgqKJ9MrESodLEFdGyZuwcyOQf1DgXLLQGf6nG853X7crmKiqsseXwrIdcWgjPbiPeHJbdvsJGYJEXfsVyqpVzZh16muHvKfJwdSmMKMR0AGqoQi1dvzGt53qaffVwv69nyO07BqhJjP5kTgq(874DHigseiXya5JugQ0JEXJbMAEADaT(7ZhZAiGIw69n4XfIEXGEEZMpQ1zaskr4yarLLgrATGxLHkSISy0Ai15rrdJgiKJks9qvg4u(neqrXRvLEFdgk9(gy25rrdJgq(874DHigseiXya5JugQ0JEXJbMAEADaT(7ZhZAiGIw69n4XfC4fd65nB(OwNHkSISy0A4ynmtJI6J)O6qdeYrfPEOkdCk)gcOO41QsVVbdLEFd6XAyMgf1xwAr1Hgq(874DHigseiXya5JugQ0JEXJbMAEADaT(7ZhZAiGIw69n4XfS5fd65nB(OwNbiPeHJbCklnD(8zv8QWZh8JJGx1QZB28rLLQMSekDwfVk88b)4i4vTsDSREutZMVSeUKLWnULLWPSuNgr9X)8VfpklvDzjcKLWLHkSISy0Ai1Q6BGqoQi1dvzGt53qaffVwv69nyO07BGzRQVbKp)oExiIHebsmgq(iLHk9Ox8yGPMNwhqR)(8XSgcOOLEFdE8yacFs0zbw2JGYDHibe4Xg]] )

    storeDefault( [[SimC Survival: default]], 'actionLists', 20180317.095948, [[d4JUjaGEsQwMs0UuQY2erY(ijQMjjHFty2OCAf3uKoVsLVbv8qL0oHYEL2nr7hIFkIuddv14ijYHPAOIiAWQQHtPCqi5uKsDmLY5uQkTqOQwkPyXKQLtXIqv8uWJf16GknrOkmvvPjJktxLlQk6QKeLNbvPRtj)fsTvuL2SQW2jXLrMLsvX0GQOVRuvDBbVwegnLQpReojjLNl01er19ijDireoUikJIuYDRVfWd6HBXUIFbWgLhNnQ73iKfBzYtEbneJ8ivSL83WzBBPkT3MkXpPWBbiBgBxHcOY3iKX(wST(w4P01zexXVaKnJTRGwiFkzwJnBe3EpmJ6QlIOFmYfK5mUnKV2fqPpS52vqXnJRZOcR2PCIuHcfi5v9cPcoEDdMhOcpmJ6QlIptM1yZgXvaZdub4egc5ZRZSOcOmlIfKEGu9HzuxDr8zYSgB2iU9rXzwKQArjZASzJ42BdV4WhpXR2f0qmYJuXwYFdNn(f0qrHLjtX(2RGAsUj7NWuqkKuVITSVfEkDDgXv8lazZy7kOfY)CgjV92VVdT4b6ZoHoisi9ZUZ2JKUoJ4q(AxaL(WMBxbf3mUoJkSANYjsfkuGKx1lKk441nyEGkeejEDgjpIRaMhOcWjmeYNxNzriFT20UakZIybPhivdIeVoJKhXTpkoZIuvRZzK82B)(o0IhOp7e6GiH0p7oBps66mIt7cAig5rQyl5VHZg)cAOOWYKPyF7vqnj3K9tykifsQxXWBFl8u66mIR4xaL(WMBxbRiHEokelOMKBY(jmfKcjvivWXRBW8avOaMhOcQSiH8v7OqSGgIrEKk2s(B4SXVGgkkSmzk23EfwTt5ePcfkqYR6fsfCyEGk0Ry4zFl8u66mIR4xaYMX2vOak9Hn3Ucbl1vNrfutYnz)eMcsHKkKk441nyEGkuaZduHul1vNrf0qmYJuXwYFdNn(f0qrHLjtX(2RWQDkNivOqbsEvVqQGdZduHEfl59TWtPRZiUIFbiBgBxbf3mUoJ2lis86msEexbu6dBUDfYoJH2Z3iKOzt8kSANYjsfkuGKx1lKk441nyEGkuaZduHvNXq(OY3iKiFvmXRakZIybPhiv5bMWkYhSmkJIZWf5hejs9rE(i5PGgIrEKk2s(B4SXVGgkkSmzk23EfutYnz)eMcsHKkKk4W8avaMWkYhSmkJIZWf5hejs9rE(i7vSKQVfEkDDgXv8lGsFyZTRq2zm0E(gHenBIxb1KCt2pHPGuiPcPcoEDdMhOcfW8avy1zmKpQ8ncjYxft8q(ATPDbuMfXcspqQYdmHvKpyzugfNHlYFfpI8uqdXipsfBj)nC24xqdffwMmf7BVcR2PCIuHcfi5v9cPcompqfGjSI8blJYO4mCr(R4rSxXWPVfEkDDgXv8lazZy7k45Bui0KKcdfr(QCvr(4Tak9Hn3UczNXq75Bes0SjEfwTt5ePcfkqYR6fsfC86gmpqfkG5bQWQZyiFu5BesKVkM4H81AP2fqzweli9aPkpWewr(GLrzuCgUiFuj9tEkOHyKhPITK)goB8lOHIcltMI9Txb1KCt2pHPGuiPcPcompqfGjSI8blJYO4mCr(Os6N9kMk13cpLUoJ4k(fGSzSDfscKVNVrHqheYfcrKq)WYSRak9Hn3UczNXq75Bes0SjEfwTt5ePcfkqYR6fsfC86gmpqfka2f7pvWnpgYel(fW8avy1zmKpQ8ncjYxft8q(AHxTlGYSiwq6bsvEGjSI8blJYO4mCr(pggJmrEkOHyKhPITK)goB8lOHIcltMI9Txb1KCt2pHPGuiPcPcompqfGjSI8blJYO4mCr(pggJmXEfBF7BHNsxNrCf)cq2m2UcjbY3Z3OqOdc5cHisOFyz2vaL(WMBxHSZyO98ncjA2eVcR2PCIuHcfi5v9cPcoEDdMhOcfW8avy1zmKpQ8ncjYxft8q(AHNAxaLzrSG0dKQ8atyf5dwgLrXz4I81NJEnZIfKHNcAig5rQyl5VHZg)cAOOWYKPyF7vqnj3K9tykifsQqQGdZdubycRiFWYOmkodxKV(C0RzwSGm9k2g)(w4P01zexXVaKnJTRGNVrHqheYfcrKq)WYSRak9Hn3UczNXq75Bes0SjEfwTt5ePcfkqYR6fsfC86gmpqfkG5bQWQZyiFu5BesKVkM4H81k5AxaLzrSG0dKQ8atyf5dwgLrXz4I81NJss7EK4PGgIrEKk2s(B4SXVGgkkSmzk23EfutYnz)eMcsHKkKk4W8avaMWkYhSmkJIZWf5RphLK29i1RxbmpqfGjSI8blJYO4mCr(C0d3ID9Ab]] )

    storeDefault( [[SimC Survival: precombat]], 'actionLists', 20171128.180630, [[dqdbeaGEIu1UKO02isLzlQBsIBtv7KI9I2nH9lrgMQyCejzOKuAWIKHlLoOe6yq1ZLQfkIwQuSyIA5K6Huspf8yOSoIuAIKumvk1KL00HCrj43Q8msQCDsYYuvTvvL2SevBNi(irsDyHptK40uzKeP4BIuJwegpjvDsvj)Ls01OeoVQuttIIlR8AvftCAtqnR8qvgXKemHFeaN3APuGkTeNKilTLs1Qh25LdeHMLx0hn)p4PXX)LQYIRolkdoobat7Areiued5orN20GtBcfeHCEvMKqrzx2HEtORY7pHLTdr4LO6Wc0PjioXiOC1VH2e(rGGj8JG1iNlLsTdvkfoHMLx0hn)p4PXFi0S(PsJToTjIG1ed7JYjz(jquMGYvnHFeiIMFAtOGiKZRYKekk7Yo0BcThYDccVevhwGonbXjgbLR(n0MWpcemHFeu7HCNGqZYl6JM)h804peAw)uPXwN2erWAIH9r5Km)eiktq5QMWpcerJ6OnHcIqoVktsOOSl7qVjm13MVUtYSePJwcVevhwGonbXjgbLR(n0MWpcemHFekO(281DswPu26OLqZYl6JM)h804peAw)uPXwN2erWAIH9r5Km)eiktq5QMWpcertzOnHcIqoVktsOOSl7qVj0rBzlr6OLWlr1HfOttqCIrq5QFdTj8Jabt4hbaTLlLYwhTeAwErF08)GNg)HqZ6Nkn260MicwtmSpkNK5Narzckx1e(rGiASG2ekic58QmjHIYUSd9Mqvhs5e9YD6zPu0te1r4LO6Wc0PjioXiOC1VH2e(rGGj8JGA0HuorVCNELsj16jI6i0S8I(O5)bpn(dHM1pvAS1PnreSMyyFuojZpbIYeuUQj8Jar0iD0MqbriNxLjjuu2LDO3ese627eeEjQoSaDAcItmckx9BOnHFeiyc)iinHU9obHMLx0hn)p4PXFi0S(PsJToTjIG1ed7JYjz(jquMGYvnHFeiIicq7WCr2j9bYDcA(TWcIib]] )

    storeDefault( [[SimC Survival: fillers]], 'actionLists', 20171128.180630, [[dieOlaqikv1LuffBcjvJsrCkQQwfLkELQO0TOev7cPmmvLJrvwgvLNbLKPrPsxdjLTPkc(MQuJtvKCoOKQ1PkcnpvrL9rjkhKuXcrsEOQWevfvDrvjBekP8rvruNKuPzQkICtj1ovQLIepf1uvvTvkH9k(RI0Gj6WsTys5XuzYk5YGntQ6ZivJMs50u8Ajz2kCBOA3e(nIHROoUQi1YH8CjMUkxhk2oL03PeX4PePZdLA9uQY8HsSFsoE5p8Zd6BmJlufE34qy2G)qjzmiRgR94jQK6nJbGkHPadOlq2((8E7557PO5HvuZUEEHzhYmFHdRJ7merj)z7L)WVeT2awHQWSdzMVWoczSiwIGgorqNqkWunZb0C2AeDOOKpNsIvH1rZmmh2H1pArLrqFA5qMkiSUILX1hbfwqeq4AYYIgTBCiC4DJdHXAJwuze0vs(qMkimfyaDbY23N3BVVWuGcbdYbL8Nl8dBGRQMyfWbXfTW1K1UXHW5Y2x(d)s0AdyfQcRJMzyoSdxMn3ze0N6iAOoSUILX1hbfwqeq4AYYIgTBCiC4DJdH5zZDgbDL8brd1HPadOlq2((8E79fMcuiyqoOK)CHFydCv1eRaoiUOfUMS2noeox2yv(d)s0AdyfQcRJMzyoSdVqnDIOO3GGP0rGOxqyDflJRpckSGiGW1KLfnA34q4W7ghc)8OMoru0BqGs(KrGOxqykWa6cKTVpV3EFHPafcgKdk5px4h2axvnXkGdIlAHRjRDJdHZLTDZF4xIwBaRqvy2HmZxyeOhbfBT2ausSGfL0(k5zCvgb9W6OzgMd7WJ2bO(GW6kwgxFeuybraHRjllA0UXHWH3noe(j1oa1heMcmGUaz77Z7T3xykqHGb5Gs(Zf(HnWvvtSc4G4Iw4AYA34q4CztT8h(LO1gWkufMDiZ8fwdJE90oFEt9npfS0zsbwt1pArfnmZkj1vs7RKwBKP1ganCs1FpaXbRW6OzgMd7WOE(iOPLdzQGW6kwgxFeuybraHRjllA0UXHWH3noeMspFeKsYhYubHPadOlq2((8E79fMcuiyqoOK)CHFydCv1eRaoiUOfUMS2noeox2pH8h(LO1gWkufMDiZ8fEIsE9aehTcGMbXnTCgbDAGO1gWsjPUsAFLCroAfandIBA5mc60oJRYiORK(dRJMzyoSdJ65JGMwoKPccRRyzC9rqHfebeUMSSOr7ghchE34qyk98rqkjFitfOKt88hMcmGUaz77Z7T3xykqHGb5Gs(Zf(HnWvvtSc4G4Iw4AYA34q4Cz)o)HFjATbScvHzhYmFHrGEeuS1AdqjXcwus7RKNXvze0dRJMzyoSdxoagtpuphwxXY46JGcliciCnzzrJ2noeo8UXHW8bWqj)r9CykWa6cKTVpV3EFHPafcgKdk5px4h2axvnXkGdIlAHRjRDJdHZL9tL)WVeT2awHQWSdzMVWiqpck2ATbOKyblkP9vYZ4Qmc6H1rZmmh2HD94qK5syDflJRpckSGiGW1KLfnA34q4W7ghc)OhhImxctbgqxGS995927lmfOqWGCqj)5c)Wg4QQjwbCqCrlCnzTBCiCUSX65p8lrRnGvOkSoAMH5WomyPZdsXyfMEOEoSUILX1hbfwqeq4AYYIgTBCiC4DJdHFzPZdsXyfuYFuphMcmGUaz77Z7T3xykqHGb5Gs(Zf(HnWvvtSc4G4Iw4AYA34q4Cz79L)WVeT2awHQWSdzMVWwBKP1gan9iJ9ShP86PXyMNHLssDLCroAJ2bO(aAiqpck2ATbOKuxjNOK6jomfAomieioL0YuYjk5eLKAFk5ZQK29tj9RKwUsorjNOKoczSiwIGM(rlQmc6tlhYub0qaEBefL8zus6ULs6xjTJsorj1tCyk0qaDqOK2rjP7wkPFL0Vs6xj9hwhnZWCyhwdZ5SbiSdRRyzC9rqHfebeUMSSOr7ghchE34qyQWCoBac7WuGb0fiBFFEV9(ctbkemihuYFUWpSbUQAIvahex0cxtw7ghcNlBpV8h(LO1gWkufMDiZ8f2AJmT2aOPhzSN9iLxpngZ8mSusQRKlYrB0oa1hqdb6rqXwRnaLK6k5eLupXHPqZHbHaXPKwMsorjNOKu7tjFwL0UFkPFL0YvYjk5eL0riJfXse00pArLrqFA5qMkGgcWBJOOKpJss3Tus)kPDuYjkPEIdtHgcOdcL0okjD3sj9RK(vs)kP)W6OzgMd7WUgzfcRRyzC9rqHfebeUMSSOr7ghchE34q4hnYkeMcmGUaz77Z7T3xykqHGb5Gs(Zf(HnWvvtSc4G4Iw4AYA34q4Cz75l)HFjATbScvH1rZmmh2H1pArLrqFA5qMkiSUILX1hbfwqeq4AYYIgTBCiC4DJdHXAJwuze0vs(qMkqjN45pmfyaDbY23N3BVVWuGcbdYbL8Nl8dBGRQMyfWbXfTW1K1UXHW5Y2dRYF4xIwBaRqvy2HmZx4jkP1gzATbqdNu93dqCWsjPUsQHrVEA4KkrF26X0RDNXvOHa82ikk5ZPK0DlL0okPDvs)kjwWIsorj1tCyk0CyqiqCkPLPKtuYjk5BQPKwUsQN4WuOHa6GqjTJss3Tus)kPFL0FyD0mdZHDyupFe00YHmvqyDflJRpckSGiGW1KLfnA34q4W7ghctPNpcsj5dzQaLCIp)HPadOlq2((8E79fMcuiyqoOK)CHFydCv1eRaoiUOfUMS2noeoxUW8m4m9WyV(mer2(Og1YLa]] )

    storeDefault( [[SimC Survival: mokMaintain]], 'actionLists', 20171128.180630, [[dmdJbaGEGs7ss9AOA2aMpi6Mq42Q0oHYEv2nj7hXOiQggvYVjmyKgUu6GGsNIkCmPAHeflfuTyQQLtQhckEkQLbrRtsYebIMkKAYsX0fUiqQll66uLTcKSzISDQOdt5BGutdOyEGKXjj1JLy0uPoTQojq4zGW1KeNNO0FHKVdu9Cv86d9yqMsMhqmzgJz3Cm)xyiu2t78DAavrOxboc7vH9QXWtG0o5Wq6QdDVJS66oevatVpMl6Vngpg2s8c1zOhwFOhdAL5dKntMXCr)TXy5eQVNKu9vGRSWTbGkSs8LtToV2RoekueQCcvN(EssOa)vncWjuhekKqsOYjuFpjP6RaxzHBdavyL4lN6tyfCcfkcfcc1bH6ymS(pWhYowBTHqJ6e6hphdcvZxSqOhReQCmcrdOmnMDZXJXSBogU1gcnHYH(XZXWtG0o5Wq6QdD31y45r4Pl5zOxmgg3zbhHWzEtvm)Xieny2nhVyXyUnlVb8G1IxOggYkvwSb]] )

    storeDefault( [[SimC Survival: bitePhase]], 'actionLists', 20180317.095948, [[dq0hlaqicv5sQkP2eHknkusNcLyvQkvVsvjAwGQu3sHOAxKIHbshJswgPQNbQQPPqexJuQ2MQsY3uvzCQkLZPqcRtHunpqvY9uiSpcv1bvvSqvv9qf0evvcxeuzJkK0hvirNKqzMkKYnPu7uvgQcrzPOupfzQGyRKs2R4VQWGPQdl1Ij4Xsmzv6YqBgf9zqz0KkNMKxtiZws3wr7gv)wPHJclNONtX0bUUkA7kW3jLY4juX5vOwVcrA(GQy)u5yfiH(cKzFwb5FiIbwuDvnsBGA55Px7ApeBSITbZtpuRFww6)MgRVb9RGFiQivmaHc9Paul3ei5zfiHGJ3cv8M)HOIuXaeQSB9UAJRzUCy7AWdbfa1u01syOX5hHZd)qFeuvfyCO5YHTRbpeuamKy8RQ0GvgIVCmK9E1QLVEIHc96jgYE5W21Go)FfadXgRyBW80d16Nf0qSrZEklOjqci0qDyrK9oaNiheHq2791tmua5PpqcbhVfQ4n)drfPIbiKWjtMAMlh2Ug8G5PCSgjoBf348IVZZQZdRCD(V78S68LDR3vBCnZLdBxdEiOaOMIUwcdno)x68woploplH(iOQkW4qmRnxKId7WaKkryiX4xvPbRmeF5yi79QvlF9edf61tm0OwBUifhMZtaPsegInwX2G5PhQ1plOHyJM9uwqtGeqOH6WIi7DaoroicHS37RNyOaYd(bsi44TqfV5FiQivmaH6cqnapMlh2Ug8G5PCCOpcQQcmo0C5W21Ghckagsm(vvAWkdXxogYEVA1YxpXqHE9edzVCy7AqN)VcGopRwSeInwX2G5PhQ1plOHyJM9uwqtGeqOH6WIi7DaoroicHS37RNyOaYBKeiHGJ3cv8M)HOIuXaeIvNx8C(bTu1cvuZCfbPRihGxNhEGhNNvNx4KjtnZveVb666bOlavXOrIZwXnoV478S68WkxN)7opRo)3C(V25HVZZIZZIZZIZZIZlUoV458cNmzQPnmWc4yzEa0HhydRIAoze6JGQQaJdX8uo(yzEa0HhydRIHgQdlIS3b4e5GieYEVA1YxpXqHE9ednQNYXo)Y05b6qNhUgwfd9rcZesXbOuEYaCOMt8QAaocl4TIdqP8Kb4qXCeLDR3vBCnZLdBxdEiOaOMIUwcdnJa(Wd8WkqvezoK4SvC41iSexHtMm1mxr8gORRhGUaufJgjoBf3aVGQ5hlHyJvSnyE6HA9ZcAi2OzpLf0eibesm(vvAWkdXxogYEVVEIHcipThiHGJ3cv8M)HOIuXae6Uan1UGYgGAKitjA01cv05fxNNvNN5wonAkNsjYboV478S68S68AhQZ)Lop81UZZIZpYDEwDEwD(YU17QnUgM1MlsXHDyasLiuJeNTIBC(V25HvUoplo)3DEwDEMB50OrIWqUZ)DNhw568S48S48S48Se6JGQQaJdv7ckBagsm(vvAWkdXxogYEVA1YxpXqHE9ednADbLnadXgRyBW80d16Nf0qSrZEklOjqci0qDyrK9oaNiheHq2791tmua59vbsi44TqfV5FiQivmaHeozYudqV1HEghO4Wyn49GzT5I0CYi0hbvvbghs2maR8WaKkryiX4xvPbRmeF5yi79QvlF9edf61tme7MbyLopbKkryi2yfBdMNEOw)SGgInA2tzbnbsaHgQdlIS3b4e5GieYEVVEIHciVFbsi44TqfV5FOpcQQcmoKHHcauCyhLvq2HeJFvLgSYq8LJHS3RwT81tmuOxpXqedfaO4WC(HRGSdXgRyBW80d16Nf0qSrZEklOjqci0qDyrK9oaNiheHq2791tmua59TajeC8wOI38p0hbvvbgh6kByl3WujXdysK3xmKy8RQ0GvgIVCmK9E1QLVEIHc96jg6lKnSLByQKOZpkLiVVyi2yfBdMNEOw)SGgInA2tzbnbsaHgQdlIS3b4e5GieYEVVEIHciVrrGecoEluXB(h6JGQQaJdzaiwpaYMriX4xvPbRmeF5yi79QvlF9edf61tmebqS68qKnJqSXk2gmp9qT(zbneB0SNYcAcKacnuhwezVdWjYbriK9EF9edfqEwqdKqWXBHkEZ)qFeuvfyCO(yEkVO8yzEuKR2mHeJFvLgSYq8LJHS3RwT81tmuOxpXqFCE7t5fLo)Y05hkxTzcXgRyBW80d16Nf0qSrZEklOjqci0qDyrK9oaNiheHq2791tmua5zzfiHGJ3cv8M)HOIuXaes8CEGQisXHf6JGQQaJdv6kqUmmHeJFvLgSYq8LJHS3RwT81tmuOxpXqd7kqUmmHyJvSnyE6HA9ZcAi2OzpLf0eibeAOoSiYEhGtKdIqi79(6jgkG8S0hiHGJ3cv8M)H(iOQkW4qO4WOUg1a8aiBgHeJFvLgSYq8LJHS3RwT81tmuOxpXqWjomQRrnaDEiYMri2yfBdMNEOw)SGgInA2tzbnbsaHgQdlIS3b4e5GieYEVVEIHcipl4hiHGJ3cv8M)HE9ednSRvN)tbOwUZpAkdievKkgGqHyJM9uwqtGeqOpcQQcmouPR1JUaul)OQmGqIXVQsdwzi(YXqSXk2gmp9qT(zbnK9EF9edrQ5qNNoLdud66O78mv1kknbeqOxpXqKAo05Pt5a1GUo6oVGcGJmDTbdiba]] )

    storeDefault( [[SimC Survival: biteTrigger]], 'actionLists', 20171128.180630, [[dqZicaGEHqBseSlrYRfI2NqvZKaz2qCtP42s1ovXEP2nQ2VGHjjJJqXGj1WjKdQsCmuSqvklLGwmKworpuLQNISmjSocutvsnzuA6Q6IQK(gbCzW1fPEmjBvO0HvA7IOZlKCAO(SuAEcv(TIVtO0OLOMMqQtkuSkcvUMi09iu1ZecEUO(RezZ4Atx5lkcWAutNTdMiC)EqtPLjXjxebh0O4hQL42wqAsiGaBg8POIragMcXKIXejcu4fbhX9Xd3NIet00f1JhE21(W4Atx5lkcW6BMiLel6njH(I55GoUGMj6GoHGodFj0HNoN6XGSOQu0IubD8bDvqNqqRMbHDelpvF4TZKHsO4hsjH(I55GoUGUvXg0IlOJGPlOye8hLjKvbY9btXWzXQ9hPj(WbtndBSR8SDWKPZ2btcAvGCFWKqab2m4trfJamvMec5jTubzx7309YGkYMjj0b(Butnd7z7Gj)(u4Atx5lkcW6BMiLel6nPkVYwih0Xl(GUW0fumc(JYuF4TZKHsO4hmfdNfR2FKM4dhm1mSXUYZ2btMoBhm1m82zYqqFd)GjHacSzWNIkgbyQmjeYtAPcYU2VP7LbvKntsOd83OMAg2Z2bt(9BIusSO3KFB]] )

    storeDefault( [[SimC Marksmanship: patient sniper]], 'actionLists', 20180424.164121, [[dCKxLaqiivweffLlbvfztssJsbDkfyvuuIxrrvZIIkDlkkLDPOHrGJPQSmjXZOOIPbvvDnOQY2GQs9nvqJdQk5CqvrToOQqZJIW9OiAFqvoifPfQc8qvitKIIuxufvNesvReQkyMuueUjHANsQHsrr1sHuEQstfsARQO8vkksElfLQ7srjTxs)fkdw0HLAXq8yQmzjUmYMPWNjKrRQ60GEnKy2u1TvPDJYVr1WHklNONtPPdCDvz7k03vrgpffoVkuRNIIO5tq7xy9trv3ZznINkkIUMPjJ(5b6b6w3xs3fEpksXTef7Tz2Fio8XiX1aiXarAzqCKux0ip1wsRRi4dFjWC(WxZpZb)mh8VIURtcXb0vxtDaiNzvu16pfvDpN1iEQOhO76KqCaDhgjO9edmTWcDcYkK0ojwJ4PsKvJ0X5(c)eBAHf6eKviPDA88Emj5(BPicdaVuKMiYcH8mmMJppJKnc0dbhpL0THmBKdISzLid8HHr64CFHFInTWcDcYkK0onEEpMKC)TueHbGxkYbrYLrg4ddJSqipdJ54ZZizJa9qWXtjDBiZg5aDnfb6HGJ1DSLWgXt6IEwb6AaxQlJZiDfZlN1Y6(s6o(8mStqwHFs36(s6k0zyiqGZzyy2xaxsrEw7FKzvOuxtLIS6Y6lzYXNNHDcYk8tMlhNjTeaAyUJT)rM0X5(c)eBAHf6eKviPDA88Emj5(BPicdaVK5o2(hHrElzYcH8mmMJppJKnINMs62qM1CDCwbcGCMjbTNyGPfwOtqwHK2jXAepvQ64CFHFInTWcDcYkK0onEEpMKC)TueHbGxYefc5zymhFEgjBepnL0THmRUOrEQTKwxrW3HFc0fnYYFshzvuvGUh9toueZhPlXakIUI5L6(s6QaTUIIQUNZAepv0d0DDsioGUTda5SzdVubZ(ZbZXNNH5AlWQRPiqpeCSUJTe2iEsx0Zkqxd4sDzCgPRyE5Sww3xs3XNNH1WlMRTaRU7p)KyEbAajPvr0TUVKUcDggce4CggM9fWLuKN1(hzwfkJC43aDnvkYQlRVKjhFEgwdVyU2cSMlhNjTeWChB)Jmz7aqoB2WlvWS)CWC85zyU2cS6Ig5P2sADfbFh(jqx0il)jDKvrvb6E0p5qrmFKUedOi6kMxQ7lPRc0AZrrv3ZznINk6b6Uojehq3XwcBepnhFEg2jiRWpfPjISDaiNnB4Lky2Foy6AladaVuKcfg5ylHnINMJppd7eKv4NIeVihBjSr80C85zyn8I5AlWgPzjY2bGC2SHxQGz)5GjzgK7bima8srA(if5krA(ifm)01ueOhcow3XwcBepPl6zfORbCPUmoJ0vmVCwlR7lPRRzyICfD3F(jX8c0assREGU19L0vOZWqGaNZWWSVaUKI8S2)iZQqzKdRmqxtLIS6Y6lzsxZWe5kM7y7FKjhBjSr80C85zyNGSc)KjAhaYzZgEPcM9NdMU2cWaWlju4ylHnINMJppd7eKv4NWBSLWgXtZXNNH1WlMRTaRzPDaiNnB4Lky2FoysMb5EacdaVK5f5kZBBgMxW8tx0ip1wsRRi47Wpb6Igz5pPJSkQkq3J(jhkI5J0LyafrxX8sDFjDvGwJ)kQ6EoRr8urpq31jH4a6cAPicmbWlHb4yfifPjICSLWgXtZXNNHDcYk8trwnY2bGJegXOlKSrAYi)01ueOhcowxx79yTda5mmp0c0f9Sc01aUuxgNr6kMxoRL19L0v36(s6k0zyiqGZzyy2pQ9(in1bGCwKMjGwGzvOuxtLIS6Y6lzsZSfEpksXTef7Tz2Fio8XibTuebkqYmtx0ip1wsRRi47Wpb6Igz5pPJSkQkq3J(jhkI5J0LyafrxX8sDFjDx49Oif3suS3Mz)H4WhJe0sreOajfO14NIQUNZAepv0d0DDsioGUoo3x4NytCqs6Gmry2Foy(Wfz1iBhaosyeJUqYgPjJ8lYQromYcH8mmMJppJKnINMpCrwnsKNHXC85zKSr80us3gYSrAIi)ICGUMIa9qWX6IdsshKjcZ(Zb6IEwb6AaxQlJZiDfZlN1Y6(s6QBDFjDnZHK0bzIIC)5aDrJ8uBjTUIGVd)eOlAKL)KoYQOQaDp6NCOiMpsxIbueDfZl19L0vbAn(wrv3ZznINk6b6UojehqxhN7l8tSjoijDqMim7phmF4ISAKTdahjmIrxizJeVi)ISAKfc5zymhFEgjBepnF4ISAKdJCyKOlsKNHXeiFK9NdMpCrwnsdU7zNUNusmqK4fj(sqKvJCyKfc5zymhFEgjBepnL0THmBKMiYVifkmYcH8mmM)pgGKwSBlrz(Wf5GihePqHromsKNHXeiFK9NdMpCrwnsdU7zNUNusmqK4f5Na8lYQrwiKNHXC85zKSr80us3gYSrAIiX3roiYb6Akc0dbhRloijDqMim7phOl6zfORbCPUmoJ0vmVCwlR7lPRU19L01mhsshKjkY9NdIC43aDrJ8uBjTUIGVd)eOlAKL)KoYQOQaDp6NCOiMpsxIbueDfZl19L0vbA9HkQ6EoRr8urpq31jH4a62oaCKWigDHKns8I8lYQrcApXatGe6qbZ(ZbtI1iEQez1ileYZWyo(8ms2iEAkPBdz2iXlsxBbya4LISAKdJe5zymTedazK3IzHI(btlODOejEMmY2bGJegXOlKSrAwIe)IuOWirEggtlXaqg5TywOOFW0cAhkrA(ihgz7aWrcJy0fs2iXNISsKdIeViRiisHcJCyKwcGHWzp7eajzfbyvW5IeVifez1irxKipdJjOIaSk4WCsia6ApwdVubR03wenF4ISAK4K04SHxQGz)5GihePqHrI8mmMEUdfSMvW88UmF4ISAKTdahjmIrxizJ0erAoroqxtrGEi4yDB4Lky2Foqx0Zkqxd4sDzCgPRyE5Sww3xsxDR7lPRPWlvIC)5aDrJ8uBjTUIGVd)eOlAKL)KoYQOQaDp6NCOiMpsxIbueDfZl19L0vbAn(srv3ZznINk6b6Uojehq32bGJegXOlKSrIxKF6Akc0dbhR7TLOqfm7phOl6zfORbCPUmoJ0vmVCwlR7lPRU19L0vClrHkrU)CGUOrEQTKwxrW3HFc0fnYYFshzvuvGUh9toueZhPlXakIUI5L6(s6QaTgFwrv3ZznINk6b6Uojehq32bGJegXOlKSrIxKFrwnYHrI8mmM3wIcKjcd0sreWoF4IuOWirEggtG8r2Foy(Wf5aDnfb6HGJ19(8aO9Nd0f9Sc01aUuxgNr6kMxoRL19L0v36(s6k(5bqZ2(Zb6Ig5P2sADfbFh(jqx0il)jDKvrvb6E0p5qrmFKUedOi6kMxQ7lPRc06pbkQ6EoRr8urpq31jH4a6o2syJ4P54ZZWA4fZ1wGnste5xKvJeDro2syJ4Pjoo3dzIWm4smCqs6Gmr6Akc0dbhR7jiRG8KwGUONvGUgWL6Y4msxX8YzTSUVKU6w3xsxZuqwb5jTaDrJ8uBjTUIGVd)eOlAKL)KoYQOQaDp6NCOiMpsxIbueDfZl19L0vbA93NIQUNZAepv0d0TUVKUh4BhkrAQuYpPl6zfORbCPUmoJ01ueOhcowxeF7qbRLs(jDrJS8N0rwfvfOlAKNAlP1ve8D4NaDxNeIdO7ylHnINMUMHjYvISAKdJeDro2syJ4Pjoo3dzIWm4smCqs6GmrrkuyKdJSqipdJ54ZZizJ4PPKUnKzJeVif5krwnsdU7zNUNusmqK4fj(c)ICqKdc8bfO1Fvuu19CwJ4PIEGURtcXb0DyKOlYXwcBepnXX5EiteMbxIHdsshKjksHcJSqipdJ54ZZizJ4PPKUnKzJeVif5kroiYQromsqlfrGjaEjmahRaPiXZKr2oaKZMn29jlKeJBG5K8t2PJZ9f(jwKMpYYt2aiNfPqHrcAPicm)P2d(N4CGinrKveePqHrcAPicmbWlHb4yfifPjI8dFh5GiRg5ylHnINMJppdRHxmxBb2inzKc01ueOhcow3g7(KfsIXnWCs(jRUONvGUgWL6Y4msxX8YzTSUVKU6w3xsxtJu8twizKCJipsYpz1fnYtTL06kc(o8tGUOrw(t6iRIQc09OFYHIy(iDjgqr0vmVu3xsxfO1FMJIQUNZAepv0d0DDsioGUTdahjmIrxizJeViRePqHromsqlfrG5p1EW)eNdePjISIGiRgjYZWyI88ElDmnTG2HsKMiYk4xKd01ueOhcowxKwkBrKUONvGUgWL6Y4msxX8YzTSUVKU6w3xs3dAPSfr6Ig5P2sADfbFh(jqx0il)jDKvrvb6E0p5qrmFKUedOi6kMxQ7lPRc06p8xrv3ZznINk6b6Uojehq3cH8mmMJppJKnINMpCrwnsKNHX0ZDOG1ScMN3L5dxKvJCyKOlYXwcBepnXX5EiteMbxIHdsshKjksHcJSqipdJ54ZZizJ4PPKUnKzJeVif5kroqxtrGEi4yDB4Lky2Foqx0Zkqxd4sDzCgPRyE5Sww3xsxDR7lPRPWlvIC)5Gih(nqx0ip1wsRRi47Wpb6Igz5pPJSkQkq3J(jhkI5J0LyafrxX8sDFjDvGw)HFkQ6EoRr8urpq31jH4a62oaCKWigDHKns8I8lYQrwiKNHXC85zKSr80us3gYSrIxKKzqUhGWaWlfz1ihgj6ICSLWgXttCCUhYeHzWLy4GK0bzIIuOWihgPb39St3tkjgis8I8tGGiRgzHqEggZXNNrYgXttjDBiZgjEromsYmi3dqya4LI08rkYvICqKdICGUMIa9qWX62WlvWS)CGUONvGUgWL6Y4msxX8YzTSUVKU6w3xsxtHxQe5(ZbroSYaDrJ8uBjTUIGVd)eOlAKL)KoYQOQaDp6NCOiMpsxIbueDfZl19L0vbA9h(wrv3ZznINk6b6Uojehq32bGJegXOlKSrIxKFrwnYXwcBepnDndtKRez1in4UND6EsjXarA(iDTfGjjrelsZhz7aqoB2WlvWS)CW01waMKerSinrKgC3ZoVTzez1ihgj6ICSLWgXttCCUhYeHzWLy4GK0bzIIuOWileYZWyo(8ms2iEAkPBdz2iXlsrUsKd01ueOhcow37ZdG2Foqx0Zkqxd4sDzCgPRyE5Sww3xsxDR7lPR4NhanB7phe5WVb6Ig5P2sADfbFh(jqx0il)jDKvrvb6E0p5qrmFKUedOi6kMxQ7lPRc06Vdvu19CwJ4PIEGURtcXb0TDa4iHrm6cjBKMmYViRg5WirxKwcGHWzp7eajzfbyvW5IeVifePqHrIUiBhaYzZgEPcM9NdMqgMHhk6hePqHrI8mmMGkcWQGdZjHaOR9yn8sfSsFBr0us3gYSrIxKTda5SzdVubZ(ZbtxBbya4LI08rkYvICqKvJCyKJTe2iEAo(8mSgEXCTfyJeVifePqHr2oaKZMNGScYtAbtidZWdf9dISAKOlslbWq4SNDcGKSYhg(JZfjErkiYbrwnYXwcBepnDndtKRez1in4UND6EsjXarA(iDTfGjjrelsZhz7aqoB2WlvWS)CW01waMKerSinrKgC3ZoVTzez1ihgj6ICSLWgXttCCUhYeHzWLy4GK0bzIIuOWileYZWyo(8ms2iEAkPBdz2iXlsrUsKd01ueOhcow3w6AgHz)5aDrpRaDnGl1LXzKUI5LZAzDFjD1TUVKUMkDnJIC)5aDrJ8uBjTUIGVd)eOlAKL)KoYQOQaDp6NCOiMpsxIbueDfZl19L0vbA9h(srv3ZznINk6b6Uojehqxq7jgyAHf6eKviPDsSgXtLiRg5WileYZWyo(8ms2iEAkPBdz2iXlsxBbya4LIuOWihgjYZWy65ouWAwbZZ7YSWpXISAKTda5S5jiRG8KwWeYWm8qr)Gihe5GiRg5WihBjSr80C85zyNGSc)uKMTihgjzgK7bima8srAwICSLWgXtZXNNH1WlMRTaBKdI0er(fPqHrAWDp7SqgqheePjmzKU2cWKKiIfPqHrI8mmMa5JS)CW8HlYbrwnYHr2oaCKWigDHKnstg5xKcfgPb39St3tkjgis8I8tGGihORPiqpeCSUn8sfm7phOl6zfORbCPUmoJ0vmVCwlR7lPRU19L01u4LkrU)CqKdnNb6Ig5P2sADfbFh(jqx0il)jDKvrvb6E0p5qrmFKUedOi6kMxQ7lPRc06p8zfvDpN1iEQOhO76KqCaDrxKG2tmW0cl0jiRqs7KynINkrwnYHrwiKNHXC85zKSr80us3gYSrIxKU2cWaWlfPqHromsKNHX0ZDOG1ScMN3LzHFIfz1iBhaYzZtqwb5jTGjKHz4HI(brwnYHrIUiTeadHZE2jasYkFy4poxK4fPGifkmYcH8mmM)pgGKwSBlrzw4NyroiYbroiYQroms0f5ylHnINM44CpKjcZGlXWbjPdYefPqHrwiKNHXC85zKSr80us3gYSrIxKKzqUhGWaWlfP5JuKRe5aDnfb6HGJ1THxQGz)5aDrpRaDnGl1LXzKUI5LZAzDFjD1TUVKUMcVujY9NdICi(pqx0ip1wsRRi47Wpb6Igz5pPJSkQkq3J(jhkI5J0LyafrxX8sDFjDvGwxrGIQUNZAepv0d0DDsioGUOlsq7jgyAHf6eKviPDsSgXtLiRg5WihgjYZWy65ouWAwbZZ7Y8HlYQrwiKNHXC85zKSr80SWpXICqKcfg5WihBjSr80C85zyNGSc)uKMiY2bGC2SHxQGz)5GPRTama8srwns0f5ylHnINM44CpKjcZGlXWbjPdYefz1ihgj6ISDaiNnpbzfKN0cMqgMHhk6hePqHrAjagcN9StaKKv(WWFCUiXlsbroiYQromYHrAWDp709KsIbIeViX34xKcfgjYZWycKpY(ZbZhUifkmYHr(fj(uKna0ouW(BlGICqK4f53SY3HrkuyKdJ8ls8PiBaODOG93waf5GiXlYV53HFrwnslbWq4SNDcGKSIam8hNls8IuqKdIuOWiTeadHZE2jasYkFy4poxK4fPGiRgj6I0sameo7zNaijRiaRcoxK4fPGihe5GihORPiqpeCSU3wIcvWS)CGUONvGUgWL6Y4msxX8YzTSUVKU6w3xsxXTefQe5(Zbro8BGUOrEQTKwxrW3HFc0fnYYFshzvuvGUh9toueZhPlXakIUI5L6(s6QaTUYNIQUNZAepv0d0DDsioGUG2tmW0cl0jiRqs7KynINkrwnYHro2syJ4P54ZZWA4fZ1wGnste5xKcfgjYZWycKpY(ZbZhUifkmYXwcBepnhFEg2jiRWpfPjISDaiNnB4Lky2Foy6AladaVuKd01ueOhcow3BlrHky2Foqx0Zkqxd4sDzCgPRyE5Sww3xsxDR7lPR4wIcvIC)5GihwzGUOrEQTKwxrW3HFc0fnYYFshzvuvGUh9toueZhPlXakIUI5L6(s6QaTUsffvDpN1iEQOhO76KqCaDn4UND6EsjXarA(iDTfGjjrels8I0G7E25TnJiRgjYZWy65ouWAwbZZ7YSWpXISAKOlsKNHX0smaKrElMfk6hmF401ueOhcow3gEPcM9Nd0f9Sc01aUuxgNr6kMxoRL19L0v36(s6Ak8sLi3FoiYH43aDrJ8uBjTUIGVd)eOlAKL)KoYQOQaDp6NCOiMpsxIbueDfZl19L0vbADfZrrv3ZznINk6b6Uojehq3HrIUileYZWy()yasAXUTeL5dxKcfg5WirxKipdJ5TLOazIWaTuebSZhUiRgj6Ie5zymbYhz)5G5dxKdICqKvJCyKdJe5zymVTefitegOLIiGD(Wfz1ihBjSr80C85zyn8I5AlWgPjI8lYbrkuyKipdJjq(i7phmF4IuOWiD)TuezXmKTda5S2hjEr(nXNJCGUMIa9qWX6AHf6eKviPvx0Zkqxd4sDzCgPRyE5Sww3xsxDR7lP7cl0jiRqsRUOrEQTKwxrW3HFc0fnYYFshzvuvGUh9toueZhPlXakIUI5L6(s6QaTUc(ROQ75SgXtf9aDxNeIdOB7aWrcJy0fs2inzKFrwnYHrIUihBjSr80ehN7HmrygCjgoijDqMOifkmYcH8mmMJppJKnINMs62qMns8IuKRe5aDnfb6HGJ1TLUMry2Foqx0Zkqxd4sDzCgPRyE5Sww3xsxDR7lPRPsxZOi3FoiYHFd0fnYtTL06kc(o8tGUOrw(t6iRIQc09OFYHIy(iDjgqr0vmVu3xsxfO1vWpfvDpN1iEQOhO76KqCaDBhaosyeJUqYgjEr(fz1ihgj6ICSLWgXttCCUhYeHzWLy4GK0bzIIuOWileYZWyo(8ms2iEAkPBdz2iXlsrUsKd01ueOhcow37ZdG2Foqx0Zkqxd4sDzCgPRyE5Sww3xsxDR7lPR4NhanB7phe5Wkd0fnYtTL06kc(o8tGUOrw(t6iRIQc09OFYHIy(iDjgqr0vmVu3xsxfOaDxCKd2EOzYga5mTUc(H)kqva]] )

    storeDefault( [[SimC Marksmanship: default]], 'actionLists', 20180317.214619, [[daK9iaqiQQIfHQWMqvAuceNsGQzbcPDrvgMI6yG0YarpJQQ00OQQCnHOTrfP8nQQmoqiwhiyEuvvDpHW(eOCqryHOQ8qQktKks6IcjNui1mbH6MIYoj0sfrpLYufkxLks1wPI6TurCxufTxO)kQgSKoSslMk9ysMmOUmYMj4ZuHrlsNwvVwrmBsDBf2Tu)gy4OYXPIelNONJY0v56cA7c47cvNhvvRxG08vK2VeJqXyOfvVUAcgDrZ4i1V6pO79GgfHms)dnNkjSH6d5dTKKMwgHIqodfIm7Vq9ZdAKrcjuicAMs(ChAOLqDpOzymuekgdTO61vtWiFOzk5ZDOroLWNJJG9yexAyqz5msjPRu5TuVv6GopyYnuqWtTS7BhEHCLkVLQca0WG4TNBOGGhJ4sddklNrkjDEHCLkVLQ)uQUHccEmIlnmOSCgPK05fYHwc3x)h)OPaH9rYCwk4ql6g(v7bKO1GMqlda78kf3bHgAI7GqZhiSpswQwk4qljPPLrOiKZq9d6mAjjgiuQiggdp08LsQjzGa0G6dDrldalUdcn8qriXyOfvVUAcg5dTeUV(p(rlKr5)rdgAr3WVApGeTg0eAzayNxP4oi0qtCheAtvccZZkLGGtC6mQuJ(ObJNtLOLK00YiueYzO(bDgTKedekvedJHhA(sj1KmqaAq9HUOLbGf3bHgEOO)IXqlQED1emYhAMs(ChAR6(auo104jwPgSsfYsL3s1nuqWlaqRj(9GbXB0s4(6)4hTaaTM4hTOB4xThqIwdAcTmaSZRuCheAOLKyGqPIyym8qtCheAod0AIF0siDWq7aoCOPianAjjnTmcfHCgQFqNrZsbXZaWVWtsgYhA(sj1KmqaAq9HUOLbGf3bHgEOO)HXqlQED1emYhAMs(ChA3QP(84EsQ(2rolfCEuVUAcUu5TuvaGggeV94EsQ(2rolfCEsASFZkv)VuJSu5TuHj3qbbVaH6MKRRM8K0y)MvQbRuvaGggeV94EsQ(2rolfCEsASFZkvEl1GuQUHccENmKyPGZdgeVl1Ptl1vDFakNAA8eRuJOuHwQbhTeUV(p(rlWk)1vtOfDd)Q9as0AqtOLbGDELI7GqJda0F7ixaiZ5EsQ(2bAjjgiuQiggdp0e3bH2uLGW8Ssji4e7asQuDE1HepNkrlH0bdTEhueCaG(Bh5cazo3ts13oGObwDifXTAQppUNKQVDKZsbNh1RRMG5vbaAyq82J7jP6Bh5SuW5jPX(nZ)JKxnioXU8aH6op(FPF7fzWM5vdItSlpqOUZJ)x63ErgmfaOHbXBpUNKQVDKZsbNNKg73mEdIBOGG3jdjwk48GbX7Ptx19bOCQPXtSiGgC0ssAAzekc5mu)GoJMLcINbGFHNKmKp08LsQjzGa0G6dDrldalUdcn8qXiXyOfvVUAcg5dTeUV(p(rtTAD(QUh056NDOfDd)Q9as0AqtOLbGDELI7GqdnXDqOnvjimpRuccoX3Q1LAc19GUuH4ND8CQeTeshm06DqrWd7h(k1SvoHn2ML(CqOuvaGggeVz8aTKKMwgHIqod1pOZOLKyGqPIyym8qZxkPMKbcqdQp0fTmaS4oi0SF4RuZw5e2yBw6ZbHsvbaAyq8MHhk60WyOfvVUAcg5dntjFUdTB1uFEC79uF5S(5iPh1RRMGrlH7R)JF0uRwNVQ7bDU(zhAr3WVApGeTg0eAzayNxP4oi0qtCheAtvccZZkLGGt8TADPMqDpOlvi(zhpNkl1Gan4OLq6GHwVdkcEy)WxPMTYjSX2S0NdcLk3Ep1xPY6NJK8aTKKMwgHIqod1pOZOLKyGqPIyym8qZxkPMKbcqdQp0fTmaS4oi0SF4RuZw5e2yBw6ZbHsLBVN6Ruz9Zrs8qr)WyOfvVUAcg5dntjFUdn)PuVvt95XT3t9LZ6NJKEuVUAcgTeUV(p(rtTAD(QUh056NDOfDd)Q9as0AqtOLbGDELI7GqdnXDqOnvjimpRuccoX3Q1LAc19GUuH4ND8CQSudcKbhTeshm06DqrWd7h(k1SvoHn2ML(CqOuBqxQC79uFLkRFosYd0ssAAzekc5mu)GoJwsIbcLkIHXWdnFPKAsgianO(qx0YaWI7GqZ(HVsnBLtyJTzPphek1g0Lk3Ep1xPY6NJK4HhAI7GqZ(HVsnBLtyJTzPphekvysyd1hEic]] )

    storeDefault( [[SimC Marksmanship: precombat]], 'actionLists', 20180317.214619, [[dqdtcaGEQs1Uqr51cvZwH5tvPBIk3ffvFtiTtQSxYUHA)cyyOQFRQHsvXGfOHJchuqDmiwOGSuP0IvQLROhIsEkyzkPNlQjsvstvkMSunDvUOq5YixxjonfBffzZOuBhs5XI8vQcnnQc(ovjoSKXrvLrle3MsNes8mQQ6AqsNhs1FPkL3svuRJQile1iigU2dQRTaGbLm1W496mpwUvu9GaVsSRLXPqcAPbvzsUvEe)49hjkZqqf1ve)eaPPHXjqq40zECwnYHOgbXW1EqDfsq4Tzyo0fKxS2h7ng0jafC3KQ7NcWpMeW9DMQPRSKabUYscyvJrGG(qxGGicAPbvzsUvEKOi8cAP8Vmtuwn6eWkcLIZ9OrwcFAlG77UYsc0j3QAeedx7b1vibH3MH5qxaJ)mpwak4Ujv3pfGFmjG77mvtxzjbcCLLe4BInBE(uInBp7ZFMhZCFNcAPbvzsUvEKOi8cAP8Vmtuwn6eWkcLIZ9OrwcFAlG77UYsc0jN)QrqmCThuxHeeEBgMdDbEXG77Lz(eGcUBs19tb4htc4(ot10vwsGaxzjbE0G77Lz(e0sdQYKCR8irr4f0s5FzMOSA0jGvekfN7rJSe(0wa33DLLeOtNaxzjbGXYkqqUAgpBlCoIHHNceKXKsVDxNoja]] )

    storeDefault( [[SimC Marksmanship: cooldowns]], 'actionLists', 20180317.214619, [[d8tnfaqAkTEQiztur4TkvW2OIu7tPkESiVwvQzlQ5dk3eG7Quj(gsX9ufANGSxPDtQ9tYOuf1WeQXPuvDyedvPIAWumCGCqa5uQcoMs5zurTqvjlLkSyv1Yj8qKQEkQLjeRtPs1evQKMkqnzbtxXfrQ8kQi6YqxxjBuPISvQK2mrTDQu9xa1HuQuMMsv67uPmpLQYNrknAq1TrYjPs8CQ6AQICEH0kvQq)wLDrK7wbxMon5NXq)LzqyYsYwNIm2txOipT3Y7kktw5PVk7aZiXJfks82(JDEJgPTNEkY2(lZjHf0uUmqPXEAFbxOTcUmDAYpJH(QmNewqtz5lT8sbu2MSJYSNhvgNJvgNqzEwz2nLzizupsEBaDZQdOWlHAYpJbLbgmLjDxoCUPL82a6MvhqHxkbNiOf9kZ(uMikZdLb6BZ2jAzIir0iWZjeOEk7IoytK5eL1Ngld4cUseqekSCzicfwgirIOrLb8jeOEk7aZiXJfks8gnBXLDG(BjsOVG7uME4y6nGZDKc1t)LbCbicfwUtHIuWLPtt(zm0xL5KWcAk)xYYsJyHE43iTavgOVnBNOL)OWJI3wnTLDrhSjYCIY6tJLbCbxjcicfwUmeHcl)cfEu82QPTSdmJepwOiXB0Sfx2b6VLiH(cUtz6HJP3ao3rkup9xgWfGiuy5ofY5cUmDAYpJH(QmNewqt5)swwAel0d)gPfOYa9Tz7eT8pFxay5LiAzx0bBImNOS(0yzaxWvIaIqHLldrOWYVY3fuMDAjIw2bMrIhluK4nA2Il7a93sKqFb3Pm9WX0BaN7ifQN(ld4cqekSCNcT3cUmDAYpJH(QmNewqt5NvM)swwAel0d)gPfiLXjuM)sww6NVlKx(rAbszEqzGbtz(lzzP)kN9yuusGK0OmpQmohR2XYa9Tz7eTmOBSNUSl6GnrMtuwFASmGl4krarOWYLHiuyzyjz544uswEh25BSNExGjk7aZiXJfks8gnBXLDG(BjsOVG7uME4y6nGZDKc1t)LbCbicfwUtHEQGltNM8ZyOVkZjHf0uESuOY8OYeRmWGPm)LSS0pFxiV8J0cKYadMY8SYmebT4inwke45aoyrLzpkZZkt6UC4CtlnIf6HFJuyjiJ90at7c9ELXjvMWsqg7PvMhuMhugyWuM)sww6VYzpgfLeijnkZJkJZXkdmykZqe0IJ0yPqGNd4GfvM9PmBoDzG(2SDIwEel0d)MYUOd2ezorz9PXYaUGRebeHclxgIqHLblwOh(nLDGzK4XcfjEJMT4Yoq)Tej0xWDktpCm9gW5osH6P)YaUaeHcl3PtzicfwMTu0RmaiI3EkI2d3cA3vM0D5W5M23Pf]] )

    storeDefault( [[SimC Marksmanship: non patient sniper]], 'actionLists', 20180318.135342, [[dieJuaqiif2KsvJIQOtrvLxPuKmlQQQ4wkfP2frggKCmfzzcQNPuuMgvvPRrvvSnLIQVrjmoif5CqkQ1rvvLMhvvL7bPK9Pu4GkLwiKQhsj1evkICrkrNKQs3urTtumuLIGLsv6PKMkLYwPQ4RuvvvVvPi0DvkIAVQ(RadMWHLAXq8yrnzrUmyZc5ZcYOfQtJ41evZwHBRKDd1VrA4eLLtXZPY0LCDuA7uQ(oLKXdPuNNQW6PQQkZxPY(r1F62UAjUrgq6ixz6fCvjlR5I52i3TASlMiZ)LlWumxiRlcGlUWHjYaZvvgKj9G4)1fHIpty)XFV6fgq7GZeg1eAc1MnzHu4j)DZNqZx1SHiRUEDBUiuS72oZ0TD1sCJmG0r)QMnez11QhaUKCaUiyyib4gzajUypx4jxGWgfjTAJCcouq1Mqq5KyLXf72XfiSrrsLHfCX0sIvgx4hxSNl6CrOyjhGlcggsR2i3fGb0UccLtx3IqgKYJR2BdPrgWvFXjsUlQ5kMIHRZ0KpTHPxWvRAsrWHcIOMahGlcggx1yQvZ0ejIag3r)ktVGR7YrrOqLZrrBIArnax4tpyHn5DMRBnHCxX9cqlRAsrWHcIOMahGlcgg(p27blGwvpaCj5aCrWWqcWnYas79eHnksA1g5eCOGQnHGYjXkB3oe2OiPYWcUyAjXkZV9DUiuSKdWfbddPvBK7cWaAxbHYPREHb0o4mHrnzXeQREbhL1Kb3T96Q1Xqw(m1oSaCDKRZ0etVGRVot4B7QL4gzaPJ(1TiKbP84kG2YguhXoe4IP1vFXjsUlQ5kMIHRZ0KpTHPxW1Rm9cUAjAlBqDe7axOX06QxyaTdotyutwmH6QxWrznzWDBVUADmKLptTdlaxh56mnX0l46RZSz32vlXnYash9RA2qKvxtacBuKKD2bgmnYaKmWQjyhxSbxGIl2Zfr0mRtkZAmaU4In4IjuOUUfHmiLhxLratMGdf4IP1vFXjsUlQ5kMIHRZ0KpTHPxW1Rm9cUUjqatMGdXfAmTU6fgq7GZeg1KftOU6fCuwtgC32RRwhdz5Zu7WcW1rUottm9cU(6m(7TD1sCJmG0r)QMnez11oxe7qaGHfbCCXgCXexSNlsacBuKKD2bgmnYaKmWQjyhxSbxKBxfuKfWf75cp5IQhaUKkdjlpWftlja3idiXf72XfiSrrsdAwEqJtbdANKyLXf(Xf75ce2OijhGlcggUahjuCj5QolNlqlUimQRBrids5X1MSGuGlMwx9fNi5UOMRykgUott(0gMEbxVY0l46wYcsCHgtRREHb0o4mHrnzXeQREbhL1Kb3T96Q1Xqw(m1oSaCDKRZ0etVGRVoJ)CBxTe3idiD0VQzdrwDTZfXoeayyrahxSbxmXf75IeGWgfjzNDGbtJmajdSAc2XfBWf52vbfzbCXEUO6bGlPYqYYdCX0scWnYasCXEUWbvacfZ6KkcycJkiSSmxSbxGIl2ZfObxGWgfjvHrfewwq2qksUhbnzbPGuV6qGeRmUypx05IqXsnzbPaxmTKi4GObjuCDDlczqkpU2KfKcCX06QV4ej3f1CftXW1zAYN2W0l46vMEbx3swqIl0yAXfEo53vVWaAhCMWOMSyc1vVGJYAYG72ED16yilFMAhwaUoY1zAIPxW1xNzZVTRwIBKbKo6x1SHiRU25IyhcamSiGJl2GlMUUfHmiLhxxTroKcCX06QV4ej3f1CftXW1zAYN2W0l46vMEbxNBJCiXfAmTU6fgq7GZeg1KftOU6fCuwtgC32RRwhdz5Zu7WcW1rUottm9cU(6mwCBxTe3idiD0VQzdrwDTZfXoeayyrahxSbxmXf75cp5ce2OiPvBKtWHcQ2eckNeRmUy3oUaHnksQmSGlMwsSY4c)UUfHmiLhxxSJI4IP1vFXjsUlQ5kMIHRZ0KpTHPxW1Rm9cUoZokYMwJP1vVWaAhCMWOMSyc1vVGJYAYG72ED16yilFMAhwaUoY1zAIPxW1xNbnDBxTe3idiD0VQzdrwDfn4IeGWgfjfZIlW4cwTrUeRSRBrids5XvhGlcggx9fNi5UOMRykgUott(0gMEbxVY0l4Qc4IGHXvVWaAhCMWOMSyc1vVGJYAYG72ED16yilFMAhwaUoY1zAIPxW1xNbnFBxTe3idiD0VQzdrwDT6bGljhjbwrWjW4KaCJmGexSBhx05IyhcamSiGJl8pUyZVY0l4k6JolNl2AmuRUUfHmiLhxrgDwEqBmuRU6lorYDrnxXumC1lmG2bNjmQjlMqD1l4OSMm4UTxVoZeQB7QL4gzaPJ(vnBiYQRvBcbLurwqqrdseGl2aT4IoxekwQdwSMeycOrbzd1kNuMshjQvyUytXfjwtxekMl2TJlQ2eckPyOhvSKSCXf(hxeg11TiKbP84AhSynjWeqJcYgQvUR(ItKCxuZvmfdxNPjFAdtVGRxz6fCDlxmZAsGHlOrCH1gQvUREHb0o4mHrnzXeQREbhL1Kb3T96Q1Xqw(m1oSaCDKRZ0etVGRVoZ00TD1sCJmG0r)6weYGuEC1kcoHWAC1vFXjsUlQ5kMIHRZ0KpTHPxW1Rm9cU6)tWjewJRU6fgq7GZeg1KftOU6fCuwtgC32RRwhdz5Zu7WcW1rUottm9cU(6mtHVTRwIBKbKo6x1SHiRU25IyhcamSiGJl2GlcZf72XfEYfvBcbLum0JkwswU4c)JlcJIl2ZfiSrrsiSJHd8aKCvNLZf(hxe2F4c)UUfHmiLhxrAJPdbx9fNi5UOMRykgUott(0gMEbxVY0l4k6TX0HGREHb0o4mHrnzXeQREbhL1Kb3T96Q1Xqw(m1oSaCDKRZ0etVGRVoZ0MDBxTe3idiD0VQzdrwDfHnksA1g5eCOGQnHGYjXkJl2TJlqyJIKkdl4IPLeRSRBrids5X1vBKdPaxmTU6lorYDrnxXumCDMM8Pnm9cUELPxW152ihsCHgtlUWZj)U6fgq7GZeg1KftOU6fCuwtgC32RRwhdz5Zu7WcW1rUottm9cU(6mt(7TD1sCJmG0r)QMnez1v0GlS3gsJmajRAsrWHcIOMahGlcggCXEUWtUibiSrrsXS4cmUGvBKlLOwH5ID74cp5ce2OiPYWcUyAjLOwH5I9CbcBuK0QnYj4qbvBcbLtkrTcZf(Xf(Xf75cp5cp5ce2OiPvBKtWHcQ2eckNeRmUy3oUaHnksQmSGlMwsSY4c)4ID74ICCBcbUGitNlcf3dUydUyscnXf(Xf75cp5IiAM1jLGisMuCXgCrUDvGbcbyUWVRBrids5XvhjbwrWjW4U6lorYDrnxXumCDMM8Pnm9cUELPxWvLKaRi4eyCx9cdODWzcJAYIjux9cokRjdUB71vRJHS8zQDyb46ixNPjMEbxFDMj)52UAjUrgq6OFvZgIS6A1daxsoscSIGtGXjb4gzajUypxKae2Oij7SdmyAKbizGvtWoUydUi3UkOil46weYGuECTjlif4IP1vFXjsUlQ5kMIHRZ0KpTHPxW1Rm9cUULSGexOX0Il8mSFx9cdODWzcJAYIjux9cokRjdUB71vRJHS8zQDyb46ixNPjMEbxFDMPn)2UAjUrgq6OFvZgIS6kAWfvpaCj5ijWkcobgNeGBKbK4I9CrcqyJIKSZoWGPrgGKbwnb74In4IC7QGISaUypx4jxGgCH92qAKbijJsheCOGiQjqgbmzcoexSBhx4jxGWgfjnOz5bnofmODsIvgxSNlsacBuKKD2bgmnYaKmWQjyhxSbxekN4c)4c)4I9CHNCrNlIDiaWWIaoUW)4c)Hl2TJlQEa4sQmKS8axmTKaCJmGexSBhxGWgfj5aCrWWWf4iHIljx1z5CbAXfHrXf(DDlczqkpU2KfKcCX06QV4ej3f1CftXW1zAYN2W0l46vMEbx3swqIl0yAXfEUz(D1lmG2bNjmQjlMqD1l4OSMm4UTxxTogYYNP2HfGRJCDMMy6fC91zMS42UAjUrgq6OFDlczqkpUUAJCif4IP1vFXjsUlQ5kMIHRZ0KpTHPxW1Rm9cUo3g5qIl0yAXfEg2VREHb0o4mHrnzXeQREbhL1Kb3T96Q1Xqw(m1oSaCDKRZ0etVGRVoZeA62UAjUrgq6OFvZgIS6AenZ6KYSgdGlUytXf52vbgieG5In4IiAM1jTA0Ml2ZfObxGWgfj5aCrWWWf4iHIljwzx3IqgKYJRnzbPaxmTU6lorYDrnxXumCDMM8Pnm9cUELPxW1TKfK4cnMwCHN(RFx9cdODWzcJAYIjux9cokRjdUB71vRJHS8zQDyb46ixNPjMEbxFDMj08TD1sCJmG0r)QMnez11oxe7qaGHfbCCXgCXexSNlqdUWEBinYaKSQjfbhkiIAcCaUiyyCDlczqkpUUyhfXftRR(ItKCxuZvmfdxNPjFAdtVGRxz6fCDMDuKnTgtlUWZj)U6fgq7GZeg1KftOU6fCuwtgC32RRwhdz5Zu7WcW1rUottm9cU(6mHrDBxTe3idiD0VQzdrwDTZfXoeayyrahxGwCXexSNlqdUWEBinYaKSQjfbhkiIAcCaUiyyCDlczqkpU2MCJHaxmTU6lorYDrnxXumCDMM8Pnm9cUELPxW1TMCJbUqJP1vVWaAhCMWOMSyc1vVGJYAYG72ED16yilFMAhwaUoY1zAIPxW1xVUUjbrn7Oo6V(b]] )

    storeDefault( [[SimC Marksmanship: targetdie]], 'actionLists', 20180317.214619, [[dudHeaGEjG2KsjTlOOxtf2NeOzdPBIkFtrANcTxYUrz)qLHPK(nIHIQQmyOQHRioiv0XOsluszPkvlgILtPhQu8uWYqvEUGjkbyQkXKPy6sDrjvNgPlR66kQhRWwHcBgvLTlroSOVIQQAAsq(UsPgNsj(Re1OLKNjb1jHs9zjuxtc58qj3MQ2gQQyDOQslxTiOolrqVricGjFqtuAbMnLWuKxrfsqbC(Yz0w1eSF0NHRiVv3TSwy3Py6wur8C3IayyPtAbcCoAkHf0IIUArqDwIGEJQjagw6KwG5iZ8XhMLMrz3MiOhZ5jcCIqrPnwcMqVDqzfxourAbyZm0r2eRagHDbCedgPnM(lqqm9xa)rVDqzfJdpurAb7h9z4kYB1DQ7QG9hiZ2XdArTGnvF4GJu6(ZAHiGJyIP)cuRipTiOolrqVr1e4eHIsBSeSnLzqMTHwa2mdDKnXkGryxahXGrAJP)ceet)fW)uMbz2gAb7h9z4kYB1DQ7QG9hiZ2XdArTGnvF4GJu6(ZAHiGJyIP)cuRyH1IG6Seb9gvtamS0jTaZrM5JpmlnJYUnrqpM27tklGdFbXHFKHUCt9hh(TIdFN2IFJzt9VCtkBOhh(cId)idD5M6VaNiuuAJLGK6VPCOI0cWMzOJSjwbmc7c4igmsBm9xGGy6VaNu)n4WdvKwW(rFgUI8wDN6Uky)bYSD8Gwulyt1ho4iLU)Swic4iMy6Va1kwiTiOolrqVr1e4eHIsBSe4tRJBkhQiTaSzg6iBIvaJWUaoIbJ0gt)fiiM(lGlToUbhEOI0c2p6ZWvK3Q7u3vb7pqMTJh0IAbBQ(WbhP09N1crahXet)fOwXI0IG6Seb9gvtGtekkTXsqAhj7LdvKwa2mdDKnXkGryxahXGrAJP)ceet)f40os2XHhQiTG9J(mCf5T6o1DvW(dKz74bTOwWMQpCWrkD)zTqeWrmX0FbQvKF0IG6Seb9gvtGtekkTXsqGA(2uM52GaSzg6iBIvaJWUaoIbJ0gt)fiiM(laOMVnLzUniy)OpdxrERUtDxfS)az2oEqlQfSP6dhCKs3FwlebCetm9xGA1cIP)caQFdo8CP1rWNSqfDc)IdFN2IFBOxTea]] )

    storeDefault( [[SimC Beast Mastery: default]], 'actionLists', 20180421.220053, [[dC04zaqiivztkr(KsqYOOQ4uuvAvOkLBbPsSlszyOWXKulJk8mQs10OkfxJQuABOkv9nuvnoLO4Ckb16ucI5HQK7PeyFkHoiQIfcj9qiLjQeLUiPQ2iKkPtsQYlHurntuLkDtL0orPHcPISuQONszQKkxvji1wPk5RqQqVfsfCxuLk2RQ)IkdgXHLAXq8yHMSixgSzj5ZOQmALYPj8ALQMTOUTe7MOFd1WrrhhsvTCsEUGPR46uPTdj(ovvJhsL68kvwVsunFQI9J0V(6UPVSrYq6i3wwOQDZZr9MfvcMZTBoHm0b4SoyuVmm8MAVR5WH3xyV79Bgtik6Sy59iWYZ6WB9(nEIJaldx3zRVUB6lBKmKoQ3SOsWCUnDgKJwyWfMAGSrYq6gpiISy2Dt5k564iWsUSim30tMeXEWQBsSeUX2f4Mn4ctkzzHQ2npucpOt8U3wXj2Ua3mrbnkb1vkXgCH5cHssqv7MNBoHm0b4SoyuZFnJBoHa2vfHW195MTH9VItIkbOch1B2OeXbTniU)O(5SoUUB6lBKmKoQ3SOsWCUDJherwm7UfXUYbuCHn8Ctpzse7bRUjXs42ko5vRy7cC7gBxGBOHDLdOOeBdp3CczOdWzDWOM)Ag3CcbSRkcHR7Zn02G4(vmkqbKZrUTItSDbU95SE)6UPVSrYq6OEJherwm7U5gaoXaLWn9KjrShS6MelHBR4KxTITlWTBSDbU5jwvXGrmwvHoSqhakrVbkbEhpQBoHm0b4SoyuZFnJBoHa2vfHW195gABqC)kgfOaY5i3wXj2Ua3(CwV56UPVSrYq6OEZIkbZ5wfo6g0sqLikgkzXfqjENXnEqezXS7wRITe4gSsbY5MEYKi2dwDtILWTvCYRwX2f42n2Ua34rfBjqj6WkfiNBoHm0b4SoyuZFnJBoHa2vfHW195gABqC)kgfOaY5i3wXj2Ua3(CwV96UPVSrYq6OEZIkbZ5gIBvLgcegrN58R6zttbLwiduYIuc)uYsuIpuc6rjby4qWs3G2iaLdgCoygPKfPeguIhpucIBvLgcegrN58R6zttbLwiducVOK6AkX3B8GiYIz3neqfa1EHKVB6jtIypy1njwc3wXjVAfBxGB3y7cCdvqfa1EHKVBoHm0b4SoyuZFnJBoHa2vfHW195gABqC)kgfOaY5i3wXj2Ua3(CwE)1DtFzJKH0r9MfvcMZne3QkneimIoZ5x1ZMMckTqgOKfPe(VXdIilMD3qYyCIRYvT7MEYKi2dwDtILWTvCYRwX2f42n2Ua3qnJXjkbD1vT7MtidDaoRdg18xZ4MtiGDvriCDFUH2ge3VIrbkGCoYTvCITlWTpNL)R7M(YgjdPJ6nEqezXS7gk4Cg2Dtpzse7bRUjXs42ko5vRy7cC7gBxGBEHZzy3nEu8fUny(4ldlalV5eYqhGZ6Grn)1mU5ecyxvecx3NBOTbX9RyuGciNJCBfNy7cC7ZzxMR7M(YgjdPJ6nlQemNBiUvvAiqyeDMZVQNnnxMuYsucIBvLwhycXHdxXnBaNFroP5Y8gpiISy2DJjEey5n9KjrShS6MelHBR4KxTITlWTBSDbU5jwvXGrmwvHoGoHhbwY74rDZjKHoaN1bJA(RzCZjeWUQieUUp3qBdI7xXOafqoh52koX2f42NZUWx3n9Lnsgsh1Bwujyo3IyCoH9l1qGWi6mNFvpBAkO0czGs4fL4DkXJhkzAfFWOnIcWnyUKaOeErj18(B8GiYIz3TMR4QsGIdxXfvy)HB6jtIypy1njwc3wXjVAfBxGB3y7cCJhkz1vLafLGROe0uy)HBoHm0b4SoyuZFnJBoHa2vfHW195gABqC)kgfOaY5i3wXj2Ua3(C2Agx3n9Lnsgsh1Bwujyo3qCRQ0qYyCk7ggnxMuIhpucIBvLgcegrN58R6ztZLjL4XdLeX4Cc7xQHaHr0zo)QE20uqPfYaLWRfqjoOepEOKPv8bJ2ika3G5scGs41cOKAV5gpiISy2DlmDHjKGB6jtIypy1njwc3wXjVAfBxGB3y7cCZMUWesWnNqg6aCwhmQ5VMXnNqa7QIq46(CdTniUFfJcua5CKBR4eBxGBFoBD91DtFzJKH0r9MfvcMZn0JsqCRQ0qGWi6mNFvpBAUmVXdIilMD3qGWi6mNFvpB30tMeXEWQBsSeUTItE1k2Ua3UX2f4gQqyeDMsqhv9SDZjKHoaN1bJA(RzCZjeWUQieUUp3qBdI7xXOafqoh52koX2f42NZw746UPVSrYq6OEZIkbZ5MpucG(UcMmHKwSZzoCf3SbC(f5eLSeLaOVRGjtiPfXsuafFGmcC4kUQEGaLSeLmDgKJgwcC(fZg3SbCm74Enq2izirj(sjE8qjiUvvAiqyeDMZVQNnnfuAHmqjlsj8tjE8qjtR4dgTruaUbZLeaLWlkP2XnEqezXS7whycXHdxXnBaNFroDtpzse7bRUjXs42ko5vRy7cC7gBxGB8eycXHsWvuYSbuc6OiNU5eYqhGZ6Grn)1mU5ecyxvecx3NBOTbX9RyuGciNJCBfNy7cC7ZzR9(1DtFzJKH0r9MfvcMZnFOe0JsModYrljuaxLcKlFNgiBKmKOepEOeFOee3QkTKqbCvkqU8DAkO0czGswKs4lMOeEJsQ1CqjE8qj(qjOhLG4wvPLekGRsbYLVtZLjLSeLGEuY0zqoAyjW5xmBCZgWXSJ71azJKHeL4lL4lL47nEqezXS72EroZfXLslt30tMeXEWQBsSeUTItE1k2Ua3UX2f4g6SiNPe0WLslt34rXx420k(GHtuTGIqUqqGWi6mxfOWrXSttbLwid3CczOdWzDWOM)Ag3CcbSRkcHR7Zn02G4(vmkqbKZrUTItSDbU95S1EZ1DtFzJKH0r9MfvcMZTamCiyPBqBeGYbdohmJuYIucdkzjkPJJafGdKqrabkzbusnLSeLGEucG(UcMmHKg63mZnhOGKRKZFR4WQeOOKLOeFOee3QkneimIoZ5x1ZMMltkzjkbXTQsdbcJOZC(v9SPPGslKbkHxucFXeLWBuIdkXxkzjkXhkb9OKPZGC0scfWvPa5Y3PbYgjdjkXJhkbXTQsljuaxLcKlFNMckTqgOKfPe(IjkH3OKAnhuIV34brKfZUBrmIQ5cB45MEYKi2dwDtILWTvCYRwX2f42n2Ua3qdJOAkX2WZnNqg6aCwhmQ5VMXnNqa7QIq46(CdTniUFfJcua5CKBR4eBxGBFoBT3ED30x2iziDuVzrLG5ClIX5e2VudbcJOZC(v9SPPGslKbkzrkXbLSeL4dL4dLGEucG(UcMmHKg63mZnhOGKRKZFR4WQeOOepEOKigNty)sT9ICMlIlLwM0uqPfYaLS4cOKAkXxkXJhkPYnN5uqCRv8bCJOaucVOe(IjkXJhkjIX5e2VuBetldCZMRmbknxMuIhpushhbkahiHIacuYIusnL47nEqezXS7wsOaoeOdZn9KjrShS6MelHBR4KxTITlWTBSDbUTScfqjOcDyU5eYqhGZ6Grn)1mU5ecyxvecx3NBOTbX9RyuGciNJCBfNy7cC7ZzR59x3n9Lnsgsh1Bwujyo3qCRQ0qGWi6mNFvpBAUmVXdIilMD3gX0Ya3S5ktG6MEYKi2dwDtILWTvCYRwX2f42n2Ua30jMwUqfOeDBUYeOU5eYqhGZ6Grn)1mU5ecyxvecx3NBOTbX9RyuGciNJCBfNy7cC7ZzR5)6UPVSrYq6OEZIkbZ5gIBvLwsOaUkfix(onfuAHmqj8AbucFXeLWBusTMdkXJhkXhkz6mihnSe48lMnUzd4y2X9AGSrYqIswIs8HsIyCoH9l1qGWi6mNFvpBAkO0czGswKs8oLSeLe3AfFqGRs1XrGLDMswKsQ1Cqj(sj(sjE8qjvU5mNcIBTIpGBefGs4fLWxmrjE8qjtR4dgTruaUbZLeaLWlkzHVXdIilMD3scfWvPa5Y3Dtpzse7bRUjXs42ko5vRy7cC7gBxGBlRqbuc6QcKlF3nNqg6aCwhmQ5VMXnNqa7QIq46(CdTniUFfJcua5CKBR4eBxGBFoB9YCD30x2iziDuVzrLG5CRJJafGdKqrabkzrkP(gpiISy2DdPvQMp4MEYKi2dwDtILWTvCYRwX2f42n2Ua3qTvQMp4MtidDaoRdg18xZ4MtiGDvriCDFUH2ge3VIrbkGCoYTvCITlWTpNTEHVUB6lBKmKoQ3SOsWCU1XrGcWbsOiGaLSiL4nuYsuIpucIBvLgc0HHlMHgfqtbLwiducVOe(IjkXJhkbXTQsdb6WWfZqJcOLW(LuIV34brKfZUBf38icB45MEYKi2dwDtILWTvCYRwX2f42n2Ua3wDZJaDX2WZnNqg6aCwhmQ5VMXnNqa7QIq46(CdTniUFfJcua5CKBR4eBxGBFoRdgx3n9Lnsgsh1B8GiYIz3T9ICMlIlLwMUPNmjI9Gv3KyjCBfN8QvSDbUDJTlWn0zrotjOHlLwMOeFQ99MtidDaoRdg18xZ4MtiGDvriCDFUH2ge3VIrbkGCoYTvCITlWTpN1r91DtFzJKH0r9MfvcMZToocuaoqcfbeOKfPKAkzjkXhkbXTQsdb6WWfZqJcOPGslKbkHxucFXeL4XdLG4wvPHaDy4IzOrb0sy)skX3B8GiYIz3TIBEeHn8Ctpzse7bRUjXs42ko5vRy7cC7gBxGBRU5rGUyB4Hs8P23BoHm0b4SoyuZFnJBoHa2vfHW195gABqC)kgfOaY5i3wXj2Ua3(CwhoUUB6lBKmKoQ3SOsWCUvHJUbTORsbYHs4fLSWmUXdIilMD3IBIsdQMlSHNB6jtIypy1njwc3wXjVAfBxGB3y7cCdTnrPbvtj2gEU5eYqhGZ6Grn)1mU5ecyxvecx3NBOTbX9RyuGciNJCBfNy7cC7ZzD49R7M(YgjdPJ6nlQemNBa67kyYesAkCR4WvCZgWfauajxwGLbkzjkPJJafGdKqrabkzbusnLSeL4dLeX4Cc7xQTxKZCrCP0YKMckTqgOKfPKkC0nOnIcWnyUsJUPeEJsyOTmElLSeLeX4Cc7xQHaHr0zo)QE20uqPfYaLSiLuHJUbTruaUbZvA0nLWBucdTLXBPeFVXdIilMD3IyevZf2WZn9KjrShS6MelHBR4KxTITlWTBSDbUHggr1uITHhkXNAFV5eYqhGZ6Grn)1mU5ecyxvecx3NBOTbX9RyuGciNJCBfNy7cC7ZzD4nx3n9Lnsgsh1Bwujyo38HsIyCoH9l12lYzUiUuAzstbLwiduYIusfo6g0grb4gmxPr3uYsuseJZjSFPgcegrN58R6zttbLwiduYIusfo6g0grb4gmxPr3uIVuIhpuIpucIBvLgcegrN58R6ztZLjLSeL4dL0XrGcWbsOiGaLSakPMs84HsQWr3GMc4dKucVrjrmoNW(LA7f5mxexkTmPPGslKbkzrkPJJal12lYzUiUuAzslIddL4lL4lL4XdLmTIpy0grb4gmxsaucVOKigNty)sT9ICMlIlLwM0uqPfYaL4XdL4dLaOVRGjtiPXSvbih4gSKpxGswIsqCRQ0y2QaKdCdwYNlOPGslKbkHxlGs4lMOeEJsCqj(EJherwm7UfXiQMlSHNB6jtIypy1njwc3wXjVAfBxGB3y7cCdnmIQPeBdpuIpo89MtidDaoRdg18xZ4MtiGDvriCDFUH2ge3VIrbkGCoYTvCITlWTpN1H3ED30x2iziDuVzrLG5CdXTQsdbcJOZC(v9SP5Y8gpiISy2Dljuahc0H5MEYKi2dwDtILWTvCYRwX2f42n2Ua3wwHcOeuHomuIp1(EZjKHoaN1bJA(RzCZjeWUQieUUp3qBdI7xXOafqoh52koX2f42Np3y7cCZef0OeuHomuYAhgqTBHqjjOQDZZNFa]] )

    storeDefault( [[SimC Beast Mastery: precombat]], 'actionLists', 20180421.220053, [[dqJPcaGEvOAxivETkQzlP5RI0nPu3vfOBtLDkv7LSBu2VOAyI0VvAOijdwugUioOkXXOKZPcYcvPwkcTyv1YL4HiXtbpMQEUuMOkGPQknzenDHlIaxg66uOTQIyZuKTJKAzQIXPcQPPcLVRcPdRyDiiJMI60O6KiL(lsvxdb15vj9mk4BifVvfILLEfqaB(vKuFbhanngRHUfa(cpjeiGiwXPHQ)KAD40JzzGUNhdhYGbbqc65tLF8j4lt9hcBqWfFWxwtVQBPxbeWMFfj1TaWx4jHGyQilORfRlHoKn)ksk4YNx5XvbfJm6hFWxg9vEleqlJK7NylcyldfyVK9XHcaUJsE2TDEgeRlHq5zjf0VU)ec6JdfaX6sYZOQG(19NqafZO)S9sn6qwOVaIyfNgQ(tQfnwPcaZ7rTxsUjowA6warSTglESPxfcGOW9bfZO)SUvO(JEfqaB(vKu3cU85vECvqZOZTm6tWqaTmsUFITiGTmuG9sEYu6JdfiOpouaLPwZZOcJ8mlbeXkonu9NulASsfqeBRXIhB6vHakMr)z7LA0HSqFb2lzFCOafQBqVciGn)ksQBbx(8kpUkizd(YeqlJK7NylcyldfyVKNmL(4qbc6JdfCQ3KP0uV3KPJq1g8LDWtlciIvCAO6pPw0yLkGi2wJfp20RcbumJ(Z2l1OdzH(cSxY(4qbkuiOpouaWDuYZUXPf5z2tlWYvcLNLuq)6(tOqca]] )

    storeDefault( [[SimC BM Stomp: default]], 'actionLists', 20180421.220053, [[dy0azaqiOk1Muc(eQkPgfvfNIkvRcQIUfuf0UiLHHchtsTmQONrvjtdvL6AkvOTPub(gQQgNsf5CkvuRdvLK5HQI7rvP2NsOdIQ0cHQ6HqLMiQkXfjvzJkvkojvkVeQcCtLYorPHQubzPujpLYujvUQsfuBLuvFvPsvVvPsL7QuP0Ev9xuzWiDyPwmuESqtwKld2SK8zufJwjDAcVwPQzlXTf1Uj63qgok64qvYYj55cMUIRtv2Us03PQA8qvOZdvSELkz(uH9J4xFD30t2yfiDSBSDgUzImUek(BeQnOmt(kcnbvTxzUzrLG5C7MlOaDaoRtg17ed(U2xAoD6RD2x(6MXeIIUi2vpcK8So3rFDJ34iqYW1D26R7MEYgRaPJ)nlQemNB34ftuedo3Iip5akUWkAU5MmjI9Gu3KijCBdL0VvSDgUDJTZWnCrEYbueQTIMBUGc0b4SozuZFnJBUGaYtfHW195gURqC)gAjKb5CSBBOeBNHBFoRZR7MEYgRaPJ)nEXefXGZnVaWjgihU5MmjI9Gu3KijCBdL0VvSDgUDJTZWnhXQkgmIXQQD3oCaiu3gih2Tou3CbfOdWzDYOM)Ag3CbbKNkcHR7ZnCxH4(n0sidY5y32qj2od3(CwFDD30t2yfiD8VzrLG5CRcf9cAjOsefdHUOVjuFX4gVyIIyW5wRITe4gKsbY5MBYKi2dsDtIKWTnus)wX2z42n2od34vfBjqO6qkfiNBUGc0b4SozuZFnJBUGaYtfHW195gURqC)gAjKb5CSBBOeBNHBFolFFD30t2yfiD8VzrLG5CdZRQsddcJOlC(v9SQPGClKbcDrcLFcDbc1hcfVj0amCyiPxqBeGYjdoNmJe6Iekdc1HdcfZRQsddcJOlC(v9SQPGClKbcLpeADnH6(nEXefXGZnmqfa1EHKNBUjtIypi1njsc32qj9BfBNHB3y7mCdFqfa1EHKNBUGc0b4SozuZFnJBUGaYtfHW195gURqC)gAjKb5CSBBOeBNHBFo7oED30t2yfiD8VzrLG5CdZRQsddcJOlC(v9SQPGClKbcDrcL)B8IjkIbNByfekXv5PW5MBYKi2dsDtIKWTnus)wX2z42n2od3WVGqjcD34PW5MlOaDaoRtg18xZ4MliG8uriCDFUH7ke3VHwczqoh72gkX2z42NZUdUUB6jBScKo(34ftuedo3wIkfaNBUjtIypi1njsc32qj9BfBNHB3y7mCtFuPa4CJxfpHBdIhEkGVrYBUGc0b4SozuZFnJBUGaYtfHW195gURqC)gAjKb5CSBBOeBNHBFol)x3n9Knwbsh)Bwujyo3W8QQ0WGWi6cNFvpRAEmj0fiumVQkToWeIdhQIBwbo)IssZJ5nEXefXGZnMOrGK3CtMeXEqQBsKeUTHs63k2od3UX2z4MJyvfdgXyv1UBhcncKC36qDZfuGoaN1jJA(RzCZfeqEQieUUp3WDfI73qlHmiNJDBdLy7mC7Zz3PR7MEYgRaPJ)nlQemNBreQKq(LAyqyeDHZVQNvnfKBHmqO8Hq9fH6WbHoTIhy0grg4gexsaekFi06DWnEXefXGZTMl7PsGIdvXfvi)HBUjtIypi1njsc32qj9BfBNHB3y7mCJxcDZtLafHIQiuCvi)HBUGc0b4SozuZFnJBUGaYtfHW195gURqC)gAjKb5CSBBOeBNHBFo7oFD30t2yfiD8VzrLG5CdZRQsdRGqPIxy08ysOoCqOyEvvAyqyeDHZVQNvnpMeQdheAeHkjKFPggegrx48R6zvtb5widekF8nH6KqD4GqNwXdmAJidCdIljacLp(MqR57B8IjkIbNBHPZmHeCZnzse7bPUjrs42gkPFRy7mC7gBNHB20zMqcU5ckqhGZ6Krn)1mU5ccipvecx3NB4UcX9BOLqgKZXUTHsSDgU95S1mUUB6jBScKo(3SOsWCUH3ekMxvLggegrx48R6zvZJ5nEXefXGZnmimIUW5x1Z6n3KjrShK6MejHBBOK(TITZWTBSDgUHpegrxi0DVQN1BUGc0b4SozuZFnJBUGaYtfHW195gURqC)gAjKb5CSBBOeBNHBFoBD91DtpzJvG0X)MfvcMZnFiuaV8emzcjTyxkCOkUzf48lkjcDbcfWlpbtMqslIKlbfpGmcCOkUQEGaHUaHoDbKJgscC(fZk3ScCm74Enq2yfirOUtOoCqOyEvvAyqyeDHZVQNvnfKBHmqOlsO8tOoCqOtR4bgTrKbUbXLeaHYhcT25nEXefXGZToWeIdhQIBwbo)Is6MBYKi2dsDtIKWTnus)wX2z42n2od34nWeIdHIQi0zfi0DVOKU5ckqhGZ6Krn)1mU5ccipvecx3NB4UcX9BOLqgKZXUTHsSDgU95S1oVUB6jBScKo(3SOsWCU5dHI3e60fqoAjHc4QuGCx4ObYgRajc1Hdc1hcfZRQsljuaxLcK7chnfKBHmqOlsO8etekEsO1AojuhoiuFiu8MqX8QQ0scfWvPa5UWrZJjHUaHI3e60fqoAijW5xmRCZkWXSJ71azJvGeH6oH6oH6(nEXefXGZT9IsHlIY5wMU5MmjI9Gu3KijCBdL0VvSDgUDJTZWn8arPqO4IY5wMUXRINWTPv8adNOY3zHKVcdcJOlCvGcffdoAki3cz4MlOaDaoRtg18xZ4MliG8uriCDFUH7ke3VHwczqoh72gkX2z42NZw7RR7MEYgRaPJ)nlQemNBby4WqsVG2iaLtgCozgj0fjuge6ceAhhXsGdKqwabc13eAnHUaHI3ekGxEcMmHKgE1mlnhOGKNKZFR4qQeOi0fiuFiumVQknmimIUW5x1ZQMhtcDbcfZRQsddcJOlC(v9SQPGClKbcLpekpXeHINeQtc1DcDbc1hcfVj0PlGC0scfWvPa5UWrdKnwbseQdhekMxvLwsOaUkfi3foAki3czGqxKq5jMiu8KqR1CsOUFJxmrrm4ClIWunxyfn3CtMeXEqQBsKeUTHs63k2od3UX2z4gUimvtO2kAU5ckqhGZ6Krn)1mU5ccipvecx3NB4UcX9BOLqgKZXUTHsSDgU95S1891DtpzJvG0X)MfvcMZTicvsi)snmimIUW5x1ZQMcYTqgi0fjuNe6ceQpeQpekEtOaE5jyYesA4vZS0CGcsEso)TIdPsGIqD4GqJiujH8l12lkfUikNBzstb5wide6I(MqRju3juhoi0kVsHtbX1wXdWnImqO8Hq5jMiuhoi0icvsi)sTrmTmWnREYeO08ysOoCqODCelboqczbei0fj0Ac19B8IjkIbNBjHc4WGom3CtMeXEqQBsKeUTHs63k2od3UX2z4gFrOacfFOdZnxqb6aCwNmQ5VMXnxqa5PIq46(Cd3viUFdTeYGCo2TnuITZWTpNTEhVUB6jBScKo(3SOsWCUH5vvPHbHr0fo)QEw18yEJxmrrm4CBetldCZQNmbQBUjtIypi1njsc32qj9BfBNHB3y7mCtNyAjFDGq1T6jtG6MlOaDaoRtg18xZ4MliG8uriCDFUH7ke3VHwczqoh72gkX2z42NZwVdUUB6jBScKo(3SOsWCUH5vvPLekGRsbYDHJMcYTqgiu(4BcLNyIqXtcTwZjH6WbH6dHoDbKJgscC(fZk3ScCm74Enq2yfirOlqO(qOreQKq(LAyqyeDHZVQNvnfKBHmqOlsO(IqxGqJRTIhiWvP64iqYUqOlsO1Aoju3ju3juhoi0kVsHtbX1wXdWnImqO8Hq5jMiuhoi0Pv8aJ2iYa3G4scGq5dHUZ34ftuedo3scfWvPa5UW5MBYKi2dsDtIKWTnus)wX2z42n2od34lcfqO7gfi3fo3CbfOdWzDYOM)Ag3CbbKNkcHR7ZnCxH4(n0sidY5y32qj2od3(C2A(VUB6jBScKo(3SOsWCU1XrSe4ajKfqGqxKqRVXlMOigCUH1kvZdCZnzse7bPUjrs42gkPFRy7mC7gBNHB43kvZdCZfuGoaN1jJA(RzCZfeqEQieUUp3WDfI73qlHmiNJDBdLy7mC7ZzR3PR7MEYgRaPJ)nlQemNBDCelboqczbei0fju(MqxGq9HqX8QQ0WGomCXc0lbnfKBHmqO8Hq5jMiuhoiumVQknmOddxSa9sqlH8lju3VXlMOigCUL9kJiSIMBUjtIypi1njsc32qj9BfBNHB3y7mCBZRmc8qBfn3CbfOdWzDYOM)Ag3CbbKNkcHR7ZnCxH4(n0sidY5y32qj2od3(C26D(6UPNSXkq64FJxmrrm4CBVOu4IOCULPBUjtIypi1njsc32qj9BfBNHB3y7mCdpqukekUOCULjc1NA3V5ckqhGZ6Krn)1mU5ccipvecx3NB4UcX9BOLqgKZXUTHsSDgU95SozCD30t2yfiD8VzrLG5CRJJyjWbsilGaHUiHwtOlqO(qOyEvvAyqhgUyb6LGMcYTqgiu(qO8eteQdhekMxvLgg0HHlwGEjOLq(LeQ734ftuedo3YELrewrZn3KjrShK6MejHBBOK(TITZWTBSDgUT5vgbEOTIgc1NA3V5ckqhGZ6Krn)1mU5ccipvecx3NB4UcX9BOLqgKZXUTHsSDgU95SoRVUB6jBScKo(3SOsWCUvHIEbTONsbYHq5dHUZmUXlMOigCUfxf5gunxyfn3CtMeXEqQBsKeUTHs63k2od3UX2z4gURICdQMqTv0CZfuGoaN1jJA(RzCZfeqEQieUUp3WDfI73qlHmiNJDBdLy7mC7ZzD686UPNSXkq64FZIkbZ5gGxEcMmHKMc1kouf3ScCbyji5kcKmqOlqODCelboqczbeiuFtO1e6ceQpeAeHkjKFP2ErPWfr5CltAki3czGqxKqRqrVG2iYa3G4YnEKqXtcLH2oTJe6ceAeHkjKFPggegrx48R6zvtb5wide6IeAfk6f0grg4gexUXJekEsOm02PDKqD)gVyIIyW5weHPAUWkAU5MmjI9Gu3KijCBdL0VvSDgUDJTZWnCryQMqTv0qO(u7(nxqb6aCwNmQ5VMXnxqa5PIq46(Cd3viUFdTeYGCo2TnuITZWTpN1PVUUB6jBScKo(3SOsWCU5dHgrOsc5xQTxukCruo3YKMcYTqgi0fj0ku0lOnImWniUCJhj0fi0icvsi)snmimIUW5x1ZQMcYTqgi0fj0ku0lOnImWniUCJhju3juhoiuFiumVQknmimIUW5x1ZQMhtcDbc1hcTJJyjWbsilGaH6BcTMqD4GqRqrVGMc4bKekEsOreQKq(LA7fLcxeLZTmPPGClKbcDrcTJJaj12lkfUikNBzslIcdH6oH6oH6WbHoTIhy0grg4gexsaekFi0icvsi)sT9IsHlIY5wM0uqUfYaH6WbH6dHc4LNGjtiPXSvbOe4gKKhpGqxGqX8QQ0y2QaucCdsYJhOPGClKbcLp(Mq5jMiu8KqDsOUFJxmrrm4ClIWunxyfn3CtMeXEqQBsKeUTHs63k2od3UX2z4gUimvtO2kAiuFC6(nxqb6aCwNmQ5VMXnxqa5PIq46(Cd3viUFdTeYGCo2TnuITZWTpN1jFFD30t2yfiD8VzrLG5CdZRQsddcJOlC(v9SQ5X8gVyIIyW5wsOaomOdZn3KjrShK6MejHBBOK(TITZWTBSDgUXxekGqXh6WqO(u7(nxqb6aCwNmQ5VMXnxqa5PIq46(Cd3viUFdTeYGCo2TnuITZWTpFUXxGQ2Rmh)p)]] )

    storeDefault( [[SimC BM Stomp: precombat]], 'actionLists', 20180421.220053, [[dmZTbaGEKsTlrOxJIA2IA(ivUjL6UkuUnv2PG9s2nf7xrggQ63knuuKbdKHlshueDmeDoKclevAPkQfJWYb1drfpv1YOK1HuYerkAQkyYGmDjxuHCzORJsTvusBgGTlcEosMgqLhl0HLACafJgPQttvNef8maDnGQopk03qj(RcvVfO0Iud6JmnrgHeHEODO(9ootG4Apb616sP1eOuymUoIU0Fe2Nw66ZygBkublEsWWdosGjAzbKgabQ)um67SN2D5xJcwGhOEYy5xdLguGud6JmnrgHex9Ke(SVyuNITZTMXtXsNbdKp21cRBwdQBVqS2WH2H66H2H6C6CEcetynbIuFgZytHkyXtYcjV(msTSHJiLguPZHEmYS9Ma6qtjcD7fk0ouxLcwAqFKPjYiK4QNKWN9fJ6PB5xJodgiFSRfw3Sgu3EHyTHdTd11dTd1PlcaapFmcaayzAl)AgJoy9zmJnfQGfpjlK86Zi1YgoIuAqLoh6XiZ2BcOdnLi0TxOq7qDvQ0PjcOzNlXvLe]] )


    storeDefault( [[Survival Primary]], 'displays', 20261205.1, [[d8J6haGFvY5LIdkvwOu1dLsnrPeDrvyJuQ(OusJKKKtIkDmQ4LKKAMKuDtij7KIFcPgkQ6OOOOLcjEkyQiCvPe2kkk53qnnuuy5ewlKuA6knEuKVRi7vSDvQbRIoSKftjpgLMmQ4YQAZuPpJcJMeNgPRdXRvu6wOOQDbjf7MOHrvnCeTmkLNrsONtQRPOyBqsLVHIkJJKGZbjvTosIwVIQJts5EOOu3MQmBfooHiaN3TqgBhV6baQx7RtarCtVRHkVo58UfYydudsLcuWt83hX4eWAqNpV1bEQBmIvGg0UU6FjkbJF1X4hGj0UU6FjkbJF1X4hqusgFBLND20hqI4XLfl1XWmcOgYJ8CSJLlqN)X4ylqHiQwiPBaYr18Ia1GuPAJ9SQL)MpgNamfJFGAqQueLGXV838X4eGzI8iVoeX4eIaMY7dGcIUuu51jP4zXEw1gOJDPy51P6u9gdQpWHSSgpN0haLF8L(JXMVdZ5747hayfuYnWs9EMTF2ySfIahYYA8CsFat59bqbrxkQ86KZ7wiJnak)4l9hJnFhMZ3X3pqh7sXYRt1P6ngviB2anXW82ur)a1GuPAJ9SQL)(igNaAYFmSpkTsB8alcraRyCcWigNaIyCcuX4KnGAipYZHRKdLTwSqN(aa5ZsRbDETuSmgBZmtaTcEcMOlRs3r6dSLGXV83hXkGAipY3nOmKEVCdWgGTixkwAhlxGo)JXXwGAqQuDJPQrZFZhJtat59baeXn9UgxN8cQxjAci(rG2hgIducWwKlflTJLlSnJpa6wqOoxZra1qEKNdxwSeOZ)yMXpWSwDswfSiabAEu42QQicOj)XW(O0kXkqnivkIsW4x(7JyCcqLCOS1IfDswfSiakCBvvebiQXl3RZwfyeYy8d4rLDhXylatODD1)YvYHYwlwOJXpqdAxx9VDiIkg)aZAzhlxGo)JXXwGzTSJLlSnJpa6wqOoxZrasb1Ren2XYfOZ)yCSfGYILOwm2lgNzcSLGXV2XYnapX1jus91PPec8ua1qEKNJQ71PpGwbpXvYHYwlwOtFaklwcKflvYiMzcSLGXVDswfSiqpAcc0OcfUTQkIaKcQxjA4YILaD(hZm(bM1YowUb4jUoHsQVonLqGNcOvWtQ(BSOsoujdD6dSLGXV838XkGwbp1UixkwQJva2ICPyz3GYqgO9HH4aLaAQh547qFeJTahYYA8CsFaTcEQdzXPpWnvtTOd62q0q(bScWeAxx9VDiIkg)amH21v)RQ71X4eylbJFTJLlqN)X4ylGwbp1HikUsxCScuiIIOH8dyH46gqRGNaI0hqusgprd5hOSOd62eGf7zvl)9rScuJPQrZFZN(aAf8e)nF6dOvWtDhPpaVG6vIMRZ2f5sXYRZoerfavyjdmw)xN2renbQbPsbk4j(B(yCcOgcLDwMfvdBZ4dubyXEw1YFZhRaAf8e)9r6duiIci)XGBlJXMVJVk4eOgtvJM)(i9bud5r(wsfp7sXYaOWTvvreGTixkwAhl3a8exNqj1xNMsiWtb4fuVs0CD2UixkwgqlQLId0G21v)lxjhkBTyHog)aaRGsUbc4vmbeX4eOLVBHm20hWRyQ7ig)aSf5sXYojRcweOhnbbAufObTRR(xv3RJH5DcynOZN36apfRafIO6KSkyrGE0eeOrL6h2jc4ILBaEIRtOK6Rttje4PaOQyI6H4DDsq9(yur)aAf8emrxwLoKfN(aBjy8RDSCHTz8bq3cc15AocWHQjhvdrd5hOcOvWteLGXV60hWRyQdzXX4hGu8SypRA74vpaq9AFDciIB6Dnu51jP4zXEw1gOqefQOYp9bQbPs1nMQgn)9rmob8OsGig)afIO4kDXenKFalex3aQH8ipN2f5sXsD6dWeAxx9VTlYLIL6y8d0G21v)B7ICPyPog)aO8JV0Fm28TH6CS5pdQXjGhv2HS4y8ZMa]] )

    storeDefault( [[Survival AOE]], 'displays', 20261205.1, [[dee8haqiIkQnHKsULkq7cjLAysPJjjldv6ziPyAevY1uHSnKuPVruPghsQ4CevO1ruL7ruroOcwOI8qjvtufWfvuBus5JuunskIojr5LueMjfPBQcANu6NqQHsHJIKQAPQOEkyQiCvIQARiPkRLOc2RyWq4WuTyu1JrQjJkUSQ2Se(msmAICAuETkuZwQUTeTBc)gQHJOJtrz5K65KmDLUUkTDi57k04rsoVuSEvK9drNQqeGZx43(oyyAaGvwhjc4QrXq5D5HebNVWV9nG3jLCqcpAGAo2Qa8D2PtM3XJd9E4d0GUOq9lHRP8Rk22auHUOq9lHRP8Rk22aAxq5Rl90hNPaIBPmASqfBvaZU)95udlwGD6JTIBa)QD5lyBaYU386aENuYRJl591aLrSvbOk2dwrnhfObDrH6xzcomAFXAvSTbO(3)(QqeBvicy9YpW5RYLKhseK6NgxY7BGb6LHfiryktTXkhdmlC((Zjtbo)93vFSCBRK72Q22aaTMrUbww5lNAZgl3qeyw489NtMcy9YpW5RYLKhseC(c)23aN)(7QpwUTvYDBvBBGb6LHfiryktTXsDYMnqtShKl10gW7KsEDCjVVgOMJTkGI879ADxjvh3X6qeGp2QauITkGo2QaESvzdy29VphzcomAFXAvMcWOXcG0PzckXEuaLeEegzlT0WCMcSUMYVgOMdFaZU)9h6mkIYxSbOdq7KldlQHflWo9XwXnG3jL8H(O3OmqzeBvaRx(bGRgfdL3rIya9Ca93duF2smFoaTtUmSOgwSW20)aOLpHPYSZbm7(3NJmASayN(yLR2ahZpiOLW6aeOnolZCtseqr(9ETURKcFaVtk5eUMYVgOMJTkatWHr7lwpiOLW6aNLzUjjcq49xSiryUgFjJTnqjtmmhl3auHUOq9RmbhgTVyTk22anOlku)oC1ESTboMVgwSa70hBf3ahZxdlwyB6Fa0YNWuz25aKAwPRBQHflWo9XwXnGscpw3jxgwOcFG11u(TgwSbmiqIaCHcjcRR14XaMD)7ZXetQmfqjHhLj4WO9fRvzkaJglKdyCzSvhfyDnLFhe0syDGj0eeOp8SmZnjraACjVVgOMdFasnR01nYOXcGD6JvUAd4xTpiOLW6atOjiqFOPZ1ic4DsjNW1u(1aLrSvbwxt5xdugHpaTtUmSyOZOicuF2smFoGIvs2)b0ZXYnWSW57pNmfqjHhhUlo8bqXumEwNTnenKFa(auHUOq97Wv7X2gGk0ffQFnXKk2QaRRP8BnSyb2Pp2kUbus4XHR2LjkWHpGF1ord5hG)wueqjHhbImfq7ckprd5hW5zD22eqjHhnqzKPaEF0BugOmYuaLeECyo8boMVgwSbmiqIaCHcjcRR14XagAwPRBqIOUtUmSajIHR2dCiwqbJvpse1U6MaENuYbj8ObkJyRcy2LrFm1JPGTP)b8a04sEFnqze(akj8ObQ5mfWVAhi)Ex2bITnG3h9gLbQ5mfWS7F)dW0p9YWIaNLzUjjcq7KldlQHfBadcKiaxOqIW6AnEmGscpAIVHNj4WeuuzkGHMv66gKiQ7KldlcO0(YWbaAnJCdOyck9NAjN97Idu6ubeX2g4aFHF7BMcu6unmhBBaANCzyXGGwcRdmHMGa9HbAqxuO(1etQypyva(o70jZ74XWhWVA)qM4ZuGcSydyqGeb4cfsewxRXJbo0PIvElrIGGv(XsnTbus4ryKT0sd3fNPaMD)7ZPUtUmSqLPaa5tZ8o7KVmSiwUhDuaLeEKW1u(vLPaLovd3fhBBas9tJl59DWW0aaRSoseWvJIHY7Ydjcs9tJl59nahMIS7nenKFa6aENuYh6JEJYa1CSvbkzcGiwUb8R2LjkWenKFa(BrrG11u(TgwSW20)aOLpHPYSZbOcDrH636o5YWcvSTbAqxuO(TUtUmSqfBBGZF)D1hl3wUu3kUThrTRcuYed3fhl3Sja]] )

    storeDefault( [[Marksmanship Primary]], 'displays', 20261205.1, [[d0tEiaGFQshublKk9qQOjcsCrvQnsk(ivOrsv4KG4LirMjb1nPkANu8tv0qjvhtkTucYtHMkOUksuBLuk6RKsvJfKuopkTwQawMkPHrvnDG9kUocdwQ4WswSu8yKAYQWLvAZe6ZiPrJOttY3vOxtk5wubAxKsPDJQFRQHJIJlv6zGKmnQGUgsyBGKQTtGXrkfgpi16iLkRxL45uA5eDBPQzROtBGdESIfXemOlCqu170BhplPw2(IBjvmAN3ohRyrmbbRjdzHK)OUG7yAd2mvxU448hhMZ0eKUyaQNpWPjFzq3ty4tpdcnRZNlyLG9iUbLfN66KCP1kUblcz5PIVXnyxILyp08CaQUSX0EnyrilkZvGGmZIDLbRjdz587BkGUa9yAdc9POODbq4hk6c8sBm(bRjdzbxsQlqxGEmTbTK)OZIbOEUnnbRjdz587BkGUG7yAdAz25uZSSKo)5ldCqzmTbPgtBWMyAdwX0gqWUelXEaHFOOlWlTXniBmo4vOYpi7POODbqzNfBm(bH(uu0UaOSZIng)GiZsRQP6sbuppMRu4WGwYFehvaAYH74gur)C3xESsN)8LboOmg)GuJXpytm(bRyAdiyxILyhMkQ8(LdcshKUyaQNR55auDzJP9AqgPQVKSqOFoQUSXqHFWAYqwdZXI1Ql4oM2GGssDbAEoavx2yAVgSlXsSholgG6524g0u9BqplPw2(IBjvmE7Olv9LKn4XolwnphGQlBmTomOCNbDEBGVfkiDXaupxZZbiGDUbpPmSWqm3b5e9qOFUnghg0b(V35ZfSsWEe3GDjwI9ac9Zr1Lngk8dQvZaNM8LbHp1fcIJEahK(7BkGUG70eSiKfeU4dZYSbBiefdQOFoYu0ko1yOiiJu1xswi0px7vhaYyOWpOLzNtnZYsMMGmsvFjzHq)Cpwfvsqmu4h0s(Jd3Xnynzil4ssDb6cUJPnOIFOOlWlh40KVmOqqC0d4GwvpZChoVJ5AWEfF4ogOk4nVAM7rCdQOFU7lpwzCdQvJMNdq1LnM2Rb1QrZZbiGDUbpPmSWqm3bzKQ(sYQ55auDzJP9AWIqwdCAYxg09eg(0tHV1aheusQlqZZbb1H92blU1BhtjL)yWUelXEqjxBCdAj)ri8dfDbEPnUbv0p3b(VpMwkcckj1fmWPjFzq3ty4tpfcIJEahK9uu0UGbczfJFqOpffTlyGqwX4hSlXsShqOFU2RoaKXqHFWUelXoWPjF5POODbXqrq6VVPa6c0ttq6IbOE(WurLh05Tb(wOGwYFuxWDCdkCzboFUGvAvppMR(TAd)2whQTqvql5poqa(4guGYQAutfGfMLzd2eSMJfRvxWDCdESZIvZZbiGDUbpPmSWqm3bzpffTlac)qrxGxAJXpOL8hhiKfeU4NMGfHSGzz2GneIIbTK)ich3GYItDHzz2GvJAQaSbH(uu0Ua4ssDb2y8dwZXI1QlqpUbTK)iu2zXge(gQbhSzQUCXX5pMMGwYFKslBJIFO4uTXnynzilK8h1fOhtBWUekAT0MklcyNBWkiOKuxGUG70eSlXsSiGDUbfcIJEahKs7YmyzwAGqfq9XnOL8h1fOh3GDjwIfkk5sduppOqqC0d4G0fdq9Cnpheuh2BhS4wVDmLu(JblczHm7CcbkX4hSMmK1WCSyT6c0JPniOKuxGMNdqa7CdEszyHHyUdckj1fOlqpnbHYkwetqCd2xqpChJFWJDwSdCAYxge(ux4BnWbzpffTlGsU2yCW2GqFkkAxaLCTX0gSxXhiaFm(bfFoiOoS3oyXTE7ykP8hdcDm(bTK)ioQa0KdeGpUbpuwMzXcZYSbRGh7Sy18CqqDyVDWIB92Xus5pg0s(JWLK6cSXnyxILyh40KVmOqqC0d4GmYL(7BkWGUWbrvVtVD8SKAz7lULuXODE7Wix6VVPab7lOhiaFm(b7lOr4yAd2R4iCm(b1QrZZbb1H92blU1BhtjL)yq2trr7cGlj1fyJXpi0NII2f4SyaQNBJXpi7POODbolgG652y8dk0o3YUXC1)kuV9QpfABBWUelXEaH(5ESkQKGyOWpGe]] )

    storeDefault( [[Marksmanship AOE]], 'displays', 20261205.1, [[d0dEiaGFQQoOuAHk4HuPMOuPUOk1gjuFKkPrsvXjbXlrPYmje3uQKDsPFQcdLkogvzPiv9uOPcQRIuPTIsv1xPsOXIsv68eSwQe1YajdtkMoWEfxhHblvCyjlMu9yenzf6YkTzs5ZiLrJKttY3LQEnH0TOQu7Ikb7gv)wvdhfhxL4zuvY0qQ4AOu2gkvLTJsghkvX4bPwhvISEvspNILt0TvrZwrhVahCC1kIjO1rKGO60T)oDvsrnNf3qPyCj)DgxTIyccwtgQcP(Ehw3X6fuFQUE11533oNrpizXaupVLts9YGdhWWhDfeAb3pN1kb7ygckloT1n1skAgcweYQlfFZqWlelXok(5auDDJ1dQGfHSOlxbcYmlHvgSMmuL7)uVaoSCI1li0hAAMfaHpQilWlnX2eSMmufCjPTahwoX6f0q99UlgG65MOhSMmuL7)uVaoSUJ1lOHzNtXZYq5(NVmWbLX6fKwSEb1J1lyfRxabVqSe7ie(OISaV0KHGcX6BO8vtqHdnnZc6ENLqSnbH(qtZSGU3zjeBtqKzjv1uDTaQNhluSrNGgQVh7vasQ27Ohur(8HxoUs3)8LboOm2MG0ITjOESnbRy9ci4fILyBNkA8ZLdcsgKSyaQNl(5auDDJ1dQGms1zjfGq(CuDDJLonbRjdv1o7lbJdR7y9cckjTfi(5auDDJ1dQGxiwID0DXaup3KHG26Cd2vjf1CwCdLIXFN2J7GJ7See)CaQUUX6rNGYDg09Tf(M(GKfdq9CXphGaH5g8GUWIaXEhKtCcH85My9c6Y)F6(5SwjyhZqWlelXocH85O66glDAckQElNK6LbHpCOhIR(ahK8p1lGdR7OhSiKfeU2dlWSb1j00cQiFoYuKkoTyzliJuDwsbiKp3fvJaQyzRjOHzNtXZYqf9Gms1zjfGq(CFwfnkqSS1e0q99T3rpynzOk4ssBboSUJ1lOIpQilWlB5KuVmi9qC1h4Gg1jZCBpUJfQGNkE7DS(k4nV0N7ygcQiF(WlhxzgckQU4Ndq11nwpOckQU4NdqGWCdEqxyrGyVdYivNLuq8ZbO66gRhublcz1YjPEzWHdy4JUe5wmCqqjPTaXphe0b2FhS4g)DSLu(9bVqSe7i7gmziOH67HWhvKf4LMmeur(Cx()Zy9yliOK0wqlNK6LbhoGHp6IEiU6dCqHdnnZcAjKvSnbH(qtZSGwczfBtWlelXocH85UOAeqflBnbVqSeBlNK6LhAAMfelBbj)t9c4WYj6bjlgG65TtfnEq33w4B6dAO(Ehw3ziOiLb4(5SwPr98yHQXJ9045rhxWxbnuFFlb4JEqwkJsxnvabybMnOEWA2xcghw3zi44olbXphGaH5g8GUWIaXEhu4qtZSai8rfzbEPj2MGgQVVLqwq4AF0dweYcwGzdQtOPf0q99iCgckloTfwGzdw6QPciee6dnnZcGljTfyITjyn7lbJdlNme0q99DVZsii8n7foO(uD9QRZVp6bnuFp7wbDfFuXPzYqWAYqvi137WYjwVGxiuKIY(vgeim3G6bbLK2cCyDh9GxiwIfbcZni9qC1h4GSBxMwdZscOVaQpdbnuFVdlNme8cXsSDRKljq98G0dXvFGdswma1Zf)Cqqhy)DWIB83Xws53hSiKfYSZjKUJTjynzOQ2zFjyCy5eRxqqjPTaXphGaH5g8GUWIaXEheusAlWHLt0d29QvetqgcEwq3EhBtWXDwcTCsQxge(WrKBXWbfo00mlGDdMy9TxqOp00mlGDdMy9cEQ4TeGp2MGAphe0b2FhS4g)DSLu(9bHowF75l2cAO(ESxbiPAjaFgcoQmmZsawGzdsgCCNLG4Ndc6a7VdwCJ)o2sk)(GgQVhUK0wGjdbVqSeBlNK6LbPhIR(ahKrUK)PEbADejiQoD7VtxLuuZzXnukgxYFhg5s(N6fi4zbDlb4JTj4zbnchRxWtfhHJTjOO6IFoiOdS)oyXn(7ylP87dkCOPzwaCjPTatSnbH(qtZSa3fdq9CtSnbfo00mlWDXaup3eBtq635wMnwOAGI95bvdBUGxWlelXocH85(SkAuGyzRjGea]] )

    storeDefault( [[Beast Mastery Primary]], 'displays', 20261205.1, [[deuRjaqlec2fvvXWi0XOsltQYZKQsttQkUMQqBtQQ6BuvvghcrNJuLY6KQk3JuL4GkXcLIhsvzIivCrqSrsLpsvLrQk4KiLxIuPzIu1njv1oP4NiyOuLJsQs1svf9uOPIORsQITsQs6RuvvnwecTwQQs7vmyvvhwYILkpgjtwjDzfBMk(mbgnPCAsEncPzRu3wkTBI(nWWrPJdsTCu9CknDvUoO2ob9DvLXJqDEuSEqY(vLoUHm464uW7BXJ(GOQ137FZu279x)YEdNPFV)RJtbVVGSCvBXzOrbKOcQjMhfd2TvqbLFBW3YENUGmeCCSZrwCbZzJrmiXm(asHd)M10eKxsbJpTHIOPjybZl9vYjnbHgEGNvDa5HkOMyC7fSG5LEKQli7UygEWAZQv(aTD15j0lg3GetWXXohn5QIQoa3gJyq9o8ap2qgJBidAQ2j4tyBP1V3Fw(qbA7Ql4c1PaY3F6v2lg9wqiYQBpRPj4ZzpLDIPNOR)j6kkgeP4k2l4PAh9IyUy6fYGqKv3Ewttqt1obFcBlT(9(Voof8(c(C2tzNy6j66FIUIIbxOofq((tVYEXqK5YfKjgIqV(kgSTiEb(aXigS2SALpqBxDEcHeJBqRQLDpleGetVGTfXlqIrmO)caT(asHd)M10e0Yo7TUDz18b2aEidYJXnOGyCd2fJBWkg3CbTAGppHEPji0Wd8SstUQOQdWTPjyBrmsgJBqIj44yNJS4cMZgJyqgcoo25OZSlMyedsmbhh7C0z2ftmIbvuajYwukPGyEmOvd8HFQJsBbsAcEfxWCEcHKUGqdpWZYwjq2oYlivqQI9uaPoG8qfutmU9ccn8apR0OaYhgLaTlM(lgKQypfqUiP0a8GneijjOFqRg4JUdtNsUQKcSPji0Wd8S6RypfqAttqt1obBMYEV)6x2B4mV)ECvBXzccrwD7znnblyEHSZEtJoX0t0vKiDdsvSNci1bKhEm7jib9qspndKGfmVOjDaKmStWoyhNGehJyqOHh4zLgfqIkOMyEumir7wKuAaEqscEpP53dKbVIlyoDa5HkOMyC7fCvzz3fdjd7eScsmbhh7ClW8kgXGSCvBXzOrbK(VA90IP)IbTSZERBxwT0f0JRAloZ7VVI9uazqlVofiidbhh7ClW8kgXG1MvRilUG58ecjg3Gk5QIQoaFrsPb4bFsZVhidsw7rEV)(XbWSXigSvjxGetVGuG2U68e6LUGkkGSbWxhEAcs0oDa5HkOMyC7fKOD6aYdpM9eKGEiPNMbsqwUQT4m6aYdvqnX42lOvd8TajnbVIlyoDa5f0J89hlP993uCo4li0Wd8Ss3gBAcA1aF0KRkQ6aCBAcw7VIX6jesAcEfxWClsknapydbssc6)KMFpqgurbKna(6W9b2aEidYJrmOGyed2fJyWkg3CbxNDXOdipub1eJBFccn8apR0Oas)xTEAX0hXGqdpWZIKsdWj44yNlMhdA1aFEcHKMGuf7PaYLTsGmOpigsipdA1aF0z2ftqsierYG0x2ZhqkC4wfqgtprxIu01Tp(tFdA1aFlWhinbfQSQo1wDmKmStWUG1MvRw2FfJ1tiKyCdUo7IrhqE4XSNGe0dj90mqckHBPrbK2y6tqRg4BbMx0KoG0fSG5fjd7eSd2XjOvd8HKPjiVKcgsg2jy1P2QJjyTz1QL9xXy9e6fJBWA)vmwpHEPjisXvSxWGqdpWdEm7j4tA(9azqpUQT4mV)(k2tbKV)lW8kO(aPaaWoV)6G5mbRnRwHAGppHEX4geAyffr1RklEm7jyfS2SAfzXfmNNqVyCdUo7IzrsPb4bjj4rpeDKbP7mSlw2H6EwNcKMGfmVwKuAaEWgcKKe0NEi6idcn8ap0rXhQtbKbFsZVhidsvSNci1bKxqpY3FSK23FtX5GVG8zh0hedjKNbzi44yNJMCvrvhGBJrm4vCbZPdip8y2tqc6HKEAgibVIlyopHEPliDgNcEFPlifOTRopHqsxqffq6VaqBmUpgKHGJJDo62yJHi4gSBRGck)2GV0fS2SAfQb(8ecjg3Goa5f0J89hlP993uCo4lO(fXQw423Fsv7etFfdA1aF4N6O0wGpqAcsmbhh7C0TXgJBW1zxm6aYlOh57pws77VP4CWxqRg4JS4cMZMMGqdpWZIKsdWd(KMFpqgKLpuG2U6w8OpiQA99(3mL9E)1VS3Wz637plFOaTD1fezhkvTvqvNciJP3J9nilx1wCgAua5dJsG2ft)fd2QKizmIbjANoG8c6r((JL0((Bkoh8f0Qb(8vSNciTPliXeCCSZ5RypfqAJrmidbhh7C(k2tbK2yed(C2tzNy6j2R)U9eF0FCd2QKlWhigXCja]] )

    storeDefault( [[Beast Mastery AOE]], 'displays', 20261205.1, [[dmeUjaqiPIOnHkrUfQe2LurAyKQJjflJk5zGKMgIkxdrvBtQq8nPIQXjvIoNuHQ1jvs3tQiCqLyHsPhsLAIikDrvXgjL(OuPgjiXjrQEjQKMjsPBIk1oP4NQsdLQ6OsfklfK6PqtfHRkvWwLkK(QurzSOsuRvQe2RyWG4Wswmv5XizYkPlRyZuXNrfJgvDAIEnIIzRu3wQA3e(nWWrPJJiTCsEoLMUkxhuBNu8DvvJhP48Oy9iI9RQCAcrW1XPG33IpTbrzV7piTtzVpiCx2BumD9dY64uW7liRs2xkg6uabkjzIHC6b92ssiP7n4FzVJxqMxhh7CeLIZC2y0dsdJBGqZOUznTbvLGZ4MFOitAdwWQIBPysBqsHh4zvlqCOKKjMgxblyv1bH8cYUlMrfS2S8LBqVxD(A8JPjinXWfnqL8b7yWd8ydrmnHiOP6NGqdBl(U(bHvnuGEV6cUqDsG4dcTs7fthp4JO82ZAAdc9SNYoX4sVPZ1B01dIukj7f8K9tNqpxmUcrWhr5TN10g0u9tqOHTfFx)GSoof8(cc9SNYoX4sVPZ1B01dUqDsG4dcTs7ftxMlxqMy4cxqvpybRk6chabd7e0d2XjyTz5l3GEV6818ettqkqVxD(A8JxWEPyb(aX4kybRQfbfpqfS9LG4LBAF0se0Yo7T2Dz5Dd2avicQIPjiNyAc6fttWkMMCb7caO3nqOzu3SM2GKcpWZkDXQKQoGYM2GwEW)Yt8c2lflpX4kiZRJJDoYo7Ijg9G0864yNJSZUyIrpOKciq2Isk4ed5dA5b)4V8O4xEsBWRuCMZxZt8csk8aplBjhr)iUGubPk2tceAbIdLKmX04kOaUNofqyJPjO3wscjDVb)XliZRJJDo6IvjvDaLng9GKcpWZQ7I9KaHnTbnv)eSDk79bH7YEJI5dYY7tWAZYxl7)IX6R5jMMGRsl7UyiyyNGubPk2tceAbIdpM9e8Tde0s38e0k7z3ZY7tmUc(ikV9SM2GKcpWZkDkGaLKmXqo9GKXBrqXdubjE9HME3qHiybRkKD2B6Kng9GQzh09JH4b6GwEWpxhgpPyvk4ytBqwLSVum0PaIotUE8Xqo9Gw2zV1UllF8cELIZCAbIdLKmX04kiRs2xkg6uabugjh(lgOQhS2S8frP4mNVMNyAckfRsQ6aQfbfpqfeA6DdfIGe1Ee3hKUvay2y0dA5b)KD2ftqIhUmrqAEDCSZrukoZzJrpOKciAbQ1rL2GKXtlqCOKKjMgxbjJNwG4WJzpbF7abT0npbzvY(sXOfiousYetJRGskGOlaG(yAiFWRuCMtlqCb9j(GGLW(bXukf4piPWd8SY1wBAdA5b)0fRsQ6akBAdA5b)(AEsBWRuCMBrqXdubBFjiE5gA6DdfIGRZUyweu8avqIxFAF0seS2)fJ1xZtAdsk8apR0PaIotUE8Xqo9GKcpWZIGIhOEDCSZfd5dA5b)(A8tBqQI9KaXYwYre09JH4b6GskGOfOwhLBWgOcrqvm6b5eJEqVy0dwX0KliTL9CdeAgLvceX4sVPl1BAixNc1GwEW)c8bIxqnsR0tULhdbd7e0l46SlgTaXHssMyAixW1zxmAbIdpM9e8Tde0s38eSVOz5jg9GwEW)cSQOlCaXlybRkcg2jOhSJtqlp4hjsBqvj4memStWYtULhtW(IgKig9G1(VyS(A8tBqlp43DXEsGWgVG1MLVw2)fJ1xJFmnb9vY(sX8bXDXEsG4dYcSQcYnqWbaSZheTWkMG1MLVqEWVVg)yAcskSKImDuPfpM9eScIukj7f0kfC2dxQtwWhiiPWd8GhZEccn9UHcrqUod7ILDOoORtcsBWAZYxip43xZtmnbjfEGhYkvd1jbIGqtVBOqeKQypjqOfiUG(eFqWsy)GykLc8hK51XXo3cSQIrpinVoo25wGvvm6bVsXzoTaXHhZEc(2bcAPBEcELIZC(A8JxqYoof8(IxqkqVxD(AEIxqFLSVumFqCxSNeicAv1jbbzEDCSZX1wBmCrtqAEDCSZX1wBmnbRnlFrukoZ5RXpMMGoaXf0N4dcwc7hetPuG)GCx0i7H7)Gqi7NyGQEqlp4h)Lhf)c8bsBqAEDCSZrxSkPQdOSXOhCD2fJwG4c6t8bblH9dIPukWFqlp4NOuCMZM2GKcpWZIGIhOcs7JwI2xcIxUdYQgkqVxDl(0geL9U)G0oL9(GWDzVrX01piSQHc07vxW(IMf4deJEqKDOK1wssDsGigxKhQb7LcKigxbjJNwG4c6t8bblH9dIPukWFqQI9KaXIGIhOc2(sq8YDqAEDCSZ5UypjqyJrpiZRJJDo3f7jbcBm6bHE2tzNyCP7QJ04sN8DAtqsHh4zLofqaLrYH)IbQ65sa]] )


    ns.initializeClassModule = HunterInit

end
