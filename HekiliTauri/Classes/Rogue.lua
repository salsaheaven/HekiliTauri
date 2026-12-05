-- Rogue.lua
-- December 2017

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


local tinsert, tsort = table.insert, table.sort


-- This table gets loaded only if there's a supported class/specialization.
if (select(2, UnitClass('player')) == 'ROGUE') then

    ns.initializeClassModule = function ()
        setClass( "ROGUE" )

        setPotion( "prolonged_power" )

        -- Resources
        addResource( "energy", SPELL_POWER_ENERGY )
        addResource( "combo_points", SPELL_POWER_COMBO_POINTS, true )

        setRole( "attack" )

        addHook( 'specializationChanged', function ()
            setPotion( 'prolonged_power' )
            setRole( "tank" or "attack" )
        end )

        setRegenModel( {
            goremaws_bite = {
                resource = 'energy',

                spec = 'subtlety',
                aura = 'goremaws_bite',

                last = function ()
                    return state.buff.goremaws_bite.applied + floor( state.query_time - state.buff.goremaws_bite.applied )
                end,

                interval = 1,
                value = 5,
            },

            master_of_shadows = {
                resource = 'energy',

                spec = 'subtlety',
                aura = 'master_of_shadows',

                last = function ()
                    return state.query_time - ( ( state.query_time - state.buff.master_of_shadows.applied ) % 0.5 )
                end,

                interval = 0.5,
                value = 4
            },

            tier20_4pc = {
                resource = 'energy',

                spec = 'subtlety',
                aura = 'symbols_of_death',

                last = function ()
                    return state.buff.symbols_of_death.applied + floor( state.query_time - state.buff.symbols_of_death.applied )
                end,

                interval = 1,
                value = function () return state.set_bonus.tier20_4pc > 0 and 2 or 0 end
            }
        } )


        -- Talents
        --[[ Alacrity: Your finishing moves have a 20% chance per combo point to grant 2% Haste for 20 sec, stacking up to 10 times. ]]
        addTalent( "alacrity", 193539 ) -- 19249

        --[[ Anticipation: You may have a maximum of 10 combo points. Finishers still consume a maximum of 5 combo points. ]]
        addTalent( "anticipation", 114015 ) -- 19240

        --[[ Cheat Death: Fatal attacks instead reduce you to 7% of your maximum health. For 3 sec afterward, you take 85% reduced damage. Cannot trigger more often than once per 6 min. ]]
        addTalent( "cheat_death", 31230 ) -- 22123

        --[[ Dark Shadow: While Shadow Dance is active, all damage you deal is increased by 30%. ]]
        addTalent( "dark_shadow", 245687 ) -- 22335

        --[[ Death from Above: Finishing move that empowers your weapons with shadow energy and performs a devastating two-part attack.     You whirl around, dealing up to 29,459 damage to all enemies within 8 yds, then leap into the air and Eviscerate your target on the way back down, with such force that it has a 50% stronger effect. ]]
        addTalent( "death_from_above", 152150 ) -- 21188

        --[[ Deeper Stratagem: You may have a maximum of 6 combo points, your finishing moves consume up to 6 combo points, and your finishing moves deal 5% increased damage. ]]
        addTalent( "deeper_stratagem", 193531 ) -- 19239

        --[[ Elusiveness: Feint also reduces all damage you take from non-area-of-effect attacks by 30% for 5 sec. ]]
        addTalent( "elusiveness", 79008 ) -- 22122

        --[[ Enveloping Shadows: Deepening Shadows reduces the remaining cooldown of Shadow Dance by an additional 1.0 sec per combo point spent.    Shadow Dance gains 1 additional charge. ]]
        addTalent( "enveloping_shadows", 238104 ) -- 22336

        --[[ Gloomblade: Punctures your target with your shadow-infused blade for 16,221 Shadow damage, bypassing armor.    Awards 1 combo point. ]]
        addTalent( "gloomblade", 200758 ) -- 19235

        --[[ Marked for Death: Marks the target, instantly generating 6 combo points. Cooldown reset if the target dies within 1 min. ]]
        addTalent( "marked_for_death", 137619 ) -- 22133

        --[[ Master of Shadows: Gain 25 Energy over 3 sec when you enter Stealth or activate Shadow Dance. ]]
        addTalent( "master_of_shadows", 196976 ) -- 22132

        --[[ Master of Subtlety: Attacks made while stealthed and for 5 seconds after breaking stealth cause an additional 10% damage. ]]
        addTalent( "master_of_subtlety", 31223 ) -- 19233

        --[[ Nightstalker: While Stealth or Shadow Dance is active, you move 20% faster and your abilities deal 12% more damage. ]]
        addTalent( "nightstalker", 14062 ) -- 22331

        --[[ Prey on the Weak: Enemies disabled with your Blind, Kidney Shot, Cheap Shot, or Sap take 10% increased damage from all sources. ]]
        addTalent( "prey_on_the_weak", 131511 ) -- 22114

        --[[ Shadow Focus: Abilities cost 25% less Energy while Stealth or Shadow Dance is active. ]]
        addTalent( "shadow_focus", 108209 ) -- 22333
            local function shadow_focus( x )
                if buff.stealth.up or buff.shadow_dance.up then
                    return x * 0.75
                end
                return x
            end

        --[[ Soothing Darkness: You heal 3% of your maximum life every 1 sec while Stealth or Shadow Dance is active. ]]
        addTalent( "soothing_darkness", 200759 ) -- 22128

        --[[ Strike from the Shadows: Shadowstrike also stuns your target for 2 sec. Players are Dazed for 5 sec instead. ]]
        addTalent( "strike_from_the_shadows", 196951 ) -- 22334

        --[[ Subterfuge: Your abilities requiring Stealth can still be used for 3 sec after Stealth breaks.    Also increases the duration of Shadow Dance by 1 sec. ]]
        addTalent( "subterfuge", 108208 ) -- 22332

        --[[ Tangled Shadow: Nightblade now decreases the target's movement speed by an additional 20%. ]]
        addTalent( "tangled_shadow", 200778 ) -- 22131

        --[[ Vigor: Increases your maximum Energy by 50 and your Energy regeneration by 10%. ]]
        addTalent( "vigor", 14983 ) -- 19241

        --[[ Weaponmaster: Your abilities have a 6% chance to hit the target twice each time they deal damage. ]]
        addTalent( "weaponmaster", 193537 ) -- 19234


        -- Traits
        addTrait( "akaaris_soul", 209835 )
        addTrait( "catlike_reflexes", 197241 )
        addTrait( "concordance_of_the_legionfall", 239042 )
        addTrait( "demons_kiss", 197233 )
        addTrait( "embrace_of_darkness", 197604 )
        addTrait( "energetic_stabbing", 197239 )
        addTrait( "feeding_frenzy", 238140 )
        addTrait( "finality", 197406 )
        addTrait( "flickering_shadows", 197256 )
        addTrait( "fortunes_bite", 197369 )
        addTrait( "ghost_armor", 197244 )
        addTrait( "goremaws_bite", 209782 )
        addTrait( "gutripper", 197234 )
        addTrait( "legionblade", 214930 )
        addTrait( "precision_strike", 197235 )
        addTrait( "second_shuriken", 197610 )
        addTrait( "shadow_fangs", 221856 )
        addTrait( "shadow_nova", 209781 )
        addTrait( "shadows_of_the_uncrowned", 241154 )
        addTrait( "shadows_whisper", 242707 )
        addTrait( "soul_shadows", 197386 )
        addTrait( "the_quiet_knife", 197231 )
        addTrait( "weak_point", 238068 )


        -- Auras
        addAura( "alacrity", 193538, "duration", 20, "max_stack", 10 )
        addAura( "cloak_of_shadows", 31224 )
        addAura( "crimson_vial", 185311, "duration", 6 )
        addAura( "death_from_above", 152150, "duration", 1 )
        addAura( "deepening_shadows", 185314 )
        addAura( "embrace_of_darkness", 197603, "duration", 10 )
        addAura( "evasion", 5277, "duration", 10 )
        addAura( "feeding_frenzy", 242705, "duration", 30, "max_stack", 3 )
        addAura( "feint", 1966, "duration", 5 )
        addAura( "finality_eviscerate", 197496, "duration", 30 )
        addAura( "finality_nightblade", 197498, "duration", 30 )
        addAura( "fleet_footed", 31209 )
        addAura( "goremaws_bite", 220901, "duration", 6 )
        addAura( "marked_for_death", 137619, "duration", 60 )
        addAura( "master_of_subtlety", 31665, "duration", 5 )
        addAura( "mastery_executioner", 76808 )
        addAura( "nightblade", 195452, "duration", 18, "tick_time", 2 )
            class.auras[ 197395 ] = class.auras.nightblade
            modifyAura( "nightblade", "duration", function( x )
                return x + ( talent.deeper_stratagem.enabled and 3 or 0 )
            end )

        addAura( "relentless_strikes", 58423 )
        addAura( "sap", 6770, "duration", 60 )
        addAura( "shadow_blades", 121471, "duration", 15 )
            modifyAura( "shadow_blades", "duration", function( x )
                return x + ( artifact.soul_shadows.rank * 3.334 )
            end )

        addAura( "shadow_dance", 185422, "duration", 4 )
            modifyAura( "shadow_dance", "duration", function( x )
                return x + ( talent.subterfuge.enabled and 1 or 0 )
            end )

        addAura( "shadow_gestures", 257945, "duration", 15 )  -- t21 4pc
        addAura( "shadow_techniques", 196912 )
        addAura( "shadowstep", 36554, "duration", 2 )
        addAura( "shroud_of_concealment", 114018, "duration", 15 )
        addAura( "shuriken_combo", 245650, "duration", 15, "max_stack", 5 )

        addAura( "stealth", 1784, "duration", 3600 )
            class.auras[ 115191 ] = class.auras.stealth
            modifyAura( "stealth", "id", function( x )
                return talent.subterfuge.enabled and 115191 or x
            end )

        addAura( "subterfuge", 115192, "duration", 3 )
        addAura( "symbols_of_death", 212283, "duration", 10 )
        addAura( "tricks_of_the_trade", 57934 )
        addAura( "vanish", 11327, "duration", 3 )


        local true_stealth_change = 0
        local emu_stealth_change = 0

        RegisterEvent( "UPDATE_STEALTH", function ()
            true_stealth_change = GetTime()
        end )

        state.stealthed = setmetatable( {}, {
            __index = function( t, k )
                
                if k == "rogue" then
                    return state.buff.stealth.up or state.buff.vanish.up or state.buff.shadow_dance.up or state.buff.subterfuge.up

                elseif k == "mantle" then
                    return state.buff.stealth.up or state.buff.vanish.up

                elseif k == "all" then
                    return state.buff.stealth.up or state.buff.vanish.up or state.buff.shadow_dance.up or state.buff.subterfuge.up or state.buff.shadowmeld.up

                end

                return false
            end
        } )


        local last_mh = 0
        local last_oh = 0
        local last_shadow_techniques = 0
        local swings_since_sht = 0

        RegisterEvent( "COMBAT_LOG_EVENT_UNFILTERED", function( event, _, subtype, _, sourceGUID, sourceName, _, _, destGUID, destName, destFlags, _, spellID, spellName, _, amount, interrupt, a, b, c, d, offhand, multistrike, ... )
            if sourceGUID == state.GUID then
                if subtype == "SPELL_ENERGIZE" and spellID == 196911 then
                    last_shadow_techniques = GetTime()
                    swings_since_sht = 0
                end

                if subtype:sub( 1, 5 ) == 'SWING' and not multistrike then
                    if subtype == 'SWING_MISSED' then
                        offhand = spellName
                    end

                    local now = GetTime()

                    if now > last_shadow_techniques + 3 then
                        swings_since_sht = swings_since_sht + 1
                    end

                    if offhand then last_mh = GetTime()
                    else last_mh = GetTime() end
                end
            end
        end )

        local sht = {}

        state.time_to_sht = setmetatable( {}, {
            __index = function( t, k )
                local n = tonumber( k )
                n = n - ( n % 1 )

                if not n or n > 5 then return 3600 end

                if n <= swings_since_sht then return 0 end

                local mh_speed = state.swings.mainhand_speed
                local mh_next = ( state.swings.mainhand > state.now - 3 ) and ( state.swings.mainhand + mh_speed ) or state.now + ( mh_speed * 0.5 )

                local oh_speed = state.swings.offhand_speed               
                local oh_next = ( state.swings.offhand > state.now - 3 ) and ( state.swings.offhand + oh_speed ) or state.now

                table.wipe( sht )

                sht[1] = mh_next + ( 1 * mh_speed )
                sht[2] = mh_next + ( 2 * mh_speed )
                sht[3] = mh_next + ( 3 * mh_speed )
                sht[4] = mh_next + ( 4 * mh_speed )
                sht[5] = oh_next + ( 1 * oh_speed )
                sht[6] = oh_next + ( 2 * oh_speed )
                sht[7] = oh_next + ( 3 * oh_speed )
                sht[8] = oh_next + ( 4 * oh_speed )


                local i = 1

                while( sht[i] ) do
                    if sht[i] < last_shadow_techniques + 3 then
                        table.remove( sht, i )
                    else
                        i = i + 1
                    end
                end

                if #sht > 0 and n - swings_since_sht < #sht then
                    table.sort( sht )
                    return max( 0, sht[ n - swings_since_sht ] - state.query_time )
                else
                    return 3600
                end
            end
        } )


        addMetaFunction( "state", "bleeds", function ()
            return ( debuff.garrote.up and 1 or 0 ) + ( debuff.rupture.up and 1 or 0 )
        end )

        addMetaFunction( "state", "cp_max_spend", function ()
            return talent.deeper_stratagem.enabled and 6 or 5
        end )

        addMetaFunction( "state", "finality", function ()
            return debuff.nightblade.pmultiplier > 1
        end )

        addMetaFunction( 'state', 'gcd', function()
            return 1.0
        end )
        
        -- We don't want to auto-advance to the next GCD because we have to use some off-GCD abilities while in DfA.
        class.NoGCD = true

        addHook( "reset_precast", function ()
            if state.buff.vanish.up then state.applyBuff( "stealth", 3600 ) end
            emu_stealth_change = 0

            if state.talent.master_of_subtlety.enabled and not state.stealthed.rogue then
                if state.now - true_stealth_change < 5 then
                    state.applyBuff( "master_of_subtlety", 1 )
                    state.buff.master_of_subtlety.applied = true_stealth_change
                    state.buff.master_of_subtlety.duration = 5
                    state.buff.master_of_subtlety.expires = true_stealth_change + 5
                end
            end

            state.debuff.nightblade.pmultiplier = nil

            -- HekiliTauri 0.3.0
            if ns.rogueResetPrecast then ns.rogueResetPrecast() end
        end )


        addHook( "runHandler", function( ability )
            if not class.abilities[ ability ] or not class.abilities[ ability ].passive then
                if state.buff.stealth.up then
                    state.removeBuff( "stealth" )
                    state.setCooldown( "stealth", 2 )

                    if state.talent.master_of_subtlety.enabled then
                        state.applyBuff( "master_of_subtlety", 5 )
                    end

                    if state.equipped.mantle_of_the_master_assassin then
                        state.applyBuff( "master_assassins_initiative", 5 )
                    end

                    if state.talent.subterfuge.enabled then
                        state.applyBuff( "subterfuge" )
                    end

                    emu_stealth_change = state.query_time
                end
                
                if state.buff.vanish.up then
                    state.removeBuff( "vanish" )
                    state.setCooldown( "stealth", 2 )

                    if state.talent.master_of_subtlety.enabled then
                        state.applyBuff( "master_of_subtlety", 5 )
                    end

                    if state.equipped.mantle_of_the_master_assassin then
                        state.applyBuff( "master_assassins_initiative", 5 )
                    end

                    if state.talent.subterfuge.enabled then
                        state.applyBuff( "subterfuge" )
                    end

                    emu_stealth_change = state.query_time
                end
                
                if state.buff.shadowmeld.up then
                    state.removeBuff( "shadowmeld" )

                    if state.talent.master_of_subtlety.enabled then
                        state.applyBuff( "master_of_subtlety", 5 )
                    end

                    if state.talent.subterfuge.enabled then
                        state.applyBuff( "subterfuge" )
                    end

                    emu_stealth_change = state.query_time
                end

            end
        end )


        -- Legendaries
        addGearSet( "cinidaria_the_symbiote", 133976 )

        addGearSet( "denial_of_the_halfgiants", 137100 )

            local function comboSpender( amt, resource )
                if resource == 'combo_points' then
                    -- HekiliTauri 0.3.0: Finisher-Effekte für Meucheln/Gesetzlosigkeit, Alacrity für alle Specs
                    if amt > 0 and not state.spec.subtlety then
                        if ns.rogueFinisherEffects then ns.rogueFinisherEffects( amt ) end
                        if state.talent.alacrity.enabled and amt >= 5 then
                            state.addStack( "alacrity", 20, 1 )
                        end
                    end

                    if state.spec.subtlety then
                        if amt > 0 then
                            state.gain( 6 * amt, "energy" )
                        end

                        if amt > 0 and state.equipped.denial_of_the_halfgiants then
                            if state.buff.shadow_blades.up then
                                state.buff.shadow_blades.expires = state.buff.shadow_blades.expires + 0.2 * amt
                            end
                        end

                        if state.talent.alacrity.enabled and amt >= 5 then
                            state.addStack( "alacrity", 20, 1 )
                        end

                        if amt > 0 and state.set_bonus.tier21_2pc > 0 then
                            if state.cooldown.symbols_of_death.remains > 0 then
                                state.cooldown.symbols_of_death.expires = state.cooldown.symbols_of_death.expires - ( 0.2 * amt )
                            end
                        end
                    end
                end
            end

            addHook( 'spend', comboSpender )
            addHook( 'spendResources', comboSpender )

        addGearSet( "insignia_of_ravenholdt", 137049 )
        addGearSet( "mantle_of_the_master_assassin", 144236 )
            addAura( "master_assassins_initiative", 235027, "duration", 3600 )

            addMetaFunction( "state", "mantle_duration", function( x )
                if state.stealthed.mantle then return state.cooldown.global_cooldown.remains + state.buff.master_assassins_initiative.duration
                elseif state.buff.master_assassins_initiative.up then return state.buff.master_assassins_initiative.remains end
                return 0
            end )


        addGearSet( "shadow_satyrs_walk", 137032 )
            addMetaFunction( "state", "ssw_refund_offset", function( x )
                return target.distance
            end )

        addGearSet( "soul_of_the_shadowblade", 150936 )
        addGearSet( "the_dreadlords_deceit", 137021 )
            addAura( "the_dreadlords_deceit", 228224, "duration", 3600, "max_stack", 20 )
            class.auras[ 208693 ] = class.auras.the_dreadlords_deceit
            modifyAbility( "the_dreadlords_deceit", "id", function( x )
                if spec.subtlety then return 228224 end
                return 208693
            end )

        addGearSet( "the_first_of_the_dead", 151818 )
            addAura( "the_first_of_the_dead", 248210, "duration", 2 )

        addGearSet( "will_of_valeera", 137069 )
            addAura( "will_of_valeera", 208403, "duration", 5 )

        setTalentLegendary( "soul_of_the_shadowblade", "assassination", "vigor" )
        setTalentLegendary( "soul_of_the_shadowblade", "outlaw", "vigor" )
        setTalentLegendary( "soul_of_the_shadowblade", "subtlety", "vigor" )

        -- Tier Sets
        addGearSet( "tier21", 152163, 152165, 152161, 152160, 152162, 152164 )
        addGearSet( "tier20", 147172, 147174, 147170, 147169, 147171, 147173 )
        addGearSet( "tier19", 138332, 138338, 138371, 138326, 138329, 138335 )


        addGearSet( "fangs_of_the_devourer", 128476 )
        setArtifact( "fangs_of_the_devourer" )


        local function calculate_multiplier( spellID )
            if spellID == class.abilities.nightblade.id and UnitBuff( "player", class.auras.finality_nightblade.name, nil, "PLAYER" ) then return 2 end
            return 1
        end


        RegisterEvent( "COMBAT_LOG_EVENT_UNFILTERED", function( event, _, subtype, _, sourceGUID, sourceName, _, _, destGUID, destName, destFlags, _, spellID, spellName, _, amount, interrupt, a, b, c, d, offhand, multistrike, ... )
            if sourceGUID == state.GUID then
                if subtype == "SPELL_AURA_APPLIED" then
                    if spellID == class.auras.nightblade.id and ( subtype == 'SPELL_AURA_APPLIED'  or subtype == 'SPELL_AURA_REFRESH' or subtype == 'SPELL_AURA_APPLIED_DOSE' ) then
                        ns.saveDebuffModifier( spellID, UnitBuff( "player", class.auras.finality_nightblade.name, nil, "PLAYER" ) and 2 or 1 )
                        ns.trackDebuff( spellID, destGUID, GetTime(), true )
                    end
                end
            end
        end )  


        addSetting( 'shadow_dance_energy', 90, {
            name = "Shadow Dance: Energy",
            type = "range",
            desc = "Set the amount of energy that is required before Shadow Dance will be recommended.",
            min = 0,
            max = 100,
            step = 1,
            width = "full"
        } )


        -- Abilities

        -- Backstab
        addAbility( "backstab", {
            id = 53,
            spend = 35,
            spend_type = "energy",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 8,            
            notalent = "gloomblade",
        } )

        modifyAbility( "backstab", "spend", shadow_focus )

        addHandler( "backstab", function ()
            gain( 1 + ( buff.shadow_blades.up and 1 or 0 ), "combo_points" )
            if buff.the_first_of_the_dead.up then gain( 4, "combo_points" ) end
        end )


        -- Blind
        --[[ Blinds the target, causing it to wander disoriented for 1 min. Damage will interrupt the effect. Limit 1. ]]

        addAbility( "blind", {
            id = 2094,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 120,
            min_range = 0,
            max_range = 15,
            passive = true,
        } )

        addHandler( "blind", function ()
            -- proto
        end )


        -- Cheap Shot
        --[[ Stuns the target for 4 sec.    Awards 2 combo points. ]]

        addAbility( "cheap_shot", {
            id = 1833,
            spend = 40,
            min_cost = 40,
            spend_type = "energy",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 0,
            usable = function () return stealth.rogue end,
        } )

        modifyAbility( "cheap_shot", "spend", shadow_focus )

        addHandler( "cheap_shot", function ()
            gain( 2 + ( buff.shadow_blades.up and 1 or 0 ), "combo_points" )
        end )


        -- Cloak of Shadows
        --[[ Provides a moment of magic immunity, instantly removing all harmful spell effects. The cloak lingers, causing you to resist harmful spells for 5 sec. ]]

        addAbility( "cloak_of_shadows", {
            id = 31224,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 90,
            min_range = 0,
            max_range = 0,
            passive = true,
        } )

        addHandler( "cloak_of_shadows", function ()
            -- proto
        end )


        -- Crimson Vial
        --[[ Drink an alchemical concoction that heals you for 30% of your maximum health over 6 sec. ]]

        addAbility( "crimson_vial", {
            id = 185311,
            spend = 30,
            min_cost = 30,
            spend_type = "energy",
            cast = 0,
            gcdType = "off",
            cooldown = 30,
            min_range = 0,
            max_range = 0,
            passive = true,
        } )

        modifyAbility( "crimson_vial", "spend", shadow_focus )

        addHandler( "crimson_vial", function ()
            applyBuff( "crimson_vial", 6 )
        end )


        -- Death from Above
        --[[ Finishing move that empowers your weapons with shadow energy and performs a devastating two-part attack.     You whirl around, dealing up to 96,125 damage to all enemies within 8 yds, then leap into the air and Eviscerate your target on the way back down, with such force that it has a 50% stronger effect. ]]

        addAbility( "death_from_above", {
            id = 152150,
            spend = 25,
            min_cost = 25,
            spend_type = "energy",
            cast = 0,
            gcdType = "spell",
            talent = "death_from_above",
            cooldown = 20,
            min_range = 0,
            max_range = 15,
            usable = function () return combo_points.current > 0 end,
            recheck = function () return buff.shadow_dance.remains, buff.the_first_of_the_dead.remains - 1, buff.death_from_above.remains - 0.149 end,
        } )

        modifyAbility( "death_from_above", "spend", function( x )            
            if buff.feeding_frenzy.up then return 0 end
            return shadow_focus( x )
        end )

        addHandler( "death_from_above", function ()            
            local cost = min( 5 + ( talent.deeper_stratagem.enabled and 1 or 0 ), combo_points.current )
            spend( cost, "combo_points" )
            removeStack( "feeding_frenzy" )
            gainChargeTime( "shadow_dance", cost * ( 1.5 + ( talent.enveloping_shadows.enabled and 1 or 0 ) ) )
            applyBuff( "death_from_above" )
            if state.set_bonus.tier21_4pc > 0 then
                if state.buff.shadow_gestures.up then
                    state.removeBuff( "shadow_gestures" )
                    state.gain( cost, "combo_points" )
                end
            end 
        end )


        -- Distract
        --[[ Throws a distraction, attracting the attention of all nearby monsters for 10 seconds. Usable while stealthed. ]]

        addAbility( "distract", {
            id = 1725,
            spend = 30,
            min_cost = 30,
            spend_type = "energy",
            cast = 0,
            gcdType = "spell",
            cooldown = 30,
            min_range = 0,
            max_range = 30,
            passive = true,
        } )

        modifyAbility( "distract", "spend", shadow_focus )

        addHandler( "distract", function ()
            -- proto
        end )


        -- Evasion
        --[[ Increases your dodge chance by 100% for 10 sec. ]]

        addAbility( "evasion", {
            id = 5277,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 120,
            min_range = 0,
            max_range = 0,
            passive = true,
        } )

        addHandler( "evasion", function ()
            applyBuff( "evasion" )
        end )


        -- Eviscerate
        --[[ Finishing move that disembowels the target, causing damage per combo point.     1 point  : 9,854 damage     2 points: 19,708 damage     3 points: 29,562 damage     4 points: 39,416 damage     5 points: 49,270 damage     6 points: 59,124 damage ]]

        addAbility( "eviscerate", {
            id = 196819,
            spend = 35,
            min_cost = 35,
            spend_type = "energy",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 0,
            usable = function () return combo_points.current > 0 end,
        } )

        modifyAbility( "eviscerate", "spend", function( x )
            if buff.feeding_frenzy.up then
                return 0
            end

            return shadow_focus( x )
        end )

        addHandler( "eviscerate", function ()
            local cost = min( 5 + ( talent.deeper_stratagem.enabled and 1 or 0 ), combo_points.current )
            spend( cost, "combo_points" )
            gainChargeTime( "shadow_dance", cost * ( 1.5 + ( talent.enveloping_shadows.enabled and 1 or 0 ) ) )
            if artifact.finality.enabled then
                if buff.finality_eviscerate.up then removeBuff( "finality_eviscerate" )
                else applyBuff( "finality_eviscerate" ) end
            end
            removeStack( "feeding_frenzy" )
            removeBuff( "shuriken_combo" )
            if state.set_bonus.tier21_4pc > 0 then
                if state.buff.shadow_gestures.up then
                    state.removeBuff( "shadow_gestures" )
                    state.gain( cost, "combo_points" )
                end
            end 
        end )


        -- Feint
        --[[ Performs an evasive maneuver, reducing damage taken from area-of-effect attacks by 50% for 5 sec. ]]

        addAbility( "feint", {
            id = 1966,
            spend = 35,
            min_cost = 35,
            spend_type = "energy",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 0,
            passive = true,
        } )

        modifyAbility( "feint", "spend", shadow_focus )

        addHandler( "feint", function ()
            applyBuff( "feint" )
            if equipped.will_of_valeera then applyBuff( "will_of_valeera" ) end
        end )


        -- Gloomblade
        --[[ Punctures your target with your shadow-infused blade for 16,221 Shadow damage, bypassing armor.    Awards 1 combo point. ]]

        addAbility( "gloomblade", {
            id = 200758,
            spend = 35,
            min_cost = 35,
            spend_type = "energy",
            cast = 0,
            gcdType = "spell",
            talent = "gloomblade",
            cooldown = 0,
            min_range = 0,
            max_range = 0,
        } )

        modifyAbility( "gloomblade", "spend", shadow_focus )

        addHandler( "gloomblade", function ()
            gain( 1 + ( buff.shadow_blades.up and 1 or 0 ), "combo_points" )
        end )


        -- Goremaw's Bite
        --[[ Lashes out at the target, inflicting 60,775 Shadow damage and reducing movement speed by 60% for 8 sec. Grants 30 Energy over 6 sec.    Awards 3 combo points. ]]

        addAbility( "goremaws_bite", {
            id = 209782,
            spend = -3,
            spend_type = "combo_points",
            cast = 0,
            gcdType = "spell",
            cooldown = 60,
            min_range = 0,
            max_range = 0,
            toggle = 'artifact',
            equipped = 'fangs_of_the_devourer',

        } )

        addHandler( "goremaws_bite", function ()
            applyBuff( "goremaws_bite" )
            if artifact.feeding_frenzy.enabled then applyBuff( "feeding_frenzy", 30, 3 ) end
        end )


        -- Kick
        --[[ A quick kick that interrupts spellcasting and prevents any spell in that school from being cast for 5 sec. ]]

        addAbility( "kick", {
            id = 1766,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 15,
            min_range = 0,
            max_range = 0,
            toggle = "interrupts",
            usable = function () return target.casting end,
        } )

        addHandler( "kick", function ()
            interrupt()
        end )


        -- Kidney Shot
        --[[ Finishing move that stuns the target. Lasts longer per combo point:     1 point  : 2 seconds     2 points: 3 seconds     3 points: 4 seconds     4 points: 5 seconds     5 points: 6 seconds     6 points: 7 seconds ]]

        addAbility( "kidney_shot", {
            id = 408,
            spend = 25,
            min_cost = 25,
            spend_type = "energy",
            cast = 0,
            gcdType = "spell",
            cooldown = 20,
            min_range = 0,
            max_range = 0,
            usable = function () return stealthed.all and combo_points.current > 0 end,
        } )

        modifyAbility( "kidney_shot", "spend", function( x )
            if buff.feeding_frenzy.up then return 0 end
            return shadow_focus( x )
        end )        

        addHandler( "kidney_shot", function ()
            local cost = min( 5 + ( talent.deeper_stratagem.enabled and 1 or 0 ), combo_points.current )
            spend( cost, "combo_points" )
            gainChargeTime( "shadow_dance", cost * ( 1.5 + ( talent.enveloping_shadows.enabled and 1 or 0 ) ) )
        end )


        -- Marked for Death
        --[[ Marks the target, instantly generating 5 combo points. Cooldown reset if the target dies within 1 min. ]]

        addAbility( "marked_for_death", {
            id = 137619,
            spend = -5,
            spend_type = "combo_points",
            cast = 0,
            gcdType = "off",
            talent = "marked_for_death",
            cooldown = 60,
            min_range = 0,
            max_range = 30,
            passive = true,
        } )

        modifyAbility( "marked_for_death", function( x )
            return x - ( talent.deeper_stratagem.enabled and 1 or 0 )
        end )

        addHandler( "marked_for_death", function ()
            applyDebuff( "target", "marked_for_death" )
            gain( 5 + ( talent.deeper_stratagem.enabled and 1 or 0 ), "combo_points" )
        end )


        -- Nightblade
        --[[ Finishing move that infects the target with shadowy energy, dealing Shadow damage over time and causing attacks against the target to reduce movement speed by 50% for 8 sec. Lasts longer per combo point.     1 point  : 24,108 over 8 sec     2 points: 30,135 over 10 sec     3 points: 36,162 over 12 sec     4 points: 42,189 over 14 sec     5 points: 48,216 over 16 sec     6 points: 54,243 over 18 sec    You deal 15% increased damage to enemies afflicted by your Nightblade. ]]

        addAbility( "nightblade", {
            id = 195452,
            spend = 25,
            min_cost = 25,
            spend_type = "energy",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 0,
            aura = 'nightblade',
            usable = function () return combo_points.current > 0 end,
            recheck = function () return buff.shadow_dance.remains, buff.nightblade.remains - mantle_duration, buff.nightblade.remains - ( buff.nightblade.duration * 0.3 ), buff.nightblade.remains - ( buff.nightblade.tick_time * 2 ), buff.symbols_of_death.remains end,
        } )

        modifyAbility( "nightblade", "spend", function( x )
            if buff.feeding_frenzy.up then return 0 end
            return shadow_focus( x )
        end )

        addHandler( "nightblade", function ()
            local cost = min( 5 + ( talent.deeper_stratagem.enabled and 1 or 0 ), combo_points.current )
            spend( cost, "combo_points" )

            gainChargeTime( "shadow_dance", cost * ( 1.5 + ( talent.enveloping_shadows.enabled and 1 or 0 ) ) )

            applyDebuff( "target", "nightblade", 6 + ( cost * ( set_bonus.tier19_2pc > 0 and 4 or 2 ) ) )

            if artifact.finality.enabled then
                if buff.finality_nightblade.up then
                    debuff.nightblade.pmultiplier = 2
                    removeBuff( "finality_nightblade" )
                else
                    debuff.nightblade.pmultiplier = 1
                    applyBuff( "finality_nightblade" )
                end
            end

            if state.set_bonus.tier21_4pc > 0 then
                if state.buff.shadow_gestures.up then
                    state.removeBuff( "shadow_gestures" )
                    state.gain( cost, "combo_points" )
                end
            end 
        end )


        -- Pick Lock
        --[[ Allows opening of locked chests and doors that require a skill level of up to 500. ]]

        addAbility( "pick_lock", {
            id = 1804,
            spend = 0,
            cast = 1.5,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 5,
        } )

        addHandler( "pick_lock", function ()
            -- proto
        end )


        -- Pick Pocket
        --[[ Pick the target's pocket. ]]

        addAbility( "pick_pocket", {
            id = 921,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 0.5,
            min_range = 0,
            max_range = 10,
            passive = true,
            usable = function () return stealthed.all end,
        } )

        addHandler( "pick_pocket", function ()
            -- proto
        end )


        -- Sap
        --[[ Incapacitates a target not in combat for 1 min. Only works on Humanoids, Beasts, Demons, and Dragonkin. Damage will revive the target. Limit 1. ]]

        addAbility( "sap", {
            id = 6770,
            spend = 35,
            min_cost = 35,
            spend_type = "energy",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 10,
            passive = true,
        } )

        modifyAbility( "sap", "spend", shadow_focus )

        addHandler( "sap", function ()
            applyDebuff( "target", "sap" )
        end )


        -- Shadow Blades
        --[[ Draws upon surrounding shadows to empower your weapons, causing auto attacks to deal Shadow damage and abilities that generate combo points to generate 1 additional combo point. Lasts 15 sec. ]]

        addAbility( "shadow_blades", {
            id = 121471,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 180,
            min_range = 0,
            max_range = 0,
            passive = true,
            toggle = "cooldowns",
        } )

        addHandler( "shadow_blades", function ()
            applyBuff( "shadow_blades" )
        end )


        -- Shadow Dance
        --[[ Allows use of all Stealth abilities and grants all the combat benefits of Stealth for 4 sec. Effect not broken from taking damage or attacking. Abilities cost 25% less while active.  ]]

        addAbility( "shadow_dance", {
            id = 185313,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 60,
            charges = 2,
            recharge = 60,
            min_range = 0,
            max_range = 0,
            nobuff = "stealth",
            ready = function ()
                return max( energy[ "time_to_" .. ( settings.shadow_dance_energy or 100 ) ], buff.shadow_dance.remains )
            end,
            recheck = function () return buff.death_from_above.remains - 0.5, buff.shadow_dance.remains, target.time_to_die - ( talent.subterfuge.enabled and 5 or 4 ) end,

        } )

        modifyAbility( "shadow_dance", "charges", function( x )
            return x + ( talent.enveloping_shadows.enabled and 1 or 0 ) 
        end )

        addHandler( "shadow_dance", function ()
            applyBuff( "shadow_dance", 4 )
            if artifact.embrace_of_darkness.enabled then applyBuff( "embrace_of_darkness" ) end
        end )


        -- Shadowstep
        --[[ Step through the shadows to appear behind your target and gain 70% increased movement speed for 2 sec. ]]

        addAbility( "shadowstep", {
            id = 36554,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 30,
            charges = 2,
            recharge = 30,
            min_range = 0,
            max_range = 25,
        } )

        addHandler( "shadowstep", function ()
            applyBuff( "shadowstep" )
            setDistance( 5 )
        end )


        -- Shadowstrike
        --[[ Strike the target, dealing 23,914 Physical damage.    While Stealth is active, you strike through the shadows and appear behind your target up to 25 yds away, dealing 25% additional damage.    Awards 2 combo points. ]]

        addAbility( "shadowstrike", {
            id = 185438,
            spend = 40,
            min_cost = 40,
            spend_type = "energy",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 0,
            usable = function () return stealthed.all or buff.shadow_dance.up end
        } )

        modifyAbility( "shadowstrike", "spend", shadow_focus )

        addHandler( "shadowstrike", function ()
             gain( 2 + ( buff.shadow_blades.up and 1 or 0 ), "combo_points" )
             if buff.the_first_of_the_dead.up then gain( 3, "combo_points" ) end
             if equipped.shadow_satyrs_walk then gain( 3 + ( target.distance / 3 ), "energy" ) end
        end )


        -- Shroud of Concealment
        --[[ Extend a cloak that wraps party and raid members within 20 yards in shadows, providing stealth for 15 sec. ]]

        addAbility( "shroud_of_concealment", {
            id = 114018,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 360,
            min_range = 0,
            max_range = 0,
            passive = true,
            usable = function () return stealthed.rogue end,
        } )

        addHandler( "shroud_of_concealment", function ()
            applyBuff( "shroud_of_concealment" )
        end )


        -- Shuriken Storm
        --[[ Sprays shurikens at all targets within 10 yards, dealing 5,496 Physical damage.    Damage increased by 100% while Stealth or Shadow Dance is active.    Awards 1 combo point per target hit. ]]

        addAbility( "shuriken_storm", {
            id = 197835,
            spend = 35,
            min_cost = 35,
            spend_type = "energy",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 0,
        } )

        modifyAbility( "shuriken_storm", "spend", shadow_focus )

        addHandler( "shuriken_storm", function ()
            gain( active_enemies, "combo_points" )
            if active_enemies > 1 then
                addStack( "shuriken_combo", 15, active_enemies - 1 )
            end
        end )


        -- Shuriken Toss
        --[[ Throws a shuriken at an enemy target for 5,495 Physical damage.    Awards 1 combo point. ]]

        addAbility( "shuriken_toss", {
            id = 114014,
            spend = 40,
            min_cost = 40,
            spend_type = "energy",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 30,
        } )

        modifyAbility( "shuriken_toss", "spend", shadow_focus )

        addHandler( "shuriken_toss", function ()
            gain( 1 + ( buff.shadow_blades.up and 1 or 0 ), "combo_points" )
        end )


        -- Sprint
        --[[ Increases your movement speed by 70% for 8 sec. Usable while stealthed.    Allows you to run over water. ]]

        addAbility( "sprint", {
            id = 2983,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 60,
            min_range = 0,
            max_range = 0,
        } )

        modifyAbility( "sprint", "cooldown", function( x )
            if artifact.flickering_shadows.enabled then return x - 10 end
            return x
        end )

        addHandler( "sprint", function ()
            applyBuff( "sprint", 8 )
        end )


        -- Stealth
        --[[ Conceals you in the shadows until cancelled, allowing you to stalk enemies without being seen.  Abilities cost 25% less while stealthed.  ]]

        addAbility( "stealth", {
            id = 1784,
            known = 1784,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 2,
            min_range = 0,
            max_range = 0,
            usable = function () return ( time == 0 ) and not stealthed.all end,
            passive = true,
        }, 115191 )

        modifyAbility( "stealth", "id", function( x )
            if talent.subterfuge.enabled then return 115191 end
            return x
        end )

        addHandler( "stealth", function ()
            applyBuff( "stealth" )
            emu_stealth_change = query_time

            if artifact.embrace_of_darkness.enabled then applyBuff( "embrace_of_darkness" ) end
        end )


        -- Symbols of Death
        --[[ Invoke ancient symbols of power, generating 40 Energy and increasing your damage done by 15% for 10 sec. ]]

        addAbility( "symbols_of_death", {
            id = 212283,
            spend = -40,
            spend_type = "energy",
            cast = 0,
            gcdType = "off",
            cooldown = 30,
            charges = 1,
            recharge = 30,
            min_range = 0,
            max_range = 0,
            passive = true,
            recheck = function () return cooldown.death_from_above.remains - 1 end,
        } )

        modifyAbility( "symbols_of_death", function( x )
            return set_bonus.tier20_4pc > 0 and ( x - 5 ) or x
        end )

        addHandler( "symbols_of_death", function ()
            applyBuff( "symbols_of_death" )
            if equipped.the_first_of_the_dead then applyBuff( "the_first_of_the_dead" ) end
        end )


        -- Tricks of the Trade
        --[[ Redirects all threat you cause to the targeted party or raid member, beginning with your next damaging attack within the next 30 sec and lasting 6 sec. ]]

        addAbility( "tricks_of_the_trade", {
            id = 57934,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 30,
            min_range = 0,
            max_range = 100,
            passive = true,
        } )

        addHandler( "tricks_of_the_trade", function ()
            -- proto
        end )


        -- Vanish
        --[[ Allows you to vanish from sight, entering stealth while in combat. For the first 3 sec after vanishing, damage and harmful effects received will not break stealth. Also breaks movement impairing effects. ]]

        addAbility( "vanish", {
            id = 1856,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 120,
            min_range = 0,
            max_range = 0,
            passive = true,
            usable = function () return boss end,
        } )

        modifyAbility( "vanish", "cooldown", function( x )
            if artifact.flickering_shadows.enabled then return x - 30 end
            return x
        end )

        addHandler( "vanish", function ()
            applyBuff( "vanish" )
            applyBuff( "stealth" )
            if artifact.embrace_of_darkness.enabled then applyBuff( "embrace_of_darkness" ) end
            emu_stealth_change = query_time
        end )


        -- ==========================================================================================
        -- HekiliTauri 0.3.0: Meucheln (Assassination) und Gesetzlosigkeit (Outlaw)
        -- Alle Werte aus der SimC-Spelldatenbank (legion-dev, 7.3.5) bzw. sc_rogue.cpp.
        -- ==========================================================================================
        local G = _G
        local ipairs, pairs, min, max, floor = ipairs, pairs, math.min, math.max, math.floor -- auch in setfenv-Handlern verfügbar

        -- Talente (Meucheln / Gesetzlosigkeit; gemeinsame stehen oben)
        addTalent( "master_poisoner", 196864 )
        addTalent( "elaborate_planning", 193640 )
        addTalent( "hemorrhage", 16511 )
        addTalent( "leeching_poison", 108211 )
        addTalent( "thuggee", 196861 )
        addTalent( "internal_bleeding", 154904 )
        addTalent( "toxic_blade", 245388 )
        addTalent( "exsanguinate", 200806 )
        addTalent( "venom_rush", 152152 )
        addTalent( "ghostly_strike", 196937 )
        addTalent( "swordmaster", 200733 )
        addTalent( "quick_draw", 196938 )
        addTalent( "grappling_hook", 195457 )
        addTalent( "acrobatic_strikes", 196924 )
        addTalent( "hit_and_run", 196922 )
        addTalent( "iron_stomach", 193546 )
        addTalent( "parley", 199743 )
        addTalent( "dirty_tricks", 108216 )
        addTalent( "cannonball_barrage", 185767 )
        addTalent( "killing_spree", 51690 )
        addTalent( "slice_and_dice", 5171 )

        -- Artefakte
        addGearSet( "the_kingslayers", 128870 )
        setArtifact( "the_kingslayers" )
        addGearSet( "the_dreadblades", 128872 )
        setArtifact( "the_dreadblades" )

        addTrait( "kingsbane", 192759 )
        addTrait( "poison_knives", 192376 )
        addTrait( "urge_to_kill", 192384 )
        addTrait( "surge_of_toxins", 192424 )
        addTrait( "curse_of_the_dreadblades", 202665 )
        addTrait( "hidden_blade", 202753 )
        addTrait( "blunderbuss", 202897 )
        addTrait( "loaded_dice", 238139 )
        addTrait( "fortunes_boon", 202907 )
        addTrait( "sabermetrics", 238067 )

        -- Legendaries
        addGearSet( "greenskins_waterlogged_wristcuffs", 137099 )
        addGearSet( "shivarran_symmetry", 141321 )
        addGearSet( "thraxis_tricksy_treads", 137031 )
        addGearSet( "zoldyck_family_training_shackles", 137098 )
        addGearSet( "duskwalkers_footpads", 137030 )
        addGearSet( "the_empty_crown", 151815 )
        addGearSet( "the_curse_of_restlessness", 151817 )

        -- Auren Meucheln
        addAura( "envenom", 32645, "duration", 1 )
        addAura( "rupture", 1943, "duration", 4, "tick_time", 2 )
        addAura( "garrote", 703, "duration", 18, "tick_time", 2 )
        addAura( "internal_bleeding", 154953, "duration", 12, "tick_time", 2 )
        addAura( "deadly_poison_dot", 2818, "duration", 12, "tick_time", 3 )
        addAura( "deadly_poison", 2823, "duration", 3600 )
        addAura( "vendetta", 79140, "duration", 20 )
        addAura( "kingsbane", 192759, "duration", 14, "tick_time", 2 )
        addAura( "toxic_blade", 245389, "duration", 9 )
        addAura( "hemorrhage", 16511, "duration", 20 )
        addAura( "surge_of_toxins", 192425, "duration", 5 )
        addAura( "elaborate_planning", 193641, "duration", 5 )
        addAura( "virulent_poisons", 252277, "duration", 6 )
        addAura( "urge_to_kill", 242164, "duration", 2 )

        -- SimC "refreshable" für Rupture bezieht sich auf die Dauer einer neuen Anwendung mit den aktuellen Combo-Punkten.
        modifyAura( "rupture", "duration", function( x )
            return x * ( 1 + min( state.cp_max_spend, state.combo_points.current ) )
        end )

        -- Auren Gesetzlosigkeit
        addAura( "roll_the_bones", -193316, "duration", 36 ) -- Pseudo-Aura: längster der sechs Würfel-Buffs
        addAura( "jolly_roger", 199603, "duration", 36 )
        addAura( "grand_melee", 193358, "duration", 36 )
        addAura( "shark_infested_waters", 193357, "duration", 36 )
        addAura( "true_bearing", 193359, "duration", 36 )
        addAura( "broadsides", 193356, "duration", 36 )
        addAura( "buried_treasure", 199600, "duration", 36 )
        addAura( "slice_and_dice", 5171, "duration", 36 )
        addAura( "opportunity", 195627, "duration", 10 )
        addAura( "blade_flurry", 13877, "duration", 3600 )
        addAura( "adrenaline_rush", 13750, "duration", 20 )
        addAura( "ghostly_strike", 196937, "duration", 15 )
        addAura( "killing_spree", 51690, "duration", 3 )
        addAura( "curse_of_the_dreadblades", 202665, "duration", 12 )
        addAura( "hidden_blade", 202754, "duration", 15 )
        addAura( "loaded_dice", 240837, "duration", 45 )
        addAura( "blunderbuss", 202848, "duration", 10 )
        addAura( "greenskins_waterlogged_wristcuffs", 209423, "duration", 15 )
        addAura( "shivarran_symmetry", 226318, "duration", 3 )
        addAura( "sprint", 2983, "duration", 8 )

        local rtb_buff_list = { "jolly_roger", "grand_melee", "shark_infested_waters", "true_bearing", "broadsides", "buried_treasure" }

        -- Ausdrücke wie in sc_rogue.cpp
        addMetaFunction( "state", "rtb_buffs", function ()
            if not state.spec.outlaw or state.talent.slice_and_dice.enabled then return 0 end
            local n = 0
            for _, b in ipairs( rtb_buff_list ) do
                if state.buff[ b ].up then n = n + 1 end
            end
            return n
        end )

        addMetaFunction( "state", "poisoned", function ()
            return state.debuff.deadly_poison_dot.up
        end )

        addMetaFunction( "state", "poisoned_bleeds", function ()
            if not state.debuff.deadly_poison_dot.up then return 0 end
            return ( state.debuff.garrote.up and 1 or 0 ) + ( state.debuff.rupture.up and 1 or 0 ) + ( state.debuff.internal_bleeding.up and 1 or 0 )
        end )

        -- SimC-Option fok_rotation (Standard aus)
        addMetaFunction( "state", "fok_rotation", function () return false end )

        -- GCD: 1 s für alle Schurken, unter Adrenalinrausch 0,8 s (Spelldaten 13750 Effekt 3: −200 ms)
        addMetaFunction( "state", "gcd", function ()
            if state.spec.outlaw and state.buff.adrenaline_rush.up then return 0.8 end
            return 1.0
        end )

        -- Kosten: Schattenfokus (−25 % in Verstohlenheit)
        local function rogue_cost( x )
            if state.talent.shadow_focus.enabled and ( state.buff.stealth.up or state.buff.vanish.up ) then
                return x * 0.75
            end
            return x
        end

        local function finisher_cp()
            return min( state.cp_max_spend, state.combo_points.current )
        end

        -- Abklingzeit-Verkürzung (Rastlose Klingen / Wahrer Kurs)
        local cdr_list = { "adrenaline_rush", "between_the_eyes", "sprint", "vanish", "grappling_hook", "cannonball_barrage", "killing_spree", "marked_for_death", "death_from_above" }

        local function reduce_cd( key, amount )
            local cd = state.cooldown[ key ]
            if cd and cd.remains > 0 then
                cd.expires = max( state.query_time, cd.expires - amount )
            end
        end

        -- wird aus dem gemeinsamen Combo-Punkt-Hook (comboSpender) aufgerufen
        ns.rogueFinisherEffects = function( cp )
            if state.spec.outlaw then
                local per_cp = 0.5 + ( state.buff.true_bearing.up and 1 or 0 )
                for _, k in ipairs( cdr_list ) do reduce_cd( k, cp * per_cp ) end
                if state.equipped.the_curse_of_restlessness then reduce_cd( "curse_of_the_dreadblades", cp * 0.25 ) end
            elseif state.spec.assassination then
                if state.talent.elaborate_planning.enabled then state.applyBuff( "elaborate_planning" ) end
            end
        end

        -- Combo-Punkte für Erzeuger (Breitseiten, Fluch der Schreckensklingen)
        local function builder_cp( n )
            if state.spec.outlaw then
                if state.buff.broadsides.up then n = n + 1 end
                if state.buff.curse_of_the_dreadblades.up then
                    n = max( n, state.combo_points.max - state.combo_points.current )
                end
            end
            state.gain( n, "combo_points" )
        end

        -- Kampflog: Snapshot-Multiplikator (Nachtpirscher/Täuschung) und Ausbluten
        local snapshot = {}   -- [guid][spellID] = Multiplikator
        local exsang = {}     -- [guid][spellID] = true
        local last_loaded_dice_removed = 0
        local snd_improved = false
        local bleed_ids = { [1943] = "rupture", [703] = "garrote", [154953] = "internal_bleeding" }

        RegisterEvent( "COMBAT_LOG_EVENT_UNFILTERED", function( event, _, subtype, _, sourceGUID, _, _, _, destGUID, _, _, _, spellID )
            if sourceGUID ~= state.GUID then return end

            if bleed_ids[ spellID ] and ( subtype == "SPELL_AURA_APPLIED" or subtype == "SPELL_AURA_REFRESH" ) then
                local m = 1
                local stealthy = G.UnitBuff( "player", class.auras.stealth.name ) or G.UnitBuff( "player", class.auras.vanish.name ) or G.UnitBuff( "player", class.auras.subterfuge.name )
                if spellID == 703 and stealthy and state.talent.subterfuge.enabled then m = 2.25 end
                if spellID == 1943 and stealthy and state.talent.nightstalker.enabled then m = 1.5 end
                snapshot[ destGUID ] = snapshot[ destGUID ] or {}
                snapshot[ destGUID ][ spellID ] = m
                if exsang[ destGUID ] then exsang[ destGUID ][ spellID ] = nil end

            elseif bleed_ids[ spellID ] and subtype == "SPELL_AURA_REMOVED" then
                if snapshot[ destGUID ] then snapshot[ destGUID ][ spellID ] = nil end
                if exsang[ destGUID ] then exsang[ destGUID ][ spellID ] = nil end

            elseif spellID == 200806 and subtype == "SPELL_CAST_SUCCESS" then
                exsang[ destGUID ] = exsang[ destGUID ] or {}
                for id in pairs( bleed_ids ) do exsang[ destGUID ][ id ] = true end

            elseif spellID == 240837 and subtype == "SPELL_AURA_REMOVED" then
                last_loaded_dice_removed = G.GetTime()

            elseif spellID == 5171 and ( subtype == "SPELL_AURA_APPLIED" or subtype == "SPELL_AURA_REFRESH" ) then
                snd_improved = ( G.GetTime() - last_loaded_dice_removed ) < 0.5

            elseif spellID == 5171 and subtype == "SPELL_AURA_REMOVED" then
                snd_improved = false
            end
        end )

        -- Vorhersage-Zustand
        state.rogue_exsang = {}
        state.rogue_snapshot = {}
        state.rogue_snd_improved = false

        state.exsanguinated_check = function( key )
            return state.rogue_exsang[ key ] or false
        end

        state.improved_check = function( key )
            if key == "slice_and_dice" then return state.buff.slice_and_dice.up and state.rogue_snd_improved end
            return false
        end

        ns.rogueResetPrecast = function()
            local guid = G.UnitGUID and G.UnitGUID( "target" )
            table.wipe( state.rogue_exsang )
            for id, key in pairs( bleed_ids ) do
                state.rogue_exsang[ key ] = guid and exsang[ guid ] and exsang[ guid ][ id ] and state.debuff[ key ].up or false
                state.debuff[ key ].pmultiplier = guid and snapshot[ guid ] and snapshot[ guid ][ id ] or 1
            end
            state.rogue_snd_improved = snd_improved

            -- Pseudo-Aura Roll the Bones = längster aktiver Würfel-Buff
            if state.spec.outlaw then
                local rem = 0
                for _, b in ipairs( rtb_buff_list ) do
                    if state.buff[ b ].up then rem = max( rem, state.buff[ b ].remains ) end
                end
                if rem > 0 then state.applyBuff( "roll_the_bones", rem ) end
            end
        end

        -- Energie-Modelle: Venomous Wounds (7 Energie je Blutungs-Tick auf vergiftetem Ziel), Drang zu töten
        class.regenModel = class.regenModel or {}
        class.regenModel.venomous_wounds_rupture = {
            resource = "energy", spec = "assassination", aura = "rupture", debuff = true,
            last = function () local a = state.debuff.rupture.applied; return a + floor( ( state.query_time - a ) / 2 ) * 2 end,
            interval = 2,
            value = function () return state.debuff.deadly_poison_dot.up and 7 or 0 end,
        }
        class.regenModel.venomous_wounds_garrote = {
            resource = "energy", spec = "assassination", aura = "garrote", debuff = true,
            last = function () local a = state.debuff.garrote.applied; return a + floor( ( state.query_time - a ) / 2 ) * 2 end,
            interval = 2,
            value = function () return state.debuff.deadly_poison_dot.up and 7 or 0 end,
        }
        class.regenModel.urge_to_kill = {
            resource = "energy", spec = "assassination", aura = "urge_to_kill",
            last = function () local a = state.buff.urge_to_kill.applied; return a + floor( ( state.query_time - a ) / 0.5 ) * 0.5 end,
            interval = 0.5,
            value = 15,
        }


        -- ================================ Meucheln ================================

        addAbility( "mutilate", {
            id = 1329,
            spend = 55,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            cooldown = 0,
        } )
        modifyAbility( "mutilate", "spend", rogue_cost )
        addHandler( "mutilate", function ()
            gain( 2, "combo_points" )
            applyDebuff( "target", "deadly_poison_dot" )
        end )

        addAbility( "envenom", {
            id = 32645,
            spend = 35,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            cooldown = 0,
            usable = function () return combo_points.current > 0 end,
        } )
        modifyAbility( "envenom", "spend", rogue_cost )
        addHandler( "envenom", function ()
            local cp = min( cp_max_spend, combo_points.current )
            applyBuff( "envenom", 1 + cp )
            if artifact.surge_of_toxins.enabled then applyDebuff( "target", "surge_of_toxins" ) end
            if set_bonus.tier21_2pc > 0 then applyBuff( "virulent_poisons" ) end
            spend( cp, "combo_points" )
        end )

        addAbility( "rupture", {
            id = 1943,
            spend = 25,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            cooldown = 0,
            aura = "rupture",
            usable = function () return combo_points.current > 0 end,
        } )
        modifyAbility( "rupture", "spend", rogue_cost )
        addHandler( "rupture", function ()
            local cp = min( cp_max_spend, combo_points.current )
            local mult = ( talent.nightstalker.enabled and ( buff.stealth.up or buff.vanish.up ) ) and 1.5 or 1
            applyDebuff( "target", "rupture", 4 * ( 1 + cp ) )
            debuff.rupture.pmultiplier = mult
            rogue_exsang.rupture = false
            spend( cp, "combo_points" )
        end )

        addAbility( "garrote", {
            id = 703,
            spend = 45,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            cooldown = 15,
            aura = "garrote",
        } )
        modifyAbility( "garrote", "spend", rogue_cost )
        addHandler( "garrote", function ()
            local sub = talent.subterfuge.enabled and ( buff.stealth.up or buff.vanish.up or buff.subterfuge.up )
            applyDebuff( "target", "garrote" )
            debuff.garrote.pmultiplier = sub and 2.25 or 1
            rogue_exsang.garrote = false
            gain( 1, "combo_points" )
            if sub then setCooldown( "garrote", 0 ) end
        end )

        addAbility( "fan_of_knives", {
            id = 51723,
            spend = 35,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            cooldown = 0,
        } )
        modifyAbility( "fan_of_knives", "spend", rogue_cost )
        addHandler( "fan_of_knives", function ()
            gain( 1, "combo_points" )
            applyDebuff( "target", "deadly_poison_dot" )
            removeBuff( "the_dreadlords_deceit" )
        end )

        addAbility( "poisoned_knife", {
            id = 185565,
            spend = 40,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            cooldown = 0,
        } )
        modifyAbility( "poisoned_knife", "spend", rogue_cost )
        addHandler( "poisoned_knife", function ()
            gain( 1, "combo_points" )
        end )

        addAbility( "hemorrhage", {
            id = 16511,
            spend = 30,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            talent = "hemorrhage",
            cooldown = 0,
            aura = "hemorrhage",
        } )
        modifyAbility( "hemorrhage", "spend", rogue_cost )
        addHandler( "hemorrhage", function ()
            applyDebuff( "target", "hemorrhage" )
            gain( 1, "combo_points" )
        end )

        addAbility( "vendetta", {
            id = 79140,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 120,
            toggle = "cooldowns",
        } )
        addHandler( "vendetta", function ()
            applyDebuff( "target", "vendetta" )
            if artifact.urge_to_kill.enabled then
                gain( 60, "energy" )
                applyBuff( "urge_to_kill" )
            end
        end )

        addAbility( "kingsbane", {
            id = 192759,
            spend = 35,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            cooldown = 45,
            known = function () return equipped.the_kingslayers end,
        } )
        modifyAbility( "kingsbane", "spend", rogue_cost )
        addHandler( "kingsbane", function ()
            applyDebuff( "target", "kingsbane" )
            gain( 1, "combo_points" )
        end )

        addAbility( "toxic_blade", {
            id = 245388,
            spend = 20,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            talent = "toxic_blade",
            cooldown = 25,
        } )
        modifyAbility( "toxic_blade", "spend", rogue_cost )
        addHandler( "toxic_blade", function ()
            applyDebuff( "target", "toxic_blade" )
            gain( 1, "combo_points" )
        end )

        addAbility( "exsanguinate", {
            id = 200806,
            spend = 25,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            talent = "exsanguinate",
            cooldown = 45,
        } )
        modifyAbility( "exsanguinate", "spend", rogue_cost )
        addHandler( "exsanguinate", function ()
            -- Spelldaten 200806: Blutungen laufen 150 % schneller ab → Restdauer × 1/2,5
            for _, k in ipairs( { "rupture", "garrote", "internal_bleeding" } ) do
                if debuff[ k ].up then
                    debuff[ k ].expires = query_time + debuff[ k ].remains * 0.4
                    rogue_exsang[ k ] = true
                end
            end
        end )


        -- ============================== Gesetzlosigkeit ==============================

        addAbility( "saber_slash", {
            id = 193315,
            spend = 50,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            cooldown = 0,
        } )
        addHandler( "saber_slash", function ()
            builder_cp( 1 )
            removeStack( "hidden_blade" )
        end )

        addAbility( "pistol_shot", {
            id = 185763,
            spend = 40,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            cooldown = 0,
        } )
        modifyAbility( "pistol_shot", "spend", function( x )
            if buff.opportunity.up then return 0 end
            return x
        end )
        addHandler( "pistol_shot", function ()
            builder_cp( 1 + ( ( buff.opportunity.up and talent.quick_draw.enabled ) and 1 or 0 ) )
            removeBuff( "opportunity" )
            removeBuff( "blunderbuss" )
        end )

        addAbility( "run_through", {
            id = 2098,
            spend = 35,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            cooldown = 0,
            usable = function () return combo_points.current > 0 end,
        } )
        addHandler( "run_through", function ()
            spend( min( cp_max_spend, combo_points.current ), "combo_points" )
        end )

        addAbility( "between_the_eyes", {
            id = 199804,
            spend = 35,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            cooldown = 20,
            usable = function () return combo_points.current > 0 end,
        } )
        addHandler( "between_the_eyes", function ()
            spend( min( cp_max_spend, combo_points.current ), "combo_points" )
        end )

        addAbility( "roll_the_bones", {
            id = 193316,
            spend = 25,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            cooldown = 0,
            known = function () return not talent.slice_and_dice.enabled end,
            usable = function () return combo_points.current > 0 end,
        } )
        addHandler( "roll_the_bones", function ()
            local cp = min( cp_max_spend, combo_points.current )
            -- Welche Buffs gewürfelt werden, ist zufällig: die alten verschwinden, nur die Gesamtdauer ist bekannt.
            for _, b in ipairs( { "jolly_roger", "grand_melee", "shark_infested_waters", "true_bearing", "broadsides", "buried_treasure" } ) do
                removeBuff( b )
            end
            applyBuff( "roll_the_bones", 6 * ( 1 + cp ) )
            removeBuff( "loaded_dice" )
            spend( cp, "combo_points" )
        end )

        addAbility( "slice_and_dice", {
            id = 5171,
            spend = 25,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            talent = "slice_and_dice",
            cooldown = 0,
            usable = function () return combo_points.current > 0 end,
        } )
        addHandler( "slice_and_dice", function ()
            local cp = min( cp_max_spend, combo_points.current )
            rogue_snd_improved = buff.loaded_dice.up
            applyBuff( "slice_and_dice", 6 * ( 1 + cp ) )
            removeBuff( "loaded_dice" )
            spend( cp, "combo_points" )
        end )

        addAbility( "ghostly_strike", {
            id = 196937,
            spend = 30,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            talent = "ghostly_strike",
            cooldown = 0,
            aura = "ghostly_strike",
        } )
        addHandler( "ghostly_strike", function ()
            applyDebuff( "target", "ghostly_strike" )
            builder_cp( 1 )
        end )

        addAbility( "ambush", {
            id = 8676,
            spend = 60,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            cooldown = 0,
            usable = function () return stealthed.all end,
        } )
        addHandler( "ambush", function ()
            builder_cp( 2 )
            if artifact.hidden_blade.enabled then applyBuff( "hidden_blade" ) end
        end )

        addAbility( "blade_flurry", {
            id = 13877,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 10,
        } )
        addHandler( "blade_flurry", function ()
            -- In 7.3.5 schaltet ein erneuter Klick Klingenwirbel wieder aus.
            if buff.blade_flurry.up then
                removeBuff( "blade_flurry" )
                removeBuff( "shivarran_symmetry" )
            else
                applyBuff( "blade_flurry" )
                if equipped.shivarran_symmetry then applyBuff( "shivarran_symmetry" ) end
            end
        end )

        addAbility( "adrenaline_rush", {
            id = 13750,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 180,
            toggle = "cooldowns",
        } )
        modifyAbility( "adrenaline_rush", "cooldown", function( x )
            -- Artefakt Fortune's Boon: −10 s je Rang? Spelldaten 202907 geben 0; nicht modelliert
            return x
        end )
        addHandler( "adrenaline_rush", function ()
            applyBuff( "adrenaline_rush" )
            if artifact.loaded_dice.enabled then applyBuff( "loaded_dice" ) end
        end )

        addAbility( "killing_spree", {
            id = 51690,
            spend = 0,
            cast = 0,
            gcdType = "melee",
            talent = "killing_spree",
            cooldown = 120,
            toggle = "cooldowns",
        } )
        addHandler( "killing_spree", function ()
            applyBuff( "killing_spree" )
        end )

        addAbility( "cannonball_barrage", {
            id = 185767,
            spend = 0,
            cast = 0,
            gcdType = "melee",
            talent = "cannonball_barrage",
            cooldown = 60,
        } )

        addAbility( "curse_of_the_dreadblades", {
            id = 202665,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 90,
            toggle = "cooldowns",
            known = function () return equipped.the_dreadblades end,
        } )
        addHandler( "curse_of_the_dreadblades", function ()
            applyBuff( "curse_of_the_dreadblades" )
        end )

        addAbility( "gouge", {
            id = 1776,
            spend = 25,
            spend_type = "energy",
            cast = 0,
            gcdType = "melee",
            cooldown = 10,
        } )
        modifyAbility( "gouge", "spend", function( x )
            if talent.dirty_tricks.enabled then return 0 end
            return x
        end )
        addHandler( "gouge", function ()
            builder_cp( 1 )
        end )

    end


    storeDefault( [[SimC Subtlety: stealthed]], 'actionLists', 20180108.000534, [[d8JEhaWyLSEQkvBsq2LqTncI2hvfZKGWHbMTcZhc3KQQ7sqQVjjADQcTtjSxKDt0(jnkczysLFd15vKonObtz4svheI6ueQJjrNJavwOIOLQk1IH0YvQfrq5PIwMK0ZPYejqPPQOAYsz6QCrvbVsr4YOUov5HkkBfIyZcSDc4ZqKEMKW0iqX8OQu(RqETGA0sQVRk5Kei3IavDnQk5EQIElbj3wvDCcQMkP5u(GeGo4gHsz2Zliya9DWbXsQOQqwszb4ZuMW)m1sp0BW30hvZDmyC1CJY38GboMkQ2vwzz1Q(kURRcHSSkL5Ad7pkPe51bXshnNkkP5u(GeGo4gnjL5Ad7pkr9ccIDhdgxDSxpLiJchWBkLUAqd)YDByyMsbjBWf4WBkLyjtPFCdjGDb4Zuszb4ZuM1Gg(L72WWmLV5bdCmvuTRSYYokFZoS3EXoAoDuoRMxH9JfG)S8iuk9JBfGptjDurvAoLpibOdUrtszU2W(JYf(JIJ6Xq55IxE7nlp185PA(sTjutKAIu7adwEXnM75DK72GdGu(hZsa6GBQfsnuVGGybasORo2RxnXQfsTs1qGqTo1eRwi1ePgyDqb4iwYFi7uZNNQvHAtOMi1yH7b775wSRg0WVICGB62f9cmcRwi1kvdbc16utSAiqOMi1(a5n4OM3gCqSunF7PALXvOwi1(a5n4OM3gCqSunFEQwxCfQjwnXuImkCaVPuUaJreyDqSmAaDhLcs2GlWH3ukXsMs)4gsa7cWNPKYcWNPeXkiORBTcceQzGXqnKxhelvtiGUtOrSPe5nsDukbF(PWs4FMAPh6n4B6JQfaLqxTWO8npyGJPIQDLvw2r5B2H92l2rZPJYz18kSFSa8NLhHsPFCRa8zkt4FMAPh6n4B6JQfaLqxnDurf0CkFqcqhCJMKYCTH9hLOEbbXUAqd)6ZJwCd)sQwi1ePMi1w4pkoQhdLNlUXbWf8uZNNQvvTjutKASW9G99ClgkDqKkHGiCq0gialRXJ2Pwi1kvdbc16utSAHudSoOaCel5pKDQ5Zt1QqTjutKASW9G99Cl2vdA4xroWnD7IEbgHvlKALQHaHADQjwnXQHaHAIuBH)O4OEmuEU4ghaxWtnFEQwPAHud1lii(Q5O2MbTbE3CrnEXWl2DGvy185PAvfCQjwnXuImkCaVPu6Q92WWSmYD49NsbjBWf4WBkLyjtPFCdjGDb4Zuszb4ZuM1EByywQwE49NY38GboMkQ2vwzzhLVzh2BVyhnNokNvZRW(XcWFwEekL(XTcWNPKoQqWqZP8bjaDWnAskZ1g2FuUWFuCupgkpx8YBVz5PMppvZxQnHAIutKAhyWYlUXCpVJC3gCaKY)ywcqhCtTqQH6feelaqcD1XE9QjwTqQvQgceQ1PMy1cP2c)rXr9yO8CXnoaUGNA(MAvO2eQjsnuVGGyxnOHFfHoan2f71Rwi1kvdbc16utSAcE1ePglCpyFp3I)a5n4iCq0vZrFG74DeW5aohuQwi1kvdbc16utmLiJchWBkLlWyebwhelJgq3rPGKn4cC4nLsSKP0pUHeWUa8zkPSa8zkrScc66wRGaHAgymud51bXs1ecO7eAeB1evkMsK3i1rPe85NclH)zQLEO3GVPpQwaucD1cJY38GboMkQ2vwzzhLVzh2BVyhnNokNvZRW(XcWFwEekL(XTcWNPmH)zQLEO3GVPpQwaucD10rf(IMt5dsa6GB0KuImkCaVPu6Qbn8l3THHzkfKSbxGdVPuILmL(XnKa2fGptjLfGptzwdA4xUBddZQjQumLV5bdCmvuTRSYYokFZoS3EXoAoDuoRMxH9JfG)S8iuk9JBfGptjD0rPGLdaEJJMKoIa]] )

    storeDefault( [[SimC Subtlety: stealth CDs]], 'actionLists', 20180108.000534, [[diK5haqivQAtcQrPQQtPQYQir6vKiMfuQ0TGsf7cQgMqoMszzKWZGsAAcORPevBtjk(MkvwNsuAEkv09uvSpvLoOuslukLhQezIKO6Isj2iuk1jHsCtbANsXqvQWsvQ6PkMQkXwvQ0BHsj3fkf2lQ)QkdMQdlzXq6XQyYK6YiBwO(SamAs60I8APunBP62qSBc)gy4cYXHsvlxupNOPd66kPTRs67kHXtIY5vPSEOu08HI9tzEJVWtlIcTtAgLNjeDsvpHnlyci4gflZgpnfcXZKqwY8zff2j4TL1CjKQou18LuUKN9uNkjXnkI2UBtHILJhfH1LztbpZjNcb5HNwpWeqi5lCZgFHNwefAN0CB8mNCkeKN7n)ALtfANW1s1NoUmpS5iLa2PNEnxWeqy(hZJmpS5haORble4s1sdw80L4q4h1khajFX56atar1nFNMFTYPcTt4sv9loxhyciQU5kX8)M)3Cc7xtHcrACKsa70de)GQ0dPKqk)kPSKYKW8WMdtiK570CSgz(pZdB(M5yWyEK5)mxPMhHJvZdB(FZV3Cc7xtHcrACKsa70de)GQ0dPKqk)kPSKYKWCmymhDnogxEdbf0Lpq8ttfufFnK5)4Pv0upbVXZ1sKKQ8GfHoDkiiZJaiiEcc07w5McH4HNMcH4z3sKKQ8SN6ujjUrr02DBr8SNKG18HK8fgYZsQ0P9GGRecjGmkpbb6McH4HHCJc(cpTik0oP524zo5uiipAaexKcqfI2lnHNjKkjKM)9J5l38WMFuRCaK8fNRdmbev38VFm)ALtfANWLQ6xCUoWequDZXGXCyLdGG4Wec9GGNorMVtZpaqxdwiWL3qqbD5de)0ubvXZesLesEAfn1tWB8ivlnyXtxIdXdwe60PGGmpcGG4jiqVBLBkeIhEAkeINrT0GfMR8sCiE2tDQKe3OiA7UTiE2tsWA(qs(cd5zjv60EqWvcHeqgLNGaDtHq8WqUbR8fEAruODsZTXtROPEcEJNqaq)LjjynFiEWIqNofeK5raeeplPsN2dcUsiKaYO8SdaO3IYG5IBcmINGa9UvUPqiE4zhaqhBdYnKYGCB80uiepyoXXrrNtCm2Ahaq389KeSMpe2atMNwZbi5jgKFcszWpByxszWC9keWQa(jWiE2tDQKe3OiA7UTiE2tsWA(qs(cd5zublcc0P4eLLmkpbb6McH4HHCtG8fEAruODsZTXZCYPqqEibLd4g(znNjb08VFmpWiZdBojOCa3W1uC6KGM)9J5BrMReZVw5uH2jCPCXltXRcnpTIM6j4nEKQLgSaH6AEWIqNofeK5raeepbb6DRCtHq8WttHq8mQLgSaH6AE2tDQKe3OiA7UTiE2tsWA(qs(cd5zjv60EqWvcHeqgLNGaDtHq8WqUz58fEAruODsZTXZCYPqqEU38RvovODcxlvF64Y8WMFaiOGxiqsaL4AkoDsqZ)(XCfMReZ)BoS6KaIlxrHuoEnacNefAN0Mh28nZXGX8iZ)zUsnxH5Hn)V5ORXX4YBiOGU8bIFAQGQ4zcPscP5F)y(gUcZXGX8da01GfcC5neuqx(aXpnvqv8mHujH08VFmFtH5kX8)M)3Cy1jbexx52Fs1sdwGtIcTtAZdBUKGpuGyvIdtuwr0lWqhZ)AEK5)mpS5BMJbJ5rM)ZCLAownh7y(FZ)B(9MdRojG46k3(tQwAWcCsuODsBEyZLe8HceRsCyIYkIEbg6y(xZJm)N5HnFZCmympY8FMRuZd0CmymhPeWo90R5cMacZ)AEK5)mpS5)nVoW0v6rccjrsZ)(X8anhdgZV3C014yCOk9Itzj8bIFqv6PPsJVgY8F80kAQNG34rQwAWINUehIhSi0PtbbzEeabXtqGE3k3uiep80uiepJAPblmx5L4qM)F7hp7PovsIBueTD3wep7jjynFijFHH8SKkDApi4kHqciJYtqGUPqiEyid5r5uCT2HCBmKza]] )

    storeDefault( [[SimC Subtlety: default]], 'actionLists', 20180108.000535, [[dqusxaqikjSisqBIkmkvjNsv0QKuk9kGIzbus3ssPODrsdJkDmGSmvHNjPW0Ku01iHABsk5BusnokjQohLezDaO5rjP7bq7JeYbLuTqvfEOe1ebkXfbGtsc8skjkZeOu3KkANsYsbKNkAQQkTvvf9wkHUlLG9s8xinyLoSulgKhl0KPQlJSzi(mq1OLWPr1RPenBsDBqTBu(nudNeDCjLQLl45umDvUoLA7sKVdOoVQuRxsPW8vvTFflGKVscawdPjVajzQKI8wZRn6JJzs1JAbsYQgMKm5WLNnTHonDVb4SEcPT1NKarAQnKu9WfK1GE8qXQUU1OwGEizgdCLNKswpECmZiFLkqYxjbaRH0Kx(qYmg4kpjLSQHjjTY4rlLSoexZV3sAjpAPKargSDisg5RCscePP2qs1dxqwdYvsfW88yF4GKmmJKtQEiFLeaSgstE5djZyGR8K86a40P6jiBee1yBoodCvBLsw1WKK1dXMrZ(fhce7KSoexZV3s2HyZi0dhce7KeiYGTdrYiFLtsGin1gsQE4cYAqUsQaMNh7dhKKHzKCsvnKVscawdPjV8HKzmWvEss1UnxPsYRAkApgyutFVdguGBTLZ6y2xZwRzbZSgdWObcXM5rXiig6M95S))Z6kzDiUMFVLSuh4nKMKubmpp2hoijdZijDI9F2HQgMK0yagnqi2mVKvnmj5FebX1ngrqSyE4an7NT2MSWFqY6bWnsYAycqJby0aHyZ8G1sT2MaKQDBUsLKx1u0EmWOM(EhmOa3AlD8QwGXyagnqi2mpkgbXq3Z)FxjbI0uBiP6HliRb5kjqKbBhIKr(kNKLlOOLoXLiyIDcKKoX(QgMKuoPQMYxjbaRH0Kx(qYmg4kpjFnBTu8SGz2xZETMyNAjo44GkXAin5N1XS1qXZ()pR7SpNfmZ(A2R1e7uHBZrbumcQPO9yGnQeRH0KFwhZcYD2))zDN95SGz2sDG3qAs1yagnqi2m)SpLSoexZV3swQd8gstsQaMNh7dhKKHzKKoX(p7qvdtsAoQ1xb6veitbw7LSQHjj)JiiUUXicIfZdhOz)S12Kf(dZ(c0tjRha3ijRHjanh16Ra9kcKPaR9G1sT2Ma8vTumyEDTMyNAjo44GkXAin5Dudf))7(emVUwtStfUnhfqXiOMI2Jb2OsSgstEhGC))DFcMsDG3qAs1yagnqi2m)tjbI0uBiP6HliRb5kjqKbBhIKr(kNKLlOOLoXLiyIDcKKoX(QgMKuoPsXYxjbaRH0Kx(qYmg4kpjbPA9dfplyM91SxRj2PsSsKgRKZah1u0EmWgvI1qAYpRJzDvT(HIN9)Fw3zFkzDiUMFVLSuh4nKMKubmpp2hoijdZijDI9F2HQgMK0u4rrcD84ywRLSQHjj)JiiUUXicIfZdhOz)S12Kf(dZ(6XtjRha3ijRHjanfEuKqhpoM1AWAPwBtacs16hkgmVUwtStLyLinwjNboQPO9yGnQeRH0K3HRQ1pu8)V7tjbI0uBiP6HliRb5kjqKbBhIKr(kNKLlOOLoXLiyIDcKKoX(QgMKuoPQwYxjbaRH0Kx(qYmg4kpjVwtSt1t9vGIeWWOneUePsSgst(zDm71AIDQ(oyjQPO9yGvjwdPj)SoMTJhVeHsmcMtMzT6S1uY6qCn)ElzPoWBinjPcyEESpCqsgMrs6e7)SdvnmjP3uG6rAjRAysY)icIRBmIGyX8WbA2pBTnzH)WSVQXtjRha3ijRHja9Mcupsdwl1ABcWR1e7u9uFfOibmmAdHlrQeRH0K3X1AIDQ(oyjQPO9yGvjwdPjVJoE8sekXiyozSAnLeistTHKQhUGSgKRKargSDisg5RCswUGIw6exIGj2jqs6e7RAyss5KkRLVscawdPjV8HKzmWvEsETMyNQVdwIAkApgyvI1qAYpRJzFnRvmR5OwFfKxT16z))NfYgbr1ydDuaXgCs1w5SpN1XSq2iiQEQVcuKaggTHWLivBLZ6ywiBeevp1xbksadJ2q4sKAGGBoZmRvbCwxvqkwY6qCn)ElPPO9yGr9nlssQaMNh7dhKKHzKKoX(p7qvdtskzvdtsMfThd8SGLMfjjbI0uBiP6HliRb5kjqKbBhIKr(kNKLlOOLoXLiyIDcKKoX(QgMKuoPYkx(kjaynKM8YhswhIR53BjJTwJ2XJJzOAU5Kubmpp2hoijdZijDI9F2HQgMKuYQgMK8pIG46gJiiwSCR1ZwpECmBwWMBol8hKSEaCJKSgMauHjhU8SPn0PP7naNTmyXOqjbI0uBiP6HliRb5kjqKbBhIKr(kNKLlOOLoXLiyIDcKKoX(QgMKm5WLNnTHonDVb4SLblg5KkRK8vsaWAin5LpKmJbUYtsZrT(kiVAR1swhIR53Bjd2m0oECmdvZnNKkG55X(WbjzygjPtS)Zou1WKKsw1WKK)reex3yebXIazZMTE84y2SGn3Cw4piz9a4gjznmbOctoC5ztBOtt3BaoR5OwFfKxHscePP2qs1dxqwdYvsGid2oejJ8vojlxqrlDIlrWe7eijDI9vnmjzYHlpBAdDA6EdWznh16RG8YjvGCLVscawdPjV8HKzmWvEsEDaC6upomHEyupNMvrZwRzDmBGGBoZmRvNf8OFwhZgXWqyuLyo7mQr7qGy3SkcWzR5S1MZ(A2JdtZA1zb5oRJzbn7))SUZ(C2A7SpKSoexZV3sY4GxCq62tsQaMNh7dhKKHzKKoX(p7qvdtskzvdtswXbV4G0TNKeiYGTdrYiFLtsGin1gsQE4cYAqUsMfyGDI9CeofmYhswUGIw6exIGj2jqs6e7RAyss5KkqGKVscawdPjV8HKzmWvEsETMyNQVdwIAkApgyvI1qAYpRJzJyyimQsmNDgvpHWJ8Bwfb4SpMfmZ(AwiBeevtr7XaJcPBpzuTvoRJzbn7))SUZ(CwhZ(Awp(uzCWloiD7j1ab3CMzwfnBnNfmZ(A2R1e7un2qhfqSbNu5OeRH0KFwhZcA2))zDN95S))ZgXyThdmt1u0EmWO(Mfj1yrhaNmOiHoECmR1ZQiaNfKQvAwhZ(AwRywQ2T5kvsEvpX4TgfJGEfeArRraN3SZm7))ShhMMvrZcYD2NZ(uY6qCn)ElzS1A0oECmdvZnNKkG55X(WbjzygjPtS)Zou1WKKsw1WKK)reex3yebXILBTE26XJJzZc2CZzH)WSVa9uY6bWnsYAycqfMC4YZM2qNMU3aCwZrT(kMT1gfkjqKMAdjvpCbznixjbImy7qKmYx5KSCbfT0jUebtStGK0j2x1WKKjhU8SPn0PP7naN1CuRVIzBTroPc0d5RKaG1qAYlFizgdCLNKwXSxRj2P67GLOMI2JbwLynKM8Z6y2xZgXWqyuLyo7mQEcHh53SkcWzFmlyM91Sq2iiQMI2Jbgfs3EYOARCwhZcA2))zDN95S))ZgXyThdmt1u0EmWO(Mfj1yrhaNmOiHoECmR1ZQiaNfKQvAwWm7RzVwtStLyLinwjNboQPO9yGnQCuI1qAYpRJzbn7))SUZ(C2NswhIR53BjJTwJ2XJJzOAU5Kubmpp2hoijdZijDI9F2HQgMKuYQgMK8pIG46gJiiwSCR1ZwpECmBwWMBol8hM91JNswpaUrswdtaQWKdxE20g6009gGZAoQ1xXST2OqjbI0uBiP6HliRb5kjqKbBhIKr(kNKLlOOLoXLiyIDcKKoX(QgMKm5WLNnTHonDVb4SMJA9vmBRnYjvGQH8vsaWAin5LpKmJbUYtYiggcJQeZzNrnAhce7MvraoRINfmZwJzRTZ(A2xZczJGOEfekcpyoumc6vqOEQ9Q2kN1XSxRj2P2SJh5k7JJzQeRH0KF2NZ6ywqZ()pR7SpNfmZ(A2xZETMyNQNiLua1CH(AWjyvI1qAYpRJzTIzHSrqunfThdmkKU9Kr1w5SoM91SWn70eQ3o0hhZMfWzDN9)FwdDOqyMTr94u4HlAnvgNvrZ6o7ZzDm7RzTIzHSrquVccfHhmhkgb9kiup1EvBLZ()pBPoWBinP6nfOEKE2NZ(CwhZcA2))zDN95S))Z(A2iggcJQeZzNrnAhce7MvraoBnN1XSrmmegvjMZoJQNq4r(nRvbC2hZ6y2oE8sekXiyozMvraoBnM1XSD84LiuIrWCYmRvbC2Ao7Zz))N91SqyJzwhZEDaC6upomHEyupNSkGGM1XSrmmegvjMZoJA0oei2nRIaC2Am7tjRdX187TKXwRr74XXmun3CsQaMNh7dhKKHzKKoX(p7qvdtskzvdts(hrqCDJreelwU16zRhpoMnlyZnNf(dZ(QgpLSEaCJKSgMauHjhU8SPn0PP7naNfHZ4McfkjqKMAdjvpCbznixjbImy7qKmYx5KSCbfT0jUebtStGK0j2x1WKKjhU8SPn0PP7naNfHZ4Mc5Kkq1u(kjaynKM8YhsMXax5jjKncI6vqOi8G5qXiOxbH6P2Rgi4MZmZQOzbnRJzJyyimQsmNDg1ODiqSBwfb4S1ywhZ2XJxIqjgbZjZSwD2hZ6ywRywiBeevtr7XaJcozo7azuTvkzDiUMFVLm2AnAhpoMHQ5MtsfW88yF4GKmmJK0j2)zhQAyssjRAysY)icIRBmIGyXYTwpB94XXSzbBU5SWFy2x18PK1dGBKK1WeGkm5WLNnTHonDVb4SiCg3uOqjbI0uBiP6HliRb5kjqKbBhIKr(kNKLlOOLoXLiyIDcKKoX(QgMKm5WLNnTHonDVb4SiCg3uiNubsXYxjbaRH0Kx(qYmg4kpjl1bEdPjvVPa1J0Z6ywQ2T5kvsE1RGqr4bZHIrqVcc1tTFwhZ6XNkJdEXbPBpPgi4MZmZAvaN91Srmw7XaZunVHHWAdkgb1t9vOgi4MZmZcMzb5o7ZzDmBeJ1EmWmvZByiS2GIrq9uFfQbcU5mZSwfWzFmRJzJyyimQsmNDg1ODiqSBwfb4SpKSoexZV3sgBTgTJhhZq1CZjPcyEESpCqsgMrs6e7)SdvnmjPKvnmj5FebX1ngrqSy5wRNTE84y2SGn3Cw4pm7lf)uY6bWnsYAycqfMC4YZM2qNMU3aCweoJBkuOKarAQnKu9WfK1GCLeiYGTdrYiFLtYYfu0sN4semXobssNyFvdtsMC4YZM2qNMU3aCweoJBkKtQavl5RKaG1qAYlFizgdCLNKswhIR53BjJTwJ2XJJzOAU5Kubmpp2hoijdZijDI9F2HQgMKusGid2oejJ8vojRAysY)icIRBmIGyXYTwpB94XXSzbBU5SWFy2x16PK1dGBKK1WeGkm5WLNnTHonDVb4Sq2CTxHscePP2qs1dxqwdYvYSadStSNJWPGrGKSCbfT0jUebtStGK0j2x1WKKjhU8SPn0PP7naNfYMR9YjNKGfcPT1N8HCIa]] )

    storeDefault( [[SimC Subtlety: precombat]], 'actionLists', 20180108.000535, [[dSt1gaGEOuQnHQyxQKTHQYSj18LOBcPUlkIBJWJHyNO0Ev2nH9lLrjknmO63iDyHHcLcdwsdNk5GQGtjkoMO64qPQfsfAPuvTyeTCsEiQQEkLLHcRdkLmrOuzQurtwKPRQlsvXRGexgCDv0ZjARqsBgv2ouCEOKzHQutdkf9DQuNwQ(Mk0OLWZqr6Kuv6VuLRPs19OcETkLpJI6TOk5LpNZ8reKAinYzMlaPh6o2o(ovmwg8LpJniGzwNG)w1ojFn8yHTAvxkaHsqg)m)Ggcjmwg45hZzW4(foot5lNXmdr1D9ZMDa57uHCohB(CoZhrqQH0CCMHO6U(za2F2D5csxYIirD7jJhlL0ZDOV1Q80QzBv(AvuAvP0TNc4ofjpkhNe(wntRww2Q4Zoq219hRzycvpi1WmFfPos8u1mbvaZqttOgk2GaMjLU9ua3PinJniGzLiCC44iiCC8YEQcAvud9jWKs1SdkMLZebb4Gu62tbCNIeVXe6tWba7p7UCbPlzrKOU9KXJLs65o034jlFOiLU9ua3Pi5r54KWNPSeFMFqdHegld88J54Z8ds6PcbKZ5(z8xai3qtXaeG4h5m00eBqaZ2pwgZ5mFebPgsZXzgIQ76NLTv57ERIsRMTv)qdI)ctNzQ6Q7bIGudPwLNwLP3B1YYwfVvZ0QO0QzB1p0G4Vic5dkpkNNSisu3YRUhicsnKAvEA1C8wTSSvXB1mTkkTkMq1dsnCjLU9ua3Pi1QzMDGSR7pwZWeQEqQHz(ksDK4PQzcQaMHMMqnuSbbmt(qO)cVVqbYcQonJniGzLiCC44iiCC8YEQcAvud9jWKsvRMnpZSdkMLZebb4G8Hq)fEFHcKfuDI3yc9j4qw(UJs2p0G4VW0zMQUarqQHepm9EzjEguY(Hge)friFq5r58KfrI6wEbIGudjEYXllXZGcMq1dsnCjLU9ua3PiLzMFqdHegld88J54Z8ds6PcbKZ5(z8xai3qtXaeG4h5m00eBqaZ2pwMoNZ8reKAinhNziQURFw(1rg3BvuA1ST6hAq8xGadOPU6cM9KfrI6wE19arqQHuRYtRIFDKX9wTSSvXB1mZoq219hRzycvpi1WmFfPos8u1mbvaZqttOgk2GaMjlsECQa57urONXgeWSseooCCeeooEzpvbTkQH(eysPQvZYiZSdkMLZebb4GSi5XPcKVtfHM3yc9j4q(1rg3rj7hAq8xGadOPU6cM9KfrI6wEbIGudjEWVoY4EzjEMz(bnesySmWZpMJpZpiPNkeqoN7NXFbGCdnfdqaIFKZqttSbbmB)yXMZ5mFebPgsZXzhi76(J1m5dH(lM5Ri1rINQMjOcygAAc1qXgeWSzSbbmZEi0FXm)Ggcjmwg45hZXN5hK0tfciNZ9Z4VaqUHMIbiaXpYzOPj2GaMTFS3NZz(icsnKMJZoq219hRzeH6gK84OkVeeFXmFfPos8u1mbvaZqttOgk2GaMnJniGzOd1ni1QCuvRIDq8fZoOywoZLcqOeKX7q(m)Ggcjmwg45hZXN5hK0tfciNZ9Z4VaqUHMIbiaXpYzOPj2GaMTFS8nNZ8reKAinhNDGSR7pwZCr)ovmZxrQJepvntqfWm00eQHIniGzZydcywjchhoocchhVWg0VtfmPunZpOHqcJLbE(XC8z(bj9uHaY5C)m(laKBOPyacq8JCgAAIniGz73pd7aU4u)ZX9Ba]] )

    storeDefault( [[SimC Subtlety: stealth als]], 'actionLists', 20180108.000535, [[da02haqibWIicBsLWOGuDkiLvjHQxreLUfruSlvQHjPogGwMe8mbKPjHY1ik12ikPVPczDa08eqDpiP9jaDqIQfQs0dPsteiUOkuNKiYmbsDtb1oLOLcGNszQQK2kKWBbsUlKO9I8xjzWsDyLwmv8yctwvDzsBwiFwfmAH60q9AjKzd62qSBQ63OmCb64er1YvLNJQPl66QOTtu8Db58a16jkX8js7xXeq6kzh7xhO(jhYSGQaVqSSSjM5PYcYkqYkxeLmdJ4oTD6Kqnbd408uxygp9c5KbGc1LRuzHAGhbSqbzFxxhizfybYmXdhmjJm5IeZ8C6kvcKUs2X(1bQF6sYmXdhmjt967a47VgHf4C6aJ60YSp86a1BEQlmJRY4NYJzW)0sMPli7Pl(0Opn6thGPfmg8Zc5VpWEkYgIx5Gt9(m40xmDaM25mk6os1p2FOk6PEzb89zWPrB6lMg40sLoD90On9ftJ(0byAvYpXbdQ)BE8(zHQ4Bc(XRcTWIMwQ0Pfmg8Zc5V5X7NfQ6VEHElI33bLxf9wrIz(foDarDAz2hEDG6np(xf9wrIz(foTuPtRE9Da89xJWcCoDarDAG1tJgzYDWqCcMmXcHvRiXmFfeZtYKK)JfBYEK5zELSWSpk2x5IOKrw5IOKjvefvxlerrGYDHWPLlsmZpnOX8eLsFKj)DGtMFruuLWWiUtBNojutWaonp1fMXt7ccxcYaqH6YvQSqnWJawtgakND(ekNUsjzUXQOOWmzue1NKdzHz)YfrjZWiUtBNojutWaonp1fMXt7ccNsQSaDLSJ9Rdu)0LKzIhoysgY6tOw9pFBIz(Pd40fUdezYDWqCcMmXcHvRiXmFfeZtYKK)JfBYEK5zELSWSpk2x5IOKrw5IOKjvefvxlerrGYDHWPLlsmZpnOX8eLsFtJoq0it(7aNm)IOOkHHrCN2oDsOMGbCAEQlmJN2feUeKbGc1LRuzHAGhbSMmauo78juoDLsYCJvrrHzYOiQpjhYcZ(LlIsMHrCN2oDsOMGbCAEQlmJN2feoLuzGORKDSFDG6NUKmt8WbtYwrILrRuVIGv(0be1PlgzYDWqCcMmXcHvRiXmFfeZtYKK)JfBYEK5zELSWSpk2x5IOKrw5IOKjvefvxlerrGYDHWPLlsmZpnOX8eLsFtJEb0it(7aNm)IOOkHHrCN2oDsOMGbCAEQlmJN2feUeKbGc1LRuzHAGhbSMmauo78juoDLsYCJvrrHzYOiQpjhYcZ(LlIsMHrCN2oDsOMGbCAEQlmJN2feoLuzXORKDSFDG6NUKmt8WbtYqFAbJb)Sq(BE8(zHqu4)(m40xmDaMwWyWplK)wM1J5X3NbN(IPfmg8Zc5V5X7NfQ6VEHElI33bLpDGrDAGtJgzYDWqCcMmXcHvRiXmFfeZtYKK)JfBYEK5zELSWSpk2x5IOKrw5IOKjvefvxlerrGYDHWPLlsmZpnOX8eLsFtJEGqJm5VdCY8lIIQeggXDA70jHAcgWP5PUWmEAxq4sqgakuxUsLfQbEeWAYaq5SZNq50vkjZnwfffMjJIO(KCilm7xUikzggXDA70jHAcgWP5PUWmEAxq4usLYMUs2X(1bQF6sYmXdhmjl33bnVtmIwLSQpwNoWtdSW0fFAbJb)Sq(BE8(zHQ(RxO3I49Dq5vrVvKyMFHtx8PrFAGtlzNg9Pvj)ehmO(V5X7NfQIVj4hVk0clA6lMU(w2tlv601tJ20OrMChmeNGjtSqy1ksmZxbX8Kmj5)yXMShzEMxjlm7JI9vUikzKvUikzsfrr11crueOCxiCA5IeZ8tdAmprP030Oxm0it(7aNm)IOOkHHrCN2oDsOMGbCAEQlmJN2feUeKbGc1LRuzHAGhbSMmauo78juoDLsYCJvrrHzYOiQpjhYcZ(LlIsMHrCN2oDsOMGbCAEQlmJN2feoLusgiA0Ect6skjc]] )

    storeDefault( [[SimC Subtlety: CDs]], 'actionLists', 20180108.000535, [[dC0Xraqiss2Ki1NijfgfO4uGOvPaQxrcPzrsk6wka7cPgMI6yk0YaLEgGKPPaY1iHABks8nskJJKkCossjRJKuQ5PGCpa1(ejoOiPfss8qfutursxubAJKurFeqQCsaXkjPQBIK2jLmusQ0sbONkzQkITQi1BjjvUljPQ9I6ViAWchwQfJWJbAYeUm0MfXNbWOPuNMOxtcMTQCBv1Uj1Vvz4KOJdiLLtXZf10v66G02bHVJenEsiopsy9asvZhuTFQMh5jCnOUjEOGj4QuIGY(jb67vEA2c2PmYLv)rUk5FypkOe7dxkuT9y4PM5cq8HDgzlyNhvBewyvm98mqnLry5QansLlxCLk4kpDMNWwJ8eUgu3epuWQWvbAKkxUiGMKqt8Ut8GMxAOk9aoCpGXdIlN9iThBBaax6v(rY9ifs0JHa2JPm7bKEahUhW4bb0KeAiATmBtdvPhP9agpiGMKqNTBXrjjXRfyMgQspGd3dW7EIJsnD2UfhLKeVwGzAd(BPo7Xqa7bqn7bKEajxPsiFYLcUuER80CbeTqc27z4sFAKlQNy62y1FKlUS6pYfCWKK5zqWKevN6ER80QE4gUaeFyNr2c25r1gN5cqmFqnGyMNWlxdBJGkq9Ga)OEzcUOEcR(JCXlBblpHRb1nXdfSkCvGgPYLR8I9BTrbT5aakYvQeYNCPGlI3DcYeOgk4ciAHeS3ZWL(0ixupX0TXQ)ixCz1FKlvE3j8qDc1qbxaIpSZiBb78OAJZCbiMpOgqmZt4LRHTrqfOEqGFuVmbxupHv)rU4LTakEcxdQBIhkyv4QansLlx5f73AJcAZbauKRujKp5sbxeOjJgfKAa4ciAHeS3ZWL(0ixupX0TXQ)ixCz1FKlvqtgnki1aWfG4d7mYwWopQ24mxaI5dQbeZ8eE5AyBeubQhe4h1ltWf1ty1FKlEzRbINW1G6M4HcwfUkqJu5YvEX(T2OG2Caaf9iThOgnaqbTatKGY1Ju8qTzUsLq(KlfC1gWwJK7zmOE5ciAHeS3ZWL(0ixupX0TXQ)ixCz1FKRunGTg9yYzmOE5cq8HDgzlyNhvBCMlaX8b1aIzEcVCnSncQa1dc8J6Lj4I6jS6pYfVSLI5jCnOUjEOGvHRc0ivUCPkp2(H6LwG9AtMyUpztCqG0OUjEOGRujKp5sbxzk(e3ltEjKcSxBUaIwib79mCPpnYf1tmDBS6pYfxw9h5QO4tCVShxIhtf71MlaXh2zKTGDEuTXzUaeZhudiM5j8Y1W2iOcupiWpQxMGlQNWQ)ix8YwtHNW1G6M4HcwfUkqJu5YfmES9d1lTa71MmXCFYM4GaPrDt8qHhP9a8UN4OutlWETjtm3NSjoiqAd(BPo7Xqa7XOhP9WvpmEiULwlbWEjETaPn4VL6ShPaShG39ehLAAb2RnzI5(KnXbbsBWFl1zpuupakpGd3JTnaGl9k)i5EKcj6Xa8qClTwcG9s8AbsBWFl1zpgcypMIhq6rApC1dJhR8JEKcWEauEahUhzCjjon0m9krdSZKdKsqpsXJzpGd3deObvQujkOxBKmrAYl5LqU2iPaBHhq6bKEahUhU632aaU0R8JK7rkKOhdWdd(BPo7Xqa7X4mxPsiFYLcUYu8jUxM8sifyV2CbeTqc27z4sFAKlQNy62y1FKlUS6pYvrXN4EzpUepMk2RThWmcjxaIpSZiBb78OAJZCbiMpOgqmZt4LRHTrqfOEqGFuVmbxupHv)rU4LTuJNW1G6M4HcwfUkqJu5Y12gaWLELFKCpsHe9yipaVpXrQ8K6ntlWejOC5kvc5tUuW1VnkGcYKZqkWET5ciAHeS3ZWL(0ixupX0TXQ)ixCz1FKlQTrbu4rYz8yQyV2CbiMpOgqmZt4LlaXh2zKTGDEuTXzUk7JsQNqMirtMj4AyBeubQhe4h1ltWf1ty1FKlEzl1bpHRb1nXdfSkCvGgPYLlv5rEX(T2OGUFpps7b49josLNuVzAbMibLRhPaShGkj)TIqMvIAbxPsiFYLcU(TrbuqMCgsb2RnxarlKG9EgU0Ng5I6jMUnw9h5IlR(JCrTnkGcpsoJhtf712dygHKlaXh2zKTGDEuTXzUaeZhudiM5j8Y1W2iOcupiWpQxMGlQNWQ)ix8YwQw8eUgu3epuWQWvbAKkxUGXJv(rpsXJXzps7b49josLNuVzAbMibLRhPaShW6HI6bmEKxSFRnkO73ZJ0Em6bC4Em7bKEmapGXdeObvQujkO)TEFi5LqU2i5VZlAi7CUZzP2J0Em6bC4Em7bKEaPhWH7HREy8yLF0JH8yC2J0EaJhQYJTFOEP)TrbuqMCgsb2RnnQBIhk8aoCpaVpXrQ8K6ntlWejOC9ifG9aO8aoCpe3sRLayVeVwG0ReubPgapG0di5kvc5tUuWv2UfhLKeVwGzUaIwib79mCPpnYf1tmDBS6pYfxw9h5QSBXrPhQ8AbM5cq8HDgzlyNhvBCMlaX8b1aIzEcVCnSncQa1dc8J6Lj4I6jS6pYfVS14mpHRb1nXdfSkCvGgPYLlv5rEX(T2OGUFpps7HREW7EIJsnD2UfhLKIwdI0G2TbamtMyAWvE6(5Xqa7beTr2epKoBlitmn4kpD)8iThU6HXdy8a8(ehPYtQ3mTatKGY1Jua2JbYJb4bmESYp6XqEmo7rApG1d4W9y2di9iThU69Wdp8a1ObakOfyIeuUEKIhkE2df1dy8y7hQxAiKaCgAu3epu4rApg9aoCpM9aspgypGvXEmapGXJv(rpsbypgN9iThJk2d4W9y2di9aspGd3dx9W4b49josLNuVzAbMibLRhPaShJEK2JTnaGl9k)i5EKcj6XqEOo8aspGKRujKp5sbxaCg83uMjjKlYfq0cjyVNHl9PrUOEIPBJv)rU4YQ)ixaDNb)nLQgzpurUixaIpSZiBb78OAJZCbiMpOgqmZt4LRHTrqfOEqGFuVmbxupHv)rU4LTgh5jCnOUjEOGvHRc0ivUCXvQeYNCPGlL39iny(GAarUg2gbvG6bb(r9YeCbeTqc27z4sFAKl19U3GkYAA2AMlQNy62y1FKlUu37EQZZyHkYYQWLv)rUGdMKmpdcMKO6u37EEaiMpOgqu1d3WvQgaYCLCgsnQilWJQMOISMMS)hu9cSIv8aGz7hQx6SDlokjtoqOzAu3epuKEeo8zih4XzUaeFyNr2c25r1gN5cqmFqnGyMNWlxL9rj1titKOjZQWf1ty1FKlEzRry5jCnOUjEOGvHRc0ivUCHA0aaf0GqnguVEKcWEOyf7Xa8agp2(H6LoB3IJsYKdeAMwsI6M4Hcps7XOhWH7XShq6Xa7X4ShP9aI2iBIhslY2KIK2J0EaJhQYdeObvQujkO)TEFi5LqU2i5VZlAi7CUZzP2d4W9GaAscDMIpX9YKxcPa71MgQspG0J0EaE3tCuQPZ2T4OKu0AqKg0UnaGzYetdUYt3ppgcypGOnYM4H0zBbzIPbx5P7NhP9qvEqanjHoB3IJssrRbrAOk9iThQYdcOjj05f73AtdvPhP94369HKcOMELN2dG9y2J0EaJhIBP1saSxIxlqAd(BPo7rka7b4DpXrPMwG9AtMyUpztCqG0g83sD2df1JP4rApuLhW4bb0Ke61gjtKM8sEjKRnskWwqBWFl1zpsXJrps7b49josLNuVzAqOgdQxpsbypuShq6bC4ESTbaCPx5hj3JuirpgGhIBP1saSxIxlqAd(BPo7Xqa7Xu8asps7b4DpXrPMwG9AtMyUpztCqG0g83sD2JHa2JrpGd3JTnaGl9k)i5EKcj6Xqa7HACLkH8jxk4cIwlZ2CbeTqc27z4sFAKlQNy62y1FKlUS6pY10TwMT5cq8HDgzlyNhvBCMlaX8b1aIzEcVCnSncQa1dc8J6Lj4I6jS6pYfVS1iqXt4AqDt8qbRcxfOrQC5svEqanjHoB3IJssrRbrAOk9iThBBaax6v(rY9ifs0JHa2JbYdf1dy8y7hQx6muIfnjqbaPLKOUjEOWJ0Em6bC4Em7bKCLkH8jxk4kB3IJssrRbrUaIwib79mCPpnYf1tmDBS6pYfxw9h5QSBXrPhtT1GixaIpSZiBb78OAJZCbiMpOgqmZt4LRHTrqfOEqGFuVmbxupHv)rU4LxUMkM0qFlRcVmd]] )

    storeDefault( [[SimC Subtlety: finish]], 'actionLists', 20180108.000535, [[dWJfjaGEuvL2eLYUazBIsSpvLmBPA(I0nvLCyj3wPwMOyNkQ9kSBsTFOrrrnmk43KSofr15Pqdgz4IOdkk1POihtv15qvvSqfjlfvLfRWYLYdvvQvPQqpgvEovMiQQQPQk1KPQPRYfvK6vkICzIRlQonkBvusBguBxe(SQW3rvAAQkAEuQ8mfr5qQIgnL8AkvDsufDlvfCnuv5Ekc)vjFdvHNcC8hVdW06A0fFmcaiPWXQoJ)whtPJ5mz5paZ1wcaGT)gjq(46YzCYrcMPzoRaWN0LYjXCgd)84ptg(bzWWKLL)mbaW1yjVaeGS5oMs7I3X8F8oatRRrx8XubaW1yjVaygPNiDvx0hKVA2VCwLxXlKORrx8iLMI0tKg5WWqoRYR4D5lnNaLNejtizdPRApKd6yBzDQLNji9bKAYUyAhsFHuwqYgsMrAx6RllFERoMsJ0eizaP0uKAYUyAhs2nbs7sFDz5ZB1XuAKmHKnKmJKzKAcCtCw1OlizdjZi9ejyMU6SZisPPinYHHHGz6QZoJln7H1n6LxGYtIuAksjQgRgDbY7SwE4cjtizcP0uKAYUyAhs2H0X4SFDSTG0hrkdsMqYgsMrQ4owczjAzZehs2H0NizdPNiLOASA0fiVZA5HlKstr6jsJCyyiNX9q1Dlf8Yl1zbLNejtbi7bRZoJbqZEyDJE5LaWtTNXvNQfaTslb4LYN1QnxBjabyU2saMzpSUrV8sa4t6s5KyoJHFE8Bia8jovEJtCX74cW3wcN9VujKTOVyeGxk)CTLaexmNjEhGP11Ol(yQaa4ASKxamJ0tKUQl6dYl1zTGBQ9QgQecKORrx8iLMIKtU1qPZDqhtA)8NvMKCi9fsgqYes2qYmspr6QUOpiF1SF5SkVIxirxJU4rknfPNinYHHHCwLxX7YxAobkpjsMqYgsx1Eih0X2Y6ulptq6di1KDX0oK(cP)mizdPDPVUS85T6yknstGKbKSHKzKmJutGBIZQgDbjBizgPNibZ0vNDgrknfPrommemtxD2zCPzpSUrV8cuEsKstrkr1y1OlqEN1YdxizcjtiLMIut2ft7qYoKogN9RJTfK(iszqYes2qYmsf3XsilrlBM4qYoK(ejBi9ePevJvJUa5DwlpCHuAksprAKddd5mUhQUBPGxEPolO8KizkazpyD2zmaA2dRB0lVeGVTeo7FPsiBrFXiaVu(SwT5Albia8u7zC1PAbqR0saMRTeGz2dRB0lVGK5Ftbi72dxa4mY1L1vThY5M4pa8jDPCsmNXWpp(nea(eNkVXjU4DCb4BJCD5D1EiNlMkaVu(5AlbiUyEYI3byADn6IpMkaaUgl5fGMSlM2HKDiXPuDVIxnKZ4EO6ULcE5L6SGAYUyAhstcPFdizdjoLQ7v8QHCg3dv3TuWlVuNfut2ft7qYUjqIFinjKmJKzK4u7HALuX0NdIlV1e9H0eiLfKmHKnK(rknfjdizcjBiDv7HCqhBlRtT8mbPpGut2ft7q6lK4uQUxXRgYzCpuD3sbV8sDwqnzxmTdPjHe)cq2dwNDgdGM9W6g9YlbGNApJRovlaALwcWlLpRvBU2sacWCTLamZEyDJE5fKmNXua4tCQ8gN4I3Xfa(KUuojMZy4Nh)gcaWsX7lLNbZKMlgb4BlHZ(xQeYw0xmcWlLFU2saIlM)mEhGP11Ol(yQamxBja8VuNfsWn1gPShQesa4tCQ8gN4I3XfGShSo7mgaVuN1cUP2RAOsibGNApJRovlaALwcaFsxkNeZzm8ZJFdbaW1yjVa8ePR6I(G8vZ(LZQ8kEHeDn6IhP0uKmJ0tKg5WWqoRYR4D5lnNaLNeP0uKkUJLqwIw2mXH0xtG0NizcjBizgPrommKZ4EO6ULcE5L6SGYtIuAksCkv3R4vd5mUhQUBPGxEPolOMSlM2H0xtG0VbKMeso5wdLo3bDmPLXW6ZKCi9rK4hsMqYgsJCyyOZswWSM7wk41zjlVuEOMSlM2HKDi9JKnKmJ0ihggcMPRo7mUKemhN0QtGYtIuAksf3XsilrlBM4qYoK(ejtXfZ8lEhGP11Ol(yQaK9G1zNXaijyooPvNeaEQ9mU6uTaOvAjaVu(SwT5AlbiaZ1wcW0jyooPvNea(KUuojMZy4Nh)gcaFItL34ex8oUa8TLWz)lvczl6lgb4LYpxBjaXfxa4FbUY7xmvCra]] )

    storeDefault( [[SimC Subtlety: build]], 'actionLists', 20180108.000535, [[d0ZFfaGEvjQnjve7IiBdrAFQsQdR0SLY8vLKBkuUlvKBRONlyNuP9cTBQA)IgfvyyuKFt4Xe15PWGLmCPshui5uushtv1Pr1crelvvSyuSCKEOQuEkPLrjwNur1evLGPQQmzfMUkxui6zOeUm46iQVrf1wrjAZOK2UuvFuvc9zuQPjvu(UuH)sPwKq1Ory8cHtQkv3si11OOCpvjYkLksVLIQxlvz8h)qns)Y0GbYG6laSUKBhscQQmL39qfv3DcOQ85BzPKzUgCgDEwmK5TbQpqd2aGUwm978VflMjzYeli93cQpWom(4tavWdu2gMNv8Jpb7tyhpljPSCKf4bkBdP5grwrNLJS6Vu(Y0aPWbB7iSpckeieTrwcAwKAwwwZYAwoHAuYhx4d4h6(JFOgPFzAWajbvvMY7EOUYhVpydEyYHqwV(LYYrwmKzLvPJaSzLtdNTGv7JaShWoKi3nRojlwK1REvwwYYkQDqa(hyhgOgKP8UhQV7hC59euu9cpGAum8g)mqnqqMY7bE7WjOtuJjgSCPU7eqf13ia5EXe9Hj4pKbv3DcOQeKP8EGpl9e0jQkHOJyIbNvoqdijO(anyda6AX0VZ)Mq9bccYuziGF4H6dSdJp(eqf8aLTH5zf)4tW(e2XZssklhzbEGY2qAUrKv0z5iR(lLVmnqkCW2oc7JGcbcrBKLGMfPMLL1SSMLtOgtmC3jGkEORf8d1i9ltdgijOQYuE3d1BPSHtAWd36LHSEDw)MYof1Oy4n(zGAGGmL3d82Nieq9D)GlVNGIQx4buD3jGQsqMY7b(S(eHaQpqd2aGUwm978VjuFGDy8XNaQGhOSnmpR4hFc2NWoEwssz5ilWdu2gsZnISIolhz1FP8LPbsHd22ryFeuiqiAJSe0Si1SSSML1SCc1hiiitLHa(HhQDqa(hyhgOgKP8UhEOllWpuJ0VmnyGKGAheG)b2HbQbzkV7H67(bxEpbfvVWdOgtmy5sD3jGkQrXWB8Zav2nHyY02bGQ7obuFXMqmzA7aq9ncqUxmrFyc(dzq9bAWga01IPFN)nH6deeKPYqa)Wd1hyhgF8jGk4bkBdZZk(XNG9jSJNLKuwoYc8aLTH0CJiROZYrw9xkFzAGu4GTDe2hbfceI2ilbnlsnllRzznlNqnMy4Utav8q3od)qns)Y0GbscQDqa(hyhgOgKP8UhQV7hC59euu9cpGAmXGLl1DNaQOgfdVXpduzw5EHBzq1DNaQKSY9c3YG6BeGCVyI(We8hYG6d0GnaORft)o)Bc1hiiitLHa(HhQpWom(4tavWdu2gMNv8Jpb7tyhpljPSCKf4bkBdP5grwrNLJS6Vu(Y0aPWbB7iSpckeieTrwcAwKAwwwZYAwoHAmXWDNaQ4HhQAxqMVn(lVhx4rxlK(JhIa]] )


    storeDefault( [[Subtlety Primary]], 'displays', 20261205.1, [[dOdVgaGFQOdkLwiv1dvGjsu0fvOnsu9rPGrIOQtcv9suHMPcYnjkStk(PIAOizPeLEQQPcLRIkyRik05jYAruKJrvgginnef1EftxPbtfoSKfJIhJutgv6YaBgv9zOYOrPttY1b1RLcDlevSlefSBc)gYWryzGWZquYZj11uqTneLA7iY3PsJheToevA9srlNshhv0TvKzlvhVGLZfWxW9TLAO8RMg40XHz2oyLixNo4c4l4(MxDc26SixksJX4LZ0vnB2qh5227HjxAMNxdwSYIdS6yGMd5mpVgSyLfhy1Xan3wcCGbSa6gJFUaEcpnsOJHmNZjmagWvosSx1eeJhe5fST4GqT5e9scyZRobBnanXulfjQy8YHCMNxdw8cUk6ArwDmqZLM551GfVGRIUwKvhd0CnlYDqrSkKqhM8QtWwdqtm1srAmgVCnbO3L3ln7auhzdwUngVCCX4LZeJxEfJx2CoHbWaU4fCv01IS64NROrItu0kbUygoxZICVRAPzBhJF(wwCGLI0yyY5egadA7kCIjGyZPZPlIvHeYrI9QMGy8GiV6eSvB3TK0uKOIXl3utG8dZSDWk50bLvnvwPClONpy0GnkBoDrSkKqosSFL6G8zoGneEZyoNWayax80iXvnbXmm08gzAf0SiBo2mLS4BG8y5AcqVlVxA2WKxDc2cRS4alfPXy8YvcUk6Ar2wbnlYMll(gipw(Ks0ogdzLlnZZRbBlSTIbAEJmYrI9QMGy8GiVrg5iX(vQdYN5a2q4nJ5ew1uzLKJe7vnbX4br(wwCGvosS5uyoD8sOD6WuwlYnNtyamGlh91XpxZICXl4QORfz1XpFlloW2kOzr2C)zmSzzil(gipwoNWaya3bfXQqcD8Z1Si37QwA2w4ff)CiJbAUMf5srIk(5AwKlhbsmkbxLaNo(50fXQqI2UcNiFWObBu2CA0etTuKgdtE1jyR2UBjPPingJxUMf52cVO4NtsPvmQUALWKia5m5nYihj2CkmNoEj0oDykRf5MRvteDq78ymqKpkkMoGB8Z1Si3wyBHxWJctEbBlmjcqodmpFUMf5ES4NBlboaMebiVyuD1kLxD3sstrAm(5kAKGmHqtX4nCEbBRwbnlYM7pJHnlJHgLJLVLfhyLJe7vnbX4broxLMOxsyseG8kV6eS1zrUuKOIXlNtyfDJKrL(RuhKx5fSTobO3XlZyGMtJMyQLIevyYPlIvHeTcAwKn3FgdBwg5AwKlfPX4NZjmagitLfqVkKixw8nqESC6IyviHCKyZPWC64Lq70HPSwKBoHvnvwj80iXvnbXmm0CiN551GTf2wXanFlloWkhj2VsDq(mhWgcVzmFQG8yX4LltaFb334Npvq2ogd0CPzEEny5OVogYXlhYzEEny5OVogV8QtWwyLfhyPirfJxopsS5uyoD8sOD6WuwlYnFlloWsrIkm5AwKB7y8ZRUBjPPirf)CPyihiilO5AwKlwzXbwD8ZNkiBHxumqZjSaA0etTTudLF10aNoomZ2bRe560bHfqJMyQnVGTLmucq8Zz6QMnBOJCdt(KsCSyGMxW2cVGhHjraYzG55ZpbGwvDvZAvirmqq2E5qoZZRb7GIyviHogO5sZ88AWoOiwfsOJbAUSGoO0GyGakeKTheqhMm4LpPeTWlkgOzta]] )

    storeDefault( [[Outlaw Primary]], 'displays', 20261206.1, [[dOJTgaGFkLdQGfkjpus1ejj6IkQnss9rjLgjkrNerEjIQMPKIBssyNu8tP0qrXsjj9uWuHYvruzRkuvdhH1IOGNtQFdzDik1EftxPbtP6WuTyu1JrYKrPUSQ2mQ8zOYOrQtt01vPxRq5wikAxkuLDtyyQOJjfltf8meLmnef6AOe2Mcv2ou13jX4vHopLSEfYYL44OKUTImBP60eSaAAKc5FlEPGTuGtNQaAIV3v3DnDDuhvcwGsmnbWftta(yAc4X0KnWKumCxumNbe3jsuiHogYyaVtq71rt8(YGNjMMaSFo)23bMAcaYP62S3E3URq22SZ(58BFd43IdeFVtsLXCgG17FF2QrIfKJ(yAoe4ylhN(xmVG7xDmNby9kPgB8LAyT6FapGvlhN(3HBXJ5mGMgPqsWws5lQOtvawV)9zx3jwjsOtvaVtq71rt8(YGFoMMauOjEFzWZe(aAAKcdEMufym(bbfnQeaRLrvs1YsSasbBjLVOYGGIgvcOkPAzjwakNyLiHAKyH1Q)bAjhwnKmZbikpfAI33bMAcaYP62S3E3URq22StuEk0eVVb00iLH5ufymE1iXcRv)d0soSAizMdq5eRejg6sCIa1NnyZQgqtJuQ7eRej0HpG3jO9HUIBPzWphttanX37Q7UMo8bMfoF)zNQaRxW9ldEMWhGYjwjsmiOOrLavTyyTQiaBPMO7wyweFapW6fC)Qgjwqo6JP5qajfsaeoLuGlgweWVfNCc5gGO7wFjWy8QrInadMn7Gl02SB8sbPeGcnX7ld(5Wh4ylhN(xsc2skFrfDmNbwVG7x1iXcRv)d0soSAizMd4DcAhZl4(Lbptmnb47YrJQTJucFav)(76pMdNhgxZHZXnEnby9(3Nn5R0PkW6fC)Qgj2amy2SdUqBZUXlfKsakNyLiHAKydWGzZo4cTn7gVuqkbm(0hO9UDxXMDMICYlwbo2YXP)D4w8yoduCbUhZI4d48YUCTcOLte9FODoMdbikYjVyrIcja5OpgwCgy9cUFzWph(askKGmGqtX0WIaSE)7ZMefsaYrFmS4mG3jO9HUIBPzWZetta)wCscoeMfXhG)YXfyskaSyod43IRcP4tvGj)4WDrXCgGOiN8ILAKyb5OpMMdb00ifmVG7xDQcyfdzEGSodaepL07Yr(krIyomUZaCiXgGbZMDWfAB2nEPGucOPrkm4NtvannsbuKlf9WDrPkWXwoo9VKVshttaRwoo9VKVshdz2e4ymNbM8JdZXCgG17FF2KeSLu(Ik6ufqLpNF7BQcy1YXP)TUtSsKqhZzaVtq7ansHbptmnb00ifqrUu0dZPkWXwoo9V1DIvIe6yodOPrkawQcm5hbSyAcuCbUVo9tnwQc43IpiOOrLavTyyTQOMz1yby9(3xLYYtTsKiGQKQLLyb8obTJ5fC)YGFoMMauoXkrc1iXcYrFmnhcy1YXP)fZl4(vhZzannsz4UOufWVfhZI4dWF54cW3LJgvBhPm07HpG3jODGgPWGFoMMatsXWCmKvGX4vJelih9X0CiW6fC)oiOOrLavTyyTQqvs1YsSa4LAjVSlxlmlIpaFannsz4wCscou4du(EG6ZgSzvdy1YXP)LKGTKYxurhZzaVR4wAg8mPkG3vClnd(5ufG17F)HUeNy6fBaQSja]] )

    storeDefault( [[Assassination Primary]], 'displays', 20261206.1, [[dSZYgaGFkvhKuTqj1dLkMOuPCrfzJKsFuQKrcLQtcv9sIcZuk4MefTtk(PIAOOYsjf9uWuvvxLuWwLkvDmP0ZrATQIs3svu9msHCDe2R48uYGPuomvlMKEmrMmr1LHSzs8zOy0OQtty8qjVwk0SvyxsLk7gLHPknCeDCIslxIPPkkUMQiBdkfBhQ8Dj5CKc16GsP1lfnDLwMQWVv52svN28dmXC1bsEQdq5VkoCCPoGKtUIJPZK4VsG65)FwMbOIEYbsFEkMhbye94LognMNjG01R6lhoUOgqWKlK89k6mj(Reqt8DH9FakjAm0oCkFNBCL8d4X0gqnM2ayIPnqjM2SbmEpkGoL6uQG5R4y2TXve9EXkW6fmOLd3uudyfZZFOrVbWkM3a(OYTOC4MsDG1lyqR2JTGOjkM2hb6fm4hZBaRzffkA1jkEmVbWAwrHIwDIIhZBak)vjdKLQGjxWWqtDGIZWG(wKOaUQyiwRaYsGiqY1ESfenrX0(iazbjD9Q(QZ1qaq03XUnDk1PubZxXXWw72iliPRx13acPJ9S31ht7tb8bjVd8xfhoUyAdq5VQoo5kognQbO8xfEMCHKVxHM6aRxWGwoCCrnGKtUIJP9yBaUVDBGZO2Tz8s5QcSEbdA1ESna33UnWzu72mEPCvbSMvuOOvg10yEEBazjqei54zYfs(EfAQd4dsExFu5wuoCtX0gqYjxXX0hcmSaDMm)jndq5VQVxWGwAQduCgguhEKuJPoGpi59oxVQVC4MIPnqVJLoXEX8gqDiA2SRXvf1a(GK3)EbdA5WXftBak)vPtuC8mLlQbCIIdKOXaF3I5nW6fmOv7XwyTgOaZA43aEZuGEbtNyVyEdilbIajhV0Xartump9gqDiA2SRXvPpgrnaL)Q0j2l1bO8xfujwjEDI9sDanrdKtrX849b20(4fB6U2aKfrVxSWlDmq0efZtVb6fm9Py0OaynROqr73lyqlnM3awZkku0(9cg0sJ5nazr07flThBbrtumTpcG1SIcfTDCYvCmAmVbKLqi1y3lOWAnqb8aorXXZuUVfjkGkHIsGgv1zs8xjWFMtt8DH9FaGejj8HOPVIJfZJN04aorXLPGHsDaFu5wuoCCPoGKtUIJP9ylSwduGzn8BaVzkaL)Q0NsDaLJTb4(2TboJA3MXlLRkawZkku0kJAAmTbAuv7X2aCF72aNrTBZ4LYvfqUGsoCRVfjkGhO3XsFkM3aDdP4eJn1b6DSGFmTbKLarG6MOGKwXXcOj(UW(paL)Q4WnL6af0iqNjZFsZa(GK3)EbdA5WnftBazjqei5YOMM6aorX)wKOaQekkb8bjV356v9LdhxmTbCIIRZK4VsG65)FwMnmP9hWhK8oWFvC4MIPnGtuCnWeBaYHBHkbKLarG0hcmSEeBdifWhK8U(OYTOC44IPnaL)QGkXkXRpL6aso5koM2JTGOjkM2hbAuv7Xwq0eft7JanQQ9ylSwduGzn8BaVzkawZkku0INjxi57vOX8gWAwrHIw8m5cjFVcnM3acPJbKUKGHjMNcynROqrBhNCfhJgZBa5ifNyS6Cneae9DSBtNsDkvW8vCmS1Un5ifNySbKUEvF5Wnf1aRxWGwDMe)vcup))ZYut8DH9Fazjqei5DCYvCmAQdq5Vk4N6aus0yOD4u(OgaNGkufdXA9TirbuZMa]] )

    storeDefault( [[Subtlety AOE]], 'displays', 20261205.1, [[dOZUgaGFkLdsLwOI6HsPMOuGlQGnsu9rPqJKOWjrKxIsyMsrDteQ2jf)uHgkQSuIspv1uHQRIqzRef1VHSwqKCEICmk55KAVIPR0GPuDyjlgkpgPMmk1Lb2mQ6ZG0OrXPj56G61srULuq7ceP2nHHHGHJKLbcpdeX0ar5AOeTnIISDe13PIXJqwhiQwVuYYPQJJs62kYSLQJvWZzd4l4(6Y1C(vtTTz)WyBhSsqUn7Sb8fCFZP8QPYlrIgjUQfigiJqowx1QvJDKJBVhSCPrEEnyXlpuWQJHqorJ88AWIxEOGvhdHCFjGcAZaOBkZ5c4js0iHogRCwHbWa2YrI9QwGySGiVG9fXeQnNQxsaFE1PyQ2OjSA5iZfJvorX0qliHL5AgKt7IAviHoy5vNIPAJMWQLJ8qmw5AkqVlVxAM2OoYh8CSySYHgJvUpgR8kgRS5ScdGbSjjyRORf51zo)uaAv1vTQvHeXaHmzLRzqo3rT0mUdblFlpuWYrEiy5ScdGbUDfuXeqS5050f1Qqc5iXEvlqmwqKxDkMYT7usAoYCXyLBQjq(HX2oyLSz3DCi3d65Thm4dYMtxuRcjKJe7xPoiFKy4ntYmKZkmagWMensCvlqmqgH8MWCf0miFo(iNSKAug45AkqVlVxAMGLxDkMcV8qblh5HySYvc2k6ArExbndYNllPgLbE(Ks4oedKKlnYZRbRlSVIHqEtyYrI9QwGySGiVjm5iX(vQdYhjgEZKmd5AgKdlasykbBLaQoZ5B5Hcw5iXMZHBZ(lH2MDt59iNCwHbWa2SywN5CndYHKGTIUwKxN58T8qbRRGMb5ZNhXXhjUSKAug45AgKdhzUmNt5vtLxsosSx1ceJfe5kAKasHqtXyXYCfnsCQIwjGgdlZX6QwTASJCcwoDrTkKWTRGkYBpyWhKnNOrEEnyjjyRORf51XqixAKNxdwsc2k6ArEDmeY1mihx4ffSCYkTct1vReUefihlVG91Pa9oPgedHCTAIQdChhIbI8brH1bSZCUMb54c7lscEuWYlyFHlrbYXG55Z1miNJN5CFjGcWLOa5fMQRwP8Q7usAoYdzoV6oLKMJmxMZlyFrsWJWLOa5yW885B5Hcw5iXEvlqmwqKZkmagWUDrTkKqN58QtXuNb5WrMlgRCwHv0njZk9xPoihlVG9LRGMb5ZNhXXhjEZdYXZPrty1YrMly5AgKdh5HmNRzqoUdblNvyamObkpGEvirUSKAug450f1Qqc5iXMZHBZ(lH2MDt59iN8QtXuNb5WrEigR8QtXuUDNssZrEigR8T8qbRCKy)k1b5JedVzsMH8PIOJhJvEda8fCFdwonAcRwoYdblNOrEEnyDH9vmeYLg551GLfZ6yAOvorJ88AWYIzDmw5vNIPWlpuWYrMlgRCEKyZ5WTz)LqBZUP8EKtoDrTkKWvqZG85ZJ44JepxZGCUJAPzCHxuMZlyFrCLaK58T8qblhzUGLRzqo4Lhky1zoFQiYfErXqiNYdOrty16Y1C(vtTTz)WyBhSsqUn7uEanAcR2C2knvVKWLOa505tfrUdXqiFsjoEmeYBctosS5C42S)sOTz3uEpYjxkMgcbKqiNOrEEnyBxuRcj0XqixAKNxd22f1QqcDmeYLf0bLgedeeGqMSGGalH0w5tkHl8IIHq2ea]] )

    storeDefault( [[Outlaw AOE]], 'displays', 20261206.1, [[dOtTgaGFkXbLIfQcpubMijvDrfAJKKpkLYiHQYjrOxIsyMksUjkr7KIFsLgkQSuskpfmvOCvOQARKuPJJsATksXXOIPrsfdtfTxX1vPbtjDyjlgrpgPMmk1Lv1MrvFgQmAuCAIopL61sP6wsjAxksPDt43qgoswMI4zsj1Zj11KsyBsjz7i47Ky8qvwNIuTEf00vA5u1TvuZwQooblWwEC)QcjwyT7Fax8JnfrZyawV)9zpOOwjsOZrG2jvHelih(X4mjazxoCyBDKstVhYaSLAQEzJzt9bOduDkMcyqkCe4IXjazxoCyBDKsid4)EGbJgSr1cuxF1iOzq(ahUyyUSCQrvyb2YJ7xviXcYHFmotcSLh3VncAgKpWHlgMllvJyB4dlGMbP0C9frbpkKbOrZK1YrGlKbQUszR5iWLJaSE)7ZMinsaYHFmQZzGzPO5UOyodSLh3VQqInahMfRqj0wSAkVhPeqZGu4imMJaI7mrAKqhJtandszqrTsKqhYa11xef8imBQpa5LNpWCHxZymNbQRVWVqUbO6L97dW6vs3U6k1WA3)aKb4rInahMfRqj0wSAkVhPeq9pFD7Bid0oPkKydWHzXkucTfRMY7rkb0miLM7Icza8C551)suWwsxlYRJ5mGTlpV(xIc2s6ArEDmNbQoft10vkBnhHXyCcuDkMAaAMSwocJX4eqsJetdcnhJtlcmlfnJX06aQ99V0FmtoN0kNjNTAADcy7YZR)DqrTsKqhZzawV)9ztuWwsxlYRZran137Q6LMzaQJ8blazmobWfJtaFmobQyCYgGUOwjsOcjwyT7Fax8JnfrZya8C551)oOOwjsOJ5mGDmTCsRpdifSL01I8ncAgKpGAeBdFybQoftHvEC)YrymgNa(sG7XSP(afPSlx7aZsbGfZzawV)9vV0)0RejcOgX2WhwandsHfVnPuWwkWPZrG5cVM7II5mabPwsk7Y1gZM6dqgqZGuWkpUF15iWwEC)YrGlKbSD551)2C9vmNb0mifqrU0mn3fLJa4ftlDADlcGNlpV(3MRVI5mqD9flLIphbm18hW9U9sXI1g3XavxPS1CegZra6IALirJGMb5dC4IH5YYaSE)730L4eZVydqhO6umfWGu4imgJtGQtXuyLh3VCe4IXjaEU886FzXHogNa45YZR)fR84(vhZzaBxEE9VS4qhtlDcqJMjRLJWyidy7YZR)fR84(vhZzan137Q6LMjKbO8Y5YBtKgja5Wpg15mGMbPquWwsxlYRZrandsHJaxocOzqknJHma7NVU9THBQaGCEGfRU3Txkt3Iv2pFD7BG2jBe0miFamxo1i2g(WcOzqkGICPzAgdzGQtXudqZK1YrGlgNavNIPA6kLTMJaxmoby9(3NTkKyb5WpgNjb8La3pG5PBphbO8Y5YBRcjwqo8JXzsa6IALiHkKyb5WpgNjbaQNwwD5WALirmtA1zG66lG67DIQpMZaJIIS)SZra6IALiHkKydWHzXkucTfRMY7rkb0mifalhby9(3Nnlo05iaDrTsKOPlXjcmy0GnQwak)tJMjRTHBQaGCEGfRU3Txkt3Ivk)tJMjRnGKgjaQIwkWftlc0oPkKyH1U)bCXp2uenJb0YzQ(34ogZKa11xy2uFaYlpFGT84(LJWyidmx4byX4Knba]] )

    storeDefault( [[Assassination AOE]], 'displays', 20261206.1, [[dSJYgaGFkPdsQwOI8qPKjkf0fLkBKu6JsHgjHWjHkVekvZukQBsiANu8tPQHsILsO6PGPcPRsizRqiz4i65OSwiu63QCCcLRJK9koVenykXHPAXi8yKAYKIlRQntsFgkgnbNMOXdL8APi3ccXUGqXUr1WGOJjHLbbptkW0Gq11iKABqP02HQ(oL6Cqi16GsX6LsnDLwUKUTIA2kCkcAaFqk4TUzcFvW3ftra6BMWxf8DHiaEjtsihYTeTK8dqeGjC2k47YuaYQC2RL4OpoiB)XG4id0eH2JVGS9htbcbm(8hqNXCgtY9vECRw077c0eHoNw4Qbq7vehxJIanGtvD0sYpabLQAG1Ry(v7XxylhFGErH2motxaFqk4TUzcFvWRetraIHSD7ghNDicWeoBf8kzkW6vm)QGVlebeJ6PEnTCYvECwMcSEfZVAp(cY2FmfieG2jx5X1E8nGcQvlGZzwTy8A9SdWeoB9UqeO6CmFlHNUPmfOjcThFdOGA1c4CMvlgVwp7a1FeOvNbTt8aL9QQSFr9kMFzXGmaw9QQSFr9kMFzXGmGtvDrk5FMcq7KR846CAHRgyQhfTxKbycNnoUgjTVxLLPaZsoGgdYanrO94lSLJpqVOqBgNPlGpS9sMc(UmfGjC26uvhhx9craXOEQVHY6tVYJhqCCnkc0aAKmYHxIws(bOdWeoBantbCQQlkUCdqo8YVgqsFCG0PLCmXi6aov1XXvp0sYpabLQAaXOEQxJ2JVGS9htbcbKCnsAFVQoNw4QbehxJIanqzVQk73wo5kpolgKbWQxvL9BlNCLhNfdYa(GuWbHZwbFxmfbMDSa0ykcig1t9AWrFCq2(JbXrgq8F8o7JbbKiGTfiGeBrmfbODYvEC9HedpqRodAN4bMDS0P2lgKb4uZ4OpolMIamHZg1Ry(LLPaRxX8RcELqeG(Mj8vbVsicWeoBWwU0c6u7LPamYFm0oCMqic0XDIXRjtbwVI5xDoTWvdm1JI2lsXX1Oiqdq7KR84Ap(cB54d0lk0MXz6cO5vDQXQR0Caqo3YQfDgZzmj3x5XXgRw08Qo1ydOE8nGcQvlGZzwTy8A9Sd4uvxNtlC1at9OO9IS5oTOb8HTxYuWRKPay1RQY(vNQ6XGmqzVQk7xDQQhdYaL9QQSFX(elgePiGK(4i27MJPq0bycNDlNCLhNfIaZow6DXGmGpifC9HTxYuW3ftraXOEQxFiXWNF(gGoqzmiccnazaSIbrkAGOduDoMhTK8d4eYHCldml56u7fdYamYFm0oCMqRBC1GgWJPiqnMIayIPiarmfzdaKpT0hY2(kpEmiiAeDGzjxVlMgeOSxvL9loUgjTVxLfdYay1RQY(fhxJK23RYIbzaFqk4GWzRGxjMIaKv5Sxl1E8fKT)ykqiGpifCuVI5xf8kXueGyiB3UXXzRpgHiaw9QQSFX(elMIamHZwNAVqeqmkjDtikjd2YXhGiat4SX(xsi5AKCmSmfy9kMF1E8nGcQvlGZzwTy8A9Sd4dsbh1Ry(vbFxmfbeJ6PEn44AK0(EvwMcqwF6BMWxDLMdaY5wwTOZyoJj5(kpo2y1cz9PVzcFd0Wx1PgBicig1t9AW(eltb8bPGRpS9sMcELykc4uvhi)XaxdJbzaMWzd2YLwqVlebODYvECThFbz7pMcecWKZKJxVVlgeYMa]] )

    storeDefault( [[SimC Assassination: precombat]], 'actionLists', 20261206.2, [[daZncaGFb1bHkluGEOaMivfxeISrQICsOWnjYoPYqPkLLkLEQQPkfBfk62IAVO)svvdwqomLftupgstwHld2mvv(TsJgcNMKRlKEnu1Sv0UOkQDtyyc1XivlJuEgvj9CrUgvPABuvA7quJdk15Ok06OkX6Pky4cX5HsMUKLlvtD2W3ctWsaDAXA(QRf7RN14XHwQvKydD6SHxAhold88bqaO4LwKHmikkZ3ctWsaDAX6yRhZ7SmW)cSzHGhjHjpHbdYJHyOqTA78Iva8TqAJ2rHeByXJtwnvfw8PcSzHGxAhyADNLbEw0PXgEPD4SmWZhabGIxArgYGOOmFlmblb0PfRJTEmVZYaV32sTcEKeM8egmipgIHc1QTZlwbW3cPnAhfsSHfpoz1uvyXhzl1k4L2bMw3zzGNfDELn8s7WzzGNpacafV0ImKbrrz(J2vrkE(wycwcOtlwhB9yENLbEjRJhgHd5PThoKpGvi4rsyYtyWG8yigkuR2oVyfaFlK2ODuiXgw84KvtvHfF264HH)(TD)hGvi4L2bMw3zzGNflENLb(RYbchcxkzPKsyLAfEjCOiDaDZYwX)iaQYMkpyLAf0P5DpY7d4NfDwmils]] )

    storeDefault( [[SimC Assassination: default]], 'actionLists', 20261206.2, [[daeFkaqiLIulcf5sQkLrHuOtHuWQeu6viLAwQkv2LGmmPkhtcwMe6zifzAkfrxdfv2gsr9nKsmoPIohkQY6KiZtvPQ7HsSpKs6GcSqPcpuv1evkcxuvjNuvHzIIYnrQ2jQAPsupLyQsL2QGQ9c9xuzWKCyQwmsESsMSQCzWMvk8zLQrRu60uETQIMTKUTq7w0VrmCuslxkpxX0v56OW2LQ67OOQgVGIZJsTELIK5Ruu7NuJfWUOugQGpaYxSxrAUqXE0COIOeSoJKd2f5lGDrHo5X7rafiH2oBUgSdj3IePSeEO8VfwFsN0hIqEifkYQzSEOaj02zhQb7qQv0wRyLydjHhhvfG3OvHvROrTIw0kARvNxH8c1hssKRXy2gY4G0PQWtRcRwrtAfnOvFtRkIszOc(aiFXEf6SqpucA7dkPhbwGeA7S5AWoKClsKYs49D99kdGfiH2o7qnyhsAZkXgscpoQkaVjS0iTq7ZRqEH6djjY1ymBdbPtvHxyPjA4BfrH3JakH7nZPQakFLovfEyhO8r(SLFKgkjjbukddHrBbd2fpucOSQDSrPV3mNQcOqN8c3B8EeqbsOTZMRb7qYTirklHhEiFrSlk0jpEpcOaj02zZDwe4ocx0dd3IePSeEO8VfwFsN0hIqEifkYQzSEOaj02zh6bByl70QVPv99M5uvieKqBNnxd2HKBrIuwcpukdvWha5l2RqNf6HsqBFqj9iWcKqBNn3zrG7iCrpmClsKYs49D99kdGfiH2o7qpydBz3367nZPQqiiH2oBUgSdj3IePSeEOW7raLW9M5uvaLVsNQcpSdu(iF2YpsdLKKakLHHWOTGb7Ihkbuw1o2O03BMtvbuOtEH7nEpcOaj02zZDwe4ocx0dd3IePSeE4H80e2ff6KhVhbuel(RvbZ4ZyPFgjlPvR3GY)wy9jDsFic5HuOugQGpaYxSxHol0dLG2(Gs6rGfMel(RvbZ4ZyPFgjlPvR3Wek8Eeq53RvTkyDgj1kMzZHYxPtvHh2bkFKpB5hPHsssaLYWqy0wWGDXdLakRAhBuwETY5RZijx1Mdf6Kx4EJ3JakIf)1QGz8zS0pJKL0Q1BWd53KyxuOtE8EeqrS4VwfmJpJL(zKSKw5eaL)TW6t6K(qeYdPqrwnJ1dfFDwFGdsiAWOv0QwveLYqf8bq(I9k0zHEOe02huspcSWKyXFTkygFgl9ZizjTYjatOW7raLYmsTkyDgj1kMzZHYxPtvHh2bkFKpB5hPHsssaLYWqy0wWGDXdLakRAhBuAmsoFDgj5Q2COqN8c3B8EeqrS4VwfmJpJL(zKSKw5eapKN5WUOqN849iGIyXFTkygFgl9ZizjTAoWR3w4HY)wy9jDsFic5HuOiRMX6HYCGxVTWluJSZaqPmubFaKVyVcDwOhkbT9bL0Jalmjw8xRcMXNXs)mswsRMd86TfEmHcVhbukZi1QG1zKuRyMnhkFLovfEyhO8r(SLFKgkjjbukddHrBbd2fpucOSQDSrPXi581zKKRAZHcDYlCVX7rafXI)AvWm(mw6NrYsA1CGxVTWdpKNMXUOqN849iGIyXFTkygFgl9ZizjTk6wEULO8VfwFsN0hIqEifkLHk4dG8f7vOZc9qjOTpOKEeyHjXI)AvWm(mw6NrYsAv0T8ClzcfEpcO871QwfSoJKAfZS5q5R0PQWd7aLpYNT8J0qjjjGszyimAlyWU4HsaLvTJnklVw581zKKRAZHcDYlCVX7rafXI)AvWm(mw6NrYsAv0T8ClXd5PfSlk0jpEpcOiw8xRcMXNXs)mswsR2WsB2IY)wy9jDsFic5HuOiRMX6HcnQvBAT68kKxiimJN7mS0pieKovfEA1M3SwTiK6JW8Zqqygp3zyPFqOgeDlhTIw1QIAfnGszOc(aiFXEf6SqpucA7dkPhbwysS4VwfmJpJL(zKSKwTHL2SLju49iGYVxRAvW6msQvmZMdLVsNQcpSdu(iF2YpsdLKKakLHHWOTGb7Ihkbuw1o2OS8ALZxNrsUQnhk0jVW9gVhbuel(RvbZ4ZyPFgjlPvByPnBXd57e7IcDYJ3JakIf)1QGz8zS0pJKL0kkgw9HY)wy9jDsFic5HuOiRMX6HYIePiCSsS8MqpydBzNwrRAvbTI2A15viVqEE2Yy1pJKHmoiDQk80QWQvf1QnVzTcsOTZo0d2Ww2PvFplAvrMtROTw13BMtvHqqcTD2CnyhsUfjszj8qPmubFaKVyVcDwOhkbT9bL0Jalmjw8xRcMXNXs)mswsROyy1htOW7raLFVw1QG1zKuRyMnhkFLovfEyhO8r(SLFKgkjjbukddHrBbd2fpucOSQDSrz51kNVoJKCvBouOtEH7nEpcOiw8xRcMXNXs)mswsROyy1hE4HcVhbuel(RvbZ4ZyPFgjlPvpydNr9qryfwMxTnLFgjr(ImhZdLnbSHZOEyh4Hi]] )

    storeDefault( [[SimC Assassination: aoe]], 'actionLists', 20261206.2, [[d8ZpfaGFuDmGCqbAHaYdbutuuixeOAJIIYhffXLvDsQuUha9srr1Njr3ec7ek)KuIgTOQZlIwkj8uIPcrJNkPTsL40umBiTnrPA6k9CkTCu2La2R0FfPbJ0HvSys1JfAYq1MaWMfHrjkPtjkXQef0WifVgOClrbUnvTBq)gXWf0YiPEMOqnnrPCnsjCDQy7KKXrLQZrkvwNOiTEsPQ5rkP5lQyFIkDisPCbvKvuC0p2xm1AuNDqQ1K9aQRemUgc0wKfdurwbbbhB8VsfGZ)iyiiQU)WT6vKiZeUv0gNQ7KirGdvDiXhWjKtbGtJeVojnKyGRnq0HXoC50CbKtJHP(X1uB4H4vuC0p2xm1Aa5oinvWg)Raou1HeFfWHJo6XlqvCdIBIZsyvGe4RO4wIdlEBr2TsqDdQztw5qvhs8vqqWDzyyJ)v6wm1fzfeeCSX)kvaoze9ihMYV2cufGZ)iyiiQU)WT6vKiZeUvIeVojnKyGRnq0HXoC50CbKtJHP(X1uB4H4CkaCk7jy3MF0rpNcaNMvon07GUMquZzCQwbKtbXP5KdNYUFmqlNQva501eblDn(ZPzHtbGtZkNQno9UAhOshdC2JZP5KdNYUFmqlNQva501eblDn(ZPziNQMtZcNcaNUdt53aRX)0LKIBoNMbCk7(XaTCAUCA2QO4OFSVyQ1aYDqAQeKP0wjMmI(0Dyk)AbeufSX)kkCcxh2RaoC0rpEbQIBqCtCwcRcKaFff3sCyXBlYUvcQBqnBYkmNW1H9kii4UmmSX)kDlwgxKvqqWXg)Rub4Kr0JCyk)Alqvao)JGHGO6(d3QxrImt4wzh0d3awh99SeokFGdhD0JZPaWP29d6M)4byeLoNtbGtzpb728Jo65ua4uTXP3v7av6yGZE8kko6h7lMAnGChKMkbzkTvIjJOpDhMYVwabvbB8VsMmmgzFfWHJo6XlqvCdIBIZsyvGe4RO4wIdlEBr2TsqDdQztwr5WyK9vqqWDzyyJ)v6wSSvKvqqWXg)Rub48pcgcIQ7pCREfjYmHBLiXRtsdjg4AdeDySdxonxa50yyQFCn1gEiEffh9J9ftTgqUdstfSX)kGdvDiXxbC4OJE8cuf3G4M4Sewfib(kkUL4WI3wKDReu3GA2Kvou1HeFfeeCxgg24FLUftlkYkii4yJ)vQaC(hbdbr19hUvVIIJ(X(IPwdi3bPPc24FLmBGCQwMGtZCOr1Tvaho6OhVavXniUjolHvbsGVIIBjoS4Tfz3kb1nOMnzLedmLKifmOr1TvqqWDzyyJ)v62Tc24FfX4bMtdATJ1AGZAiWmLthYRiHpAguJ2pRHalMATq7QKrpX4GUfOUT]] )

    storeDefault( [[SimC Assassination: build]], 'actionLists', 20261206.2, [[d4JBhaGFO6GkfluP0dbIjcKQUirvBKIkhtPAKef6Kev(mf6Luu19asUjLSta)ukvnAO0UqulLiEkQPIiNxkzRuuohHQAyeY2HITjLktxYZj1YjzVI)kfdgHdt1Ij4Xs1KvyteLSzGAueQOtrOcNgPxjLsVMcMTIUTs2nOFdz4uKLrKEgHQmnGu6AsP46uQVbKIXrOmEcvY6asL1tOsnpIcMprP2hrrxw1zpKcl5Z76haPIK2UDPIAhzPH30lkcQdPaShsHTqdaF9WHbb77gSqy(6WkcH5UIAQcRoy11yDH5dl5Z76haPI2fBxuyaF9WY4xiLcRB8HLh6cZpY2WYbh0Uxivyic(WsUgzR6xhsPcVrGoPvRWy)cPuyDJpSfAyMRa81dNkasdPWwObGVE4WG0Qppjxz8LoBddc23nyHW81HvecZDf1ufwDWQRX6cZJtilCIbQiRSnv2QtUODduOrCczHt49II5nh(f9ACczaNqkorBXj0VAeqqBnzkutncPEdcCJYXCiw0CuHL85D9dGur7ITlk8gLrD4ER(8nLRm(sdQ9Wa(6HLXVqkfw34dlp0fMFKTHLdoODVqQWqe8HLCnYw1VoKsfEJaDsRwHX(fsPW6gFyl0Wmxb4RhovaeVqkSfAa4RhomiyF3GfcZxhwrim3vutvybBWGjxyFZqDFmrQHUz8(PfzD5Dd4eYeu4esf)Ws(8U(bqQODX2ffgWxpS5Cior7bJtyEifZ1HLh6cZpY2WYbh0Uxivyic(WsUgzR6xhsPcVrGoPvRWGDydcCJbifZ1HTqdZCfGVE4uba0gsHTqdaF9WHbb77gSqy(6WkcH5UIAQcx(8WI8fxAhA0Mc96Kp0fMFGtilCcXjoX4c2GbtgZHJxLt22eoHSLnorhTeqnMquyPj3TvQdlCczau4esXjehHL85D9dGur7ITlkmGVEyl7Io96HLh6cZpY2WYbh0Uxivyic(WsUgzR6xhsPcVrGoPvRWl7Io96HTqdZCfGVE4ubOnHuyl0aWxpCyqW(UbleMVoSIqyUROMQWEVOyEZHFrVgNqM4e74eTfNq)QrabT1KPqn1iK6niWnkhZHyrZrfwYN31pasfTl2UOWa(6HnNdXjApyCcZdPyUoS8qxy(r2gwo4G29cPcdrWhwY1iBv)6qkv4nc0jTAfgSdBqGBmaPyUoSfAyMRa81dNkaTlKcBHga(6Hddc23nyHW81HvecZDf1ufUJwcOgtikS0K72k1HfoHmbfoH4Ht0wCIYNhwKh)MUQrxkVCJFrM2COlm)aNqw4eUQOG9Er2eIQrWgdqkMRjRCObCczckCI2GtiBzJtagzOrHkVOiyyjFEx)aiv0Uy7Icd4Rh2CoeNO9GXjmpKI56WYdDH5hzBy5GdA3lKkmebFyjxJSv9RdPuH3iqN0QvyWoSbbUXaKI56WwOHzUcWxpCQaaAcPWwObGVE4WG0Qppjxz8LoBddc23nyHW81HvecZDf1ufEGkYJ7JzRgtiQgbBgOIS6GvxJ1fMpSKpVRFaKkAxSDrH3OmQd3B1NVPCLXxAqThgWxpSLDrNE9WYdDH5hzBy5GdA3lKkmebFyjxJSv9RdPuH3iqN0Qv4LDrNE9WwOHzUcWxpCQaiwif2cna81dhgeSVBWcH5RdRiewYN31pasfTl2UOWa(6HTSl60RhwEOlm)iBdlhCq7EHuHHi4dl5AKTQFDiLk8gb6KwTcVSl60Rh2cnmZva(6HtLkmGVEyMUabNyJw7Anf6ffbbD4ec205imB6DQpPIBVOiyaK2gXpmO)GD7zLTPsaa]] )

    storeDefault( [[SimC Assassination: cds]], 'actionLists', 20261206.2, [[dqujtaqisu2KagfvsofvsTksu5vkQWUqPHHuDmfzzsrptrvzAeuUMIQSnfv6BsHKXrf6CsHuRJevX8iO6EeP2hrYbPcwijYdPszIsHWfPsSrfvKtkfSsfvv9ssuvntsuLUjszNeAOKOQSub6PuMkv0wjG9c9xbnyvoSKfJIhlvtMuxgSzsQptcJMionQwTIQkVwrz2i52kSBL(nIHlLoUuiA5u1ZfA6IUorTDsY3Lc14Ps15jiRxrf18jq7xvJtOt0ccuqfbuSj9MZDQj95Y2enh6jNSr0jkoHorJgrlwdan0Ctc0NrJOcgWMidAw3ZBt0yKvRMLHIq0uYXKvU9pbf8VS8kGKn5dimjHAo8NWL(V5s)pbf8pnWiRwnRky1qMfRC7Fb(RtiuAsJxwv1YJsy9WO4B8pH)38qliqbveqXM0NCCIoAI1aqt5JKCYIMlBXqbAuj0Ay18ELepAlzb0ccrISVdr0jMO5adNINcHwlj5KfnAeTaLxSgaAyIInrNOrJOfRbGgAUjb6ZOrubdytKbnR75TjAAGrwTAwvWQHmlw5w0ccuqfbuSj9jhNOJMyna0uIIq0)nNK9cHMlBXqbAuj0Ay18ELepAlzb0ccrISVdr0jMO5adNINcHgdfHOdvl7fcnAeTaLxSgaAyIIZh6enAeTyna0qZnjqFgnIkyaBImOzDpVnrtdmYQvZQcwnKzXk3IwqGcQiGInPp54eD0eRbGMsGpc(z8vbAUSfdfOrLqRHvZ7vs8OTKfqliejY(oerNyIMdmCkEkeAmGpc(z8vbA0iAbkVyna0Weffg6enAeTyna0qZnjqFgnIkyaBImOzDpVnrtts2z8vrKPwGn59z8vXFb(tz)XiRwnlSQGLmyLB)lWFWcEfcXQb18op)tkP)BAE)nh)PQ88IHcyHf8kek0dkGnStgm8f0)PC)1jeknPXlRckctrf2jeknPXlRhgfFJ)PC)nXoHwqGcQiGInPp54eD0eRbGMd(ETWFojEpSjAUSfdfOrLqRHvZ7vs8OTKfqliejY(oerNyIMdmCkEkeALVxleMeVh2enAeTaLxSgaAyIIZdDIgnIwSgaAO5MeOpJgrfmGnrg0SUN3MOPbgz1QzvbRgYSyLBrliqbveqXM0NCCIoAI1aqt5LRqsg)B(lRvmGnrZLTyOanQeAnSAEVsIhTLSaAbHir23Hi6et0CGHtXtHqJIRqsgdNFYAfdyt0Or0cuEXAaOHjkox0jA0iAXAaOHMBsG(mAevWa2ezqZ6EEBIwwEfqYM8beMKqnh(t4)1jdgsylHVzKvdQ5DE(NY93e78(tqb)Zv)1jdgsylHVzKvdQ5DE(Nus)xVnCuUhgBHv)NRrliqbveqXM0NCCIoAI1aqJw5Nb6)Mte)FncOsjO5YwmuGgvcTgwnVxjXJ2swaTGqKi77qeDIjAoWWP4PqOnk)mqhQM4d1qLsqJgrlq5fRbGgMOyJcDIgnIwSgaAO5MeOpJgrfmGnrg0SUN3MOPS)YIc2KfCpwRcz(wjWcBXqb6)euW)0KK1l3MYEGn59z8vbAbbkOIak2K(KJt0rtSgaAcaRgYSqZLTyOanQeAnSAEVsIhTLSaAbHir23Hi6et0CGHtXtHqtfSAiZcnAeTaLxSgaAyIIoIorJgrlwdan0Ctc0NrJOcgWMidAw3ZBt0u2FridziRCKn5GVj9qH12)tQ)O)xG)C1FTEqvOIUMDI1l3MYE4Va)PjjRxUnL9aRhgfFJ)j1Fc7V54pH9NY9xVnCuUhgBHv)xG)u2FXekQucOz9efYWFck4FAsYQO8EscSTdzQK3sXb)Fs930Fb(tz)1jeknPXlRQA5rjSYT)f4pgz1QzJYmj4vlRayLB)Z1OfeOGkcOyt6toorhnXAaO5I7XAviZ3kb0CzlgkqJkHwdRM3RK4rBjlGwqisK9DiIoXenhy4u8ui0a3J1QqMVvcOrJOfO8I1aqdtuSrJorJgrlwdan0Ctc0NrJOcgWMidAw3ZBt0IqgYqw5iBYbFt6HcRT)Nu)r)Va)PjjRIY7jjW6HrX34Fs9xt6)f4pnjz9YTPShy9WO4B8pP(ty)nh)jS)uU)6THJY9WylSA0ccuqfbuSj9jhNOJMyna0CX9yTkK5BLaAUSfdfOrLqRHvZ7vs8OTKfqliejY(oerNyIMdmCkEkeAG7XAviZ3kb0Or0cuEXAaOHjkorhDIgnIwSgaAO5MeOpJgrfmGnrg0SUN3MOLLxbKSjFaHjjuZH)eU0)nx0ccuqfbuSj9jhNOJMyna0eOwEucAUSfdfOrLqRHvZ7vs8OTKfqliejY(oerNyIMdmCkEkeAQQLhLGgnIwGYlwdanmrXPj0jA0iAXAaOHMBsG(mAevWa2ezqZ6EEBIwwuWMSlxHKmMf1mWZcBXqb6)c8NY(llkytwW9yTkK5BLalSfdfO)lWFDYGHe2s4Bgz7YEpS5Fsj9F92Wr5EySfw9Fb(BuBsbHAzFLCY(N0)r)Va)Pbgz1QzvbRgYSyLBrliqbveqXM0NCCIoAI1aqtGA5rjO5YwmuGgvcTgwnVxjXJ2swaTGqKi77qeDIjAoWWP4PqOPQwEucA0iAbkVyna0WefNAIorJgrlwdan0Ctc0NrJOcgWMidAw3ZBt0YIc2KD5kKKXSOMbEwylgkq)xG)YIc2KfCpwRcz(wjWcBXqb6)c8xNmyiHTe(Mr2US3dB(Nus)xVnCuUhgBHv)xG)g1MuqOw2xjNS)j9F0)lWFDcHstA8YcUhRvHmFRey9WO4B8pH)3eAbbkOIak2K(KJt0rtSgaAculpkbnx2IHc0OsO1WQ59kjE0wYcOfeIezFhIOtmrZbgofpfcnv1YJsqJgrlq5fRbGgMO408HorJgrlwdan0Ctc0NrJOcgWMidAw3ZBt0YIc2KnkZKGxTScGf2IHc0)f4pOrkZBBbn7O2KccjQdtjq4OIj4dRySIr((xG)C1FAGrwTAwvWQHmlw52)euW)YYRas2KpGWKeQ5WFc)Vj6)56)c83O2Kcc1Y(k5K9pP)JoAbbkOIak2K(KJt0rtSgaAculpkbnx2IHc0OsO1WQ59kjE0wYcOfeIezFhIOtmrZbgofpfcnv1YJsqJgrlq5fRbGgMO4KWqNOrJOfRbGgAUjb6ZOrubdytKbnR75TjAzrbBYgLzsWRwwbWcBXqb6)c8NY(dAKY82wqZoQnPGqI6WuceoQyc(WkgRyKV)f4pL9xmHIkLaAwprHm8xG)0KKvr59Key9GApeLumuWFb(Zv)5Q)QEYvbHWcdoe)t4s)389xG)6KbdjSLW3mYQb18op)tkP)B6V54VQNCvqiSWGdX)C9Fck4FU6VQNCvqiSWGdX)Ks6)e2Fb(RtgmKWwcFZiRguZ788pPK(pH9NR)Z1OfeOGkcOyt6toorhnXAaOjqT8Oe0CzlgkqJkHwdRM3RK4rBjlGwqisK9DiIoXenhy4u8ui0uvlpkbnAeTaLxSgaAyIItZdDIgnIwSgaAO5MeOpJgrfmGnrg0SUN3MOLffSjBusPjnounPlhzHTyOa9Fb(tv55fdfWcl4viuyYhqyschL7HDYGHVG(pPK(VM)f4VozWqcBj8nJSAqnVZZ)Ks6)egAbbkOIak2K(KJt0rtSgaAculpkbnx2IHc0OsO1WQ59kjE0wYcOfeIezFhIOtmrZbgofpfcnv1YJsqJgrlq5fRbGgMO40CrNOrJOfRbGgAUjb6ZOrubdytKbnR75TjAU6VozWqcBj8nJSAqnVZZ)Ks6)A(NGc(3O2Kcc1Y(k5K9pH)hD2M)f4VozWqcBj8nJSAqnVZZ)Ks6)M(Z1)f4pnjz9YTPShy9WO4B8pP(ZX)c8xNqO0KgVSQGvdzwSEyu8n(Nu)nr)pbf8VS8kGKn5dimjHAo8NWL(V5IwqGcQiGInPp54eD0eRbGMtI78(FkrvAanx2IHc0OsO1WQ59kjE0wYcOfeIezFhIOtmrZbgofpfcTK4oVhYqvAanAeTaLxSgaAyIItnk0jA0iAXAaOHMBsG(mAevWa2ezqZ6EEBIMR(RtgmKWwcFZiRguZ788pPK(VM)jOG)nQnPGqTSVsoz)t4)rNT5Fb(RtgmKWwcFZiRguZ788pPK(VP)C9Fb(tz)ftOOsjGM1tuid)f4px9NY(RtiuAsJx2K4oVhYqvAG1dLwO)euW)u2FzrbBYMe359qgQsdSWwmuG(Va)XiRwnlSQGLmyLB)Z1)jOG)LLxbKSjFaHjjuZH)eU0)nnp0ccuqfbuSj9jhNOJMyna0u(5RIitTaAUSfdfOrLqRHvZ7vs8OTKfqliejY(oerNyIMdmCkEkeAZ4RIitTaA0iAbkVyna0Wet0eRbGMXhU9NdXyfJ8TsozvE(RRJOzTqNxu85CLCYIInNxJgTgbOUKPsujmre]] )

    storeDefault( [[SimC Assassination: finish]], 'actionLists', 20261206.2, [[dSJkhaGFHdIQQfsvXdPkzIOk4IiP2iIGojIu7srxg6MKIDsQUNkQrrvPrJQYsvrEQutvfCEKKTIiz8OkzyivdNkTnuf10v65Q0YjzVe)LkgSOdRQflPhRWKrytuvTza(Sk0POk1Pr5vic8AeLMnq3wIDt53GogP0YqINHQitdrX1OkCDuz7aACiIohQcToeHA9iczEufnFKY(quDiuLArRCq6tii(xu0PqNcpRLcDEEsrA(hldAx5GORvoiTgiH(xqPL2l(Wbz1abIf0wPkDpum3v6bSuHoUqMT35GtPqBJK8Zr6H0Nqq8VOOtHUwsQLU06FbLMhWF5lssOcwIK)keikn12xbrcXhPjTrWg)cvsBqdL(eEHCQbELdYkn)vgiBPsAc8x(CaOGfNVcbIsRbsqQxP)fuAzfDkYbP1aj0)ckT0EXhoiRgiqSG2kvP7HI5UsVpiA78TLnyU)YG2eTVcIer6pYbSuHoUqMT35GtPqBJK8Zr6rK(J03i9nscSYbaWCH8InCQGpbo5CJ0FKvoaaMazkoq0whxi7cT7uHLNz3i9mskr6DK0Ofz5TfeDi4u)YGwKKFos6tkrsJwKvoaaMazkoq0whxi7cT7uHLNz3i9ms6tkrsJwKOHQJunjqaSbBJ0ZZrsXJijbrc8vSVcIt0q1rQCu4r0CgWsLzirKEl9jee)lk6uORLKAPlT(xqPP2aIgSin12xbrcXhPjTrWg)cvsBqdL(eEHCQbELdYkn)vgiBPsA0aIgSiTgibPEL(xqPLv05j5G0AGe6FbLwAV4dhKvdeiwqBLQ09qXCxP3heTD(2Ygm3FzqBI2xbrIi9h5awQqhxiZ27CWPuOTrs(5ijtK(JK3rw5aaycKP4arBDCHSl0UtoxPpHG4FrrNcDTKulDP1)ckn1gq0GfPP2(kisi(inPnc24xOsAdAO0NWlKtnWRCqwP5VYazlvsJgq0GfP1aji1R0)ckTSIozKdsRbsO)fuAP9IpCqwnqGybTvQs3dfZDLM3rUpiA78TLnyU)YG2eTVcIer6psFJCalvOJlKz7Do4uk02ij)CKEejnAroGLk0XfYS9ohCkfABKKFosYeP)i5DK(g5(GOTtceDrLZDv)(hXYeTVcIer6psEh5fxNk04UZLHkT8OdzChrsEK0J07i9os)r6BKeyLdaGjq0iWD)jNBK0Ofjbw5aayUqEXgovWNaNCUrsJwKL3wq0HGt9ldArs(5iPpPejnArsGvoaaMxo1r0bcWzH8Iz3PclpZUr6zK0NuIKgTirdvhPAsGayd2gPNNJKIhrscIe4RyFfeNOHQJu5OWJO5mGLkZqIi9w6tii(xu0Pqxlj1sxA9VGstTbenyrAQTVcIeIpstAJGn(fQK2Ggk9j8c5ud8khKvA(Rmq2sL0ObenyrAnqcs9k9VGslRO7HCqAnqc9VGslTx8HdYQbcelOTsv6EOyUR07dI2orWVcv)IoUGVzm74eTVcIer6psFJCalvOJlKz7Do4uk02ij)CKKjsA0ICFq02jYR7Bh5y2V4eTVcIer6pYbSuHoUqMT35GtPqBJK8ZrYtr6DK(JSYbaWeb)ku9l64c(MXSJtfwEMDJ0ZiPpPi9jee)lk6uORLKAPlT(xqPP2aIgSin12xbrcXhPjTrWg)cvsBqdL(eEHCQbELdYkn)vgiBPsA0aIgSiTgibPEL(xqPLvwP1)ckDZkEfj)37FVm7xg0iXrcGzSlFs3U4G9Gms0VmOj6u8GhLMhqaph4k(iRia]] )

    storeDefault( [[SimC Assassination: maintain]], 'actionLists', 20261206.2, [[deK6jaqiPiBcHgfrPtHOAvsPkVIkf1TKsL2fvzyuHJPswgv0ZKsfttLQUMuu12OsPVjfLmovQCoPOO1jffMhI09Ks2hcCqeLfsu1dPs1eLIsDrvkTrQuKpsLcNeaUjvYoPQgQuuzPc4PsMQuyRaO9I6VkvdM0HvSyb9yPAYaDzOnRsXNb0OreNgPxdqZwf3wj7wv)g0WvklNWZfA6IUor2orX3Lsz8iOZtuz9sPQMVaTFkZxCdUcGhCIi770Ht3E50HB9CYfz9Kc)i3G9V4gC5cc6plKlUCNeSdOlOm4c)Kd5Q6c6wYvoh8tpKW48aLO)KOh(t4bbnLOPYAQSM2HRq4(gK(z0Rlje4NMsqlt7B7RHW94g(GMs00oeEaHT9EiHX5bkr)jrpbUg6hnLutVmLCtdg0uznTjttAhq6d0uIMkRPjDHMsGPxomnyqt7WviCFds)m61Lec8ttjOLPon1nB6is6ntp9KeaX9eUdi9C8O74pHhe0uYnLCtjNRa4bNiY(oDCD3LdU8NfYvaPTusGCD7pHheKLNla8G0(Kqbxp8rUcGrOKOJrUbNCrwi9qt54siTLscKlxqqaoc)zHCXj77KBWLliO)SqU4YD56hSXiaIzKLNl3jb7a6ckdUWp5qUQUGULC1HRq4(gK(z0Rlje4NMsqltV3uIMkWBeyKKj8GMs0uznDBjDs62HIctjTLPxMgmOPcCn0pAkPTmnPDa3t6cnLCtjAQSM2KPiHX5bkr)jrqtdg0ubUg6hnL0wMM0oG7jDHM2EM60uYnLOP5iaIPxsx4Ec3bPOPTRPcCn0pAkbM6wUcGhCIi770X1Dxo4ImbWixD56hCphbqmJTU4YFwixbK2sjbY1T)eEqqwEUaWds7tcfC9Wh5kagHsIog5gCYfzH0dnLJlH0wkjqUCbbb4i8NfYfNSF7Wn4Yfe0FwixC1Cq4Xnbf(iHjlpxUtc2b0fugCHFYHCfap4er23PJR7UCWfzcGrUUbk2FKWS1fx(Zc5Q5GWJPbWius0rUU9NWdcYYZfaEqAFsOGRh(ixbWius0Xi3GtUilKEOPCCTbHNDbgHsIoYLliiahH)SqU4K9VNBWLliO)SqU4YD56hSXiaIzKLNl3jb7a6ckdUWp5qUQUGULCjRPnzAoh8tVOuyIIBKaIE4pHhe00GbnTjtL10oeEaHT9EYmpnsIN0MPenTdHhqyBVNm4dIzoEcCn0pAkPTm9Etj3uYnLOPD4keUVbPFg9aXBODAAkbTm9YuIMkWBeyKKj8GMs0uznDBjDs62HIctjTLPxMgmOPcCn0pAkPTmnPDa3t6cnLCtjAQSM2KPiHX5bkr)jrqtdg0ubUg6hnL0wMM0oG7jDHM2EM60uYnLOP5iaIPxsx4Ec3bPOPTRPcCn0pAkbMEpxbWdorK9D646UlhCrMayKRUC9dUNJaiMXwxC5plKl3yecyICD7pHheKLNla8G0(Kqbxp8rUcGrOKOJrUbNCrwi9qt54c4ieWe5YfeeGJWFwixCY(np3Glxqq)zHCXL7KGDaDbLbx4NCixvxq3sUIyUhcFPOxsrHth73V1nLatDykrtZ5GF6HegNhOe9Ne9WFcpiOPenDtGYSdSd6D5jK2sjbAkrt7q4be227HegNhOe9Ne9e4AOF0usn9YuIMkRPnzAhcpGW2EpzMNgjXtAZ0GbnnPl0ucm9YPPKZva8GtezFNoUU7Ybx(Zc5YngHaMix3(t4bbz55capiTpjuW1dFKRayekj6yKBWjxKfsp0uoUaocbmrUCbbb4i8NfYfNSVB5gC5cc6plKlUCNeSdOlOm4c)Kd5Q6c6wYvtMgXCpe(srVKIcNo2VFRBkbM6WuIMMZb)0djmopqj6pj6H)eEqqtjAQSM2HWdiST3djmopqj6pj6jW1q)OPKAQttdg00oeEaHT9EYmpnsINaxd9JMsQPonLOPDi8acB79qcJZduI(tIEcCn0pAkPMEVPKBkrtt6cnLatVCYva8GtezFNoUU7Ybx(Zc5YngHaMix3(t4bbz55capiTpjuW1dFKRayekj6yKBWjxKfsp0uoUaocbmrUCbbb4i8NfYfNSFZIBWLliO)SqU4YDsWoGUGYGl8toKRQlOBjxnzAoh8tpKW48aLO)KOh(t4bbnLOPD4keUVbPFg96scb(PPe0Y02XuIM2KPjTdi9bAkrtxZNhChusmjf(M2YuhMs00CeaX0lPlCpH7Gu0ucm1TCfap4er23PJR7UCWL)SqUciTLscKRB)j8GGS8CbGhK2Nek46HpYvamcLeDmYn4KlYcPhAkhxcPTusGC5cccWr4plKlo5Kl)zHCv0L7MswmoXi9NKc)MHPRH(5qFUQnStNdT9NKcF23zZ3m5QzJ3msNKLNtMba]] )

    storeDefault( [[SimC Assassination: stealthed]], 'actionLists', 20261206.2, [[d4JJkaGFLoiOyHGspebMiPuQlsQQJbWhbeDzvNui19eQ(SumAeYnbv7KeNxOmEekFNukAPKkpLYujuBNuYwfs2gPkMovpxWYr60OmBPAyiYEH(lqoeGQdlzXe8yrnzq2eHSzeLrrkvNsiYQeIQDjLEnc6wKQ0Tfz3O63enCGAzKINrkfMgcvxdqORtsFJukzCcHZbiyDcrP1lefZdqz(as7dr1GvmcafJMU3FfoQOHKg9aqdj90QbnyYotYdOyubakgn4siLkD0qJaIEMq4sTE6ChfqZYugyhnV6N7TbIkiP2eezYSAO98sOFODeTdK0BBkkv6V1zzcz8g009(RWrfnKaebasOPuPJgCvN1l)OPpVe6hcHfTO5qSC5skACj)OP7bPkn)akgD0GrG1zEm0sQoRx(rdUekQIQuPJg6OIgumAWLqkv6OHgbXY9lUOn3diSOrarptiCPwpDUJcOzzkdSJMx9Z92GQGFkzQnV98sOFODeTtwMeKGalzCp0cDYyzMVd5X3bWoI2jChKGKRgAD2PAibI4GZ7q(oK2r0oAFhTVdK0BBkkv6VL(uX4HDaw8DaOn2r0oaFhOlOsgzTUKySmiHEb9wvW7ePDakq3bCsT7mWD2P7aS47ayNiTJODa(oNyHI3OY4LFi009(RWrfnKaebasObdTjGwowUFqErBUhIdanLkD0aYIsL(rtFEj0peclArZHy5YLu04s(rt3dsvA(bum6ObJaRZ8yO1uuQ0pAWLqrvuLkD0qhv0gOy0GlHuQ0rdncIL7xCrBUhqyrJaIEMq4sTE6ChfqZYugyhnV6N7Tbvb)uYuBE75Lq)q7iANSmjibbwY4EOf6KXYmFhYJVdGDeTdW3jChKGKRgAD2PAibI4GZ7q(oK2r0o0tg9bIkH(3r0oAFhGVZjwO4nQmE5hAhGc0DOpvmEyhGfFhNLjeKZsFNiFhn7ePDeTJx0M7TolDqUeee77O3DOpvmEyhY3rdA6E)v4OIgsaIaaj0GH2eqlhl3piVOn3dXbGMsLoAazrPs)OPpVe6hcHfTO5qSC5skACj)OP7bPkn)akgD0GrG1zEm0Akkv6hn4sOOkQsLoAOJkehfJgCjKsLoAOrqSC)IlAZ9aclAeq0ZecxQ1tN7OaAwMYa7O5v)CVnOk4NsMAZBpVe6hAhr7KLjbjiWsg3dTqNmwM57qE8DaSJODa(oH7GeKC1qRZovdjqehCEhY3H0oI2H(uX4HDaw8DaqAhr7aoP2Dg4o70Daw8DaSJODa(oNyHI3OY4LFODeTJx0M7TolDqUeee77O3DOpvmEyhY3rdA6E)v4OIgsaIaaj0GH2eqlhl3piVOn3dXbGMsLoAazrPs)OPpVe6hcHfTO5qSC5skACj)OP7bPkn)akgD0GrG1zEm0Akkv6hn4sOOkQsLoAOJkarumAWLqkv6OHgbXY9lUOn3diSOrarptiCPwpDUJcOzzkdSJwwMeKGalzCp0MvP0Z9Dip(oeFhr7qpz0hiQe6Fhr7O9DaNu7odCND6oal(oa2bOaDh6tfJh2byX3Xzzcb5S03js7iAhTVdW35elu8gvgV8dTdqb6o0NkgpSdWIVJZYecYzPVtKVJMDI0oI2XlAZ9wNLoixccI9D07o0NkgpSd57Oh009(RWrfnKaebasObdTjGwowUFqErBUhIdanLkD00Pc2vPhn95Lq)qiSOfnhILlxsrJl5hnDpivP5hqXOJgmcSoZJHgvfSRspAWLqrvuLkD0qhv0dkgn4siLkD0qJaIEMq4sTE6ChfqZYugyhnV6N7TNyHI3OY4L)2ZlH(H2r0oE1p3B5SgI8GxDcpT98sOFODeTJx0M7TolDqUeee77O3DOpvmEyhY3rpOP79xHJkAibicaKqtPshnDQGDv6rtFEj0peclArZHy5YLu04s(rt3dsvA(bum6ObJaRZ8yOrvb7Q0JgCjuufvPshn0rfTfkgn4siLkD0qJaIEMq4sTE6ChfqZYugyhTSmjibbwY4EOnRsPN77qE8DYGbLkIbka(Ci009(RWrfnKaebasOPuPJM(CToxMqtFEj0peclArZHy5YLu04s(rt3dsvA(bum6ObJaRZ8yODUwNltObxcfvrvQ0rdDujcumAWLqkv6OHgbe9mHWLA905okGMLPmWoAaFhV6N7Tbvb)uYuBE75Lq)q7iAhVOn3BDw6GCjii23rV7qFQy8WoKVdXrt37Vchv0qcqeaiHMsLoAazrPs)OPpVe6hcHfTO5qSC5skACj)OP7bPkn)akgD0GrG1zEm0Akkv6hn4sOOkQsLoAOJkabumAWLqkv6OHgbe9mHWLA905okGMU3FfoQOHeGiaqcnLkD0GR6SE5hn95Lq)qiSOfnhILlxsrJl5hnDpivP5hqXOJgmcSoZJHws1z9YpAWLqrvuLkD0qhD0uQ0rZyjc2bMqOcbgVCMKhz3j4V6orhcnd8ZSQZImLZKCurdqeiGM2(KvQDhHfDeba]] )

    storeDefault( [[SimC Outlaw: precombat]], 'actionLists', 20261206.2, [[dud0daGFf1bbHfsL8qQstee5IiKncIYjrq3eL2Pq)KkudLkilvQ6PqtLQARiWUOI8BGHtL66OONlL9s(lIAWkYHfTyq9yjnzuDzvBgHADOqz0s40umDLEnvXSP0Tvy3inmj6ysLLbspdfQMgvixJkqBJkQTJinouW3PcQZJiwpvalxW9qHyFGO6qOqA1jFH93(SDfHwc15oOLo7euHq6eNmTRCjeD)QjTghixdGQiuNlfgZXfIMH35jhZCTPdZyZtUdVcgW5keI6Aa0M8vSt(cHa2ynljcB7t7wiKfWJ54cf2)gGzO(M81kS)2NTRi0Yog6kfsiLBQ5cccPa6fgZXfI7t7wi0BXREybK(XPRGfYc4eKHyoUqHerty75YLwfHkFHqaBSMLeHUbRbqfYc4XCCHc7FdWmuFt(Af2F7Z2veAzhdDLcjKYn1CbbHua9cJ54cDiWAauHElE1dlG0poDfSqwaNGmeZXfkKiAcBpxU0QiJlFHqaBSMLeHJm45CYedcK5p3cHSaEmhxOW(3amd13KVwH93(SDfHw2XqxPqcPCtnxqqifqVqSgmUxHcJ54czZGNZNNGmqyEcsp3cHElE1dlG0poDfSqwaNGmeZXfkKiAcBpxU0QOJKVqiGnwZsIWaWAjVfNmmG(MqwapMJluy)BaMH6BYxRW(BF2UIql7yORuiHuUPMliiKcOxiwdg3RqgDEAt7PRtnRPEYjLtMBQ3Ptty75cJ54c7bw78KFXNNCbOVj0BXREybK(XPRGfYc4eKHyoUqHerty75YLwfDq5lecyJ1SKiSYm0ozaXK3ItMhEYHTj)nHSaEmhxOW(3amd13KVwH93(SDfHw2XqxPqcPCtnxqqifqVqSgmUxHvWagq2nWq3Mt8tSPA25jiNrMNCKWyoUqVmdTpp5yINN8l(8eKcp5W2K)MqVfV6Hfq6hNUcwilGtqgI54cfsenHTNlxA1Qvca]] )

    storeDefault( [[SimC Outlaw: default]], 'actionLists', 20261206.2, [[duu8uaqiPQAruKAtaXOeOoLaSkkcvVIIOMLIs1UiLHrrDmuyzkQEgfHmnPs5AkkzBuK03uukgNGQZjvQK1POyEck3tQK9rrWbLkwOKWdLKMifjUOuL2ifHYhLkv4Ksv8sPsLAMue5MOODsHFkvLLkP6PunvjLTkG2l0Fbmychw0IL4XszYcDzvBwr(mqA0cYPb9AbYSrCBf2nQ(nsdhOoUIsPLtYZP00v66O02jv9DjrJxQu15jvA9sLkA(Kk2prJmWAOx)KN2JgZnp3uzm3SPQnhDt5tjlzXkq3b)gmjWUZCHuoAm3unJUroo6oCuvk6JDjzLZifXpLSKf9oTfs5wSgAWaRHENcKaxDrxFQGzHC0zsJg54OR2cG6kkHGE9BPSQ2TynCrV(jpThnMBMr4mmJEp8iSLlvHoNYp6DuGArNNJ3LAlaQROeYSRpjSVR(3KC(QzjW2bsEeicBx78SqEeKc70KgHMXhbIW21ybdsWQTauyNMSHnxhDcwTfGc70KnSUbs)f2PjTvXEGYtfKdQgl4acaDVPGGx07xk2KC(QzjW2bsEeicBx78SqEukarkkSttAeAgFeicBxJfSuaIueSuO2cqHDAYkfHjfZLcD0rkcwkuBbOWonzLIWKIUjfGif9lff2PjTvXEGYtfKdQglyPiaPia0nYXrpWubZc5Oxn0BbXKQ)JZxSGotAmWuzKJJUAlaQROec69YZc5rScCrJ5yn07uGe4Ql66tfmlKJotA0ihhDRfG1(SqoaNQUIsiOx)wkRQDlwdx0RFYt7rJ5MzeodZO3dpcB5svOZP8JEhfOw0554DzTaS2NfYb4u1vucz21Ne23vWn6OqbatH81gw3m5njNVAXFWxbyxvUjOFODEwipga6EtbbVOhSu0OJcfamfYxRwJvPoFLIWKIUjfMSuSj58vl(d(ka7QYnb9dniW5zH8Ouea6g54OhyQGzHC0Rg6TGys1)X5lwqNjngyQmYXr3AbyTplKdWPQROec69YZc5rScCrdtewd9ofibU6IU(ubZc5OZKgnYXr3AbyTplKJE9BPSQ2TynCrV(jpThnMBMr4mmJEp8iSLlvHoNYp6DuGArNNJ3L1cWAFwiF21Ne23vWBsoF1s(cBqW5cPCTZZc5rqA0rHcaMc5RnSzfGo6eC)BsoF1s(cBqW5cPCTZZc5rqcoy9PcMfY1uBbqDfLqaPrhfkaykKV2W6MjVj58vl(d(ka7QYnb9dTZZc5Xa0rNG7xFQGzHCn1wauxrjeq0NkywixZAbyTplKdWPQROesabea6EtbbVOhSuSj58vl5lSbbNlKY1oplKhLcqKIgDuOaGPq(A1ASk15RueMumlPiaPqhDKIGLI(LInjNVAjFHni4CHuU25zH8OuaIueSueSuOpvWSqUMAlaQROeIuaIu0OJcfamfYxRwJvPoFLIWKIUjfMSuSj58vl(d(ka7QYnb9dniW5zH8OueGuOJosrWsr)sH(ubZc5AQTaOUIsisbisH(ubZc5AwlaR9zHCaovDfLqKIaKIaKIaq3ihh9atfmlKJE1qVfetQ(poFXc6mPXatLroo6wlaR9zHC07LNfYJyf4IgDdRHENcKaxDrVLecq2wiLdqG2fDM0Oroo6oCuvk6JDjzLZifLj0RFlLv1UfRHl61p5P9OXCZmcNHz07HhHTCPk05u(rVJcul68C8UmTdhvLI(yxsw5msrzY0OBKJJE1KqKIoTfs5sHjbTl6vd9wqmP6)48flOZKgdmvg54O7WrvPOp2LKvoJuuMqVxEwipIvGlAmlSg6DkqcC1f9wsiazBHuoabAx0zsJg54O7WrvPOp2LKvoJu0Iw0RFlLv1UfRHl61p5P9OXCZmcNHz07HhHTCPk05u(rVJcul68C8UmTdhvLI(yxsw5msrlAnn6g54OxnjePOtBHuUuysq7IE1qVfetQ(poFXc6mPXatLroo6oCuvk6JDjzLZifTOf9E5zH8iwbUOHPI1qVtbsGRUO3scbiBlKYbiq7IotA0ihhDhoQkf9XUKSYzKc7(KSHqV(Tuwv7wSgUOx)KN2JgZnZiCgMrVhEe2YLQqNt5h9okqTOZZX7Y0oCuvk6JDjzLZif29jzdzA09MccEr3UpjBOh1uuqzVuOJosrJsjrALCn9jhAdPXcwk0rhPOrPKiTsUMnugPvoojQXcgDJCC0RMeIu0PTqkxkmjODrVAO3cIjv)hNVybDM0yGPYihhDhoQkf9XUKSYzKc7(KSHqVxEwipIvGlAmBWAO3PajWvx0Jp3qatk6ailu9hDM0Oroo6Ox)wkRQDlwdx0RFYt7rJ5MzeodZO3dpcB5svOZP8JU3uqWl6NFfO6QTWXbwkWi7EPWeKI5sbisr)sH(ubZc5AwlaR9zHCaovDfLqq3ihhDt55gskmXu0Hu0Pq1F0Rg6TGys1)X5lwqNjngyQmYXrh9E5zH8iwbUOr4yn07uGe4Ql6wWkiFrNjnAKJJo61VLYQA3I1Wf96N80E0yUzgHZWm69WJWwUuf6Ck)O7nfe8I(NTSqWGFuBdPYUhAbwfSfKvxGv9mALcqKIc70Kw85gcysrhazHQ)ASGLcqKIc70Kw85gcysrhazHQ)AQpsi3kfH1LuywJXSq3ihhDhScYx0Rg6TGys1)X5lwqNjngyQmYXrh9E5zH8iwbUOr3fwd9ofibU6IEgvNNei)akwBi0zsJg54OJE9BPSQ2TynCrV(jpThnMBMr4mmJEp8iSLlvHoNYp6EtbbVOxyNM0Ip3qatk6ailu9xJfSuaIuuyNM0Ip3qatk6ailu9xt9rc5wPiSUKcZAmMf6g54O3jQopjq(LI6S2qOxn0BbXKQ)JZxSGotAmWuzKJJo69YZc5rScCrdgMXAO3PajWvx0Tey7ajpceHTJotA0ihhD0RFlLv1UfRHl61p5P9OXCZmcNHz07HhHTCPk05u(r3Bki4f9(Lc9PcMfY1Swaw7Zc5sbisrHDAsZsGTdK8iqe2UM6JeYTsrysXMkq)QTWXbwkqeEPaePOWonPzjW2bsEeicBxt9rc5wPimPiyPGHuyYsrJokuaWuiFTAnwL68vkcqkmXLcgAHlfGif9lff2Pjnlb2oqYJary7AWbyfv)Jsbisr)srHDAsJqZ4Jary7ASGr3ihhDNaBxk6WJsHPaBh9QHEliMu9FC(If0zsJbMkJCC0rVxEwipIvGlAWGbwd9ofibU6IULaBhi5rGiSD0zsJg54OJE9BPSQ2TynCrV(jpThnMBMr4mmJEp8iSLlvHoNYp6EtbbVOxyNM0i0m(iqe2UglyPaePOrhfkaykKVwTgRsD(kfMqxsrdmWi7Eal4ZJsbisrWsr)srHDAsZsGTdK8iqe2UgCawr1)OuOJosrHDAsZsGTdK8iqe2UM6JeYTsrysr3KIaq3ihhDNaBxk6WJsHPaBh9QHEliMu9FC(If0zsJbMkJCC0rVxEwipIvGlAWyowd9ofibU6IULaBhi5rGiSD0zsJg54OJE9BPSQ2TynCrV(jpThnMBMr4mmJEp8iSLlvHoNYp6EtbbVOxyNM0Sey7ajpceHTRbhGvu9pkfGiff2Pjnlb2oqYJary7AQpsi3kfH1LumxkarkA0rHcaMc5RvRXQuNVsHj0Lumxkark6xkkSttAeAgFeicBxJfm6g54O7ey7srhEukmfy7Oxn0BbXKQ)JZxSGotAmWuzKJJo69YZc5rScCrdgMiSg6DkqcC1fDfLqa2qhOq53IotA0ihhD0RFlLv1UfRHl61p5P9OXCZmcNHz07HhHTCPk05u(r3Bki4f9(Lc9PcMfY1Swaw7Zc5sbisrWsXMkq)QTWXbwkqeEPWeKI5MLcD0rkkSttAkkHaSHoqHYVvt9rc5wPimPytfOF1w44alficVueGuaIueSuuyNM0uucbydDGcLFRM6JeYTsryDjfMiPqhDKc9PcMfY1uBbqDfLqKIaq3ihh96ucrkQf6srfu(TOxn0BbXKQ)JZxSGotAmWuzKJJo69YZc5rScCrdgDdRHENcKaxDrpiiHa5GcybR(rNjnAKJJo61VLYQA3I1Wf96N80E0yUzgHZWm69WJWwUuf6Ck)O7nfe8I(5xbQUAlCCGLcmYUxkmbPywsHo6ifNFfO6Q1yvQZxPimPGXSq3ihh9UBiHa5Gkfoy1p6vd9wqmP6)48flOZKgdmvg54OJEV8SqEeRax0GXSWAO3PajWvx0BjHaKTfs5aeODrNjnAKJJUdhvLI(yxsw5msrHfsIOx)wkRQDlwdx0RFYt7rJ5MzeodZO3dpcB5svOZP8JEhfOw0554DzAhoQkf9XUKSYzKIclKenn6g54OxnjePOtBHuUuysq7IE1qVfetQ(poFXc6mPXatLroo6oCuvk6JDjzLZiffwijIEV8SqEeRax0GHPI1qVtbsGRUO3scbiBlKYbiq7IotA0ihhDhoQkf9XUKSYzKIjihAdHE9BPSQ2TynCrV(jpThnMBMr4mmJEp8iSLlvHoNYp6DuGArNNJ3LPD4OQu0h7sYkNrkMGCOnKPr3Bki4f9(Lc9PcMfY1Swaw7Zc5OBKJJE1KqKIoTfs5sHjbTl6vd9wqmP6)48flOZKgdmvg54O7WrvPOp2LKvoJumb5qBi07LNfYJyf4IgmMnyn07uGe4Ql6Gszb9OZKgnYXrh963szvTBXA4IE9tEApAm3mJWzyg9E4rylxQcDoLF09MccErFtY5RweQwDbwfSfKv78SqEukarkA0rHcaMc5Rvl(jydUsHj0LuWaDJCC07oOSGE0Rg6TGys1)X5lwqNjngyQmYXrh9E5zH8iwbU4IlIa]] )

    storeDefault( [[SimC Outlaw: bf]], 'actionLists', 20261206.2, [[dutfdaGFjoiI0cjKhIqnreqxKKyJKOojjYnvP2PQ8tPISuc1trnve1wjjTlLYGLYVPYWLQwgLSoPIAVI)sPoecshwXIvYJvvtMInjvAZi1YHmAeXPj13riEnjvZgQBRIDlPHPsoMs1XrG6ziqEosMorxNQ2ojmoPcBJKY5jy9iaZdbX9qiTpeuxgC2d5WIbmmuqEwxwQTBDP2MvyceOhpwgrH5E4RhSMagP2vZZsTRWV5aHz9H4sRtEjEisNlTfDys)sTRsfY5ThYHjDPXAPq4fEmGnn2JqcHVDM3CGWHfduop6duHCKHfdyyOG8SU27y)kSsvJ(pshkC1vHW8hP7LHNVuRaSHkC0avPriLMvP1T0wEA6TfEmGnn2JqcB((WV5aHfHhduAkJ9iKqyIjb(QF7uahOkZk8TZO6GEZbchwL6SWGjIImpRqomPlnwlfcVWJbSPXEesi8TZ8MdeoSyGY5rFGkKJmSyaddfKN11Eh7xHvQA0)r6qHRUkeM)iDVmmqWEDFpy2OirRyqOPAtjCoGejuADlTVZHnoIu3w4Xa20ypcjS57lTUL2YttVTWJbSPXEesyZ3xADlT5l1kaBOchnqvAeMOLMv43CGWIWJbknLXEesimXKaF1VDkGduLzf(2zuDqV5aHdRsDwyWerrMhbfYHjDPXAPq4fEmGnn2JqcHVDM3CGWHfduop6duHCKHfdyyOG8SU27y)kSsvJ(pshkC1vHW8hP7LHNVuRaSHkC0avPryIwAwLw3sJqlTLNMEBHhdytJ9iKWMVp8Boqyr4XaLMYypcjeMysGV63ofWbQYScF7mQoO3CGWHvPolmyIOiJmYea]] )

    storeDefault( [[SimC Outlaw: build]], 'actionLists', 20261206.2, [[dWJ4daGFKoiPQwiPspKuXeHQsxujYhHQkNujyxG6Zuk3JuQUjr1ojPFskPgkPegnuzPIspLQPsjnBH2QsO1bvP(nIVlkgUOABkPAzkvlNI9Q6VKyWeoSIflYJbzYsSjkHndLrPK0Pus50aVsjXRjf3cQkUnr2TGHruoMs54Ks5zKsYZHmDPUUK2oLOXbvX4HQKZtPA9Ks08GQQMpPk7tjQlJ6VDR3ZYrEq8v3LTV(2US1H3VJVm2uJ919UNZqGjc0YPbKWv3xx2D1rIV7ajDOcTU2XjdEtfPkiwURpudib0TE1TB9U(jqe02VBdhb1r7kO2a0W3LtkQJeF)EwgrQgigDRVVNLJ8G4RUlBdpBYUVqOaGMMyUhib(Udza59DiIuIOKtaHgbxymaeOPIL1ovSrfRqfPkggCYqMccuyemqPMtfwqfggZWiCtkY3vhj(o(HJG6ODQWBdqdFxhCmKg5elzjo0pDxoPS4yuhj((9LctkYLR77RUFR31pbIG2(9CaQjrfeosFxoPOos897zzePAGy0T((EwoYdIV6USn8Sj7(cHcaAAI5EGe47oKbK33HisjIsobeAeCHXaqGMkww7uXgvScvKQyyWjdzkiqHrWaLAovScv0tKdnS2QainkfZKbgOWHjf5cvybvKQyyWK8CIPRbqBhUMtfwqfRsfCGn2Sd3ajwPjksdErfltf7ub(qf9e5qdRTkasJsXmzGbkCysrUqf6PhvSkvKQyyW2mmhqAabKsMPztKyZgxuYyaOgQIHHGR5uHfuXQurQIHbNI1qHnPkcbxZPc90JksvmmyBgMdinGasjZ0SjsSzJlkzmaudvXWqWgwAabevG)uXovSgvSgvS2D1rIVRfautIuHJJ031bhdProXswId9t3Ltklog1rIVFFPWKIC56((QA1TEx)eicA73rtInkO4GWDxoPOos897zzePAGy0T((EwoYdIV6USn8Sj7(cHcaAAI5EGe47oKbK33TCmGjfzyesPI4jf57QJeF3NeBOcpoiC31bhdProXswId9t3Ltklog1rIVFFPWKIC56((97F]] )

    storeDefault( [[SimC Outlaw: cds]], 'actionLists', 20261206.2, [[dqubjaqiPQ0MGszusvLtbLWQOqvDlQsXUurdtroMkSmQINrvImnOeDnPQQTrHY3OkrnoujNJQKyDuLunpOK6EsvX(Gs1bHKwOIYdHetekjxKcAJuLkNKczLuOsZKQe6Muv7eIFsvknuQsklfv8uIPcvTvkWEf)LIgmLoSKfRspwjtMuxgSzO4ZsfJgsDAswnvj41svMTc3wP2ns)gXWHkhNcvz5O8CPmDvDDu12vu9DkuX4PkvDEPsRNQK08rLA)u5Ce8r4adOAqq8m5XyhEMm2PNiyfGP4hFMfrWblvnuE16veAq8ySPii1gIiQnkoR3Y)JY441D2LUfb11Ri0wWhKJGpcQx1q9DJGJ8kcnIprJuBiseoqJWZwql4ZhHdmGQbbXZ0bxhtrmIQvR6jSiucfIilMc3h5YJbZ5Dqi6bF7p5X5SCZTZ(fRd8NVAdMpXuRaNfR7JZASjNLBUD2lpgmNLMb0AOOGjJVH(KhxeKAdr8AKxrOrqbnS65tMdBG(5gXNOnOyi1gIeXqADhGoZYhepbFeuVQH67g5oieTjgEw3i(ensTHir4ancpBbTGpFeoWaQgeepthCDmfXiQwTQNWIqjuicsTHiZgeI2z9oEw3iOGgw98jZHnq)CJ4t0gumKAdrIyiTUdqNz5dIxk4JG6vnuF3ixG1awpfTteFIgP2qKiCGgHNTGwWNpchyavdcINPdUoMIyevRw1tyrOekebP2qKzaRbSEkANiOGgw98jZHnq)CJ4t0gumKAdrIyiTUdqNz5dcwg8rq9QgQVBKITkky(egdOFeFIgP2qKiCGgHNTGwWNpchyavdcINPdUoMIyevRw1tyrOekerwmfUpcqbwNUNAaJAPENf7olwofbP2qeuzRIcolEcJb0pckOHvpFYCyd0p3i(eTbfdP2qKigsR7a0zw(G0)GpcQx1q9DJmuDq)ntVaVUZgOFeFIgP2qKiCGgHNTGwWNpchyavdcINPdUoMIyevRw1tyrOekebP2qeVOQd6V5SgxEDNnq)iOGgw98jZHnq)CJ4t0gumKAdrIyiTUdqNz5dIXc(iOEvd13nYQOuc9wJH5TySQdeXNOrQnejchOr4zlOf85JWbgq1GG4z6GRJPigr1Qv9ewekHcrKftH7JuRxnhmbkSvqZzXEFC2Jii1gIGsrPe6TgdNDwXyvhickOHvpFYCyd0p3i(eTbfdP2qKigsR7a0zw(G4Ld(iOEvd13nsPzaTgkkyY4BOJ4t0i1gIeHd0i8Sf0c(8r4adOAqq8mDW1XueJOA1QEclcLqHiYIPW9r6RZE5XG5S0mGwdffmz8n0N84CwS5SafyD6EQbmQL6DwS7StrqQnebvndO1qrbNLdFdDeuqdRE(K5WgOFUr8jAdkgsTHirmKw3bOZS8bHRGpcQx1q9DJSlwpqBIHWm1q9OJ4t0i1gIeHd0i8Sf0c(8r4adOAqq8mDW1XueJOA1QEclcLqHiYIPW9r(I1b(ZxTbZNyQvGZI1o7ISVetCef9BNAaJAPENLBUD2(5S9ZzV8yWC(mEW8cftr7CYGDPOnNf7o7r)DwVXzV8yWCwAgqRHIcMm(g6tLjpoN147S93zXcNfBoBFD22d14rd6tgPdp4SyZzxK9LyIJOOF7udyul17SyVpo7cN5U8EZgoGQDwVXzpCwSicsTHi(fRhODwVJWCwScQhDeuqdRE(K5WgOFUr8jAdkgsTHirmKw3bOZS8bXRe8rq9QgQVBKgoMI(r8jAKAdrIWbAeE2cAbF(iCGbuniiEMo46ykIruTAvpHfHsOqezXu4(i91z)Aa0)ud1J2edJSnRlzoCc06oaTZInNfmE8kC4a95JMvEVQz(m1QxRR5ZGs3CwS5S91zNxmvDhWzRzY3G6oGii1gIi4yk6hbf0WQNpzoSb6NBeFI2GIHuBisedP1Da6mlFqoMc(iOEvd13nYIN1atcgZhnyQzqPVJsdTi(ensTHir4ancpBbTGpFeoWaQgeepthCDmfXiQwTQNWIqjuiISykCFKfzFjM4ik63o1ag1s9ol27JZILol2C2(5SxEmyoFgpyEHIPODo5X5SCZTZE5XG5S0mGwdffmz8n0N84CwU52zF1gmFIPwbolw7SEMCwSicsTHiOWZAGZ6TyCw8ObNfRyqPVJsdTiOGgw98jZHnq)CJ4t0gumKAdrIyiTUdqNz5ZNpb]] )

    storeDefault( [[SimC Outlaw: finish]], 'actionLists', 20261206.2, [[dCZDcaGFv1brPAHcPhIQYerj6IOKoPa5MOs7es)evvTlkzPOINsAQQWWGOTkinCuLLPIwofRJQuMUOVluBdLYEL(lugmqhg0Ij0JrXKbCzLntP(mv1Oj40e9kbuVwiMTQCBvA3i9BehdchNQu9mbKNtLRjaUouTDb14qjmEQsCEQI1JQkZtaA(cuhsqSjQs6IOhv5S3GUv0tKNSH4ejBwNvz5SH4VSrRQ8gJe(K8dMscTONSHSkk8UQQ8Y3hK)45dg7TpOTKkDcvzNjLeQRhffrpQYUO8jtpvfxgVrXsHHnpZvLlbafEx1QCMJGByMRhnRYzVbDRONirWceiRgefqYatIPkLqxvLXi5LvN3XL84nalFZg1frsDyXWCMhX3FayXgPlzWTTDFqV(bd5dkIBBB5B2OUisQdlgMZ8i((dal2iDjdUTTZcNxvu4DvJUmEJ(bpe2hKvpZvLpHXeHlj8UJMvSkxcqOqdk8UQvzLcfFdOrBw0ZEuLDr5tMEQAWPyPGHG7luLlbafEx1QCMJGByMRhnRYzVbDRONirWceiRgefqYatIPkLqxvLXi5Lvd5dMW3OPfWGPaMTHCXGIKWZAuO4BaFWGd(do6m(ESs5Dyjb7c9YhmGFqgc5bqIPwadMcy2gYfdkscplZUqj19bd8hmqwbOkk8UQCWPFWdbdb3xOkFcJjcxs4DhnRyvUeGqHgu4DvRYkfk(gqJ2SzZw]] )

    storeDefault( [[SimC Outlaw: stealth]], 'actionLists', 20261206.2, [[d0twfaGFHoiIyHuL8qQsnrPO0fvbTlv6YOoPku3JQORlvJMe3KOANK0pvq06OkKtR0sLs9urtvk8DejBLiAwufQztQFd8CclNkldHgUcTxO)cYGfCyjlMIhdQjtPnPaBMQAuufCkePwLkIvRG0RvrDlfuUTI2nsddbhdrDCPOYZuqyAsrvtxvBtkY2jkJtf4vQiDEI06LIIplLmFfuTpvihIimsgBGzBwZLGrvIei2ezIeA6seZML9RU(rVWmhz4T0BZu)cOOkXMiGPAnzmZD6DmmK9xxKYJIbXZL(vWKe4Fbub2avjJnWKeZQ3xkMYk3wgnJPCGvTMmM100fkqWaQD)fqXSnlaDhmlWg4JzBwZLGrvIeiFazcyEm1UW1dCysbugtsCTeysRj7znnDHcemGA3FbupwwP7SNWGPbancw6lUw2FH3)ipjEkXt(sZ0)2sbiETuiX72Z8DHyAz0S9epqEyw2099VTuaIxlfs8U9mFxO(iPp1099VghOSI1YI7c1hhWu21s6rnryGeMUV)DOaTwkKd0ID3(4ajmDF)RYATmfYOllF7JyMWUD8XegmnaOrWsFX1Y(l8(XWrEgdeJHtJbIXWjXWxAM(3wkaXRLcjE3EMVletlJMTXWjXGhIbYXWWIblB6((3wkaXRLcjE3EMVluFmgiDmCAmy6((xJduwXAzXDH6JXWGyGPSRL0lC35y6hdhfdnriggedsedMUV)DOaTwkKd0ID3(ymmigKigmDF)RYATmfYOllF7JyQwtgtjl3wgnJP3km8z5az8KPpAWuoWkz5uRjJznnDHcemGA3FbumpKwgnBrVWhvjInWKeZQ3xkM100fkykhyvRjJjMTzbO7Gzb2aFmBZAUemQsKa5ditaZJP2fUEGdtkGYyMWUD8Xuw52YO5BnnDHcemGA3FbumvRjJjjttxOGP3km8z5az8KPpAWuoWkz5uRjJjMhslJMTOx4JQdb2atsmREFPykRORqbt5aRAnzmXSnlaDhmlWg4JzBwZLGrvIeiFazcyEm1UW1dCysbugZe2TJpMEigKvUTmA(wttxOabdO29xangg(WJbU5674iBVZI(Agc4d9km0Sep7GkHOeILgddIbjIbzLBlJMVU3a5yhqRJHbXGeXGSYTLrZxHaQl4YO5yG0XWGyyw0xZq2UR(fqJbpJbcyQwtgtjl6kuW0Bfg(SCGmEY0hnykhyLSCQ1KXeZdPLrZw0l8r1MhBGjjMvVVumfkLfqQjRTykhyvRjJjMTzbO7Gzb2aFmBZAUemQsKa5ditaZJP2fUEGdtkGYyMWUD8Xuw52YO5BnnDHcemGA3FbumvRjJzQuwaPMS2IP3km8z5az8KPpAWuoWkz5uRjJjMhslJMTOx4Jp(ic]] )


end

