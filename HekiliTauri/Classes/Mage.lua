-- Mage.lua
-- HekiliTauri 0.3.0: Magier (Arkan, Feuer, Frost) für Legion 7.3.5.
-- Neu im Fork (fehlte im Original komplett). Werte aus der SimC-Spelldatenbank (legion-dev) und sc_mage.cpp.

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
local addMetaFunction = ns.addMetaFunction
local addTalent = ns.addTalent
local addTrait = ns.addTrait
local addResource = ns.addResource

local setArtifact = ns.setArtifact
local setClass = ns.setClass
local setPotion = ns.setPotion
local setRole = ns.setRole

local RegisterEvent = ns.RegisterEvent

local storeDefault = ns.storeDefault

local G = _G
local ipairs, pairs, min, max, floor = ipairs, pairs, math.min, math.max, math.floor


if ( select( 2, UnitClass( 'player' ) ) == 'MAGE' ) then

    ns.initializeClassModule = function ()

        setClass( "MAGE" )
        setPotion( "prolonged_power" )
        setRole( "attack" )

        addResource( "mana", SPELL_POWER_MANA )
        addResource( "arcane_charges", SPELL_POWER_ARCANE_CHARGES, true )

        -- Talente (alle drei Specs)
        addTalent( "arcane_familiar", 205022 )
        addTalent( "amplification", 236628 )
        addTalent( "words_of_power", 205035 )
        addTalent( "pyromaniac", 205020 )
        addTalent( "conflagration", 205023 )
        addTalent( "firestarter", 205026 )
        addTalent( "ray_of_frost", 205021 )
        addTalent( "lonely_winter", 205024 )
        addTalent( "bone_chilling", 205027 )
        addTalent( "shimmer", 212653 )
        addTalent( "slipstream", 236457 )
        addTalent( "blast_wave", 157981 )
        addTalent( "ice_floes", 108839 )
        addTalent( "mana_shield", 235463 )
        addTalent( "blazing_soul", 235365 )
        addTalent( "glacial_insulation", 235297 )
        addTalent( "mirror_image", 55342 )
        addTalent( "rune_of_power", 116011 )
        addTalent( "incanters_flow", 1463 )
        addTalent( "supernova", 157980 )
        addTalent( "charged_up", 205032 )
        addTalent( "resonance", 205028 )
        addTalent( "alexstraszas_fury", 235870 )
        addTalent( "flame_on", 205029 )
        addTalent( "controlled_burn", 205033 )
        addTalent( "ice_nova", 157997 )
        addTalent( "frozen_touch", 205030 )
        addTalent( "splitting_ice", 56377 )
        addTalent( "chrono_shift", 235711 )
        addTalent( "frenetic_speed", 236058 )
        addTalent( "frigid_winds", 235224 )
        addTalent( "ring_of_frost", 113724 )
        addTalent( "ice_ward", 205036 )
        addTalent( "nether_tempest", 114923 )
        addTalent( "living_bomb", 44457 )
        addTalent( "frost_bomb", 112948 )
        addTalent( "unstable_magic", 157976 )
        addTalent( "erosion", 205039 )
        addTalent( "flame_patch", 205037 )
        addTalent( "arctic_gale", 205038 )
        addTalent( "overpowered", 155147 )
        addTalent( "temporal_flux", 234302 )
        addTalent( "arcane_orb", 153626 )
        addTalent( "kindling", 155148 )
        addTalent( "cinderstorm", 198929 )
        addTalent( "meteor", 153561 )
        addTalent( "thermal_void", 155149 )
        addTalent( "glacial_spike", 199786 )
        addTalent( "comet_storm", 153595 )

        -- Artefakte
        addGearSet( "aluneth", 127857 )
        setArtifact( "aluneth" )
        addGearSet( "felomelorn", 128820 )
        setArtifact( "felomelorn" )
        addGearSet( "ebonchill", 128862 )
        setArtifact( "ebonchill" )
        addTrait( "mark_of_aluneth", 224968 )
        addTrait( "phoenixs_flames", 194466 )
        addTrait( "phoenix_reborn", 215773 )
        addTrait( "ebonbolt", 214634 )

        -- Legendaries und Setboni
        addGearSet( "koralons_burning_touch", 132454 )
        addGearSet( "darcklis_dragonfire_diadem", 132863 )
        addGearSet( "shard_of_the_exodar", 132410 )
        addGearSet( "zannesu_journey", 133970 )
        addGearSet( "marquee_bindings_of_the_sun_king", 132406 )
        addGearSet( "rhonins_assaulting_armwraps", 132413 )
        addGearSet( "mystic_kilt_of_the_rune_master", 132451 )
        addGearSet( "mantle_of_the_first_kirin_tor", 151808 )
        addGearSet( "lady_vashjs_grasp", 132411 )
        addGearSet( "belovirs_final_stand", 133977 )
        addGearSet( "tier21", 152136, 152137, 152138, 152139, 152140, 152141 )
        addGearSet( "tier20", 147145, 147146, 147147, 147148, 147149, 147150 )
        addGearSet( "tier19", 138309, 138312, 138315, 138318, 138321, 138365 )

        -- Auren
        addAura( "arcane_charge", 36032, "duration", 3600, "max_stack", 4 )
        addAura( "arcane_missiles", 79683, "duration", 20, "max_stack", 3 )
        addAura( "arcane_power", 12042, "duration", 10 )
        addAura( "presence_of_mind", 205025, "duration", 3600, "max_stack", 2 )
        addAura( "evocation", 12051, "duration", 6 )
        addAura( "mark_of_aluneth", 211056, "duration", 6 )
        addAura( "nether_tempest", 114923, "duration", 12, "tick_time", 1 )
        addAura( "charged_up", 205032, "duration", 10 )
        addAura( "arcane_familiar", 210126, "duration", 3600 )
        addAura( "rune_of_power", 116014, "duration", 10 )
        addAura( "incanters_flow", 116267, "duration", 25, "max_stack", 5 )
        addAura( "mirror_image", 55342, "duration", 40 )
        addAura( "ice_floes", 108839, "duration", 15 )
        addAura( "rhonins_assaulting_armwraps", 208081, "duration", 6 )
        addAura( "expanding_mind", 253262, "duration", 8 )
        addAura( "hot_streak", 48108, "duration", 15 )
        addAura( "heating_up", 48107, "duration", 10 )
        addAura( "combustion", 190319, "duration", 10 )
        addAura( "kaelthas_ultimate_ability", 209455, "duration", 15 )
        addAura( "erupting_infernal_core", 248147, "duration", 30 )
        addAura( "living_bomb", 217694, "duration", 4 )
        addAura( "fingers_of_frost", 44544, "duration", 15, "max_stack", 3 )
        addAura( "brain_freeze", 190446, "duration", 15 )
        addAura( "icicles", 205473, "duration", 61, "max_stack", 5 )
        addAura( "winters_chill", 228358, "duration", 1 )
        addAura( "frost_bomb", 112948, "duration", 12 )
        addAura( "icy_veins", 12472, "duration", 20 )
        addAura( "frozen_mass", 242253, "duration", 10 )
        addAura( "zannesu_journey", 226852, "duration", 30, "max_stack", 5 )
        addAura( "ray_of_frost", 205021, "duration", 10 )

        -- ---------------------------------------------------------------- gemeinsame Helfer
        local function i( b ) return b and 1 or 0 end

        -- Arkane Aufladungen: Kosten von Arkanschlag +125 % je Ladung (Spelldaten 36032 Effekt 5)
        local function arcane_blast_cost()
            local base = 0.03 * state.mana.max
            if G.GetSpellPowerCost then
                local c = G.GetSpellPowerCost( 30451 )
                if type( c ) == "table" and type( c[1] ) == "table" and type( c[1].cost ) == "number" and c[1].cost > 0 then
                    local live_charges = tonumber( G.UnitPower( "player", SPELL_POWER_ARCANE_CHARGES ) ) or 0
                    base = c[1].cost / ( 1 + 1.25 * live_charges )
                end
            end
            local cost = base * ( 1 + 1.25 * state.arcane_charges.current )
            if state.buff.arcane_power.up then cost = cost * 0.7 end -- Arkane Macht: −30 % Kosten (12042 Effekt 2)
            return cost
        end

        local function gain_charge( n )
            state.gain( n or 1, "arcane_charges" )
        end

        -- Feuer: garantierter Krit (Feuerschlag, Phönixflammen, alles unter Verbrennung) -> Aufheizen -> Kampfeslust
        local function fire_crit( guaranteed )
            if not ( guaranteed or state.buff.combustion.up ) then return end
            if state.buff.heating_up.up then
                state.removeBuff( "heating_up" )
                state.applyBuff( "hot_streak" )
            elseif not state.buff.hot_streak.up then
                state.applyBuff( "heating_up" )
            end
        end

        -- SimC firestarter.active / firestarter.remains (Ziel > 90 % Leben)
        state.firestarter = setmetatable( {}, {
            __index = function( t, k )
                if k == "active" then
                    return state.talent.firestarter.enabled and state.target.health.pct > 90
                elseif k == "remains" then
                    -- ohne Lebensverlust-Prognose: aktiv = 3600, sonst 0
                    return ( state.talent.firestarter.enabled and state.target.health.pct > 90 ) and 3600 or 0
                end
            end
        } )

        -- Arkan: Brennphase wie in SimC (start_burn_phase/stop_burn_phase), aus dem Spiel abgeleitet:
        -- beginnt mit Arkane Macht, endet mit Hervorrufung. Die durchschnittliche Brennlänge wird gemittelt.
        local burn_start, burn_total, burn_count = 0, 0, 0

        RegisterEvent( "COMBAT_LOG_EVENT_UNFILTERED", function( event, _, subtype, _, sourceGUID, _, _, _, destGUID, _, _, _, spellID )
            if sourceGUID ~= state.GUID then return end
            if subtype == "SPELL_CAST_SUCCESS" then
                if ( spellID == 12042 or spellID == 116011 or spellID == 224968 ) and burn_start == 0 then
                    -- SimC betritt die Brennphase (start_burn_phase) vor Rune der Macht/Aluneths Mal/Arkane Macht:
                    -- Rune und Mal zählen nur, wenn Arkane Macht praktisch bereit ist.
                    local ok = spellID == 12042
                    if not ok then
                        local start, dur = G.GetSpellCooldown( 12042 )
                        ok = ( not start or start == 0 or ( start + dur - G.GetTime() ) <= 1.5 )
                    end
                    if ok then burn_start = G.GetTime() end
                elseif spellID == 12051 and burn_start > 0 then
                    burn_total = burn_total + ( G.GetTime() - burn_start )
                    burn_count = burn_count + 1
                    burn_start = 0
                end
            end
        end )

        RegisterEvent( "PLAYER_REGEN_ENABLED", function () burn_start = 0 end )

        state.mage_burn = { start = 0 }

        addMetaFunction( "state", "burn_phase", function () return state.mage_burn.start > 0 end )
        addMetaFunction( "state", "burn_phase_duration", function ()
            if state.mage_burn.start == 0 then return 0 end
            return state.query_time - state.mage_burn.start
        end )
        addMetaFunction( "state", "average_burn_length", function ()
            if burn_count == 0 then return 0 end
            return burn_total / burn_count
        end )

        -- SimC variables-Liste: time_until_burn (op=set + mehrere op=max + op=reset)
        addMetaFunction( "state", "arcane_time_until_burn", function ()
            local avg = state.average_burn_length
            local t = state.cooldown.arcane_power.remains
            t = max( t, state.cooldown.evocation.remains - avg )
            if state.set_bonus.tier20_2pc > 0 then t = max( t, state.cooldown.presence_of_mind.remains ) end
            if state.talent.rune_of_power.enabled then
                local rop = state.cooldown.rune_of_power
                t = max( t, ( rop.charges or 0 ) >= 1 and 0 or ( rop.recharge_time or rop.remains or 0 ) )
            end
            if state.talent.charged_up.enabled and state.set_bonus.tier21_2pc > 0 then t = max( t, state.cooldown.charged_up.remains ) end
            if state.target.time_to_die < avg then t = 0 end
            return t
        end )

        addHook( "reset_precast", function ()
            state.mage_burn.start = burn_start
        end )


        -- ---------------------------------------------------------------- gemeinsame Fähigkeiten
        addAbility( "rune_of_power", {
            id = 116011,
            spend = 0,
            cast = 1.5,
            gcdType = "spell",
            talent = "rune_of_power",
            cooldown = 40,
            charges = 2,
            recharge = 40,
        } )
        modifyAbility( "rune_of_power", "cast", function( x ) return x * haste end )
        addHandler( "rune_of_power", function ()
            applyBuff( "rune_of_power" )
            -- Arkan: Rune der Macht vor Arkaner Macht eröffnet die Brennphase (wie SimC start_burn_phase)
            if spec.arcane and mage_burn.start == 0 and cooldown.arcane_power.remains <= 1.5 then mage_burn.start = query_time end
        end )

        addAbility( "mirror_image", {
            id = 55342,
            spend = 0.02,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            talent = "mirror_image",
            cooldown = 120,
            toggle = "cooldowns",
        } )
        addHandler( "mirror_image", function () applyBuff( "mirror_image" ) end )

        addAbility( "counterspell", {
            id = 2139,
            spend = 0.02,
            spend_type = "mana",
            cast = 0,
            gcdType = "off",
            cooldown = 24,
            toggle = "interrupts",
        } )

        addAbility( "time_warp", {
            id = 80353,
            spend = 0.04,
            spend_type = "mana",
            cast = 0,
            gcdType = "off",
            cooldown = 300,
            toggle = "cooldowns",
        } )
        addHandler( "time_warp", function () applyBuff( "bloodlust", 40 ) end )

        addAbility( "ice_floes", {
            id = 108839,
            spend = 0,
            cast = 0,
            gcdType = "off",
            talent = "ice_floes",
            cooldown = 20,
            charges = 3,
            recharge = 20,
        } )
        addHandler( "ice_floes", function () applyBuff( "ice_floes" ) end )

        addAbility( "blink", {
            id = 1953,
            spend = 0.02,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 15,
        } )


        -- ---------------------------------------------------------------- Arkan
        addAbility( "arcane_blast", {
            id = 30451,
            spend = 0.03,
            spend_type = "mana",
            cast = 2.25,
            gcdType = "spell",
            cooldown = 0,
        } )
        modifyAbility( "arcane_blast", "spend", function( x ) return arcane_blast_cost() end )
        modifyAbility( "arcane_blast", "cast", function( x )
            if buff.presence_of_mind.up then return 0 end
            return x * haste
        end )
        addHandler( "arcane_blast", function ()
            removeStack( "presence_of_mind" )
            gain_charge( 1 )
            removeBuff( "rhonins_assaulting_armwraps" )
        end )

        addAbility( "arcane_missiles", {
            id = 5143,
            spend = 0,
            cast = 2,
            gcdType = "spell",
            cooldown = 0,
            channeled = true,
            usable = function () return buff.arcane_missiles.up end,
        } )
        modifyAbility( "arcane_missiles", "cast", function( x ) return x * haste end )
        addHandler( "arcane_missiles", function ()
            removeStack( "arcane_missiles" )
            gain_charge( 1 )
        end )

        addAbility( "arcane_barrage", {
            id = 44425,
            spend = 0.005,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 4.5,
        } )
        modifyAbility( "arcane_barrage", "cooldown", function( x ) return x * haste end )
        addHandler( "arcane_barrage", function ()
            spend( arcane_charges.current, "arcane_charges" )
        end )

        addAbility( "arcane_explosion", {
            id = 1449,
            spend = 0.02,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
        } )
        addHandler( "arcane_explosion", function () gain_charge( 1 ) end )

        addAbility( "arcane_orb", {
            id = 153626,
            spend = 0.01,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            talent = "arcane_orb",
            cooldown = 20,
        } )
        addHandler( "arcane_orb", function ()
            -- 1 Ladung beim Wirken + 1 je getroffenem Ziel
            gain_charge( 1 + active_enemies )
        end )

        addAbility( "arcane_power", {
            id = 12042,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 90,
            toggle = "cooldowns",
        } )
        addHandler( "arcane_power", function ()
            applyBuff( "arcane_power" )
            if mage_burn.start == 0 then mage_burn.start = query_time end
        end )

        addAbility( "presence_of_mind", {
            id = 205025,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 60,
        } )
        addHandler( "presence_of_mind", function () applyBuff( "presence_of_mind", 3600, 2 ) end )

        addAbility( "evocation", {
            id = 12051,
            spend = 0,
            cast = 6,
            gcdType = "spell",
            cooldown = 180,
            charges = 1,
            recharge = 180,
            channeled = true,
        } )
        modifyAbility( "evocation", "cast", function( x ) return x * haste end )
        addHandler( "evocation", function ()
            gain( mana.max, "mana" )
            mage_burn.start = 0
        end )

        addAbility( "mark_of_aluneth", {
            id = 224968,
            spend = 0,
            cast = 2,
            gcdType = "spell",
            cooldown = 60,
            known = function () return equipped.aluneth end,
        } )
        modifyAbility( "mark_of_aluneth", "cast", function( x ) return x * haste end )
        addHandler( "mark_of_aluneth", function ()
            applyDebuff( "target", "mark_of_aluneth" )
            if mage_burn.start == 0 and cooldown.arcane_power.remains <= 1.5 then mage_burn.start = query_time end
        end )

        addAbility( "nether_tempest", {
            id = 114923,
            spend = 0.015,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            talent = "nether_tempest",
            cooldown = 0,
            aura = "nether_tempest",
            usable = function () return arcane_charges.current > 0 end,
        } )
        addHandler( "nether_tempest", function () applyDebuff( "target", "nether_tempest" ) end )

        addAbility( "supernova", {
            id = 157980,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            talent = "supernova",
            cooldown = 25,
        } )

        addAbility( "charged_up", {
            id = 205032,
            spend = 0,
            cast = 0,
            gcdType = "off",
            talent = "charged_up",
            cooldown = 40,
        } )
        addHandler( "charged_up", function () gain_charge( 4 ) end )

        addAbility( "summon_arcane_familiar", {
            id = 205022,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            talent = "arcane_familiar",
            cooldown = 10,
            usable = function () return buff.arcane_familiar.down end,
        } )
        addHandler( "summon_arcane_familiar", function () applyBuff( "arcane_familiar" ) end )


        -- ---------------------------------------------------------------- Feuer
        addAbility( "fireball", {
            id = 133,
            spend = 0.02,
            spend_type = "mana",
            cast = 2.25,
            gcdType = "spell",
            cooldown = 0,
        } )
        modifyAbility( "fireball", "cast", function( x ) return x * haste end )
        addHandler( "fireball", function () fire_crit( false ) end )

        addAbility( "pyroblast", {
            id = 11366,
            spend = 0.02,
            spend_type = "mana",
            cast = 4.5,
            gcdType = "spell",
            cooldown = 0,
        } )
        modifyAbility( "pyroblast", "cast", function( x )
            if buff.hot_streak.up then return 0 end
            return x * haste
        end )
        addHandler( "pyroblast", function ()
            if buff.hot_streak.up then
                removeBuff( "hot_streak" )
            else
                removeBuff( "kaelthas_ultimate_ability" )
                fire_crit( false )
            end
        end )

        addAbility( "scorch", {
            id = 2948,
            spend = 0.01,
            spend_type = "mana",
            cast = 1.5,
            gcdType = "spell",
            cooldown = 0,
        } )
        modifyAbility( "scorch", "cast", function( x ) return x * haste end )
        addHandler( "scorch", function ()
            fire_crit( equipped.koralons_burning_touch and target.health.pct <= 30 )
        end )

        addAbility( "flamestrike", {
            id = 2120,
            spend = 0.025,
            spend_type = "mana",
            cast = 4,
            gcdType = "spell",
            cooldown = 0,
        } )
        modifyAbility( "flamestrike", "cast", function( x )
            if buff.hot_streak.up then return 0 end
            return x * haste
        end )
        addHandler( "flamestrike", function () removeBuff( "hot_streak" ) end )

        addAbility( "fire_blast", {
            id = 108853,
            spend = 0.01,
            spend_type = "mana",
            cast = 0,
            gcdType = "off",
            cooldown = 12,
            charges = 2,
            recharge = 12,
        } )
        modifyAbility( "fire_blast", "charges", function( x ) return x + ( talent.flame_on.enabled and 1 or 0 ) end )
        modifyAbility( "fire_blast", "recharge", function( x ) return ( x - ( talent.flame_on.enabled and 2 or 0 ) ) * haste end )
        modifyAbility( "fire_blast", "cooldown", function( x ) return ( x - ( talent.flame_on.enabled and 2 or 0 ) ) * haste end )
        addHandler( "fire_blast", function () fire_crit( true ) end )

        addAbility( "phoenixs_flames", {
            id = 194466,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 45,
            charges = 3,
            recharge = 45,
            known = function () return equipped.felomelorn end,
        } )
        addHandler( "phoenixs_flames", function () fire_crit( true ) end )

        addAbility( "combustion", {
            id = 190319,
            spend = 0.1,
            spend_type = "mana",
            cast = 0,
            gcdType = "off",
            cooldown = 120,
            toggle = "cooldowns",
        } )
        addHandler( "combustion", function () applyBuff( "combustion" ) end )

        addAbility( "dragons_breath", {
            id = 31661,
            spend = 0.04,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 20,
        } )
        addHandler( "dragons_breath", function ()
            fire_crit( equipped.darcklis_dragonfire_diadem or talent.alexstraszas_fury.enabled )
        end )

        addAbility( "meteor", {
            id = 153561,
            spend = 0.01,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            talent = "meteor",
            cooldown = 45,
        } )

        addAbility( "blast_wave", {
            id = 157981,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            talent = "blast_wave",
            cooldown = 25,
        } )

        addAbility( "cinderstorm", {
            id = 198929,
            spend = 0.01,
            spend_type = "mana",
            cast = 1.5,
            gcdType = "spell",
            talent = "cinderstorm",
            cooldown = 9,
        } )
        modifyAbility( "cinderstorm", "cast", function( x ) return x * haste end )

        addAbility( "living_bomb", {
            id = 44457,
            spend = 0.015,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            talent = "living_bomb",
            cooldown = 12,
        } )
        modifyAbility( "living_bomb", "cooldown", function( x ) return x * haste end )
        addHandler( "living_bomb", function () applyDebuff( "target", "living_bomb" ) end )


        -- ---------------------------------------------------------------- Frost
        addAbility( "frostbolt", {
            id = 116,
            spend = 0.02,
            spend_type = "mana",
            cast = 2,
            gcdType = "spell",
            cooldown = 0,
        } )
        modifyAbility( "frostbolt", "cast", function( x ) return x * haste end )
        addHandler( "frostbolt", function () addStack( "icicles", 61, 1 ) end )

        addAbility( "ice_lance", {
            id = 30455,
            spend = 0.01,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            velocity = 47,
        } )
        addHandler( "ice_lance", function () removeStack( "fingers_of_frost" ) end )

        addAbility( "flurry", {
            id = 44614,
            spend = 0.01,
            spend_type = "mana",
            cast = 3,
            gcdType = "spell",
            cooldown = 0,
        } )
        modifyAbility( "flurry", "cast", function( x )
            if buff.brain_freeze.up then return 0 end
            return x * haste
        end )
        addHandler( "flurry", function ()
            if buff.brain_freeze.up then
                removeBuff( "brain_freeze" )
                applyDebuff( "target", "winters_chill" )
            end
        end )

        addAbility( "frozen_orb", {
            id = 84714,
            spend = 0.01,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 60,
        } )
        addHandler( "frozen_orb", function ()
            -- erzeugt mindestens einen Eisige Finger-Stapel beim ersten Treffer
            addStack( "fingers_of_frost", 15, 1 )
            if set_bonus.tier20_2pc > 0 then applyBuff( "frozen_mass" ) end
        end )

        addAbility( "blizzard", {
            id = 190356,
            spend = 0.025,
            spend_type = "mana",
            cast = 2,
            gcdType = "spell",
            cooldown = 8,
        } )
        modifyAbility( "blizzard", "cast", function( x )
            if buff.zannesu_journey.stack >= 5 then return 0 end -- Zann'esu Journey 5 Stapel: sofort
            return x * haste
        end )
        modifyAbility( "blizzard", "cooldown", function( x ) return x * haste end )
        addHandler( "blizzard", function () removeBuff( "zannesu_journey" ) end )

        addAbility( "comet_storm", {
            id = 153595,
            spend = 0.01,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            talent = "comet_storm",
            cooldown = 30,
        } )

        addAbility( "ice_nova", {
            id = 157997,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            talent = "ice_nova",
            cooldown = 25,
        } )

        addAbility( "frost_bomb", {
            id = 112948,
            spend = 0.0125,
            spend_type = "mana",
            cast = 1.5,
            gcdType = "spell",
            talent = "frost_bomb",
            cooldown = 0,
        } )
        modifyAbility( "frost_bomb", "cast", function( x ) return x * haste end )
        addHandler( "frost_bomb", function () applyDebuff( "target", "frost_bomb" ) end )

        addAbility( "ebonbolt", {
            id = 214634,
            spend = 0,
            cast = 3,
            gcdType = "spell",
            cooldown = 45,
            known = function () return equipped.ebonchill end,
        } )
        modifyAbility( "ebonbolt", "cast", function( x ) return x * haste end )
        addHandler( "ebonbolt", function () applyBuff( "brain_freeze" ) end )

        addAbility( "glacial_spike", {
            id = 199786,
            spend = 0.01,
            spend_type = "mana",
            cast = 3,
            gcdType = "spell",
            talent = "glacial_spike",
            cooldown = 0,
            usable = function () return buff.icicles.stack >= 5 end,
        } )
        modifyAbility( "glacial_spike", "cast", function( x ) return x * haste end )
        addHandler( "glacial_spike", function () removeBuff( "icicles" ) end )

        addAbility( "cone_of_cold", {
            id = 120,
            spend = 0.04,
            spend_type = "mana",
            cast = 0,
            gcdType = "spell",
            cooldown = 12,
        } )

        addAbility( "ray_of_frost", {
            id = 205021,
            spend = 0,
            cast = 10,
            gcdType = "spell",
            talent = "ray_of_frost",
            cooldown = 60,
            channeled = true,
            breakable = true,
        } )
        addHandler( "ray_of_frost", function () applyBuff( "ray_of_frost" ) end )

        addAbility( "icy_veins", {
            id = 12472,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 180,
            toggle = "cooldowns",
        } )
        addHandler( "icy_veins", function () applyBuff( "icy_veins" ) end )

        addAbility( "water_elemental", {
            id = 31687,
            spend = 0.03,
            spend_type = "mana",
            cast = 1.5,
            gcdType = "spell",
            cooldown = 60,
            usable = function () return not talent.lonely_winter.enabled and not G.UnitExists( "pet" ) end,
        } )
        modifyAbility( "water_elemental", "cast", function( x ) return x * haste end )

        addAbility( "water_jet", {
            id = 135029,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 25,
            known = function () return not talent.lonely_winter.enabled and G.UnitExists( "pet" ) end,
            usable = function () return G.UnitExists( "pet" ) end,
        } )
        addHandler( "water_jet", function ()
            -- Wasserstrahl: jedes Frostblitz-Geschoss im Strahl gewährt Eisige Finger (sc_mage.cpp)
        end )

        state.mage_burn = state.mage_burn
    end

    -- HekiliTauri: action lists

    storeDefault( [[SimC Arcane: precombat]], 'actionLists', 20261206.1, [[dat1caGFH4GQQwiL4HcPjQsKlQk1gvj4KIk3eL2PGHQsulvs9uWufQTQs1Wrr2l5VQkgmL0HPAXq1JfzYq5YkBwLuFwLKrRk50uCDu41QcZwIDjQIDdzyIYXOultswoQMMkHMoITHIA7QIgNQs)wQZRsz9IQYTrADIQ0ZevvpxflBfli40jam0OrS(ZtoA5nIvM4l1uCNiOEL5NPqvwfZ2vzmNhBb)jIPrhfRGTIfeC6eamO0gfX6pp5OfX6fCQPyCUG3ihVmmzrq9ondEAhflIG6vMFMcvz2FTZeKdHzsoP5cqnAc(Xnfd5MGddkTrFCEYr7Z1o1umoxq0xl9GTFo6qeHlGTXU78GtNabSnwWPtGikuPybbNobSgoV5rSMJ6xnbVroEzyYIG6DAg80okweb1Rm)mfQYS)ANjihcZKCsZfGA0e8JBkgYnbudN38pgQF1ee91spy7NJoer4cyBS7op40jqaBJfC6eiIc5xXccoDcUCtmnsWBKJxgMSiOENMbpTJIfrq9kZptHQm7V2zcYHWmjN0CbOgnb)4MIHCtatnX0ibrFT0d2(5OdreUa2g7UZdoDceW2ybNobIOWfvSGGtNGFEYrlIvlf)qe8g54LHjlcQ3PzWt7OyreuVY8ZuOkZ(RDMGCimtYjnxaQrtWpUPyi3e48KJ2h8IFicI(APhS9ZrhIiCbSn2DNhC6eiGTXcoDcerebxAx7mkezraW0sgVyYNtmnsbMRerc]] )

    storeDefault( [[SimC Arcane: default]], 'actionLists', 20261206.1, [[dSd8gaGFOoivzHqcpusnrir5IIkDsrPogP02ikmtIIUjeTtICpIQ(Suy0sILsv5PuMkPQ1jk2QOQ(kKi2erPgNOk7cc)MKPRQNlYEv(RuAWOSiIklwQEmHjJkxgzZssJIujNIOKtdSCqVwuXSPYTLy3QmmsXWHultk6zqIQPbjrxdscxhvTDQQ(oPsnEiPCErjRhsKMhKunFsfhcsshw4PD6NjffAMbk1yMhuehLbZ4OQbV7N5JCuKOj1uttzOTPgzGq7mpXduxA6NK2PFMuuOz1k(7jycn5CZY9IUJ4wFMpkP4Hckn97N5JCuKOj1uJ280Qzw2hhqeVco7uhnZeqa6F2hWg0JGJ68vRIqePhCnqWJEMxh4aFwZek(7jycn5CZQRqICqQ8tf6(1NHuXLFaLIcnBgsfNuuOz7NuZPFMuuOz6bfcZqjbe9SCVO7iU1N5JskEOGst)(z(ihfjAsn1OnpTAML9XbeXRGZo1rZmbeG(N15Rwfr3PuCo(0JGtP7dZKnMPlm7bfcZKhZ0Gz6OdMPlmRZxTkIakIJArR0nbrWJgZKnMPlmRZxTkc0QhOoe8OXmD0bZqvmlepqDiqREG6qWNIUJWmzHzYcZ0rhm7dyd6r8Gc1(QwoaHzOU8ywNVAveDNsX54tpcoEy8a1HzYAMxh4aFwZEqHA1DarpRUcjYbPYpvO7xFgsfx(bukk0SzivCsrHMTFsO8PFMuuOz1HZHzEIhOomtMG0pl3l6oIBOyMpkP4Hckn97N5JCuKOj1uJ280Qzw2hhqeVco7uhnRUcjYbPYpvO7xFMxh4aFwZeHZ1gIhOUwhi9Z8GnsZUOqYlNbk1yMhuehLbZ8hqq0DusUzivC5hqPOqZmqPgZ8GI4OmyM)acIUJsZqQ4KIcnZaLAmZdkIJYGz(dii6okTFsOYPFMuuOz1HZHzEIhOomtMG0pl3l6oIBOyMpkP4Hckn97N5JCuKOj1uJ280Qzw2hhqeVco7uhnRUcjYbPYpvO7xFMjGa0)SakIJAfvcydkHqWdH09ygQJzbueh1kQeWgucrjqnmt2ygQIzDE41IUsKOzEDGd8znteoxBiEG6ADG0pZd2in7IcjVCgOuJzEqrCugmRZdCCYndPIl)akffAMbk1yMhuehLbZ68ah3mKkoPOqZmqPgZ8GI4OmywNh442pjuX0ptkk0S6W5WmpXduhMjtq6NL7fDhXnumZhLu8qbLM(9Z8roks0KAQrBEA1ml7JdiIxbNDQJMvxHe5Gu5Nk09RpZeqa6FMUWSakIJAfvcydkHqWdH09yM8ywafXrTIkbSbLqucudZKnM5pGGO7iepOqT83dCTDE4HzYJzAWmzHz6OdM15Hxl6krIM51boWN1mr4CTH4bQR1bs)mpyJ0SlkK8YzGsnM5bfXrzWSop8KBgsfx(bukk0mduQXmpOiokdM15H3mKkoPOqZmqPgZ8GI4OmywNhE7NKmM(zsrHMvhohM5jEG6Wmzcs)SCVO7iUHIz(OKIhkO00VFMpYrrIMutnAZtRMzzFCar8k4StD0S6kKihKk)uHUF9zEDGd8znteoxBiEG6ADG0pZd2in7IcjVCgOuJzEqrCugmtOUeb9tYndPIl)akffAMbk1yMhuehLbZeQlrq)0mKkoPOqZmqPgZ8GI4OmyMqDjc6N2VFgkJQg8UFOyMHMeGWbqPXdu3KKrZ9B]] )

    storeDefault( [[SimC Arcane: build]], 'actionLists', 20261206.1, [[dGd0daGFbhuPAHkspecnrLs1fHGtsf6MIQDQKFsGY1PsgffrlLqEkQPcr3JI0wPOmALIDjuwNsP8BkDmHSCKEoO9k9xrzWu1HjTyi9yetMcxw1MfQ6ZueofHkNgQPt0RjGzlYTvy3adtrnCQOLrqptOY0iq6AeOABkcBNk14OOA8kLCEQG1tGyEekMpHs7JqvBsr0nQilV0XlZ4bIb)oLOGVTGh1fozuw0txHVlHZcNis48eXIkVtKylawKDfvKLx64L3Pef8GxWOOLraOOPB0PLfDO1fLCyrwzzrpDf(UeohzE0CzhbgyIkT0Yal4L3rXjS0HYkLOGNzPOLrCZjcKBD)XbYIwo3AyMsx64LlNBnw64LRSlHfz5LoE5Dkrbp4ZXqioDyzeakA6gDAzrhADrjhwKvww0txHVlHZrMhnx2rGbMOslTmWcEze3CIa5w3FCGSOLzcf7uwwjsS7NDWh4ddEXe8Xf8tg8Mm4DRuSIMEmLsuWZgyieNomZj1sGbVPbpQR4JpMsjk4zdmeIthgBOBLbLkrGGxSIn4nzW7wPyfn9ykLOGNnWqioDyMtQLadEXh8Zb)Kb)qbAmNezWlgtdEbFo4Nm4vkrbpJSrPM4Wyexu6bYG30GpUGxCbV4kVJItyPdLvkrbpBGHqC6WY7utalt2OyGPrLZTgMP0LoE5Y5wJLoE5k7kUIS8shV8oLOGh8iSLZKfITGYiau00n60YIo06IsoSiRSSONUcFxcNJmpAUSJadmrLwAzGf8YmHIDklRej29Zo4d8HbV4d(OY7O4ew6qzLsuWZ(wotwi2ckJ4Mtei36(JdKfTCU1WmLU0Xlxo3AS0XlxzxcArwEPJxENsuWd(PjfklJaqrt3Otll6qRlk5WISYYIE6k8DjCoY8O5YocmWevAPLbwWlVJItyPdLvkrbpdnPqzze3CIa5w3FCGSOLZTgMP0LoE5Y5wJLoE5kRS82F8QRKStlZopbRjSGOsSf01ecRSf]] )

    storeDefault( [[SimC Arcane: burn]], 'actionLists', 20261206.1, [[dqu6saqijf0MivYOKuYPauSkjfyxkYWaYXKKLru9mIu10auQRjPq2gGQ(MKc14ieNtsrADKkvmpIu5EaQSpjL6GKQwiaEibmrsLkDrc0gjvQYjbQwjPsvntsLsDtQQDQu)usrnuaLSuc1trnvc6QskITsiTxXFjLblvhMYIr0JjzYk5YQ2mr8zaz0eLttLvtQu0RLunBeUTu2nOFd1WvuhNuPKLd55smDKUovz7a03jvmEIuopqz9KkfMprY(v4ufHH3w7HzxtGrxpszWR7m6KEiyyXN4w5zlhKCGVsoiGFQkSEf1HHLim7Qim82Ap8(uzhn6cFB(fAybHgjXxbGWIFb7HuVeHHgw8jUvE2YbvjsfOWGdxoLrXOWqm8HzfYntdJUe0lYmsIp6sj1OxdhDQtv3bbkSEshHJcwy4PYosJ(28l0Wci7Q6(yaF7qAid7JxIAOT1E4W(412ApCOzlpcdVT2d7BO6JEnlz01t4bpvwybHgjXxbGWIFb7HuVeHHgw8jUvE2YbvjsfOWGdxoLrXOWqm8H1t6iCuWc3muDnSenJWdEQSWci7Q6(yaF7qAid7JxIAOT1E4W(412ApCOzl9ry4T1EyFhcHrJo4ndOhwqOrs8vaiS4xWEi1lryOHfFIBLNTCqvIubkm4WLtzumkmedFy9KochfSWnhcHrAUMb0dlGSRQ7Jb8TdPHmSpEjQH2w7Hd7JxBR9WHMnWocdVT2dRB7asgTm66(ElGAhsdli0ij(kaew8lypK6Lim0WIpXTYZwoOkrQafgC4YPmkgfgIHpmRqUzAyspjsMmKYGxBgRZrtlSoWW6jDeokyHjCajJw00n9wa1oKgwazxv3hd4BhsdzyF8sudTT2dh2hV2w7Hdn7AuegEBThwSh8JEnlz0bwyDokSGqJK4RaqyXVG9qQxIWqdl(e3kpB5GQePcuyWHlNYOyuyig(WSc5MPHBg0MMv0rV2JU0dA0LsQrVwJoPNejtgszWRnJ15OjV5rxkPgDfgtSW6aNmKYGxBgRZrtEZJoWewpPJWrblmYdEnSeTzSohfwazxv3hd4BhsdzyF8sudTT2dh2hV2w7HdnBGpcdVT2dRhPm4hDGfwNJcli0ij(kaew8lypK6Lim0WIpXTYZwoOkrQafgC4YPmkgfgIHpSEshHJcwydPm41MX6CuybKDvDFmGVDinKH9Xlrn02ApCyF8ABTho0SRXry4T1EyaiW41OR75HalSGqJK4RaqyXVG9qQxIWqdl(e3kpB5GQePcuyWHlNYOyuyig(W6jDeokyHjjW4LMepeyHfq2v19Xa(2H0qg2hVe1qBR9WH9XRT1E4qZwKim82ApmahvoQUdcuybHgjXxbGWIFb7HuVeHHgw8jUvE2YbvjsfOWGdxoLrXOWqm8H1t6iCuWctEu5O6oiqHfq2v19Xa(2H0qg2hVe1qBR9WH9XRT1E4qZUMgHH3w7H1Jug8JUqmcDinSGqJK4RaqyXVG9qQxIWqdl(e3kpB5GQePcuyWHlNYOyuyig(W6jDeokyHnKYGxJIrOdPHfq2v19Xa(2H0qg2hVe1qBR9WH9XRT1E4qZUcuegEBThgyHPommSGqJK4RaqyXVG9qQxIWqdl(e3kpB5GQePcuyWHlNYOyuyig(WSc5MPHj9KizYqkdETzSohn5np66A0R1Ot6jrYe5rLJQ7Gan5np6sj1Ot6jrYejbgV0K4HaBYBE0LsQrVgo61A0rM6tueMGy0LsQrhzQpHrQrhygDGjSEshHJcw4zm1HHHfq2v19Xa(2H0qg2hVe1qBR9WH9XRT1E4qZUQkcdVT2dxtkF0bN(wjSGqJK4RaqyXVG9qQxIWqdl(e3kpB5GQePcuyWHlNYOyuyig(WSc5MPHj9KizYqkdETzSohn5np6sj1OtneqNorDTRrXAl3hDPB0vymXcRdCYqkdETzSohnHEZCWsy9KochfSWELR5OVvclGSRQ7Jb8TdPHmSpEjQH2w7Hd7JxBR9WHMDL8im82ApSEKYGF0bWqidOhwqOrs8vaiS4xWEi1lryOHfFIBLNTCqvIubkm4WLtzumkmedFywHCZ0WLt1iXqVYe1DK8kn5ZQrV2JoOrxxJETg9An6Lt1iXqVYe1DKCqAYNvJEThDqJUUgDfgtSW6aNMrVCO6AyjAnhCn5np6aZOlLuJETgDQrCiDsjZqa9LM380HgjXxJUUgDfgtSW6aNuYmeqFP5np5np6aZOdmJUUgDdPm41uYmeqVmP8qOdPJoWn6gszWRPKziGEzQzsB011Ot6jrY0L2SbxoiqAnhCnTW6adRN0r4OGf2qkdEnsdHmGEybKDvDFmGVDinKH9Xlrn02ApCyF8ABTho0SRK(im82ApmWc9YHQp61SKr33bxHfeAKeFfacl(fShs9segAyXN4w5zlhuLivGcdoC5ugfJcdXWhMvi3mnCTg9An6ndAtZk6Ox7rx6bn6sj1Ot6jrYKHug8AZyDoAYBE0bMrxxJE5unsm0RmrDhjhKM8z1Ox7rh0OdmJUusn6KEsKmH8GxdlrBgRZrtO3mhSm6shWn6KEsKmnJE5q11Ws0Ao4AQzstRqnv9rVgm6MI6WWjdPm41ijScD6s7kp61OU2hDPKA0j9KizYqkdETzSohnHEZCWYOlDa3Ot6jrY0m6LdvxdlrR5GRPMjnTc1u1h9AWOBkQddNmKYGxJKWk0PlTR8OxJ6ApSEshHJcw4z0lhQUgwIwZbxHfq2v19Xa(2H0qg2hVe1qBR9WH9XRT1E4qZUcyhHH3w7HfqMHa6RrVMmhwqOrs8vaiS4xWEi1lryOHfFIBLNTCqvIubkm4WLtzumkmedFywHCZ0WgszWRPKziGEzs5HqhshDPB0nKYGxtjZqa9YuZKwy9KochfSWkzgcOV08MdlGSRQ7Jb8TdPHmSpEjQH2w7Hd7JxBR9WHMDvnkcdVT2dRhPm4h9AgrgwqOrs8vaiS4xWEi1lryOHfFIBLNTCqvIubkm4WLtzumkmedFy9KochfSWgszWRHrKHfq2v19Xa(2H0qg2hVe1qBR9WH9XRT1E4qZUc4JWWBR9W6rkd(rhadHmGEybHgjXxbGWIFb7HuVeHHgw8jUvE2YbvjsfOWGdxoLrXOWqm8HzfYntdBkQdWRD4BUxg9Ap6a7rxxJ(1T8CZZFn1miL4AyjAuzxtIdvOA1DihuJIrJUUgDdPm41uYmeqVmP8qOdPJoWn6gszWRPKziGEzQzslSEshHJcwydPm41ineYa6Hfq2v19Xa(2H0qg2hVe1qBR9WH9XRT1E4qZUQghHH3w7H1Jug8JUVRuCeVewqOrs8vaiS4xWEi1lryOHfFIBLNTCqvIubkm4WLtzumkmedFybKDvDFmGVDinKHzfYntddOHCgjXNmKYGxR5kfhXlAZiSQm6a3Ot6jrYKHug8AnxP4iEzQzstRqnv9rxxJUPOoaV2HV5Ez0LUrx6dRN0r4OGf2qkdETMRuCeVewpcOsyLmZbbUQW(4LOgABThoSpETT2dhA2vIeHH3w7H1Jug8JoaewHgwqOrs8vaiS4xWEi1lryOHfFIBLNTCqvIubkm4WLtzumkmedFywHCZ0WKEsKmnJE5q11Ws0Ao4AYBoSEshHJcwydPm41ijScnSaYUQUpgW3oKgYW(4LOgABThoSpETT2dhA2v10im82ApSEKYGF0fuAZe4Idddli0ij(kaew8lypK6Lim0WIpXTYZwoOkrQafgC4YPmkgfgIHpmRqUzAytrDaETdFZ9YOx7rVkSEshHJcwydPm41U0MjWfhggwazxv3hd4BhsdzyF8sudTT2dh2hV2w7HdnB5GIWWBR9W6rkd(r33vkoIxcli0ij(kaew8lypK6Lim0WIpXTYZwoOkrQafgC4YPmkgfgIHpSaYUQUpgW3oKgYWSc5MPHb0qoJK4tgszWR1CLIJ4fTzewvg9Ap6vH1t6iCuWcBiLbVwZvkoIxcRhbujSsM5GaxvyF8sudTT2dh2hV2w7HdnB5vry4T1Ey9iLb)OdaHvOHfeAKeFfacl(fShs9segAyXN4w5zlhuLivGcdoC5ugfJcdXWhwpPJWrblSHug8AKewHgwazxv3hd4BhsdzyF8sudTT2dh2hV2w7HdnB5YJWWBR9WcciwzuhggwqOrs8vaiS4xWEi1lryOHfFIBLNTCqvIubkm4WLtzumkmedFy9KochfSWhqSYOommSaYUQUpgW3oKgYW(4LOgABThoSpETT2dhAOH1DVeZJGgacZZx5mcNUHrDyy2aV8qtaa]] )

    storeDefault( [[SimC Arcane: conserve]], 'actionLists', 20261206.1, [[daeMkaqijvP2ejcJIePofjIwferDljOyxskdtv1XKKLjL8mjvLPjbvUger2geHVPQGghK4CQkW6KufnpsKCpis7tvrhKKSqvLEikyIsqPlcjDsuOBkr7uv(PKQQHkPkSuu0trMkKARKO2R4VemyvCyQwmHEmftgLUSYMLs9zjWOjHtJQxlHMTuDBkTBq)MOHdHJlPkz5q9CsnDGRlfBNK67Qk04LGCEiQ1lbvnFjv2VkDQc6qp3Uqe3YW9OcBC4QN3Jrc1dREHyU(C9YR1FlKOQ1psuRkKkdGlH6GoVQGo0ZTlujhJL47HrRxWcHk0f7JnFdXCAzd2mDqhqiMRpxV8A9xHs1FigHSCJdK4qqjCHidMJaesTJ5UyF1aC7eAGaExqSbdVNpVh8mkCCbtaWT7EQRU7rTJ5UyF1aC7eAGaExqSbdVNpVhGJlyGAaUDcaPalFHujY7CaYHSCmwIf4wVGfIbfZuSuQE2bbrmuPKvzh)C7cfQuY(C7cfqETc6qp3UqLoU49u)TVhv9g4akcHk0f7JnFdXCAzd2mDqhqiMRpxV8A9xHs1FigHSCJdK4qqjCHidMJaeY6qVgcd4EuQ7bfKuivI8ohGCiRJlkiBl49g4akcXGIzkwkvp7GGigQuYQSJFUDHcvkzFUDHciV6lOd9C7cXSbU7P(BFp1d5hhoeQqxSp28neZPLnyZ0bDaHyU(C9YR1Ffkv)HyeYYnoqIdbLWfImyocqO2n9UaEgfoUGja42DpkfsVNvOzAataWT7EQRU7bbEQfkWWwRQM1XffKTf8EdCafHujY7CaYHWnWjiBlGq(XHdXGIzkwkvp7GGigQuYQSJFUDHcvkzFUDHciVcxqh652fsf24WDpLCTM3NoeQqxSp28neZPLnyZ0bDaHyU(C9YR1Ffkv)HyeYYnoqIdbLWfIbfZuSuQE2bbrmezWCeGqQDm3f7RMJnoCcwUwZ7tlGaln67bP3Jyt721CSXHtWY1AEF6AwVqcAGBkEpkX94gax9egCw(03JsDp1xivI8ohGCihBC4eSCTM3NoKkCb6qgfohI0QqLswLD8ZTluOsj7ZTlua5HKc6qp3UqudIHHs1EiuHUyFS5BiMtlBWMPd6acXC956LxR)kuQ(dXiKLBCGehckHlKkrENdqoKUbXWqPApedkMPyPu9SdcIyOsjRYo(52fkuPK952fkG8qIGo0ZTl0BafdFpONfX0GqOcDX(yZ3qmNw2Gnth0beI56Z1lVw)vOu9hIril34ajoeucxiYG5iaHWRnEAfUyF3tD1Dp177bWnf5WccPsK35aKdbhqXWcGzrmniedkMPyPu9SdcIyOsjRYo(52fkuPK952fkG8(WGo0ZTlKkSXH7EqTqi6snxcdHk0f7JnFdXCAzd2mDqhqiMRpxV8A9xHs1FigHSCJdK4qqjCHidMJaeYnaU6jm4S8PVNpVNQ7rjUhL(ESo0RHWaUNpr698H)3tH5Eu67P6)EqY3JEabrjSrxZISgWncf5DGGSTaqXeWnWjyDny47rjVhLmKkrENdqoKJnoCcRqi6snxcdXGIzkwkvp7GGigQuYQSJFUDHcvkzFUDHcipuc6qp3UqQWghU75B31GqOcDX(yZ3qmNw2Gnth0beI56Z1lVw)vOu9hIril34ajoeucxiYG5iaHSo0RHWaUNpr698b)3tD1DpInTBxdRqc5qTGR1EthWHfi4y7hXocDTge3tD1Dpk99i20UDnCdCcY2ciKFC4A4zDouFpFI07X4AGaGB39Oe3ZQxnCeigBnlYAa3iuK3bcY2cafta3aNG11GHVhLmKkrENdqoKJnoCcIDxdcXGIzkwkvp7GGigQuYQSJFUDHcvkzFUDHciVpiOd9C7cPcBC4UNsUwZ7thcvOl2hB(gI50YgSz6GoGqmxFUE516VcLQ)qmcz5ghiXHGs4cXGIzkwkvp7GGigImyocqi1oM7I9vZXghoblxR59PfqGLg998598hsLiVZbihYXghoblxR59PdPcxGoKrHZHiTkuPKvzh)C7cfQuY(C7cfqEv)bDONBxivyJd3981XyVGfcvOl2hB(gI50YgSz6GoGqmxFUE516VcLQ)qmcz5ghiXHGs4cPsK35aKd5yJdNGOJXEbledkMPyPu9SdcIyOsjRYo(52fkuPK952fkG8QQc6qp3UqQWghU7b1cHOl1CjmeQqxSp28neZPLnyZ0bDaHyU(C9YR1Ffkv)HyeYYnoqIdbLWfImyocqi3a4QNWGZYN(E(8EQcPsK35aKd5yJdNWkeIUuZLWqmOyMILs1ZoiiIHkLSk74NBxOqLs2NBxOaYRQvqh652fsf24WDpF7UgecvOl2hB(gI50YgSz6GoGqmxFUE516VcLQ)qmcz5ghiXHGs4cPsK35aKd5yJdNGy31GqmOyMILs1ZoiiIHkLSk74NBxOqLs2NBxOaciuHDT9MoiFdriMH7DEH3bCjmpKOvaja]] )

    storeDefault( [[SimC Arcane: variables]], 'actionLists', 20261206.1, [[d4sKcaGFfkhKqTqkHhIumrkrDrfOtQaUjbTtKSukPNsAQeyRqKFlQ9k9xQmyfIdJAXu1JjAYkQld2mLYNvqgneLtlCBkMLcvZgXUOuTBLggHCmiSmiz5Q65QmDO2gsPTdPgNcP1br15vqTEkrgos19uexxKxRiDrubvPyduvddnJnI4xYlG8Xgbn)b7jWv1kqa(GsHsekArGseT2ruvSeh59QGsHOcQsXgOks8hSNavhCzpbMRfvTcxo9s4QGIRAfiaFqPqjcXOievDGDoKmo)v38cvPbzGCQWmAWalU(QQ8d64Q(KnB25xYl4mXDbbo7hMLtRk2hKapCv08hSNavf)dDvx2at4xYl4mXDbboh9plVXrZKemXNSzZo)sEbNjUliWz)WSCAvH5zK4NInqv(L8cotCxqGZr)ZYRQW8mfBGQ8l5fCM4UGaNJ(NLxXLcvfuLInqvK4pypbQo4YEcmxlQAfUC6LWvbfx1kqa(GsHseIrriQ6a7CizC(RU5fQsdYa5uHz0GbwC9vv5h0Xv5xYl4WHbCPfheNp9BvX(Ge4HRIM)G9eOQ4FOR6YgycomGlT4G48PFhhntsWe(L8coCyaxAXbX5t)wvyEgj(PydufhgWLwCqC(0VvfMNPydufhgWLwCqC(0VfxCvld24ebxlQQ0bzWKWsmoYBPOfvXTa]] )

    storeDefault( [[SimC Fire: precombat]], 'actionLists', 20261206.1, [[d8IhcaGFfXbPQSqQspKQQjsfXfLQSrQOCsrXnjyNuAOujwQO6PQMQiTvPQ2l6Vqv1GvuoSWIHYJHyYq6YGntfvFMkPrdv50enCQuVwr1SLYTPy3K8BjhJqltQSCs9CfMUsxNQy7qfJtr68uH1bvL1lk1WeXZeLSnOs7IkstrMY7eW5HN2sV82Wa8xA8pzMZKAaFtM5wdiLblwEFiRSudMsRit5ZOqLiXwAEvPaEHcTFOTHb459JhGmxOWbmGAjgVnmaVGuRl9KzzmHRaFomkpAeyWuU8cfQnmapVpmztUo4nsTU04xAcxb(EQaRbO0lFo0Gya02LiovmHlTDmLpJcvIeBP5vLc4fk0(H2ggGN3pEaYCHchWaQLy82Wa8UuRSu85WO8OrGbt5YluO2Wa88(WKn56G3DTYsX3tfynaLE5ZHgedG2UeXPIjCPnlMYNrHkrIT08Qsb8cfA)qBddWZ7hpazUqHdya1smEByaExCOlSwmw(CyuE0iWGPC5fkuByaEEFyYMCDW72HUWAXy57PcSgGsV85qdIbqBxI4uXeUC5VBargnz2XklfT4MfFo0Gya02L0HRyxcUovKlja]] )

    storeDefault( [[SimC Fire: default]], 'actionLists', 20261206.1, [[dmualaqisuSisuTjsKrrQ4uKkTkLkPELsLs3IIISlOmms4yOWYav9msuAAGIUMsvyBkvPVPuPyCuuTorW8OO09aLSpLIoiOYcbL6HKQMOsLKlQuvBue6KkfMjffUjjzNu4NkvQgQsv0sfjpvyQIuBfu4RkvI2lXFjLbl5WQAXq1JP0Kb5YiBwj9zLsJweDAGxtsz2I62uz3q(TIHRehNIIA5O65u10v56O02jP67uKZRuX6vQeMpkA)sTWqslXUIwF28jWwcJ3rseaN(UseWPe6cIwF28jbC2dmiVKwmyiPLydeeW(3WLanisIWYblNe3Z3shgeHZUUIzF)bqBXyxKq1abJNB8oscj0NKSQPAuNCe6eCjmEhjH(HfDe3Vq5SePi)WYTKxslNeQgiJ3rsibC4Gm42rc7WIoI7xOCwI9rpEMGeCjsrz69KyaVcgMZqHCIb8sAj2abbS)nCjqdIKiSCWYjHoDDah1fS6srxk1fo76kgEEgOmR)WGgtOU0TlMm7sNUWzxxXWZZaLz9hg0yc1LsDrMzwWYcbHXqzHhMmu0LsDPtx2zYqJjeMDC4S(dmimo5EaY3Lz7Irxmz2198T0HDahPDJgeG6YSDThk6s3U0vcvdemEUX7ijKqFsYQMQrDYrOtWLW4DKePboQRD5ZxKif5hwUL8sA5Kq1az8oscjGdhKb3osCahPz65lsSp6XZeKGlrkktVNed4vWWCgkKtmuwjTeBGGa2)gUeObrsewoy5KaNDDfZooCw)bgeg0ycjHQbcgp34DKesOpjzvt1Oo5i0j4sy8oscvaoF4DTH73ssKI8dl3sEjTCsOAGmEhjHeWHdYGBhjCaoF4Aa3VLKyF0JNjib2sKIY07jXaEfmmNHc5edykPLydeeW(3WLanisIWYblNeRao5VNFeh7ThqDQlL66ThyqyCwePnRAlJjIJzt(8TKVly1f8DXKzx2zYqJjeMDC4S(dmimo5EaY31MDbtfDPux4SRRy2XHZ6pWGWGgtOUuQlLPR7Ze6WudGGYa0wmc94zcQlMm76E(w6WoGJ0UrdcqDz2UyWOlMm76(mHom1aiOmaTfJqpEMG6sPU0PlBYNVL8AR83EGb95U2SlgyM3ftMDDah1Lz7cMk6s3UuQl7mzOXecZooCw)bgegNCpa57AZUGPcjunqW45gVJKqc9jjRAQg1jhHobxcJ3rsKIfrDT7RDTNJjIlrkYpSCl5L0YjHQbY4DKesahoidUDKGZIiTzvBzmrCj2h94zcsGTePOm9EsmGxbdZzOqoXypK0sSbccy)B4sGgejry5GLtcD6cNDDftTNYxY3RXMpG7ps7XbzWTdg7sxk1LoDzNjdnMqy2XHZ6pWGW4K7biFxB2fmv0ftMD92dmimolI0MvTLXeXXSjF(wY31MDXOlD7s3UyYSlD6cNDDfJ4SlhaTvdGwjo6ZA2HtySlDPux60LDMm0ycHzhhoR)adcJtUhG8DTzxWurxmz21BpWGW4SisBw1wgtehZM85BjFxB2fJU0TlDLq1abJNB8oscj0NKSQPAuNCe6eCjmEhjrkwe11UV21EoMiUePi)WYTKxslNeQgiJ3rsibC4Gm42rcolI0MvTLXeXLyF0JNjib2sKIY07jXaEfmmNHc5eJ9kPLydeeW(3WLanisc44B9sGEhblLhaN(UseWPe6YooCw)bgK2sY3tkxIWYblNe2zYqJjeMDC4S(dmimo5EaY3LzHvxV9adcJZIiTzvBzmrCm77pTd4OU2TDPtx60fJUmtDDFMqhMAaeugG2Ib0i0JNjOU0TRDDxBTqDPBxk1LoDPmDDFMqh2kGt(75hXXi0JNjOUyYSlLPRvaN83ZpIJ92dOo1ftMD92dOoPriYbiFxBcRUGzxmz21BpG6KgHihG8DTjS6c(UuQR7Ze6WwZVJ0w(ZMeJqpEMG6s3UyYSlC21vm74Wz9hyqySlsOAGGXZnEhjraC67kraNsOl74Wz9hyqAljFpjH(KKvnvJ6KJqNGlHX7ij0)5CxWzpWG6Yma(tIuKFy5wYlPLtcvdKX7ijcGtFxjc4ucDzhhoR)adsBj57jjGdhKb3osy)Cw7ThyqAzG)KyF0JNjib2sKIY07jXaEfmmNHc5eJDJKwInqqa7Fdxc0GijGJV1lb6DeSuEaC67kraNsOl(SOTK89KYLiSCWYjbo76kgNfrAZQ2YyI4ySlDPux4SRRy2XHZ6pWGWGgtijunqW45gVJKiao9DLiGtj0fFw0ws(Esc9jjRAQg1jhHobxcJ3rsO)Z5UGZEGb1Lza8NePi)WYTKxslNeQgiJ3rseaN(UseWPe6IplAljFpjbC4Gm42rc7NZAV9adsld8Ne7JE8mbjWwIuuMEpjgWRGH5muiNyyUKwInqqa7Fdxc0GijGJV1lb6DeSuEaC67kraNsOl)9iONdPXN7pWGuUeQgiy8CJ3rseaN(UseWPe6YFpc65qA85(dmij0NKSQPAuNCe6eCjmEhjH(pN7co7bguxMbWFsKI8dl3sEjTCsOAGmEhjraC67kraNsOl)9iONdPXN7pWGKaoCqgC7iH9ZzT3EGbPLb(tI9rpEMGeylrkktVNed4vWWCgkKtojIfYc(myx8hyqIXEvwjsrz69KyaVc43ld4vSxmgYjca]] )

    storeDefault( [[SimC Fire: active_talents]], 'actionLists', 20261206.1, [[d0Z4faGFuoifXcbHhcvzIGOCrjuBeeHHlvDsjKlJCkjIzkjLUjiTtI60e(muvRdQuTuj4PunvkXTfSvjjFferFxI63IUouMUINtQLtYEv9xj1Gr1HvAXs5XcnzqTjksBMsnkjsJMIAvssXYKeVMcA2a2fq7gYWiIJjvoUKu1ZGkmnqKUMKuzBqfTDkPXrHA8qLY5PqwpiQMhfW8js7dQKdrb63Dl3HmYEXaMdXD5nq3DrapghsiueUZ4BCewP6zbi0OVBsCejsFlxU7wUxecwe3jv3rjIU7rLOFUxkJ3WSTbJzOHPhrIaHZYigVegxQugVugVHzBdgZqdtpIebI1Z4MY4BCejc0wOO6gWQhWO5vHpPzCdW4DmUPm(ghrIa7nNesGB6ABGnqAWO5vHpPzCdW4DmEj3HMWvTk5nq3VJNzkAi00kfi082D5nq3Hay1dJdjxR09cKoXursFlFUdnHL3aD)UjnbGym6Edy1tD51kDVy02ai4dX9ceaTA6YvK0zCNKpxUYTCVieSiUtQUJseD3Jkr)CpMjaCwgbgZqdtpIebQOWkqAghxmoKkHXLkLXlLXJzcaNLrGXm0W0JirGkkScKMXXfJpRcFAahrGQNSgwqmEjmUuPmEdZ2guHHO60UUpltkqSEgxQug3wOi9SQHuGBCewP7qt4QwL8gO73XZmfneAALceAE7U8gO7qPHs19cKoXursFlFUdnHL3aD)UjnbGym6EGgkv3lgTnac(qCVabqRMUCfjDg3j5ZLXXTCVieSiUtQUJseD3Jkr)CpMjaCwgbgZqdtpIebQOWkqAg3amEC1t9iceJBkJxkJ3WSTbvyiQoTR7ZYKceRNXLkLXniJplaHgqfgIQt76(SmPaj02aiygVegxQugpMjaCwgbgZqdtpIebQOWkqAghxmENegVAyCDpbauBE1dX4MY4gKXBy22GXm0W0JirGy93HMWvTk5nq3VJNzkAi00kfi082D5nq3XtGGjLEsv4EbsNyQiPVLp3HMWYBGUF3KMaqmgDpkqWKspPkCVy02ai4dX9ceaTA6YvK0zCNKpxgsVL7fHGfXDs1DuIO7Euj6N7u1Jj67jyWoCuXyCIdgxQugVugFwacnGlaHB6rTAiF112ykJaj02aiyg3ug3GmEdZ2g0Co16rrRHGy9mEj3HMWvTk5nq3VJNzkAi00kfi082D5nq3Hm1IFI0moekAhZ3lq6etfj9T85o0ewEd097M0eaIXO7WQf)ePRBkAhZ3lgTnac(qCVabqRMUCfjDg3j5ZLRUB5EriyrCNuDhLi6UhvI(5(ghHvQMquqqAghxmEhJBkJ3WSTbJzOHPhrIaHZYO7qt4QwL8gO73XZmfneAALceAE7U8gO7vRWQaHpJdrgA3lq6etfj9T85o0ewEd097M0eaIXO7acRce(1Tm0UxmABae8H4EbcGwnD5ks6mUtYNp39EkkwabKVJirxgN44EbcGwnD5ksQGZUksWjy3NFa]] )

    storeDefault( [[SimC Fire: combustion_phase]], 'actionLists', 20261206.1, [[dqu4maqiuivlcfkTjrugfke6uOqu7cLAyi4yKYYejptfjttfrxdfvTnvK6BOi04urDoruvRdfrZtevUhkuSpuu5GsPwOuYdLctefQ6IiQ2ikkNerzLOqWmrrWnj0oLQFIcjgQkclfrEk0urORkIQSvuWEP(lkzWKQdlzXk1Jf1KvPld2mb(SiYOvHtJQvJcrETimBLCBH2ns)wvdNGookKYYj55enDfxxqBxk67Oiz8Oi15fPwpkK08rHk7xGTMjAKXdcQW14wg7vemI8yJaDMXvatgON)4ouo8NYs4rjbJTZd)Pst0Dnt0iz0lpxZRmsFkyeZkUWX4ouGa25pUdLd)PSVptrnk(xgkvVIGrJnoGCcXVjeb64TXEfbJmbEshJmqNri8MueOJrsG8dvzqAIEmk(3EfbJgBV5l(K24IN0XizXifEtkc0Xi50AVGRBzKeSGscUNIG2zncECpLjAKm6LNR5vgPpfmIzfx4yChkqa78h3HYH)u23NPOgf)ldLQxrWOXghqoH43eIaD82yVIGrsHuiqNrrqG(jEMcugjbYpuLbPj6XO4F7vemAS9MV4tAJQqkW6fWs4ZuGYi50AVGRBzKeSGscUNIG2zncEC)uMOrYOxEUMxzK(uWyBvssJ0kcmgglYJnc0zgxbmzGELhEtG1ulGosgRrX)YqP6vemI8yJaDMXvatgOx5H3eyn1cOJ0yJdiNq8BcrGoEBSxrWyJATc0BNh(td0zcC5yKei)qvgKMOhJI)TxrWiYJnc0zgxbmzGELhEtG1ulGosJT38fFsBmxRfRkp8NYAXLJrYP1Ebx3YijybLeCpfbTZAe84(jnrJKrV8CnVYi9PGrX)YqP6vemASXbKti(nHiqhVn2RiySXh3HYH)uJKa5hQYG0e9yu8V9kcgn2EZx8jTX8h3HYH)uJKtR9cUULrsWckj4EkcAN1i4XDM3ensg9YZ18kJ0Ncgf)ldLQxrWOXghqoH43eIaD82yVIGXt8d)PgjbYpuLbPj6XO4F7vemAS9MV4tAJc)H)uJKtR9cUULrsWckj4EkcAN1i4X9tBIgjJE55AELr6tbJI)LHs1Riy0yJdiNq8BcrGoEBSxrWyR1)3aDMfQsBKei)qvgKMOhJI)TxrWOX2B(IpPnUx)FzjiuL2i50AVGRBzKeSGscUNIG2zncECNjAIgjJE55AELr6tbJI)LHs1Riy0yJdiNq8BcrGoEBSxrWylqjbvconjJKa5hQYG0e9yu8V9kcgn2EZx8jTXnOKGkbNMKrYP1Ebx3YijybLeCpfbTZAe84(zt0iz0lpxZRmsFkyu8VmuQEfbJgBCa5eIFtic0XBJ9kcgBRYffc0j(kfqhJKa5hQYG0e9yu8V9kcgn2EZx8jTXsLlkWAELcOJrYP1Ebx3YijybLeCpfbTZAe84EY3ensg9YZ18kJ0Ncgf)ldLQxrWOXghqoH43eIaD82yVIGXKNec0jBGO0ijq(HQminrpgf)BVIGrJT38fFsBmucS4deLgjNw7fCDlJKGfusW9ue0oRrWJ7AemrJKrV8CnVYi9PGrmR4chJmIb6tTa6WwWQIalH1Kpyd0AVGBGEYc0R8WBcSake5GmqN5c0tfOZ4yCb6vE4nbwafICqgOZCb6NmqNroqpzb67qbcyF8dl5OGkb7qHgf)ldLQxrWOXghqoH43eIaD82yVIGrMTQiihfpbyKei)qvgKMOhJI)TxrWOX2B(IpPnkyvrqokEcWi50AVGRBzKeSGscUNIG2zncECxtZensg9YZ18kJ0NcgXSIlCmUdfiGDIcwZrjzfUgESgGvT5l(KMDOWa9KfOVdfiGD(J7q5WFkBfelovgOZCb6atd5Wbyn8iyu8VmuQEfbJgBCa5eIFtic0XBJ9kcgprA1VxLCmscKFOkdst0JrX)2Riy0y7nFXN0gfMw97vjhJKtR9cUULrsWckj4EkcAN1i4XDTuMOrYOxEUMxzK(uWiMvCHJXDOabSp(HLCuqLGDOqJI)LHs1Riy0yJdiNq8BcrGoEBSxrW4jsR(9QKJrsG8dvzqAIEmk(3EfbJgBV5l(K2OW0QFVk5yKCATxW1Tmscwqjb3trq7SgbpURDkt0iz0lpxZRmsFkyeZkUWX4ouGa2hqnCAsScfYouOrX)YqP6vemASXbKti(nHiqhVn2RiyKzCfeO3AvYXijq(HQminrpgf)BVIGrJT38fFsBuaxbS2RsogjNw7fCDlJKGfusW9ue0oRrWJ7AN0ensg9YZ18kJ0Ncgf)ldLQxrWOXghqoH43eIaD82yVIGXtC8aLZ0YaDMTQiinscKFOkdst0JrX)2Riy0y7nFXN0gfE8aLZ0swcwveKgjNw7fCDlJKGfusW9ue0oRrWJ7AmVjAKm6LNR5vgPpfmIzfx4yChkqa78h3HYH)u2kiwCQmqN5c0ZLCyn8iyu8VmuQEfbJgBCa5eIFtic0XBJ9kcgX8RYhgjbYpuLbPj6XO4F7vemAS9MV4tAJY8RYhgjNw7fCDlJKGfusW9ue0oRrWJ7AN2ensg9YZ18kJ0NcgXSIlCmYOhOVdfiG9XpSKJcQeSdfgONSa9kp8NYwaxbS2RsoSZhLkjqgONCb6Ab6jlqVYd)PSfE8aLZ0swcwveKSZhLkjqgONCb6Agf)ldLQxrWOXghqoH43eIaD82yVIGrgVQs6PYa9wkOMdJKa5hQYG0e9yu8V9kcgn2EZx8jTXRQs6PswBfuZHrYP1Ebx3YijybLeCpfbTZAe84Ugt0ensg9YZ18kJ0NcgXSIlCmoLkjyyFa1Aoylmpb6jhJjq)uec0twGoWOfYfkeUS1ovQtY8N0O4FzOu9kcgn24aYje)MqeOJ3g7vemI5xLpmscKFOkdst0JrX)2Riy0y7nFXN0gL5xLpmsoT2l46wgjblOKG7PiODwJGhpgrHqMxloJAn8N6(PpLrsWckj4EkcPoTwkcNMTMhBa]] )

    storeDefault( [[SimC Fire: rop_phase]], 'actionLists', 20261206.1, [[deuIlaqiPkArsvQ2ef0OKQGtrOk7ccddIoMeTmkYZOanncv6Aua2gOqFJqvnoOsNJqfToqrnpcv4EGcAFqfoiO0cbupeqMiOaxKqAJuOojHyMsvi3uQStq(PuLsdvQswkbEkYuHQ2kHYEf)vcdwrhMQfdPhlPjdLlRAZa8zkKrdKtJYRPOMnLUTu2nj)gvdhOoUufQLt0Zj10v66GQTtqFNcOXdv05LQA9svkMpOi7xHtzWhcgCaoC7gGdb5ThIynGgtJzYdZJPKdUamix)qWwxgxPd(avg8HerHXQ(YLHuC1d1XXeZLqE7HcbeOxn3Xf(2vBqdb5ThsaC1hZElGXSxCd8YqcUMdxwVo4ZgQJJb5ThkeSOmlB7hscx9coGcWCd8YqIQCu7XcWHeC7D9dKjKL4wImBGmf8HerHXQ(YLHuC1drvjd8gQhgZEymx3E1IaG1BVaSVvqiUYrThBmnCm96Ye(IREJD9yIJXSCmfVXeMGPX0Rlt4lU6n21JjogtdoMI3yA4yIchaaeG4BHEL3nJao4qDCmXCjK3EOqab6vZDCHVD1g0qqE7Hm26TRxjZ8dj4AoCz96GpBOoogK3EOqWIYSSTFiawVD9kzMFirvoQ9yb4qcU9U(bYeYsClrMnqgm4djIcJv9LldP4QhIQsg4nekCaaqaIVf6vE3mc4Gd1XXeZLqE7HcbeOxn3Xf(2vBqdb5ThQx9LCuRR3qcUMdxwVo4ZgQJJb5ThkeSOmlB7hcCFjh166nKOkh1ESaCib3Ex)azczjULiZgiXn4djIcJv9LldP4QhcwPr6qkVDyyVtSgqJPXm5H5X0Rlt4lw3E1Q79qDCmXCjK3EiI1aAmnMjpmpMEDzcFX62RwDiGa9Q5oUW3UAdAiiV9qa5w7ycBDzC1y2Jy6nKGR5WL1Rd(SH64yqE7HiwdOX0yM8W8y61Lj8fRBVA1HGfLzzB)qv3Al86Y4QcltVHev5O2JfGdj4276hitilXTez2azabFiruySQVCzifx9quvYaVHqHdaacZ(Tlixxa3USMVVWrzw22hbCWJPHJ5X5RW3xSS2htXXyIchaaeM9BxqUUaUDznFFHJYSSTpc5BotPhtdhtu4aaGqcx9coGcWCd8seY3CMspM4ymRUElww7H64yI5siV9qHac0RM74cF7QnOHG82d1R(soQ11BibxZHlRxh8zd1XXG82dfcwuMLT9dbUVKJAD9gsuLJApwaoKGBVRFGmHSe3sKzdemg8HerHXQ(YLHuC1drvjd8gQNJjy5fwWbaOWOkgcam5lqTUEhtdhtu4aaGa09LPmQaoyeWbpMgoMayYRxxUxIWRlt4htdhZkixA01faKEDzCLBhtCmMLie)qDCmXCjK3EOqab6vZDCHVD1g0qqE7HmMj)ycS11BibxZHlRxh8zd1XXG82dfcwuMLT9dbGjFbQ11BirvoQ9yb4qcU9U(bYeYsClrMnqIFWhsefgR6lxgsXvpevLmWBOEoMGLxyHrvmeLiadIFfdN6cawVD9yA4ywb5sJUUaG0RlJRC7yIJX0ecXFmnCmbWKxVUCVeHxxMWhQJJjMlH82dfciqVAUJl8TR2GgcYBpuVaXVIHt9yAS1BxhsW1C4Y61bF2qDCmiV9qHGfLzzB)qGbXVIHtDbaR3UoKOkh1ESaCib3Ex)azczjULiZgiCd(qIOWyvF5YqkU6HOQKbEd1ZXeS8cl4aauyufdbaM8fOwxVJPHJzphtam51Rl3lr41Lj8H64yI5siV9qHac0RM74cF7QnOHG82dzmt(XeyRR3qcUMdxwVo4ZgQJJb5ThkeSOmlB7hcat(cuRR3qIQCu7XcWHeC7D9dKjKL4wImBGeNbFiruySQVCzifx9quvYaVH65ycwEHfgvXquIami(vmCQlay921H64yI5siV9qHac0RM74cF7QnOHG82d1lq8Ry4upMgB921HeCnhUSEDWNnuhhdYBpuiyrzw22peyq8Ry4uxaW6TRdjQYrThlahsWT31pqMqwIBjYSbQezWhsefgR6lxgsXvpevLmWBO1Lg9fbO72fecW1DmfhWWX0GihtdhZ3JHZad(yiknOjX1ae3qDCmXCjK3EOqab6vZDCHVD1g0qqE7HOkxwbfsW1C4Y61bF2qDCmiV9qHGfLzzB)q6kxwbfsuLJApwaoKGBVRFGmHSe3sKzduzzWhsefgR6lxgsXvpevLmWBiVUmHV4Q3yxpM4ymnfQJJjMlH82dfciqVAUJl8TR2GgcYBpemq6gXv6Xey59fuibxZHlRxh8zd1XXG82dfcwuMLT9dHjDJ4kDbQ8(ckKOkh1ESaCib3Ex)azczjULiZgOstbFiruySQVCzifx9quvYaVH6HXCD7vlcawV9cW(wbH4kh1ESX0WX0Rlt4lU6n21JjogttJP4nMWemnMEDzcFXvVXUEmXXyAaH64yI5siV9qHac0RM74cF7QnOHG82dzS1BxVsM5hsW1C4Y61bF2qDCmiV9qHGfLzzB)qaSE76vYm)qIQCu7XcWHeC7D9dKjKL4wImBGknyWhsefgR6lxgsXvpuhhtmxc5ThkeqGE1Chx4BxTbneK3EiJzYJ6wBibxZHlRxh8zd1XXG82dfcwuMLT9dbGjpQBTHev5O2JfGdj4276hitilXTez2SHiWVYClR34lJRcemAWqcU9U(bYestWyPjKWiIYSja]] )

    storeDefault( [[SimC Fire: standard_rotation]], 'actionLists', 20261206.1, [[dmeksaqiQeSiQKInHIAukuDkLuwfkiVsHc3sHI2frnmI4ykQLPqEMazAkL6AujzBOG6BkuY4OcDoQeQwhvs18uk5EkuQ9Hc5GePwivWdrrMivcXffqBef4KcuZKkH0nvQ2jknuQeTuQupLYuPI2QaSxv)vcdgYHfTyqESqtguxgzZk4ZejJwronHxlrMnPUTK2nQ(nWWvIJtLuA5K8CQA6sDDbTDLIVRKQXJc15LOwpvcL5RKSFO(Z35nxeAid19D4gBwPBMOYegXaHICDmY3jhovWfkqNTaWVjDSfaU)op78DElyoSiMnqDJd40nlQel9TXXOXXOo1eVLh0zLkwYoojt8estWyeZyugBXgQG4uvqEmIry0mgTggTAfgLXwSHkiovfKhJyegfegTggXmgbfomipb6cFROSKC4YTDaCaPInR0TBmnrXs7GnuL49HUXMv6gd0zL8TsuIU5M8GqvK8357B7ay2Ss3UjnKql6Y3g0zL8TsuIUfipH0e8D4MBstPNo7ijZool59zhDN3cMdlIzdu34aoDZIkXsFdkCyqEc0f(wrzj5WfmIzmckCyqEc0f(wrzjzfvtb3JrBHrzSfaU8GqrqPwltmMIHnv0IkDBhahqQyZkD7gttuS0oydvjEFOBSzLU5YYkaKo99n3KheQIK)oFFBhaZMv62nPHeArx(2szfasN((wG8estW3HBUjnLE6SJKm74SK3NnO78wWCyrmBG6ghWPBwujw6BqHddYtGUW3kkljhUGrmJrdcf57u1KsoJTydHrmJrUag1PM4TSkKtfGHIfW6KsM4jKMGVTdGdivSzLUDJPjkwAhSHQeVp0n2Ss3CzzfasN((MBYdcvrYFNVVTdGzZkD7M0qcTOlFBPScaPtFFlqEcPj47Wn3KMspD2rsMDCwY7ZU9DElyoSiMnqDJd40nlQel9T4uQKI8fdQm2cap1yeJWOrYJfgXmgLXwSHkiovfKhJyegn62oaoGuXMv62nMMOyPDWgQs8(q3yZkDZLtaIlyShJyGoRK)MBYdcvrYFNVVTdGzZkD7M0qcTOlFBzcqCbJ9fd6Ss(BbYtinbFhU5M0u6PZosYSJZsEFwxDN3cMdlIzdu34aoDZIkXsFdkCyqEc0f(wrzj5WfmIzmACmYfWOffTPqQiS8S8szfasN(gJwTcJYylaC5LYkaKo9TSGxmOfsn1y0A32bWbKk2Ss3UX0eflTd2qvI3h6gBwPBUSScaPtFFZn5bHQi5VZ332bWSzLUDtAiHw0LVTuwbG0PVVfipH0e8D4MBstPNo7ijZool59zz478wWCyrmBG6ghWPBwujw6BqHddYtGUW3kkljhUGrmJrDQKIA5jk19K8sSXOTgBmkijyeZye5AdflleS8CqJ22vBFBhahqQyZkD7gttuS0oydvjEFOBSzLU5YYkaKo99n3KheQIK)oFFBhaZMv62nPHeArx(2szfasN((wG8estW3HBUjnLE6SJKm74SK3NDSUZBbZHfXSbQBCaNUzrLyPVbfomixkjDpL(IqDlQztfjKql6YYHlyeZyeXykg2urlQegTfgbfomixkjDpL(IqDlQztfjKql6YYkQMcU)2oaoGuXMv62nMMOyPDWgQs8(q3yZkDZLLvaiD67BUjpiufj)D((2oaMnR0TBsdj0IU8TLYkaKo99Ta5jKMGVd3CtAk90zhjz2XzjVpRJ35TG5WIy2a1noGt3KwjL)gpR0y7AmrLjmIbcf56yugBXgQOtnXBVR52oaoGuXMv6MjQmHrmqOixhJYyl2qfDQjE7VX0eflTd2qvI3h6gBwPBmLAngjDSfaog5Ik89n3KheQIK)oFFBhaZMv6MjQmHrmqOixhJYyl2qfDQjE7VjnKql6Y3IPwxKXwa4fAHVVfipH0e8D4MBstPNo7ijZool59zDXVZBbZHfXSbQBCaNUzrLyPV5cyuNAI3YLeCyTGlLmXtinbJrmJrqHddYtu2cUufHlYHlyeZy04yKlGrDQjElRc5ubyOybSoPKjEcPjymA1kmkoLkPiFXGkJTaWtngXimAwEBmA1kmkcaAyW6C5iOcf6BbGlROAk4EmAlmABjy0AyeZy04yuqy0yIrXPujf5lguzSfaEQXO1WigcJghJMhHrmeg5xiTUyk9nHrRHrBHrraqddwNlhbvOqFlaCzfvtb3JrJbgfegTAfg1PskQLBrLkAqbSGWOTWOTVTdGdivSzLUDJPjkwAhSHQeVp0n2Ss3yGqryKd6033CtEqOks(789TDamBwPB3KgsOfD5BdcfvaPtFFlqEcPj47Wn3KMspD2rsMDCwY7Zol5oVfmhweZgOUXbC6MfvIL(wNAI3YLeCyTGlLmXtinbJrmJrqHddYtu2cUufHlYHlyeZy04yKlGrDQjElRc5ubyOybSoPKjEcPjymA1kmkoLkPiFXGkJTaWtngXimAw2vy0Qvyuea0WG15Yrqfk03caxwr1uW9y0wy02sWO1WiMXOXXOGWOXeJItPskYxmOYyla8uJrRHrmegnogn7igXqyKFH06IP03egTggTfgfbanmyDUCeuHc9TaWLvunfCpgngyuqy0QvyuNkPOwUfvQObfWccJ2cJ2(2oaoGuXMv62nMMOyPDWgQs8(q3yZkDJbcfHroOtFFZn5bHQi5VZ332bWSzLUDtAiHw0LVniuubKo99Ta5jKMGVd3CtAk90zhjz2XzjVp788DElyoSiMnqDJd40nlQel9TXXiOWHb5iOcf6BbGlhUGrRwHrqHddYQqovagkwaRtk5WfmA1kmckCyqwWJjVjLVyqdwx23zSegXimkimA1kmQtnXB5QqPaQcrnLIKjEcPjymAnmIzmkvTyiJT8YeG4cgxOiiGIlt8estWyeZy04y02y0yIrXPujf5lguzSfaEQXO1WigcJMdcJ2cJIaGggSoxocQqH(wa4YkQMcUhJgdmYvy0QvyuNkPOwUfvQObfWccJ2cJMLCBhahqQyZkD7gttuS0oydvjEFOBSzLU5YjaXfm2JrmqNvYFZn5bHQi5VZ332bWSzLUDtAiHw0LVTmbiUGX(IbDwj)Ta5jKMGVd3CtAk90zhjz2XzjVp78O78wWCyrmBG6ghWPBwujw6BJJrqHddYrqfk03caxoCbJwTcJGchgKvHCQamuSawNuYHly0AyeZy04y02y0yIrXPujf5lguzSfaEQXO1WigcJcscgTfgfbanmyDUCeuHc9TaWLvunfCpgngyKRUTdGdivSzLUDJPjkwAhSHQeVp0n2Ss3C5eG4cg7XigOZk5V5M8GqvK8357B7ay2Ss3UjnKql6Y3wMaexWyFXGoRK)wG8estW3HBUjnLE6SJKm74SK3NDoO78wWCyrmBG6ghWPBwujw6BXPujf5lguzSfaEQXigHrJKDfgXmgfbanmyDUCeuHc9TaWLvunfCpgXimAuq32bWbKk2Ss3UX0eflTd2qvI3h6gBwPBUCcqCbJ9yed0zL83CtEqOks(789TDamBwPB3KgsOfD5BltaIlySVyqNvYFlqEcPj47Wn3KMspD2rsMDCwY7ZoV9DElyoSiMnqDJd40nlQel9TXXOo1eVLh0zLkwYoojt8estWyeZyugBXgQG4uvqEmIryuqy0Ay0QvyugBXgQG4uvqEmIryKRUTdGdivSzLUDJPjkwAhSHQeVp0n2Ss3yGoRKVvIs0n3KheQIK)oFFBhaZMv62nPHeArx(2GoRKVvIs0Ta5jKMGVd3CtAk90zhjz2XzjVp7SRUZBbZHfXSbQBCaNUzrLyPV1PskQLNOu3tYlXgJ2ASXOGKGrmJrKRnuSSqWYZbnABxT9TDaCaPInR0TBmnrXs7GnuL49HUXMv6MfbQ40n3KheQIK)oFFBhaZMv62nPHeArx(MpcuXPBbYtinbFhU5M0u6PZosYSJZsEF2zg(oVfmhweZgOUXbC62oaoGuXMv62nMMOyPDWgQs8(q3yZkDJbcfbLA9n3KheQIK)oFFBhaZMv62nPHeArx(2GqrqPwFlqEcPj47Wn3KMspD2rsMDCwY7Zopw35TG5WIy2a1noGt32bWbKk2Ss3UX0eflTd2qvI3h6gBwPBweOIt3CtEqOks(789TDamBwPB3KgsOfD5B(iqfNUfipH0e8D4MBstPNo7ijZool597B2cffPw4ILTaWpldh0n3KMspD2rsgXWZJKWWYZV)b]] )

    storeDefault( [[SimC Frost: precombat]], 'actionLists', 20261206.1, [[diJVcaGFvLoivLfkcpuenrQICrrLnQk0jPkDtIStkgQOQAPQWtbtvK2QQKVsvudtuogrTx0Fvr1Gvv1HfwmuEmunziUSYMvr6ZQOmAiLttPDjQIxRk1SPYTjz3e(TKHtvyzqYZur00ufmDPUovvBxvLVlQsBds15vfTEvewNOQmovfpxLwoPMYmLGN2PHFxZeeoMBXD0Gkdf6YOYqppYemHAeaRk53)pQRBNVV)9qp8sHfnbF4TTexMsJmtjiviVcTjuJaHCIaZneMGqs0g(BP63ut0eJGpmRZ2pjK3ON(85MAIoCeo2T8RX3LPSjCm3I7ObvM8h5mcsfIjuJabtOgbph90F)NZn1eD4i4vGyXJU0eeLySPbftjiviVcTjuJaHCIaZneMGqs0g(BP63ut0eJGpmRZ2pjOSADPp3QIZgHJDl)A8DzkBchZT4oAqLj)roJGuHyc1iqWeQrqYQ1L(7FVQ4SrWRaXIhDPjikXytZjzkbPc5vOnHAeiKteyUHWeesI2WFlv)MAIMye8HzD2(jbpQ2wcch7w(147Yu2eoMBXD0Gkt(JCgbPcXeQrGGjuJq(R2wccEfiw8OlnbrjgBAEGPeKkKxH2eQrGqorG5gctqijAd)Tu9BQjAIrWhM1z7Neovx3gRCnHJDl)A8DzkBchZT4oAqLj)roJGuHyc1iqWeQr4rDDBSY1e8kqS4rxAcIsm2SjaEmCB4SNiABjOb9hytca]] )

    storeDefault( [[SimC Frost: default]], 'actionLists', 20261206.1, [[d4t7faGFkoiPyHuP6Hk0eHG0fjvAJkOHbPoSkNKGA(qu(SIYmHiDtLYobA0kQwNcSjiPwkH8uutLaJJkLTsQQVcbXTf66amDv9CIwovTmfXEL(Rs1HGa1IivSyQ4XcMSsUmYMjuJccvNccPtd6ya61KQmBs2fP0UH63IgovYXHa6zqiMgeHRbb12GKSDfPVtqgpekNhsSEiqMher3dIQ9bbyWu6cSckJqjXha1x3llIu0jPcob9eubCcAuPfyzWlsLzyC0yh6t5pWyxK4dG6lRj8WelRGccSckVLl9pp4fPYL1fFokAvNYJZPGEB5uks4VoL14avWhLYHea(jV0fPuLfrYeGpqYkOFzrKIojvWjOb6gq0L3Yf4fPYLbVivEmbGFYlDrkvzHXly4(0xgNyQFbNubL3YL(Nh8Iu5Y6IphfTQ7LhNtb92YPuKWFDkRXbQGpkLHbAxD4avMdEORVmc2yDaiwSwXq8mYl3tX7I9P81cWLXIAJ1LNMUplS0cuRyfaVhLYIizcWhizf0VSisrNKk4e0aDdi6YB5c8Iu5YGxKklCGmwKE4avwy8cgUp9LXjM6xqePckVLl9pp4fPYL1fFokAvNYJZPGEB5uks4VoL14avWhLYpms7cDExL5Gh66l7aqSyToQmxkaYx7kfcBSO2yrCJ1bGyXAjeB(bq(WeRDLcHnwKHmJLqGaGUCrlTY5NFTNI3)50oHy568glIASO2yrCJnKPALcH1cdOSpLGyPwpfpiwASiPXc0yrgYm2)8ZOx7dJ0(N7lizSiPXIWOnweTSisMa8bswb9llIu0jPcobnq3aIU8wUaVivUm4fPYcGrYyriN3vzHXly4(0xgNyQFbrIkO8wU0)8GxKkZW4OXo0NYFGXgYuTsHWYY6IphfTQ7LhNtb92YPuKWFDkRXbQGpkLdNsTFHhM4Dfu(L14NjlJViHCDyyC0yh6t5pWydzQwPqyPoLfrYeGpqYkOFzrKIojvWjOb6gq0L3Yf4fPYmmoASd9P8hySHmvRuiSSm4fPYJNszSAcpmXglsHYVSW4fmCF6lJtm1VGiCfuElx6FEWlsLzyC0yh6t5pWyVKkRl(Cu0QUxECof0BlNsrc)1PSghOc(OuoCk1(fEyI3vq5xwJFMSm(IeY1HHXrJDOpL)aJ9ssNYCWdD9LVWdNs7eMIqsASiaKBSiszrKmb4dKSc6xwePOtsfCcAGUbeD5TCbErQmdJJg7qFk)bg7LuzWlsLhpLYy1eEyInwKcLFzHXly4(0xgNyQFbrvfuElx6FEWlsLzyC0yh6t5pWyLq8mfvwx85OOvDV84CkO3woLIe(Rtznoqf8rPC4uQ9l8WeVRGYVSg)mzz8fjKRddJJg7qFk)bgReINPiDklIKjaFGKvq)YIifDsQGtqd0nGOlVLlWlsLzyC0yh6t5pWyLq8mfvg8Iu5XtPmwnHhMyJfPq5xwy8cgUp9LXjM63Vm7IcWtbrq3dtCbrfs0Vfa]] )

    storeDefault( [[SimC Frost: aoe]], 'actionLists', 20261206.1, [[deK4kaqifvPwKIQYMujLrPaKtPaIDrbdtL6yu0YOuEgsLmnfaxtrv12qQOVPOkmoe05uavRtLunpvs09uaPdQGwOc5HuOjQauxeb2Oc0hvuLCsfQvQakZePsDtkzNc9tvsQLIOEk0urOTIe9vfvr7L8xezWI0HvAXs1JfmzvCzWMvKpJu1OrcNMkRwLeEnLQzlQBtv7gLFlz4kklhvpxktxvxhjTDKY3vjjNxLy9kQmFKkSFrSmfrHdyyAPMFnsizidBdu02Tn6002nDAWuyC9Gq05nMKoiVA)1ts3ceom8UI1erfnfrHw1HYLhxpiuibSTNHJgj0ifqWUvrd8a7vx4WUl7(lcN4v77v(fIbUB2lCghOrQMMirF4y4Q2h4KUc4fsgAfvEaAIOEHKHmSnqrB3MeAEl0QoX1dcfgxpiCqE1(ELFHJzhxy)IlKvmqVI2erHw1HYLhxpiuibSTNHJgj0ifqWUvrd8a7vx4WUl7(lcN41CaJuX7cjdTIkpanruVqYqg2gOOTBtcnVfAvN46bHcJRheoiVMdyjPxnVlCm74c7xCHSIb6vKUerHw1HYLhxpiuibSTNHJgj0ifqWUvrd8a7vx4WUl7(lc7z3CZT8JqYqROYdqte1lKmKHTbkA72KqZBHw1jUEqOW46bHJYU5MB5hHJzhxy)IlKvmqVIdGik0QouU846bHcjGT9mC0iHgPac2TkAGhyV6ch2Dz3FryO8WtQ9f3lKm0kQ8a0er9cjdzyBGI2Unj08wOvDIRhekmUEqOXYdFsk(f3lCm74c7xCHSIb6vC(frHw1HYLhxpiuibSTNHJgj0ifqWUvrd8a7vx4WUl7(lcDbGeROTcjdTIkpanruVqYqg2gOOTBtcnVfAvN46bHcJRheooajPXI2kCm74c7xCHSIb6vKofrHw1HYLhxpiuibSTNHJgj0ifqWUvrd8a7vx4WUl7(lcVQ9boPRaEHyG7M9cNXbAKOpCmyAyIxTVx5pj9AjPDQttgMCm6bEJunrAIxT3q73G9K0RmjLUssVws68ojTtDAYqNVogPjoaZbgOotizOvu5bOjI6fsgYW2afTDBsO5TqR6expiuyC9GW55(apjDGbVWXSJlSFXfYkgOxX5Hik0QouU846bHcjGT9mC0iHgPac2TkAGhyV6ch2Dz3Fr4uMkNFrig4UzVWzCGgj6dhdMgGEX6v(tsPd6ijTtDAYqNVogPjoaZbgOolj9AjPdOK0zCGgj6dhdMgOpVb3Mj1M5SdjP0bDKKoJd0irF4yW0WeVAFVYFs6arizOvu5bOjI6fsgYW2afTDBsO5TqR6expiuyC9GWbZu58lchZoUW(fxiRyGEfjuefAvhkxEC9GqHeW2EgoAKqJuab7wfnWdSxDHd7US7ViCIxTNuV8DHyG7M9cpqN60KHjE1Es9Y3nWb)6yTK0RmjDdVRygCbGuEzbWWZxAqM078qs61ss7uNMmm5y0d8gPAI0eVAVbQZesgAfvEaAIOEHKHmSnqrB3MeAEl0QoX1dcfgxpiCqE1(K0rLVlCm74c7xCHSIb6vCGlIcTQdLlpUEqOqcyBpdhnsOrkGGDRIg4b2RUWHDx29xe6caP8YcGqmWDZEHDQttgMCm6bEJunrAIxT3a1zcjdTIkpanruVqYqg2gOOTBtcnVfAvN46bHcJRheooajP09YcGWXSJlSFXfYkgOxrZBruOvDOC5X1dcfsaB7z4OrcnsbeSBv0apWE1foS7YU)IqOxSELFHKHwrLhGMiQxizidBdu02TjHM3cTQtC9GqHX1dcjOxSELFHJzhxy)IlKvmqVIMMIOqR6q5YJRhekKa22ZWrJeAKciy3QObEG9QlCy3LD)fH0N3GBZKAZC2bHKHwrLhGMiQxizidBdu02TjHM3cTQtC9GqHX1dcNx5n42CskoZzheoMDCH9lUqwXa9kAAtefAvhkxEC9GqHeW2EgoAKqJuab7wfnWdSxDHd7US7ViCIxTVx5xizOvu5bOjI6fsgYW2afTDBsO5TqR6expiuyC9GWb5v77v(foMDCH9lUqwXa9kAsxIOqR6q5YJRheIoVXK0b5v7VEsQVObEG9cjGT9mC0iHgPac2TkAGhyV6ch2Dz3FryyZzsB4DfJu21EHd503eYwpmqNp05nMKoiVA)1ts9fnWdSF(esgAfvEaAIOEHKHmSnqrB3MeAEl0QoX1dcrN3ys6G8Q9xpj1x0apWEHX1dcnU5Cs6WW7kwskD7AVWXSJlSFXfYkgOxrZbqefAvhkxEC9GqHeW2EgoAKqJuab7wfnWdSxDHd7US7VimumGunrku5JqYqROYdqte1lKmKHTbkA72KqZBHw1jUEqOW46bHglgKKE1tjPgR8r4y2Xf2V4czfd0RO58lIcTQdLlpUEqOqcyBpdhnsOrkGGDRIg4b2RUWHDx29xe6caP8YcGqYqROYdqte1lKmKHTbkA72KqZBHw1jUEqOW46bHJdqskDVSaiCm74c7xCHSIb61leNbb3MDZTVRyksNdGEj]] )

    storeDefault( [[SimC Frost: cooldowns]], 'actionLists', 20261206.1, [[d8dYgaGFummfCqfYcfHhcGjsQsUikXgjGCAu9kusYjfjRurjUTqZeLuCtsStr9tusyOeiogPSua9uKPQixfLuARkQwhkj1Yj67KQA7KKRdrth0ZfSxQ)cHbdPdR0Ij0JLyYsAtKQuBMG8zrQrtsTkus0QvusVwHA2aTlr0UH63snCfflJu5zkkLPrG01ia2gPk(gbOXbqNJaQZJsTEfLQ5rGA(eu7dLuDzvBnpzsVUqlsqOtyc4b)gUZ6g0PhnDd6jPMP8gVjIhbGbvGKDaYQzqlDdwB9XbtJkqEJdEYznpzsPRZxzEJ3KjwWRi4RoHjau)YyLw1JhdTOPrICqoKTjjs8r0cHyMw)lnrfjFgOPs3G1wFCsEHncvNJdjLpUCCGbvWmOLnara5XZGkSWmOf1Rm9diesUfiVXlidkRZGQLuGzq1Bg0s3G1wFCsEHncvNJdjLpUCCGbL1zq1gyqfwygurKcjusEHncvNJdjroddQWcZGcxz6dtc5XJa2iQ8ZGYQyqfagubZGwuVY0pGqi5wG8gVGmOSsguTbtaFOrklp4jdnb8GFd3zDdAaQnysPR5nEtMYB8MaIeFguwHqmOcsR)LMsHR8YcBPjCJVHoRZtMu668vM34nzIf8kc(Qtyca1VmwPv94XqlAAKihKdzBAMgYBSjQi5Zanv6gS26JtYlSrO6CCiP8XLJdmOcMbvJbvyHzqHRm9HjH84raBev(zqfmdQaoyc4dnsz5bpzOjGh8B4oRBqdqTbtkDnVXBYuEJ3KG0qEJnLcx5Lf2st4gFdDE28KjLUoFL5nEtMybVIGV6eMaq9lJvAvpEm0IMgjYb5q2M4f2iuDooyc4dnsz5bpzOjGh8B4oRBqdqTbtkDnVXBYuEJ3uQcBg05NJdMsHR8YcBPjCJVHolOEYKsxNVY8gVjtSGxrWxDctaO(LXkTQhpgArtJe5GCiBtrUu2se84M(Ma(qJuwEWtgAc4b)gUZ6g0auBWKsxZB8MmL34nPWLYwYGMkUPVPu4kVSWwAc34BOZcGNmP015RmVXBYel4ve8vNWeaQFzSsR6XJHw00iroihY2eYWrWHpgmb8HgPS8GNm0eWd(nCN1nObO2GjLUM34nzkVXBI1godAk4JbtPWvEzHT0eUX3qN1JNmP015RmVXBYel4ve8vNWeaQFzSsR6XJHw00iroihY2Kiy3vecHuY2eWhAKYYdEYqtap43WDw3GgGAdMu6AEJ3KP8gVPeGDxzqfiKs2MsHR8YcBPjCJVHolGEYKsxNVY8gVjtSGxrWxDctaO(LXkTQhpgArtJe5GCiBtIxgUCmhN2eWhAKYYdEYqtap43WDw3GgGAdMu6AEJ3KP8gVPexgUCmhN2ukCLxwylnHB8n0za9KjLUoFL5nEtMybVIGV6eMaq9lJvAvpEm0IMgjYb5q2MwzzXhbSLYJHMa(qJuwEWtgAc4b)gUZ6g0auBWKsxZB8MmL34nnsww8zqNAP8yOPu4kVSWwAc34BOZcSNmP015RmVXBYel4ve8vNWeaQFzSsR6XJHw00iroihY2eipTAyaXSISMoEm0eWhAKYYdEYqtap43WDw3GgGAdMu6AEJ3KP8gVjwdpTAyGbDwqwthpgAkfUYllSLMWn(gAOjAMx4liF2xiVXoRhb1qBa]] )

    storeDefault( [[SimC Frost: movement]], 'actionLists', 20261206.1, [[dedZbaGFQ0bLqluI8qjyIOICrkWgrvCsjXnLu7uulvQ8uvtvkTvuvggvCmKABsu7L8xuvnyk1HvAXi5Xu1KHYLbBwQ6ZusgnQsNgX5rL61uKzl42cTBu(nKHljTmPy5q10qL00vCDkX2PO(oQe7IcTokPwpQGXrb9Cr2hQO2eQqlA1QZjOFTegvsVdcWMaLBCAkt34u2iTEEJG(jXcU28GJsJ1U2rKzicSrVOFiiwsTktRw9AegFlEEJGUUbSLkayIsVaVG3unYmeb2ik9IuKaz4wNkqyM0VhNuD0Nf3kymIrsZY8GRnNDTPD07GeYcUhsQvJEheGnbk34qBiTJEnclVrqxpVrqVuGWmPxHHr87GW1zigOr5g1QxJW4BXZBe01nGTubatL0lWl4nvJmdrGnIsVifjqgU1jEG)(acs63JtQo6uw67ns8a)9beKmIH4cZ1MJU2rKzcZk9oiHSG7HKA1O3bbytGYno0gs7OxJWYBe01ZBe0R4bxBEciiPxHHr87GW1zigOrJ(RcEYgiCyhcIPCzUQrc]] )

    storeDefault( [[SimC Frost: single]], 'actionLists', 20261206.1, [[dq0craqiQqArubYMufAuubXPOcOxrfO2fvzyQshJkTmQONre00OcLRreW2ic13OcsJdbDoQGY6OcvZdur3JiK9ru4GiWcbfpuv0ePcqxeHSrqL(ivaCsqvRKiqntqf6Muv7uv9tqfSue1trnvezRerFLiq2R4VKQbRuhwLflvpMIjdYLH2mP8zIsJgH60KSAQq8AjXSL42sz3i9BfdNOA5eEoLMoW1LuBNi9DIIgpvq15LKwpO08vfSFLCCdPWoGO2vxabMWKXcEwmFNVoLyxNVsSNB4)1WWSQ9CTHRySahFTTkQSfmmbgGAO2qkF3qkS)aj5j(xddhMi61liuGj8tIrtf)rk2qki9We0vffOAyLb1PJ0lmBek5GWqyVwtZtMkkafwDdXQsXRwEyYODQfg0gsbeMmwWZI5781Lq33W(d0)Ay4W)RHHH3GR9FKEHHNcPmhyeHPdfdiFNHuy)bsYt8Vggomr0RxqOat4NeJMk(JuSHuq6HjORkkq1WAIXc6tbeMncLCqy5cuQ(OPPlRbYtMhaf6occctgTtTWG2qkGWKXcEwmFNVUe6(g2FG(xddh(FnmmCfJf0Ncim8uiL5aJimDOya5lHHuy)bsYt8Vggomr0RxqOat4NeJMk(JuSHuq6HjORkkq1WY8aOq3rqqy2iuYbHLlqP6YAG8C90eJf0NcyTFCT71AAEAkQSOWQpA6AIXc8SGZuzTHZ1wcx7hxBhDT71AAEDXPO6AceHf9QLhMmANAHbTHuaHjJf8Sy(oFDj09nS)a9Vggo8)AyyjOdGI1wcgbHHNcPmhyeHPdfdiFhlKc7pqsEI)1WWHjIE9ccfyc)Ky0uXFKInKcspmbDvrbQgwCv1hnDnXybHzJqjheUxRP5Pmv1LIkQ1Rw(A)WdRTzMc0itQNYuvxkQOwpb2of1U2YyTpdqnupXvvF001eJf4zMPanYKU2pU29Annprnf1hnD5JmrHh0itAyYODQfg0gsbeMmwWZI5781Lq33W(d0)Ay4W)RHHjFvxB4G2AdxXybHHNcPmhyeHPdfdiFjqif2FGK8e)RHHdte96fekWe(jXOPI)ifBifKEyc6QIcunSwPwiQgMncLCqy5cuQUSgipxpSp0(uaR9dpS29AnnVU4uuDnbIWIE1Yx7hxBhYAlxGs1L1a556jB5mQROBLRQGR9dpS2YfOuDznqEUEAIXc6tbS2pU2oK12rxBWvqkWt2Yzuxr3kxvb9q61li0A)WdRDVwtZtzuMcA9SGZuzTHtjATDS1(HhwBZmfOrMupnXals1hr3tGTtrTRnCkrRT77A)4ABrGEFO1wpGcfoF1Dk3S2YyTFxBh4A7adtgTtTWG2qkGWKXcEwmFNVUe6(g2FG(xddh(FnmmCl1cr1WWtHuMdmIW0HIbKVehsH9hijpX)Ay4WerVEbHcmHFsmAQ4psXgsbPhMGUQOavdRjgyrQ(i6HzJqjhe2Ia9(qRTEafkC(Q7uUzTLXA)U2pU29Annpnfvwuy1hnDnXybEc8mG1goxBjmmz0o1cdAdPactgl4zX8D(6sO7By)b6FnmC4)1WWWvmWI01goi6HHNcPmhyeHPdfdiFhAif2FGK8e)RHHdte96fekWe(jXOPI)ifBifKEyc6QIcunCVOGf2tafMncLCqyZzb6avdxBjATFx7hx7ZausrDKInfAxBzS2UR9JRDVwtZttrLffw9rtxtmwGNapdyTHZ1wcdtgTtTWG2qkGWKXcEwmFNVUe6(g2FG(xddh(FnmmmffSWEcOWWtHuMdmIW0HIbKpHHuy)bsYt8Vggomr0RxqOat4NeJMk(JuSHuq6HjORkkq1WAIXc07tRhMncLCqyiSxRP5PjglqVpTUNaBNIAxB4CTpdqnupLb1lh1GEaXjfl6avdx7hx7ETMMNMIklkS6JMUMySaVA5HjJ2PwyqBifqyYybplMVZxxcDFd7pq)RHHd)VgggUIXcwByMwpm8uiL5aJimDOya57WcPW(dKKN4FnmCyIOxVGqbMWpjgnv8hPydPG0dtqxvuGQHvguVCudgMncLCq4ETMMNMIklkS6JMUMySaVA5HjJ2PwyqBifqyYybplMVZxxcDFd7pq)RHHd)VgggEdU2WXJAWWWtHuMdmIW0HIbKV7Bif2FGK8e)RHHdte96fekWe(jXOPI)ifBifKEyc6QIcunm2hAFkGWKr7ulmOnKcimzSGNfZ35RlHUVH9hO)1WWH)xddtuFO9PacdpfszoWicthkgq(UUHuy)bsYt8Vggomr0RxqOat4NeJMk(JuSHuq6HjORkkq1WAIbwKQpIEyYODQfg0gsbeMmwWZI5781Lq33W(d0)Ay4W)RHHHRyGfPRnCq0ddpfszoWicthkgq(UodPW(dKKN4FnmCyIOxVGqbMWpjgnv8hPydPG0dtqxvuGQHvguNosVWKr7ulmOnKcimzSGNfZ35RlHUVH9hO)1WWH)xdddVbx7)i9cdpfszoWicthkgq(Usyif2FGK8e)RHHdte96fekWe(jXOPI)ifBifKEyc6QIcunSzAiq3cgrlmz0o1cdAdPactgl4zX8D(6sO7By)b6FnmC4)1WWpNgcwBgmIwy4PqkZbgry6qXaY31XcPW(dKKN4FnmCyIOxVGqbMWpjgnv8hPydPG0dtqxvuGQH7ffSWEcOWSrOKdcFgGskQJuSPq7AlJ12DTF4H1UxRP5b7rPOTw3rMAbfR6zbNPYAlrRTeyTFCT71AAEWEukAR1DKPwqXQEcSDkQDTLXABolqhOAyyYODQfg0gsbeMmwWZI5781Lq33W(d0)Ay4W)RHHHPOGf2tafgEkKYCGreMoumG8DLaHuy)bsYt8Vggomr0RxqOat4NeJMk(JuSHuq6HjORkkq1WAIXc6tbeMncLCq4ETMMNMyGfP6TZA9ey7uu7AlJ1gD4OPgG6avdxBh8AFgGAOEYwoJ6k6w5QkOh6Wrtna1bQgU2o41(ma1q9KTCg1v0TYvvqpG4KIfDGQHR9JRTJU29AnnVU4uuDnbIWIE1Yx7hxBWvqkWt2Yzuxr3kxvb9q61liuyYODQfg0gsbeMmwWZI5781Lq33W(d0)Ay4W)RHHHRySG(uaHHNcPmhyeHPdfdiFxjoKc7pqsEI)1WWHjIE9ccfyc)Ky0uXFKInKcspmbDvrbQgw2Yzuxr3kxvbdZgHsoiSzMc0itQNMyGfP6JO7jW2PO21wgRT77A)WdRTJU2weO3hAT1dOqHZxDNYnRTmw73WKr7ulmOnKcimzSGNfZ35RlHUVH9hO)1WWH)xdd7auoJ6kRnlxvbddpfszoWicthkgq(Uo0qkS)aj5j(xddhMi61liuGj8tIrtf)rk2qki9We0vffOAynXyb9PactgTtTWG2qkGWKXcEwmFNVUe6(g2FG(xddh(FnmmCfJf0Ncim8uiL5aJimDOya57syif2FGK8e)RHHzv75AdxXybo(A3gPydPGWerVEbHcmHFsmAQ4psXgsbPhMGUQOavdBUsr)ma1q1lklimbczTHPxdLiheRApxB4kglWXx72ifBif4GctgTtTWG2qkGWKXcEwmFNVUe6(g2FG(xddZQ2Z1gUIXcC81UnsXgsbH)xdd)8kL1Madqn01goQSGWWtHuMdmIW0HIbKVRdlKc7pqsEI)1WWHjIE9ccfyc)Ky0uXFKInKcspmbDvrbQgUxuWc7jGctgTtTWG2qkGWKXcEwmFNVUe6(g2FG(xddh(FnmmmffSWEcOWWtHuMdmIW0HIbKVZ3qkS)aj5j(xddhMi61liuGj8tIrtf)rk2qki9We0vffOAyLb1lh1GHjJ2PwyqBifqyYybplMVZxxcDFd7pq)RHHd)VgggEdU2WXJAWWWtHuMdmIW0HIbeqywoAuxrb7budnFj2Xciba]] )

    -- HekiliTauri: displays

    storeDefault( [[Frost AOE]], 'displays', 20261206.1, [[dOtSgaGFsLdsvTqPQhkLmrPaxuQSrOYhLIAKqP6KqvVekLzQO4Mij2jL(PImuuzPKsEkyQQQRIK0wjLsdhH1QOunnPqUoIgguSxX0vAWKQoSKfJupgftMuCziBgv9zvPrJsNMKZtLETuKBjf0Uuuk7MWVv5yuXXrs9mfL8CIUMuO2gPuTDK47uLXdLSosPy9sPwofltr1TvfZwHJt(bKQhIbYFQl25bKSNhhLU0hOgeSL)WRCLCu4I1jqniyRFzErlhfUyDcqpuTB38488hJqhWuIxulwettPpqn8kxjhfU0haiqmQAOAxR6eXQ9gfqYEETkIvDczOd0enUtSGQnkwN5bkst5lyyptG(P)FIkZ0H7hWGgbA1z)DAfqYEE4fAum1Egz6d4oXZlr7VmVOvglMapfw(K7flManr7lyyptG)eNw4Bg7)aynXZlr7VmVOvglMas2Zd(PpaZ9qxlhfUqhylZlAXDIfuTrX6mpqrAkQOeO0hOgeSvR7HUwokDX6eqYEEGNAzy97cDGI0uFxcuaAsE(asc0yGBus2w34m5h4nwNaMyDcuX6eGowNSbOMerI0GxOrXu7zKPpWJs4tUxSycizppokCPpqniyRFzErlhLUyDcSL5fT4oXgG7RtpucPo92YyoVaAHgOsIIDoM5A3zogTpBobWAINxI2wfXQoHmwmbEkSGFSobQHx5k5O0L(apkHFxSZka1KisKg8mNauTrX2imbimQNY4IN5eGQnk2gHjaHbXCp016Zntaq90sNECMtUAJo9egeZ9qxBa6HQD7MhNxOdqnPIPjTvjH1DGcqh4rjGFSyc4gBdNplmbQbbBbSNhhfUyDc4oXZlrlEHgftTNrglMaeg1tzCXDIfuTrX6mpGK98(L5fTY0hqYEE(K7f6aBzErlhfUqhqXCIz)UNyDACaj75bEQLH1NCV0hOtu0dKM0hG)eBaUVo9qjK60BlJ58cizppSHCPvcnkXRm9bykIvDc)H6veOvN93Pva3jEEjABveR6eYyXeaRjEEjAXwVmwNamfXQobUtSb4(60dLqQtVTmMZlGK988jnfEb)f6aAq8f5y95MjaOEAPtpoZjxTrNEni(ICSbS1dkaoZjxD69N6cqnjIe5puVIhKydWeWDINxIwS1lJTHobyUh6A5O0f6amfXQoHVGH9mb6N()jQeGAsejQbkdIzvNiGw4Bg7)aAusIr5(DjqbycuKMIQc1gGyuUitGgG4lYXM(aBzErlUtSW6oqbMO6Fg82UaBzErRVGH9mb6N()jQOf(MX(pGI5earXOeVX24autIirAAveR6eY0h4PWYVlwmbucnkMApJVGH9mb0cFZy)hGAsejsd26LPpawX2qNz14amfXQobUtSW6oqbMO6Fg82UautIirAWDIfuTrX6mpqniylG984O0fRta3jEEjA9jnvSyc0enUtSb4(60dLqQtVTmMZlGKang4gLKn0bWAINxIwFstflMamfXQobUtSGQnkwN5bWAINxIw8cnkMApJmwmbQbbB5p8kxjhLUyDc0enUtSW6oqbMO6Fg82UafPPWl4VVlbkanjpFGTmVOLJsxOdizpp)Uqhqq(GN5eYyDcqrjv0QHAD)UeOa0bkstbeOXaFdIftatjErFxcuGIwnuRBGAqWwTUh6A5OWfRt2ea]] )

    storeDefault( [[Frost Primary]], 'displays', 20261206.1, [[dOJSgaGFQWbLslKQ8qPWePQWfLQ2iu1hPQ0irsCsO0lrvXmPQQBIezNu6NkQHIulfvvpfmviDvKK2kQk1XKkRfjGzRWVv54iP2R46imyQOdlzXKYJrXKrvUSQ2mQ8zOy0O0Pj68KQxtvLBHQs2fsG2nHHbrdhrldcEgsOMgsqxdjQTrvrBhQ8DQ04HqRdjK1lfnDLEojlNIBRiNUGgaXyrgGAIN45H)eliB(X2HqaeN54u)YhpvSDb0N54u)YhpvS8vxaEsf5O0r1j)avGPcXwI9Ifzaf75sJJoEb8td)jwq28JTdHak2ZfqJxaTHSztFhNB7yeTak2ZfTmy(vfVa1GKTACtA1sJJo2UasMtqbUBk2okhyldMFXFIfw9XhyMQO(J12hqr(Jb(rPyBCJZe0aMy7cGj2UaAX2fOITlBaUtSbOrD4ekHYHtBzmNBaEpxrm2wA)daYPgoCI3CQLIC4K3ZveJnG2q2SPVJZnAbQHBPROXrhVa4KkPMCixDuDYpGwa)0WFInanQdNqjuoCAlJ5CdOypx(86AsbpPaJkEb0N54u)Iwgm)QIfzaQjEINhF8uXlWwgm)sJRpAbkctrjP4JxGPcran2UafHPaYFmW6JyrgGPix5jWFIfKn)y7qiWwgm)I)eBaAuhoHsOC40wgZ5gGAIN45HvWtYu7zuXlWwgm)I)eliB(X2Hqa9y5leOyKb2YG5xAC0rlG(mhN63gf5kpHkwKbkct1kyyptaVzu0zk5FpE0a1GKTAhULUIgxFSDbqCMJt9BJICLNqflYaut8eVpKMNzLNia)y9LkOb8td)jwy1hFGzQI6pwBFGjPOLyVyrgOgULUIgxF8cW)p(s9XIase8zhci9jfSla1esg)4BPcw9XhOcaKpJSgYM1kprS(KcdWCtA1sJJoAbinYPYOJ)eliB(X2HqasZZCtA12s7Faqo1WHt8MtTuKdNKMN5M0QnqVO0gpV4faXzoo1Vyf8Km1EgvSidOpZXP(fRGNKP2ZOIfzaf752Oix5jurlGI9Cbx5YW2sSx8cmjfaASiduds2QD4w6kAC0X2fyQqSTpwKb2YG53wbd7zc4nJIotj(X6lvqd4JNRigB8cqAKtLrhlZjazZpwkJmGTM(a4nNAD4K2iNkJEaQjEINhwMtaYMFSugza9zoo1VTeMkwKbykYvEc8NydqJ6WjucLdN2Yyo3ak5e54BN7JfHafHPOQqUbihL(Bcuds2cypxAC0X2fWucmpQo5hO0Kd5QhOgKSfAzW8lnU(y7cG4mhN6x0YG5xvSidOi)Xa)OuSrlGPey(gSpJFXlGI9CXk4jzQ9mQ4fqk4jzQ9mTcg2ZeGFS(sf0a1GKTqldMFPXrhBxGjPOTpwkoGI9Cbx5YW22hVasMtaKfJuGjwkhqXEU046Jxaf752sSx8cuds2cypxAC9X2fGAIN451Oix5juXlqrykuDYpGgbhxGAqYwnUjTAPX1hBxaMBsRwAC9rla1epX3oKyetVydWeOimfwb3HQt(b0i44c4NwRGH9mbqNP5hRVubnGI9CB7JxaMICLNa)jwy1hFGzQI6pwBFabXewMtOILcdy(rGg9w0E(dWuKR8eTdjgrGg9w0E(dWuKR8eTcg2ZeWBgfDMsbqCMJt9BlHPIfzaf752sykScUlAztaa]] )

    storeDefault( [[Fire AOE]], 'displays', 20261206.1, [[dOJRgaGFsYbPQwOI8qPutukWfLkBeQ8rPOgjukNejEjuQMPuKBIK0oP4NsvdfvwkjQNcMQQ6QKi2kjsTCkTwvH0XOIBjfQHPkTxX1r0GjPoSKfJIhJutMeUSkBgv9zOy0O0PjCEQYRvfmBf2LQqSBI(nKHJWXrs9mKettvOUMuiBtkOTdv9DQ04HswhjswVuY0v65KAzQIUTI64KFGI0wuK8OVhXfGHKNpGKCMcnsQJXjqrAlLifBaIr5D2a1GGT8hULNMdpxmobMfs)UyOsaS65513I9jDmobQbbBbSixo8CX4eWlMg)KkVbAWXxKJntbaIJwudrRAfizmnKkbWQNNxF7VSyUvhZBac7rJMzQ1NRPaGyUTk14e2tPuPMWE0OzMAd41ZZRV9xwm3QJ5nGIJVihRpxtbaXCBvQXjSNsPsTIJVihBGhy8L0SiBGFpNYuAgB)autkOFqPfAy9gxaMafPTaIBmO0GyEdOjUXa3O0SHjaDrScK0FiWid0UZ87uoWwwm3Idjxq06IX5zGAqWwalYLdFxmob0SixFsBrrYJctanlYTDrScKuhMaAwKl8Zua6IyfijoKCbrRlgNNbm18faNWEQu733fGAYJ8uqrQqqxlYQZuGTSyUfhsUb4(QudLuRsTPSwKBaTyMyC(9DX8mGM4gdCJsZ2gnq28duX4eWgJtamX4eGjgNSbQbbB9llMB5W3fJtaBjXCFpIlqXigI1lqrARVhXfGHKNpGMf5srQqqxlYQZuaQjpYtboKCbrRlgNNbOM8ipfTlIvGK6mfGAYJ88hcmY5tUbOdO8nUsFX889zdDE(2WhXjWSq6tUOyEdqJMzQLdpxycudc26xwm3YHNlgNa0OzMA5W3fMay1ZZRVTDrScKuhZBacRyUSEuOrsq06I5XVbMlSGFmobOM8ipfyFsNPaZcj8J5nqniyR2OzMA5W3fJtaS65513srQqqxlYQJ5naDrScKehsUW6nUa9k53eftxaMHOvRMhix)Ximbesfc6ArwFjnlYgqzknJTFG5clFYffZBGA4wEAo8CzkGMf5I9ZJriviKy0zkGMf5(llMB1zkG9gbA3z(DkhWRNNxFRpPTI5naw9886B9jTvmVbe0i5JIqZX40OaAwKl4kwAwFYfLPaDYIzCkYuaEKCdW9vPgkPwLAtzTi3amdrRwnpqUHjGxppV(wSpPJPXob0Six)UWeWwsmxB2J(HmfGUiwbs6lPzr2at9)Fpvd8adoKCdW9vPgkPwLAtzTi3aE9886BPiviORfz1X8gOgeSL)WT80C47IXjWdm4qYfeTUyCEgqqJKarrlKyIPrbksBrvH8YuanlYfCflnRFxycOzrUC47YuaVEEE9TTlIvGK6yEdqxeRajXHKBaUVk1qj1QuBkRf5gGAYJ8AGWE0RajdOmLMX2pGMf5YHNltbMlS87I5nawX0yhQ0OaBzXClhEUWeqHqtmkVVhXfGoWwwm3Idjxy9gxGEL8BIIPlqniyR2OzMA5WZfJtaQjpYtbfAKeeTUyE8BacRyUSE4qYfeTUyCEgOiTLVKMfzdm1))9uTPoC)apWGdjxy9gxGEL8BIIPlqnClpnh(UmfyllMB5W3fMaBzXCRVKMfzdm1))9uvzknJTFa8cTGrmeR33J4cWeqZIC9jxuyYMa]] )

    storeDefault( [[Fire Primary]], 'displays', 20261206.1, [[dOZRgaGFQWbLslKQ8qPWeju6IsvBeQ8rQQmsKeNek9sKKMjvvDtcf7Ks)urnuuAPeQEkyQQQRIezRibz2kSwKanmvPHJW1qIAVIRJObtfDyjlMepgPMmHCzv2mbFgkgnkonQopj9AQkDlKqTlKGA3e9BihtQCCKupJQctdjGPR02OQOTdv9DQ04vfToKqwVu0ZPy5KAzQc3wroD5hOgemv7WTunS47JTlWu9STp23aQZccMBPQNjwkUlWZzbbZTu1ZeBxaFvWHKlSQJlWmL((J12hOgemfWGCzX3hBxGjUSLCrX(gWxfCi5c8MxSDpcSLgZTTsAgKoG38)plgXX6hv(bi08PsRILgjbEZlwk)gOi1fLK8naXOupDGAqWuTd3s1WINn2Ua(QGdj3aSFhoHsAC40wAnYnWexc)yFd4RsRKMbPd8NzfhRFu5hqDwqWC7V0yU1e7Ba6Iy5ijoKCbEZl2UhbOrtk1YIVpkbOlILJK4qYfw1XfyMsF)XA7dOglf)WhVbmmixQEQkCPiUeJjEbOMKt7lfIBGvDCbQaggKl4YxAMwYffVapNfem32sQRyFdi(nUYCX(49Hp7E86tkCxa1zbbZTTK6k23afPUedxEXlaEUHRWh8v9RsCbucmXLT9X6JaBPXCloKCdW(D4ekPXHtBP1i3autEKNOgfXYrst8cyyqUGlFPzA7JxGA4wQgw8SXlGTMUa446ZHtwnFQ0QbEoliyUfRueNUwK2e7Ba1zbbZTyLI401I0MyFdOm4nB63a5gLa9YszCIIxGAqWunqtk1YINn2UagIBmWnkdtd0aPZpaMy7cOeBxGk2Ua6y7YgWqCJbUrzyIsacnFQ0Q4qYf4nVy7EeaioAEn4nRLJKX6tFeOgem1V0yULfpBSDbmmixSsrC6ArAt8cuK6cRua9vjUakKccb2sJ5wCi5c8MxSDpcuK6ciUXaRyJ9nGHb5c)4fGUiwos2kPzq6aEZ))Syc8CwqWCBJIy5iPj23aI4gIrP(vjUavac9rJMuQTL1)aaFQHdN446JIC4KqF0OjLAdmvpBjxuSVb40ijqu0CjMyPCaDjXCFvIlqPWh8vna1Kh5jIQEM4fylnMBzXZgLaggKllE24fWWGC)LgZTM4fWWNigx7CFSpciGKBa2VdNqjnoCAlTg5gq0juKJTL1)aaFQHdN446JIC4u0juKJna1Kh5jchsUaV5fB3JafPUAL0miDaV5)Fwm(3J7h45SGG52FPXCRj23a1GGPagKllE2y7cSLgZT4qYfw1XfyMsF)XA7di2tOihB8cOljMRbZr7B8c8m23aggKll((4fqDwqWCBJIy5iPj23a0fXYrsCi5gG97WjusJdN2sRrUbOM8ipXY1h9YrYaIJ1pQ8dWPrskicnfBhLdud3s1WIVpEb03iqJE7Vx8asYjS0iPjwkqaddYTLuxyLcOOeGgnPullE2OeqzWB20VbYTDmIsGAqWu)sJ5ww89X2fyQEc)y7cuK66RsCbuifecyyqUnkILJKMOeGAYJ8eHLgjbEZlwk)gGUiwos2o4yKbA0B)9IhGAYJ8eHvkItxlsBIxaQjpYRDWXiNo5gGoGHb52sUO4fylnMBzX3hLaggKBBF8cudcMQbAsPww89X2fGlfXPRfPBL0miDaXX6hv(zta]] )

    storeDefault( [[Arcane AOE]], 'displays', 20261206.1, [[dOdTgaGFQOdsIfkv9qPutKKQUOuzJKKpkfzKOeojcEjuvntPOUjkr7Ks)urgkblLKYtbtvvDvOQSvfvPJrLwljvABsbwMIY1Kc1EfpNudMkCyjlgPEmuMmk1LvzZe6ZQsJgfNMOZtvETIk3skKDPOk2nQgguz4i64OKEMuqtJKkMUsxhjBhH(ov14HQSofv16Lswof)gYTvfZwHJB(b0miFWxUymkDHoaRuh1PmKV8NJVbWcWk1rDQxAoSvI4buJqtS4haRixjIRcX3acFNoGIRD6WwgdYpGMb5RqTOqhaipmznKTQvI4X2Gzb4upeWqCDSUbKyiU6IqpX624afLP(EKxaAkrXayOh6Afi2f6a4njkQVvHYuXIlG3KOO(wfktflUaKg5tz8uH4liBDX6olaRuh1Xg)960hGOulPLd5699iVa0b2Y8ERkeFdi8D6akU2PdBzmi)aAgKVaXU0hOOmflL8l9bQbjtPm8lpTarHyDdqpKTA10a5RmgHoGMb53UixjIRdDaT8HCCktDXolWwM3Bv4ymitG(P)FILQrOjw8d4njkQV9xM3B1XIla7tSOgRIqZba5tBNoumyf)MVthSpXIASbyLsIn38k1W6nUa0bOhYwTAAG8dDa8Mef13(lZ7T6yXfOgKm1VmV3kquiw3aBzEVvGOqOd4njkQVLaNTeRwKrhlUa1GKPagKVaXUyDd8i5kulkwCbWkYvI4kCmgKjq)0)pXYaKg5tz8iGH4GS1fR6GlGTEUakgSIFoDOm1fqtEJHQrPzAJgit(bOJ1nqfRBatSUbEJ1nBaVjrr9T4VxhBJCduuMIaxe99iVa0uIIbWkYvI4Qq8fKTUyDNfyoAvi(cYwxSUZcGHEORvGOqOdOzq(cefsFGAqYuTrp01kquiw3a4njkQVTDrUsexhlUaZrRcX3acFNoGIRD6WwgdYpaEtII6BjWzlXQfz0XIlqrzk8XLBaYr5DMaEX2OznexGhjh(XIlGMb5J)ZJwYzl5V60hG0CyOh6AveAoaiFA70HIbR438D6G0CyOh6AdSL59wbIDHoqnizQ2Oh6Afi2fRBGNcpfQfflUaAgK)VmV3QtFatXFVVh5fOOLd56faRixjIRcXxy9gxGj89BMGTlWwM3BvH4liBDX6olGiIVbe(oDafx70HTmgKFawPoQJD7ICLiUo9bu)jwuJn9byL6Oo2e4SLy1Im60hqZG8vOmfbUik0bkktbK3yqq9XIlWtHh8J1nWwM3BvH4lSEJlWe((ntW2fqZG8v6cDaVjrr9TTlYvI46yXfqtEJHQrPzcDGIYukCmgKjq)0)pXYM7u9diXqCGSWK83yBCa8ITrUnSXbm3iq7o7VtTa1GKPug(LNwGyxSUbyL6Oo2eWqCq26IvDWf4PWtPlwCb0miFWxUymkulk9bMJwHJXGmb(tcQrOjw8dmhTkeFH1BCbMW3Vzc2UaSLAYr599iVayb64f94yN(a1GKPagKVarHyDdudsM6xM3Bfi2fRBandYh(Ppqn8lpTarH0hqTBCL(IDgUznWDgUgmpUbWkYvI4kd5lpq7o7VtTaSsDuhBvi(cYwxSUZcOzq(e4SLy1Im60hqYzlXQfzu4ymita1i0el(bQHF5Pfi2L(apsUsxSnmGP4VxBMdBU0haVjrr9T4VxhRB2ea]] )

    storeDefault( [[Arcane Primary]], 'displays', 20261206.1, [[dOtTgaGFQKdsflKQ6HsrtKuOlQiBKu6JsLmsuIojs8sKuMPuWnjfStk9tf1qrXsjf9uWuvvxfLWwLkvgocRvQu10vAyQsltvyVIRJObtL6WswmHEmunzuQlRYMj4ZqXOrQtt05jvVwk0TqsYUqsODJQFd5ysPJJs6zijAAij4AiPABsLY2HsFNQmEvrRdjPwVuXZPy5KCBPQzRWPn)aIdzNoDnqErmqniOlGg5XGDk22aA8ekYXg)asCeV7rO(yBPEaXHStNUgipNXiIbm0ipkC2s8Arkt8dyOrEoKQIcxafXagAKhd2P4hOivLdhNgPc4p))ZAOHjT)aBPWCRweFdW8D5gkUXLBBPuiVa1GGUCgELUHbltSTbEoliyULA(MyBdWk5rESPWzlXRfPmXpqF90zk23a91thYff7BadnYd(XpWwkm3YGLjIbm0iVFPWCRj(bK4ioqu4soMyPEadnYRzrSse3eXaSsEKhBTi(cYoxSTpcGxeReXD440iva)5)FwdbAuulIVWQpUaZS43af7uGIuvAqYV4hGt2tbhXnXsfc0OOweFdW8D5gkUXLBBPuiVa6XsvpOY3a6ZccMB)LcZTMyFdudc6cOrEmyzITna7tOihRdtdbazFtxUDu4f)OAxUzFcf5ydGJ6fRLblted0xpHFSTbm0ipgSmXpGHg5bEYfN2HCrXpaoQxSwgStrmaErSsexlIVGSZfB7JaekzFP01I4li7CX2(iqniOlNHxPByWofBBacLSVu6uWrCq25IL6Vb6LChYff7BGAqqx)sH5wgSmX2gqFwqWCl18nXsvTbEoliyUTzrSse3e7BaSsJuuoKR(xN4cigGvYJ8ytnFt8dudc66xkm3YGDk22aBPWCRdhNgPc4p))ZAqtkDXYFGTuyUvlIVGSZfB7JaSsEKNZqIH3F8naEGIuvFDIlGiPGqGgfD440ivG)mJMu6IL)at8sCCSJFGNZccMBPWzlXRfPmX(gOivfl4YnaXO0pvGAqqxnr9I1YGLj22aci(gG57YnuCJl32sPqEbyL8ip2nlIvI4M4hOxYHFSVb08gxzUyF8(OBTpE7gvSnqrQkkCb0xN4ciskieOgELUHblt8dOpliyULcNTeVwKYe7BGTuyULb7uedyOrEotXpqniORMOEXAzWofBBGNX(gGvsjEJDN0aR(4cub2sH5wTi(cR(4cmZIFduStbWlIvI4Ar8naZ3LBO4gxUTLsH8cWk5rEAuQo8vI4b0KsxS8hOgELUHb7u8dyOrEGNCXPDMIFaJSNyCoZtX(iaH6Wr9I16W0qaq230LBhfEXpQ2LBc1HJ6fRnGQ4yUVoXfOeLd5QhWqJ8Cixu8d8CwqWCRdPQI9nG(SGG5whsvf7Ba2sdXO0)6exGkGKZwIxls5WXPrQaAsPlw(duKQciUXGIgJ9naErSse3ziXWd0CY(N0maRKh5XMcoIdYoxSu)naErSsexlIVWQpUaZS43af7uadXngAhLHoIbAuulIVGSZfB7JapNfem3(lfMBnX(gOxYDMILkdyiUXq7Om0nrdKk)ayITnGySTbQyBdOITnBaG4WL1q2PwjIhB3EeqDJanNS)jndOkoMRj9H3y8dOpliyUTzrSse3e7BadnYJANUOKZwYXyIFaB1FbCu4f)C5Mrj7lLE2ea]] )

end
