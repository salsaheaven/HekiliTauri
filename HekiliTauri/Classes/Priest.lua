-- Priest.lua
-- HekiliTauri 0.3.0: Schattenpriester (Shadow) für Legion 7.3.5.
-- Neu im Fork (fehlte im Original komplett). Werte aus der SimC-Spelldatenbank (legion-dev) und sc_priest.cpp.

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


if ( select( 2, UnitClass( 'player' ) ) == 'PRIEST' ) then

    ns.initializeClassModule = function ()

        setClass( "PRIEST" )
        setPotion( "prolonged_power" )
        setRole( "attack" )

        addResource( "mana", SPELL_POWER_MANA )
        addResource( "insanity", SPELL_POWER_INSANITY, true )

        -- Talente (Schatten)
        addTalent( "twist_of_fate", 109142 )
        addTalent( "fortress_of_the_mind", 193195 )
        addTalent( "shadow_word_void", 205351 )
        addTalent( "mania", 193173 )
        addTalent( "body_and_soul", 64129 )
        addTalent( "masochism", 193063 )
        addTalent( "mind_bomb", 205369 )
        addTalent( "psychic_voice", 196704 )
        addTalent( "dominant_mind", 205367 )
        addTalent( "lingering_insanity", 199849 )
        addTalent( "reaper_of_souls", 199853 )
        addTalent( "void_ray", 205371 )
        addTalent( "sanlayn", 199855 )
        addTalent( "auspicious_spirits", 155271 )
        addTalent( "shadowy_insight", 162452 )
        addTalent( "power_infusion", 10060 )
        addTalent( "misery", 238558 )
        addTalent( "mindbender", 200174 )
        addTalent( "legacy_of_the_void", 193225 )
        addTalent( "shadow_crash", 205385 )
        addTalent( "surrender_to_madness", 193223 )

        -- Artefakt Xal'atath
        addGearSet( "xalatath_blade_of_the_black_empire", 128827 )
        setArtifact( "xalatath_blade_of_the_black_empire" )
        addTrait( "void_torrent", 205065 )
        addTrait( "lash_of_insanity", 238137 )
        addTrait( "to_the_pain", 193644 )
        addTrait( "touch_of_darkness", 194007 )
        addTrait( "void_corruption", 194016 )
        addTrait( "mass_hysteria", 194378 )
        addTrait( "sphere_of_insanity", 194179 )
        addTrait( "unleash_the_shadows", 194093 )

        -- Legendaries und Setboni
        addGearSet( "mangazas_madness", 132864 )
        addGearSet( "zeks_exterminatus", 144438 )
        addGearSet( "the_twins_painful_touch", 133973 )
        addGearSet( "anunds_seared_shackles", 132409 )
        addGearSet( "mother_shahrazs_seduction", 132437 )
        addGearSet( "heart_of_the_void", 151814 )
        addGearSet( "tier21", 152154, 152155, 152156, 152157, 152158, 152159 )
        addGearSet( "tier20", 147163, 147164, 147165, 147166, 147167, 147168 )
        addGearSet( "tier19", 138310, 138313, 138316, 138319, 138322, 138370 )

        -- Auren
        addAura( "shadowform", 232698, "duration", 3600 )
        addAura( "voidform", 194249, "duration", 3600, "max_stack", 100 )
        addAura( "lingering_insanity", 197937, "duration", 60, "max_stack", 100 )
        addAura( "shadow_word_pain", 589, "duration", 18, "tick_time", 2 )
        addAura( "vampiric_touch", 34914, "duration", 24, "tick_time", 3 )
        addAura( "mind_flay", 15407, "duration", 3 )
        addAura( "void_torrent", 205065, "duration", 4 )
        addAura( "dispersion", 47585, "duration", 6 )
        addAura( "power_infusion", 10060, "duration", 20 )
        addAura( "surrender_to_madness", 193223, "duration", 180 )
        addAura( "shadowy_insight", 124430, "duration", 12 )
        addAura( "zeks_exterminatus", 236546, "duration", 15 )
        addAura( "mind_bomb", 205369, "duration", 2 )
        addAura( "overwhelming_darkness", 252909, "duration", 3600, "max_stack", 100 )
        addAura( "insanity_drain_stacks", -194249, "duration", 3600, "max_stack", 1000 ) -- Pseudo-Aura (SimC buff.insanity_drain_stacks)

        modifyAura( "shadow_word_pain", "tick_time", function( x ) return x * state.haste end )
        modifyAura( "vampiric_touch", "tick_time", function( x ) return x * state.haste end )

        -- ----------------------------------------------------------------------------------------
        -- Wahnsinn-Abzug in der Leerengestalt (sc_priest.cpp insanity_drain_per_second):
        --   (6 + (insanity_drain_stacks − 1) × 2/3) pro Sekunde; pausiert in Dispersion und Leerenstrom.
        --   insanity_drain_stacks steigt jede Sekunde um 1 (nicht während Dispersion/Leerenstrom).
        -- ----------------------------------------------------------------------------------------
        local vf_start = 0          -- Beginn der aktuellen Leerengestalt (echte Zeit)
        local paused = 0            -- abgeschlossene Pausen (Dispersion/Leerenstrom) in dieser Leerengestalt
        local pause_start = 0

        local function drain_multiplier()
            -- T20-4er: Abzug −?%: sc_priest.cpp zieht effectN(1/2) vom Multiplikator ab; nicht in den Spelldaten des Clients belegbar -> 1
            return 1
        end

        RegisterEvent( "COMBAT_LOG_EVENT_UNFILTERED", function( event, _, subtype, _, sourceGUID, _, _, _, destGUID, _, _, _, spellID )
            if sourceGUID ~= state.GUID then return end
            if spellID == 194249 then
                if subtype == "SPELL_AURA_APPLIED" then
                    vf_start = G.GetTime(); paused = 0; pause_start = 0
                elseif subtype == "SPELL_AURA_REMOVED" then
                    vf_start = 0; paused = 0; pause_start = 0
                end
            elseif spellID == 47585 or spellID == 205065 then
                if subtype == "SPELL_AURA_APPLIED" and vf_start > 0 then
                    pause_start = G.GetTime()
                elseif subtype == "SPELL_AURA_REMOVED" and pause_start > 0 then
                    paused = paused + ( G.GetTime() - pause_start ); pause_start = 0
                end
            end
        end )

        -- Vorhersage: Stapel zum Zeitpunkt t
        state.priest_vf = { start = 0, paused = 0, pause_start = 0 }

        local function ids_at( t )
            local vf = state.priest_vf
            if not state.buff.voidform.up or vf.start == 0 then return 0 end
            local p = vf.paused
            if vf.pause_start > 0 then p = p + max( 0, min( t, max( state.buff.dispersion.expires, state.buff.void_torrent.expires ) ) - vf.pause_start ) end
            return 1 + floor( max( 0, t - vf.start - p ) )
        end

        local function drain_at( t )
            if not state.buff.voidform.up then return 0 end
            if state.buff.dispersion.up and state.buff.dispersion.expires > t then return 0 end
            if state.buff.void_torrent.up and state.buff.void_torrent.expires > t then return 0 end
            return drain_multiplier() * ( 6 + ( ids_at( t ) - 1 ) * 2 / 3 )
        end

        addMetaFunction( "state", "insanity_drain_stacks", function () return ids_at( state.query_time ) end )
        addMetaFunction( "state", "current_insanity_drain", function () return drain_at( state.query_time ) end )

        -- SimC raw_haste_pct (Tempo aus Wertung/Buffs als Anteil)
        addMetaFunction( "state", "raw_haste_pct", function ()
            local h = G.GetHaste and G.GetHaste() or 0
            return ( h or 0 ) / 100
        end )

        -- SimC nonexecute_actors_pct: Anteil der Gegner außerhalb der Hinrichtungsphase (hier: aktuelles Ziel)
        addMetaFunction( "state", "nonexecute_actors_pct", function ()
            return state.target.health.pct >= 20 and 1 or 0
        end )

        -- SimC check-Liste (Surrender to Madness): actors_fight_time_mod
        addMetaFunction( "state", "actors_fight_time_mod", function ()
            local t = state.time + state.target.time_to_die
            if t > 450 and t < 600 then return -( ( -450 + t ) / 10 ) end
            if t <= 450 then return ( 450 - t ) / 5 end
            return 0
        end )

        local function i( b ) return b and 1 or 0 end

        -- SimC precombat: haste_eval (op=set + op=max 0)
        addMetaFunction( "state", "priest_haste_eval", function ()
            return max( 0, ( state.raw_haste_pct - 0.3 ) * ( 10 + 10 * i( state.equipped.mangazas_madness ) + 5 * i( state.talent.fortress_of_the_mind.enabled ) ) )
        end )

        -- SimC precombat s2msetup_time + check-Liste (op=set/op=min 180) -> s2mcheck
        addMetaFunction( "state", "priest_s2mcheck", function ()
            local t20 = state.set_bonus.tier20_4pc > 0 and 1 or 0
            local t19 = state.set_bonus.tier19_2pc > 0 and 1 or 0
            local fotm, san, ros = i( state.talent.fortress_of_the_mind.enabled ), i( state.talent.sanlayn.enabled ), i( state.talent.reaper_of_souls.enabled )
            local mm = i( state.equipped.mangazas_madness )
            local hyst = state.artifact.mass_hysteria.rank or 0
            local setup = 0.8 * ( 83 + ( 20 + 20 * fotm ) * t20 - 5 * san + ( ( 33 - 13 * t20 ) * ros ) + t19 * 4 + 8 * mm
                + ( state.raw_haste_pct * 10 * ( 1 + 0.7 * t20 ) ) * ( 2 + 0.8 * t19 + ros + 2 * hyst - san ) )
            return min( 180, setup - state.actors_fight_time_mod * state.nonexecute_actors_pct )
        end )

        class.regenModel = class.regenModel or {}
        class.regenModel.voidform_drain = {
            resource = "insanity", spec = "shadow", aura = "voidform",
            last = function () return state.query_time end,
            interval = 0.5,
            value = function ( t ) return -0.5 * drain_at( t or state.query_time ) end,
            stop = function ( v ) return v <= 0 end,
        }

        addHook( "reset_precast", function ()
            local vf = state.priest_vf
            vf.start = ( vf_start > 0 and state.buff.voidform.up ) and vf_start or ( state.buff.voidform.up and state.buff.voidform.applied or 0 )
            vf.paused = paused
            vf.pause_start = pause_start
            if state.buff.voidform.up then
                state.applyBuff( "insanity_drain_stacks", 3600, ids_at( state.query_time ) )
            end
        end )

        local function insanity_gain( base, fotm )
            local v = base
            if fotm and state.talent.fortress_of_the_mind.enabled then v = v * 1.2 end
            if state.buff.surrender_to_madness.up then v = v * 2 end -- 193223 Effekt 1: +100 % Wahnsinn
            state.gain( v, "insanity" )
        end

        local function void_eruption_ready()
            if state.buff.voidform.up then return false end
            local need = state.talent.legacy_of_the_void.enabled and 65 or state.insanity.max
            return state.insanity.current >= need
        end


        -- Fähigkeiten
        addAbility( "shadowform", {
            id = 232698,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            usable = function () return buff.shadowform.down and buff.voidform.down end,
        } )
        addHandler( "shadowform", function () applyBuff( "shadowform" ) end )

        addAbility( "mind_blast", {
            id = 8092,
            spend = 0,
            cast = 1.5,
            gcdType = "spell",
            cooldown = 9,
        } )
        modifyAbility( "mind_blast", "cast", function( x )
            if buff.shadowy_insight.up then return 0 end
            return x * haste
        end )
        modifyAbility( "mind_blast", "cooldown", function( x ) return x * haste end )
        addHandler( "mind_blast", function ()
            removeBuff( "shadowy_insight" )
            insanity_gain( 15, true )
        end )

        addAbility( "mind_flay", {
            id = 15407,
            spend = 0,
            cast = 3,
            gcdType = "spell",
            cooldown = 0,
            channeled = true,
            breakable = true,
            prechannel = true,
        } )
        modifyAbility( "mind_flay", "cast", function( x ) return x * haste end )
        addHandler( "mind_flay", function ()
            applyDebuff( "target", "mind_flay", 3 * haste )
            -- 3 Wahnsinn je Tick (0,75 s); Hekili rechnet nach dem GCD neu -> 2 Ticks bis zum Ende des GCD
            insanity_gain( 6, true )
        end )

        addAbility( "shadow_word_pain", {
            id = 589,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            aura = "shadow_word_pain",
        } )
        addHandler( "shadow_word_pain", function ()
            applyDebuff( "target", "shadow_word_pain" )
            insanity_gain( 4 )
        end )

        addAbility( "vampiric_touch", {
            id = 34914,
            spend = 0,
            cast = 1.5,
            gcdType = "spell",
            cooldown = 0,
            aura = "vampiric_touch",
        } )
        modifyAbility( "vampiric_touch", "cast", function( x ) return x * haste end )
        addHandler( "vampiric_touch", function ()
            applyDebuff( "target", "vampiric_touch" )
            if talent.misery.enabled then applyDebuff( "target", "shadow_word_pain" ) end
            insanity_gain( 6 )
        end )

        addAbility( "void_eruption", {
            id = 228260,
            spend = 0,
            cast = 2,
            gcdType = "spell",
            cooldown = 0,
            usable = function () return void_eruption_ready() end,
        } )
        modifyAbility( "void_eruption", "cast", function( x ) return x * haste end )
        addHandler( "void_eruption", function ()
            applyBuff( "voidform", 3600, equipped.mother_shahrazs_seduction and 3 or 1 )
            removeBuff( "shadowform" )
            priest_vf.start = query_time; priest_vf.paused = 0; priest_vf.pause_start = 0
            applyBuff( "insanity_drain_stacks", 3600, 1 )
            -- sc_priest.cpp: Leerenblitz direkt danach, Abklingzeit 4,5 s − 3 s (hasted)
            setCooldown( "void_bolt", max( 0, 1.5 * haste ) )
        end )

        addAbility( "void_bolt", {
            id = 205448,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 4.5,
            known = function () return buff.voidform.up end,
            usable = function () return buff.voidform.up end,
        } )
        modifyAbility( "void_bolt", "cooldown", function( x ) return x * haste end )
        addHandler( "void_bolt", function ()
            insanity_gain( 16 )
            -- verlängert Schattenwort: Schmerz und Vampirberührung um 3 s (sc_priest.cpp dot_extension)
            if debuff.shadow_word_pain.up then debuff.shadow_word_pain.expires = debuff.shadow_word_pain.expires + 3 end
            if debuff.vampiric_touch.up then debuff.vampiric_touch.expires = debuff.vampiric_touch.expires + 3 end
        end )

        addAbility( "shadow_word_death", {
            id = 32379,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 9,
            charges = 2,
            recharge = 9,
            usable = function ()
                if buff.zeks_exterminatus.up then return true end
                return target.health.pct < ( talent.reaper_of_souls.enabled and 35 or 20 )
            end,
        } )
        addHandler( "shadow_word_death", function ()
            removeBuff( "zeks_exterminatus" )
            insanity_gain( talent.reaper_of_souls.enabled and 30 or 15 )
        end )

        addAbility( "shadow_word_void", {
            id = 205351,
            spend = 0,
            cast = 1.5,
            gcdType = "spell",
            talent = "shadow_word_void",
            cooldown = 20,
            charges = 3,
            recharge = 20,
        } )
        modifyAbility( "shadow_word_void", "cast", function( x ) return x * haste end )
        addHandler( "shadow_word_void", function () insanity_gain( 25 ) end )

        addAbility( "shadow_crash", {
            id = 205385,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            talent = "shadow_crash",
            cooldown = 20,
        } )
        addHandler( "shadow_crash", function () insanity_gain( 20 ) end )

        addAbility( "void_torrent", {
            id = 205065,
            spend = 0,
            cast = 4,
            gcdType = "spell",
            cooldown = 60,
            channeled = true,
            known = function () return equipped.xalatath_blade_of_the_black_empire end,
            usable = function () return buff.voidform.up end,
        } )
        addHandler( "void_torrent", function ()
            applyBuff( "void_torrent", 4 )
            priest_vf.pause_start = query_time
        end )

        addAbility( "mindbender", {
            id = 200174,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            talent = "mindbender",
            cooldown = 60,
            toggle = "cooldowns",
        } )
        addHandler( "mindbender", function () summonPet( "mindbender", 15 ) end )

        addAbility( "shadowfiend", {
            id = 34433,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 180,
            toggle = "cooldowns",
            known = function () return not talent.mindbender.enabled end,
        } )
        addHandler( "shadowfiend", function () summonPet( "shadowfiend", 12 ) end )

        addAbility( "power_infusion", {
            id = 10060,
            spend = 0,
            cast = 0,
            gcdType = "off",
            talent = "power_infusion",
            cooldown = 120,
            toggle = "cooldowns",
        } )
        addHandler( "power_infusion", function () applyBuff( "power_infusion" ) end )

        addAbility( "surrender_to_madness", {
            id = 193223,
            spend = 0,
            cast = 0,
            gcdType = "off",
            talent = "surrender_to_madness",
            cooldown = 600,
            toggle = "cooldowns",
        } )
        addHandler( "surrender_to_madness", function () applyBuff( "surrender_to_madness" ) end )

        addAbility( "dispersion", {
            id = 47585,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 120,
        } )
        addHandler( "dispersion", function ()
            applyBuff( "dispersion" )
            if buff.voidform.up then priest_vf.pause_start = query_time end
        end )

        addAbility( "silence", {
            id = 15487,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 45,
            toggle = "interrupts",
        } )

        addAbility( "mind_bomb", {
            id = 205369,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            talent = "mind_bomb",
            cooldown = 30,
        } )

        state.priest_vf = state.priest_vf
    end

    -- HekiliTauri: action lists

    storeDefault( [[SimC Shadow: precombat]], 'actionLists', 20261206.2, [[daJpcaGFrYbfvTqs4HIIjkc6IGWjbr3KK2jvnurOwQc9uvtvkTvqXWjrNNqzVO)kcCirehwyXe8yLAYu5YqBMqgMumAfCAsnorPxdknBLCBk2nr)wYXOulJsEgHQEUuDnrK2MiQTds9DrQDbswhHkRxeY1bvthy5kAWIktB2YNquuaFbOcEFyq(RnzsL7dHRslUu5uoXDzecaF(nqxYoBP3MT85f0lnqmELfqxsEiLo9oa1KxwsK3hgKpXfqxsEiKHWcDubVA5GjM(WG88JyVGp3yNTeWpIlm6i9wn2zTB4vlNpmipFMbCdRAbnAqjGceqVfB5ZlOxAGy89HWvPfvtdpKsNEhGAYlljY7ddY)HWvPfvtdpeYqyHoQG)7PwjGpjPYjaxKiO6dHRslQMgOGRKxTCWetFyqE(rSxWNBSZwc4hXfgDKERg7S2n8QLZhgKNpZaUHvTGgnOeqbcOx8SLpVGEPbIXB0sxcewrhWdP0P3bOM8YsI8(WG8QAPlvofROd4Hqgcl0rf8QLdMy6ddYZpI9c(CJD2sa)iUWOJ0B1yN1UHxTC(WG88zgWnSQf0ObLakqab8J4cJosVvJvY2wnjdLf)vIBDS0jka6ssVvsZsaj]] )

    storeDefault( [[SimC Shadow: default]], 'actionLists', 20261206.2, [[deKFqaqiHurlsiLlrPkTjHu1OqfDkujRsHELemluHClkv1UuQHrjhtOwMs6zOkAAOkCnuv2gLkFtLigNqY5ujsRtLW8ujk3dvvhujAHGGhQsAIcPsxevWjbHMjQqDtHyNs0qfsfwQs4PIMQkvBfvP9s8xfnyihMQfdQhRQMSGlJSzkLplHgTQ40O8AvkZws3wf7g43KmCvPLtQNtX0L66ky7G03rL68GO1RsunFkvX(HAjwUlz0LS5d1wGGKL(HKmzNRyu(4bf3xGrbYMpuBjx(BMcyK7szSCxYLWSkRHusOUM5WvssiccSV3kTKafGKS0pKK86AMdxjj5aWHRuqGGKl1fnsc8dX)JBAAsq9khb1Rde)VAgz65JBAAsq9QK5xZEBjF1mY0Zh300KG6vjJOc866s)qs(4MMMeuVk5cYOg0FYi3LwYfuLCdjLRwXrfBjzevO0pKKpUPPjb1RsE9H(3IOGshc0cS0s5QCxYLWSkRHusOUM5WvssiccSV3kTKafGKS0pKK86AMdxjj5aWHRuqGGKl1fnsc8dXpPhE7jb1RCeuVoq8VAxH4X2ReO32u6wtgZuzB2p08WaHnBsahUsb7ZJX2ReO3ghuDibB2KaoCLc2NNJTxjqVnpEqXnKtgWWk(0B2KaoCLcfG6AMdxP9JBAAsq96y8MpjZVM92sUAhgvaJIXOrmQ9kb6TnLU1KXmv2M9dnpmqyZMeWHRuaJSpgXdmAeJAVsGEBCq1HeSztc4WvkGr2hJ4jgnIrTxjqVnpEqXnKtgWWk(0B2KaoCLcyubmcQRzoCL2pUPPjb1Ry0igfV5tYiQaVUU0pKKKE4TNeuVk5cYOg0FYi3LwYfuLCdjLRwXrfBjzevO0pKKKE4TNeuVk51h6FlIckDiqlWslL8uUl5sywL1qkjuxZC4kjjebb23BLwsGcqsw6hssEDnZHRKKCa4WvkiqqYL6Igjb(H4)hMn7qCeuVoq8Zz8AboxT)6y7vc07ddeGjqG0B2KaoCLcJgQNWkWGz3msVAn5X7NRrd1tyfyWSBgPJV0567VaNX2NNJTxjqVpmqaMabsVztc4WvkmAOEcRadMDZi9Q1KhVFUgnupHvGbZ(4GI(L7M5XdaYykWPDf4BS9kb69HbcWeiq6nBsahUsbUgnupHvGbZUzKE1AYJ3FH1rx3mB(V3v38mv2MmGXbSgYT2b34sY8RzVTKCIrXRyubmItmAfJSpgTIrJyu7vc07ddeGjqG0B2KaoCLcy0igzOEcRadMDZi9Q1KhVFmIlmAeJmupHvGbZUzKo(sNRVFmQagXjgfJr2hJ4jgnIrTxjqVpmqaMabsVztc4WvkGrJyKH6jScmy2nJ0RwtE8(XiUWOrmYq9ewbgm7Jdk6xUBMhpaiJbJkGrCIr2HrfWi(WOrmQ9kb69HbcWeiq6nBsahUsbmIlmAeJmupHvGbZUzKE1AYJ3pgvaJwXOrmY1nZM)7D1nptLTjdyCaRHCRDWnmIljJOc866s)qs(dZMDijxqg1G(tg5U0sUGQKBiPC1koQyljJOcL(HK8hMn7qsE9H(3IOGshc0cS0sjpK7sUeMvznKsc11mhUsscrqG99wPLeOaKKL(HKKxxZC4kjjhaoCLcceKCPUOrsGFi(dQEA4(DgEl(dCeuVoq8Zt728ngVxh5mUG12YUrx3mB(V3TA2p081zGT2b34AKZ4cw71cM279XnnPHCQ9MbkAVX2zzzX1O1(s4tY8RzVTK80UnFy0igfVxXOrmItmkgJkGrwBl7WOrmY1nZM)7DRM9dnFDgyRDWnmIlmAeJ4eJIXOcyK1EfJkGrM279XnnPHCQ9MbkIr2lgfBNLLfgXfgnIrw7lHpjJOc866s)qsgu90W97m8w8hKCbzud6pzK7sl5cQsUHKYvR4OITKmIku6hsYGQNgUFNH3I)GKxFO)TikO0HaTalTuYNCxYLWSkRHusOUM5WvssiccSV3kTKafGKS0pKK86AMdxjj5aWHRuqGGKl1fnsc8dXFq1tO9m8w8h4iOEDG43UOgJ3RJCgxWAVo2ELa924GQdjyZMeWHRuGRroJlyTT4B01nZM)7DRg(ptLTzW13aKXS1o4gxJCgxWAVwW0EVpUPjnKtT3mqr7n2olllUgT28jz(1S3ws7IcJgXO49kgnIrCIrXyubmYAVIrJyu7vc0BJdQoKGnBsahUsbmIlmAeJ4eJIXOcyK12IpmAeJCDZS5)E3QH)ZuzBgC9nazmBTdUHrCHrJyeNyumgvaJS2RyubmY0EVpUPjnKtT3mqrmYEXOy7SSSWiUWOrmYAZNKrubEDDPFijdQEcTNH3I)GKliJAq)jJCxAjxqvYnKuUAfhvSLKruHs)qsgu9eApdVf)bjV(q)BruqPdbAbwAP0o5UKlHzvwdPKqDnZHRKKqeeyFVvAjbkajzPFij511mhUssYbGdxPGabjxQlAKe4hIFd56z4T4pWrq96aXF8Q1y8EDKZ4cwBl(gDDZS5)EdvXcZVsRhEBMcS1o4gxsMFn7TLmE1cJgXO49kgnIrCIrXyubmYABXhgnIrUUz28FVHQyH5xP1dVntb2AhCdJ4sYiQaVUU0pKKgY1ZWBXFqYfKrnO)KrUlTKlOk5gskxTIJk2sYiQqPFijnKRNH3I)GKxFO)TikO0HaTalTuEjYDjxcZQSgsjFvntbKeIGa77Tsljqbijl9djz0HQzkGKCa4WvkiqqY8RzVTKWd2STHRkvOoy69Wlgzp2dg1UUi17MDOzRMbgHrxg)yuuwyK9ypyeNyu76IuVFiV2p73FJrxggXt(WOOhJ(kvnO4gSFvCt6jdyBWWuGTMoodyWOldJ4PfgXLKrubEDDPFijLCbzud6pzK7sl5cQsUHKYvR4OITKmIku6hssjV(q)BruqPdbAbwAPmk5UKlHzvwdPKFVwN(VzkWSYmTKqeeyFVvAjbkajzPFijV61kgT83mfaJ4yMPLKdahUsbbcsUux0ijWpe)rlzNRyu(4bf3xGr)h6FlAsMFn7TLS9kb6TzqRjqG0ZwnpEaqgZMaoCLcyu0JrrNye8GnBBZGwtGaPNTAE8aGmM9WRKrubEDDPFijt25kgLpEqX9fy0)H(3KCbzud6pzK7sl5cQsUHKYvR4OITKmIku6hsYKDUIr5JhuCFbg9FO)njV(q)BruqPdbAbwAP8sL7sUeMvznKsQhat)3mfywzMwsiccSV3kTKafGKS0pKKlgay0YFZuamIJzMwsoaC4kfeii5sDrJKa)q8hTKDUIr5JhuCFbgzwprtY8RzVTKWd2STHQybBk9zp8IrrpgbpyZ22mO1eiq6zRMhpaiJzp8kzevGxxx6hsYKDUIr5JhuCFbgzwpsUGmQb9NmYDPLCbvj3qs5QvCuXwsgrfk9djzYoxXO8XdkUVaJmRhjV(q)BruqPdbAbwAPm2sUl5sywL1qkPEam9FZuGzLzAjHiiW(ER0scuasYs)qsUyaGrl)ntbWioMzAj5aWHRuqGGKl1fnsc8dXF0s25kgLpEqX9fyeuBrtY8RzVTKWd2STHQybBk9zp8kzevGxxx6hsYKDUIr5JhuCFbgb1MKliJAq)jJCxAjxqvYnKuUAfhvSLKruHs)qsMSZvmkF8GI7lWiO2K86d9VfrbLoeOfyPLY4y5UKlHzvwdPK6bW0)ntbMvMPLeIGa77Tsljqbijl9dj5IbagT83mfaJ4yMPLKdahUsbbcsUux0ijWpe)rlzNRyu(4bf3xGrhNbIMKrubEDDPFijt25kgLpEqX9fy0Xzajxqg1G(tg5U0sUGQKBiPC1koQyljJOcL(HKmzNRyu(4bf3xGrhNbK86d9VfrbLoeOfyPLwYfuLCdjLRwR2fVAz3EvY8L(mVYUCVzkGuUYxuslc]] )

    storeDefault( [[SimC Shadow: check]], 'actionLists', 20261206.2, [[daJsbaGFLOdIkwOIQhQeMijQlkv4KKi3Ke2PkwkQ0tHMQsARkKZRanlPQA6iTxQ)QGgSI4WclMuESKjtsxgSzPI(Scy0Q0Prz4kvVwvnBrUnHDRkdtPCms1YiA5s55iUMujBtHA7OQ(UuLgNIY6Kk16LQ46Ok3tr63IAxsvzR7vJkdDg8sup34jeGrKjwSCcEd1CVDVCsDH6BKtrz5hXR(O7vJC0yjgDqJ8Jgl0sGrLEQSkO5MXx(bgpHamokASqlbg74fAjq1ZnYPnaX4leWuIuuxO(9Zps8GP7ngqOdjsrDH6BeRgBNACVXacDirkQluFJkYQJI2jeGrIuuxO(g5cKmVwbeVAQrUqccc4JCtFM(Mrfz1tiaJePOUq9nU4c1xrMpiGh1AMAQrUqccc4JCtowxUnUpPrChkwKy9euw(5JSRzMAd]] )

    storeDefault( [[SimC Shadow: main]], 'actionLists', 20261206.2, [[dmKJuaqiHGljeLnPk1OqsDkKKvre8kks1TeIQDrPggL0XKultv0ZufQPje5AcH2grO(MQqmokIZPkPSokskZti5EcL2hrihKi1cjIEirXePijxuOyJuKuDsvb3uvzNKQHsrklvO6PunvsPTsu6RQsYEH(lsnyPoSOftHhlXKjCzWMvL4ZuuJwsonQEnrYSvYTvQDJ43OmCK44QsQwojpxW0v56QQ2oP47uIXRkKopr16PiX8fsTFfJ1Ow0nvWl5)6qjrxp3a6oFlZ0Evkywm1MENCc6sxooJeqTOEnQfDPn4l(jh9WVsbebOOpg9ofeieq)bIGxYJPqNWia665gq3)vkGia10Azt)LccecOhdjnwGaLeDVO4uo0VCbKZo8Ruarak6JrVtbbcbBGKglqm97PVuzgo7JVb6Jrl4W0rf70AsfpnwGD45UubfPq)JjKnv65gqh94qG9Rkqa1Ih6XHfKba1FAT2KARO)Xe65gqhDzQGIuFmnWgihAGhQ)e1IU0g8f)KJEOkfml0wykbTaYRc9hicEjpMcDcJaORNBaDVkfmlt)kMsmTPcYRc9yiPXceOKO7ffNYHo86)CkuaHTPasfOHh9a1MtY7pm97PHx)NtHciS3jXCAkzGENccect)EAJ)xEX2uaPc0WJEGAZj59hS)PG(htiBQ0ZnGo6XHa7xvGaQfp0JdlidaQ)0ATj1wr)Jj0ZnGo6YubfP(yAGnqo0apu)XOw0L2GV4NC0dvPGzH2ctjOPKCc6pqe8sEmf6egbqxp3a6EvkywM(vmLyAtl5e0JHKglqGsIUmYllqBQmdxaLeDPvMdOxKxwa9LkZWfITgDVO4uo0VCbKZEZdGsUnqsJfiM(90c2zhQsbZcTfMsqtj5eBfStojmDutBUiM(90BMgoXm6FmHSPsp3a6OhhcSFvbcOw8qpoSGmaO(tR1MuBf9pMqp3a6OltfuK6JPb2a5qd8q9iHArxAd(IFYrxtUPWv8c9X(lvO)arWl5XuOtyeaD9CdOlBUPWv8Y0Az)Lk0JHKglqGsIUmYllqBQmdxaLeDPvMdOxKxwa9LkZWfITgDVO4uo0VCbKZEZdGsUnqsJfiM(90upTGD2AYnfUIxOp2FPYwb7Ktcth10pEAjmT5Iy6OJEAb7SdvPGzH2ctjOPKCITc2jNeMoQPF80syAZfX0uH(htiBQ0ZnGo6XHa7xvGaQfp0JdlidaQ)0ATj1wr)Jj0ZnGo6YubfP(yAGnqo0apupIOw0L2GV4NC0dvPGzH2ctjOPKCc6pqe8sEmf6egbqxp3a6EvkywM(vmLyAtl5e0JHKglqGsIUxuCkh6ry6lxa5S38aOKBdK0ybIPFpTGD2HQuWSqBHPe0usoXwb7Ktcth10up9JN20NM6PJ00r20pEAQMMQPLW0Mlc0)ycztLEUb0rpoey)QceqT4HECybzaq9NwRnP2k6FmHEUb0rxMkOi1htdSbYHg4H6smQfDPn4l(jhDn5McxXl0h7VuH(debVKhtHoHra01ZnGUS5McxXltRL9xQqpgsASabkj6ErXPCOhHPVCbKZEZdGsUnqsJfiM(90c2zRj3u4kEH(y)LkBfStojmDutt90rAAtFAQNosthzt)4PPAAQMwctBUiq)JjKnv65gqh94qG9Rkqa1Ih6XHfKba1FAT2KARO)Xe65gqhDzQGIuFmnWgihAGhQ)iOw0L2GV4NC01W4cAq9t54mc6pqe8sEmf6egbqxp3a6YY4IPJr9t54mc6XqsJfiqjr3lkoLdDQN(Yfqo7nNimaIau2ajnwGy63txySLGzHyV5eHbqeGYwb7Ktcth10upTMuXtJfydQFkhnOjxtB6tBUiMwcthPPJSPF80unnvthD0thHPVCbKZEZjcdGiaLnqsJfiMo6ONoahTbJ8hSpoOEALosuktlrtBf9pMq2uPNBaD0Jdb2VQabulEOhhwqgau)P1AtQTI(htONBaD0LPcks9X0aBGCObEOUjOw0L2GV4NC0dvPGzHUOYqf6pqe8sEmf6egbqxp3a6EvkywMwgvgQqpgsASabkj6ErXPCOF5ciNDOkfml0fvgQSbsASab6FmHSPsp3a6OhhcSFvbcOw8qpoSGmaO(tR1MuBf9pMqp3a6OltfuK6JPb2a5qd8q9xd1IU0g8f)KJEOkfml0wykbTaYRc9hicEjpMcDcJaORNBaDVkfmlt)kMsmTPcYRc9yiPXceOKO7ffNYHo1tNLJRbObcS5qy6OID6inD0rpn1tF5ciNTcskGIM9cDG9Vc2ajnwGy63tNLJRbObcS5qy6OID6Ntt10un97Plm2sWSqSdvPGzH2ctjOfqEv2LQuzgcth70pN(90Csij8tUD5xPaYnDuXon1tBseNoYNUoItlHPVCbKZwbjfqrZEHoW(xbBonqsJfiMMQPJo6PPEA41)5uOacBtbKkqdp6bQnNK3Fy63tB8)Yl2McivGgE0duBojV)G9pLPPc9pMq2uPNBaD0Jdb2VQabulEOhhwqgau)P1AtQTI(htONBaD0LPcks9X0aBGCObEOETvul6sBWx8to6BorqBSYWH(debVKhtHoHra01ZnG(hNiMwYvgo0JHKglqGsIUxuCkh6z54AaAGaBoeMoQyNost)E6lxa5SxG5SiNM9c9vb0AyCHnqsJfiM(90upnNesc)KBx(vkGCthvStBs90rh90upnNesc)KBx(vkGCthvSt)ir0(50VN(Yfqo7xyQtbHan7f6RcO3CIWgiPXcett10uH(htiBQ0ZnGo6XHa7xvGaQfp0JdlidaQ)0ATj1wr)Jj0ZnGo6YubfP(yAGnqo0apuVUg1IU0g8f)KJ(Mte0gRmCO)arWl5XuOtyeaD9CdO)XjIPLCLHd9yiPXceOKO7ffNYHEwoUgGgiWMdHPJk2PJ00VNoctF5ciN9cmNf50SxOVkGwdJlSbsASaX0rh90upnNesc)KBx(vkGCthvSt)As80rh90upnNesc)KBx(vkGCthvSt)Ar0(50VN(Yfqo7xyQtbHan7f6RcO3CIWgiPXcett10uH(htiBQ0ZnGo6XHa7xvGaQfp0JdlidaQ)0ATj1wr)Jj0ZnGo6YubfP(yAGnqo0apuV(jQfDPn4l(jh9qvkywOTWucAkjNG(debVKhtHoHra01ZnGUxLcMLPFftjM20sob9yiPXceOKOlJ8Yc0MkZWfqjrxAL5a6f5LfqFPYmCHyRr3lkoLd9im9LlGC2BEauYTbsASaX0VNoctF8IuCI5PFp9LkZWzF8nqFmAbhMwIMU260VNM6PZYX1a0ab2CimDuthXPFpn1tF5ciND(hOWlC2FGoqHR4xWgiPXcethD0tF5ciNDOkfmlYP5Ka3C1zdK0ybIPPAAQq)JjKnv65gqh94qG9Rkqa1Ih6XHfKba1FAT2KARO)Xe65gqhDzQGIuFmnWgihAGhQx)yul6sBWx8to6AYnfUIxOp2FPc9hicEjpMcDcJaORNBaDzZnfUIxMwl7VuHEmK0ybcus0LrEzbAtLz4cOKOlTYCa9I8YcOVuzgUqS1O7ffNYHEwoUgGgiWMdHPLOPRN(90ry6lxa5S38aOKBdK0ybIPFpDeM(4fP4eZt)EAQNwtQ4PXcSfSJwZrlOyUiMwctFPYmC2hFd0hJwWHPJSPPEAZfX0syAQNUoIs80M(0AsfpnwGDasfTGI5IyAjmn1tNLJRbObcS5qy6iF66PPAAQMMQPPAAjA6A0)ycztLEUb0rpoey)QceqT4HECybzaq9NwRnP2k6FmHEUb0rxMkOi1htdSbYHg4H61rc1IU0g8f)KJEOkfml0wykbnLKtq)bIGxYJPqNWia665gq3RsbZY0VIPetBAjNGEmK0ybcus0LrEzbAtLz4cOKOlTYCa9I8YcOVuzgUqS1O7ffNYHEwoUgGgiWMdHPLOPRN(90ry6lxa5S38aOKBdK0ybIPFpDeM(4fP4eZt)EAQNwtQ4PXcSfSJoyHcTGI5IyAjm9LkZWzF8nqFmAbhMoYMM6PnxetlHPPE66AtM20NwtQ4PXcSdqQOfumxetlHPPE6SCCnanqGnhcth5txpnvtt10unnvtlrtxJ(htiBQ0ZnGo6XHa7xvGaQfp0JdlidaQ)0ATj1wr)Jj0ZnGo6YubfP(yAGnqo0apuVoIOw0L2GV4NC0dvPGzH2ctjO1W4c0FGi4L8yk0jmcGUEUb09QuWSm9RykX0YY4c0JHKglqGsIUxuCkh6xUaYzhQsbZcTfMsqRHXf2ajnwGy63tt90Csij8tUD5xPaYnDuXo9JeXPJ8PRToTeM(Yfqo7fyolYPzVqFvaTggxyZPbsASaX0uH(htiBQ0ZnGo6XHa7xvGaQfp0JdlidaQ)0ATj1wr)Jj0ZnGo6YubfP(yAGnqo0apuVwIrTOlTbFXp5OV5eb9lRuo6pqe8sEmf6egbqxp3a6FCIyAt9vkh9yiPXceOKOlTYCa9svYjXwJ(htiBQ0ZnGo6XHa7xvGaQfp0JdlidaQ)0ATj1wr)Jj0ZnGo6YubfP(yAGnqo0apuV(rqTOlTbFXp5OhQsbZcTfMsqtj5e0FGi4L8yk0jmcGUEUb09QuWSm9RykX0MwYjOhdjnwGaLe9pMq2uPNBaD0Jdb2VQabulEOhhwqgau)P1AtQTI(htONBaD0LPcks9X0aBGCObE4HECybzaq9NwFkX1pTkX2pr3PafEU4MsECgb1FgrtWdra]] )

    storeDefault( [[SimC Shadow: s2m]], 'actionLists', 20261206.2, [[deeREaqibkBsHmkjQoLKkRsa6vsu4wsuu7IunmK4yGYYKipdjvMMcfxdjLTHKQ(MavACcOZjrrwNavO5jPQ7Pq1(eahePYcrQ6HuctuHsUOe0gfOcoPe4MGQDsPgQcLAPsONs1uPK2kLOVkrP9c9xszWkDyrlMOESqtMWLrTzjLplOgTKCAeVgjz2k62GSBGFRQHJuoUav0Yj55umDPUUc2UG8DI48eP1lqvZxGSFvgHHwrFS4A5WSr6r3oHy0DcKf36vP4LeC8wtji0Pl2KhyqROnm0k60jtMKwk6gYKbrg9cacsm7xHo4bm62jeJUtMmiYOxiiLNSaLr3cPXjBnvH52G0JoDQWg0JsJtwRtvyUnJddDpQi0A05GZbcnASq3W0QgcEJMHJkUVD0TLFBNQWCRtmAPqCBqbDBNQWCRly5HA10JPPjGW6d0UTUBhDB8)P4La0LhQvt3W0QgcEJMHJkU1hOD7OBd2TYd1QPByAvdbVrZWrf36d0qh(lSmv2jeJo6fzZpOISbTIn6f5jNggTlrbwGWOGo8xyNqm6OBrfhPc(hIHyqJYyJ2LqROtNmzsAPOh6jcn5F2OxaqqIz)k0bpGr3oHy0T8jIBP)Nn6fcs5jlq6r3JkcTgDcWKaslvtOscqZ0zKkZT1Fl1F7OBnCRj)GbJEtyfSYK2yOfVna3sbD4VWYuzNqm6OxKn)GkYg0k2OxKNCAy0UefybcJc6WFHDcXOJUfvCKk4FigIbnkJnAtDOv0PtMmjTu0HiaHM8djJEbabjM9Rqh8agD7eIrhobiUL(hsg9cbP8KfOm6winozRPkm3gKE0Ptf2GEuACYADQcZTzCyO7rfHwJohCoqOrJf6gMw1qWB0mCuX9TJUTtvyU1jgTuiUD0TX)NIxcqxEOwnndtRAi4nAgoQ4wxXqjbyUT(BHD7OBd2TYd1QPByAvdbVrZWrf36d0qh(lSmv2jeJo6fzZpOISbTIn6f5jNggTlrbwGWOGo8xyNqm6OBrfhPc(hIHyqJYyJ2JbTIoDYKjPLIUPkfVeTOknvOxaqqIz)k0bpGr3oHy09Qu8sU1cvAQqVqqkpzbsp6EurO1O35KbTUPkfVeTOknv6miLNSaD4VWYuzNqm6OxKn)GkYg0k2OxKNCAy0UefybcJc6WFHDcXOJUfvCKk4FigIbnkJnAtn0k60jtMKwk6qeGqMbcwHEbabjM9Rqh8agD7eIrhobiKzGGvOxiiLNSaPhDpQi0A0J)pfVeGUPkfVenjVsOj4SR0JvPkmBUD8BPC7OBLhQvtp0te1EfKUPZiv3gGBl)2XqTBlJBlrTBd4TgU1KFWGrVjSQefTXqlEBDOd)fwMk7eIrh9IS5hur2GwXg9I8KtdJ2LOalqyuqh(lStigD0TOIJub)dXqmOrzSrBQhTIoDYKjPLIEONi06xPyqJEbabjM9Rqh8agD7eIr3YNiU16RumOrVqqkpzbsp6EurO1Ol(w3uLIxIMKxj0OLeGUIHscWCBaULA6u72r3k(wpucrJOirT(hIv6kgkjaZTb4wQPtTBhDBWUvEOwnDAVewPra1gmKhOpq72Gc6w5HA10d9erTxbPB6ms1T1Fl1qh(lSmv2jeJo6fzZpOISbTIn6f5jNggTlrbwGWOGo8xyNqm6OBrfhPc(hIHyqJYyJ2bx0k60jtMKwk6YSYWkQiGWOxaqqIz)k0bpGr3oHy0PNvgwrfbeg9cbP8Kfi9O7rfHwJU8qTA6HEIO2RG0nDgP62am(Tup1qh(lSmv2jeJo6fzZpOISbTIn6f5jNggTlrbwGWOGo8xyNqm6OBrfhPc(hIHyqJYyJ2bIwrNozYK0sr3uLIxIMKxj0eC2vOxaqqIz)k0bpGr3oHy09Qu8sUTSVsC7yXzxHEHGuEYcKE09OIqRrpoOumO1iatciTunHkjGBd4THJIBdWTeGjbKwQECqPyqF7OBl)wcWKaslvpoOumOVTmFB53ghukg0AeGjbKwQMqLeWTb82WrXT1DBzCB53sDuUTmUL6OCBaVTZjdADfN0yL2xtZ8dtJorJbP8Kf3w3T1FlmkuUTo0H)cltLDcXOJEr28dQiBqRyJErEYPHr7suGfimkOd)f2jeJo6wuXrQG)Hyig0Om2ODzcTIoDYKjPLIoTxcR0iGAdgYdqVaGGeZ(vOdEaJUDcXOp2VewDBbGAdgYdqVqqkpzbsp6EurO1Oh)FkEjaDtvkEjAsELqtWzxPhRsvy2C743s52r3kpuRMEONiQ9kiDtNrQUna3w(TJHA3wg3wIA3gWBnCRj)GbJEtyvjkAJHw826UnOGUTtvyU1BceR1VMGW3w)43sDuqh(lSmv2jeJo6fzZpOISbTIn6f5jNggTlrbwGWOGo8xyNqm6OBrfhPc(hIHyqJYyJ2WOGwrNozYK0srp0teAY)SrVaGGeZ(vOdEaJUDcXOB5te3s)pB0leKYtwG0Jo8xyzQStigD0lYMFqfzdAfB0lYtonmAxIcSaHrbD4VWoHy0r3Ikosf8pedXGgLXgTHbdTIoDYKjPLIUPkfVenjVsOj4SRqVaGGeZ(vOdEaJUDcXO7vP4LCBzFL42XIZUc9cbP8Kfi9O7rfHwJE53MXMeI1yadryZT1p(TJ52Gc62YVTZjdADfN0yL2xtZ8dtJods5jlUD0TzSjHyngWqe2CB9JFBPBR726UD0TXbLIbTgbysaPLQjujbCBaVnCuCBaULamjG0s1Jdkfd6BhDB53saMeqAP6XbLIb9TL5Bl)24GsXGwJamjG0s1eQKaUnG3gokUTUBlJBl)wQJYTLXTuhLBd4TDozqRR4KgR0(AAMFyA0jAmiLNS426UTUBR)wyuOGo8xyzQStigD0lYMFqfzdAfB0lYtonmAxIcSaHrbD4VWoHy0r3Ikosf8pedXGgLXgTHvcTIoDYKjPLIUKK0OxaqqIz)k0bpGr3oHy0lBsA0leKYtwG0JEzts7C8bcd6X)NIxcqp0teAY)S1vmusag0Ptf2GUHJJh)FkEja9qprOj)ZwxXqjbyq3JkcTg94)tXlbOh6jcn5F26kgkjaZTb4wk3o624)tXlbOh6jcn5F26kgkjaZT1FB4O42aElf9sbIo8xyzQStigD0lYMFqfzdAfB0lYtonmAxIcSaHrbD4VWoHy0r3Ikosf8pedXGgLXgTHrDOv0PtMmjTu0fednwzipa9cacsm7xHo4bm62jeJ(yrm0yLH8a0leKYtwG0JUhveAn6XbLIbTgbysaPLQjujbCBaVnCuCBaULamjG0s1Jdkfd6BhDBWUvEOwnDAVewPra1gmKhOpq72Gc62YVvEOwn9qpru7vq6MoJuDBaUn4s93o624)tXlbOBQsXlrtYReAco7k9yvQcZMBh)wk3o624GsXGwJamjG0s1eQKaUnG3gokUna3saMeqAP6XbLIb9T1Ho8xyzQStigD0lYMFqfzdAfB0lYtonmAxIcSaHrbD4VWoHy0r3Ikosf8pedXGgLXgTHng0k60jtMKwk6qeGqtEMMg9cacsm7xHo4bm62jeJoCcqCl9Z00OxiiLNSaPhDpQi0A0ZytcXAmGHiS526h)wQHo8xyzQStigD0lYMFqfzdAfB0lYtonmAxIcSaHrbD4VWoHy0r3Ikosf8pedXGgLXgTHrn0k60jtMKwk6sssJEbabjM9Rqh8agD7eIrVSjPrVqqkpzbsp6LnjTZXhimOh)FkEjaDicqOjpttRRyOKamOtNkSbDdhhp()u8sa6qeGqtEMMwxXqjbyq3JkcTg94)tXlbOdracn5zAADfdLeG52aClLBhDB8)P4La0HiaHM8mnTUIHscWCB93gokUnG3srVuG3o62m2KqSgdyicBUT(XVLAOd)fwMk7eIrh9IS5hur2GwXg9I8KtdJ2LOalqyuqh(lStigD0TOIJub)dXqmOrzSrByupAfD6KjtslfDtvkEjAsELqtWzxHEbabjM9Rqh8agD7eIr3RsXl52Y(kXTJfNDf6fcs5jlq6r3JkcTg9YVnJnjeRXagIWMBRF8BhZTbf0TLFBNtg06koPXkTVMM5hMgDgKYtwC7OBZytcXAmGHiS526h)2s3w3T1D7OBJ)pfVeGUPkfVenjVsOj4SR0JvPkmBUD8BlHo8xyzQStigD0lYMFqfzdAfB0lYtonmAxIcSaHrbD4VWoHy0r3Ikosf8pedXGgLXgTHfCrROtNmzsAPOBQsXlPgHbc0laiiXSFf6GhWOBNqm6EvkEj1imqGEHGuEYcKE09OIqRrpy325KbToebiKzGGv6miLNS42r3kpuRMEONiQ9kiDtNrQUna3cJAOd)fwMk7eIrh9IS5hur2GwXg9I8KtdJ2LOalqyuqh(lStigD0TOIJub)dXqmOrzSrBybIwrNozYK0sr3uLIxIMKxj0c9eb6faeKy2VcDWdy0TtigDVkfVKBl7Re3A5teOxiiLNSaPhDpQi0A07CYGw3uLIxIMKxj0c9eHods5jlUD0TLFlbysaPLQhhukg03wMVT8BJdkfdAncWKaslvtOsc42aEB4O426UTmULAuUTUBR)wyuOGo8xyzQStigD0lYMFqfzdAfB0lYtonmAxIcSaHrbD4VWoHy0r3Ikosf8pedXGgLXgTHvMqROtNmzsAPOBQsXlrtYReA0sca9cacsm7xHo4bm62jeJUxLIxYTL9vIBh7KaqVqqkpzbsp6winozRPkm3gKE0Ptf2GEuACYADQcZTzCyO7rfHwJENtg06qedRKQZGuEYIBhDR4BDtvkEjAsELqJwsa6kgkjaZT1FB4O42r3c9HiGWOd)fwMk7eIrh9IS5hur2GwXg9I8KtdJ2LOalqyuqh(lStigD0TOIJub)dXqmOrzSr7suqROtNmzsAPOhkHOruKOw)dXk0laiiXSFf6GhWOBNqm6wMq0iks8wR)qSc9cbP8Kfi9OBH04KTMQWCBq6rNovyd6rPXjR1Pkm3MXHHUhveAn6DozqRdrmSsQods5jlUD0TLFR4B9qjenIIe16FiwPRyOKam3w)Tu3Tb82WrXTbf0TIV1nvP4LOj5vcnAjbORyOKam3w)Tu3Tb82WrXT1Ho8xyzQStigD0lYMFqfzdAfB0lYtonmAxIcSaHrbD4VWoHy0r3Ikosf8pedXGgLXgTlbdTIoDYKjPLIUPkfVenjVsOrlja0laiiXSFf6GhWOBNqm6EvkEj3w2xjUDStca9cbP8Kfi9O7rfHwJEWUTZjdADiIHvs1zqkpzXTJUny32Kiveq4BhDB53MXMeI1yadryZT1Fl1UnOGUTZjdA9CWqJej)GrZqJOiTrNbP8Kf3guq325KbTUPkfVePAeGHeUQ1zqkpzXTbf0TPQj1YyRBOvXkw7RPraMeqAP6miLNS426qh(lSmv2jeJo6fzZpOISbTIn6f5jNggTlrbwGWOGo8xyNqm6OBrfhPc(hIHyqJYyJ2LkHwrNozYK0srpucrJOirT(hIvOxaqqIz)k0bpGr3oHy0TmHOruK4Tw)Hyf6fcs5jlq6r3JkcTg9GDBNtg06qedRKQZGuEYIBhDBWUTjrQiGW3o62YVnJnjeRXagIWMBR)2XCBqbDBNtg06MemtPaDgKYtwCBqbDB5325KbTEoyOrIKFWOzOruK2OZGuEYIBhDBQAsTm26dGjNMkTUI1mvP4Ly0zqkpzXT1DBDOd)fwMk7eIrh9IS5hur2GwXg9I8KtdJ2LOalqyuqh(lStigD0TOIJub)dXqmOrzSr7suhAfD6KjtslfDtvkEjAsELqJwsaOxaqqIz)k0bpGr3oHy09Qu8sUTSVsC7yNea6fcs5jlq6r3cPXjBnvH52G0JoDQWg0JsJtwRtvyUnJddDpQi0A0d2TDozqRdrmSsQods5jlUD0Tb72MePIacF7OB7ufMB9MaXA9Rji8Tb4wyuUD0TLFBgBsiwJbmeHn3w)Tu72r3w(TDozqRNdgAKi5hmAgAefPn6miLNS42Gc62oNmO1nvP4LivJamKWvTods5jlUTUBRdD4VWYuzNqm6OxKn)GkYg0k2OxKNCAy0UefybcJc6WFHDcXOJUfvCKk4FigIbnkJnAxAmOv0PtMmjTu0dLq0iksuR)Hyf6faeKy2VcDWdy0TtigDltiAefjER1FiwHEHGuEYcKE0TqACYwtvyUni9OtNkSb9O04K16ufMBZ4Wq3JkcTg9GDBNtg06qedRKQZGuEYIBhDBWUTjrQiGW3o62ovH5wVjqSw)AccFBaUfgLBhDB53MXMeI1yadryZT1F7yUnOGUTZjdADtcMPuGods5jlUnOGUT8B7CYGwphm0irYpy0m0iksB0zqkpzXTJUnvnPwgB9bWKttLwxXAMQu8sm6miLNS426UTo0H)cltLDcXOJEr28dQiBqRyJErEYPHr7suGfimkOd)f2jeJo6wuXrQG)Hyig0Om2ODjQHwrNozYK0sr3uLIxIMKxj0OLea6faeKy2VcDWdy0TtigDVkfVKBl7Re3o2jbGEHGuEYcKE0TqACYwtvyUni9OtNkSb9O04K16ufMBZ4Wq3JkcTg9GDBNtg06qedRKQZGuEYIBhDBWUTjrQiGW3o62ovH5wVjqSw)AccFBaUfgLBhDB53MXMeI1yadryZT1Fl1UD0TPQj1YyRBOvXkw7RPraMeqAP6miLNS426qh(lSmv2jeJo6fzZpOISbTIn6f5jNggTlrbwGWOGo8xyNqm6OBrfhPc(hIHyqJYyJ2LOE0k60jtMKwk6qeGqR2mLIEbabjM9Rqh8agD7eIrhobiUn4WmLIEHGuEYcKE0Ptf2GESkjGXHHo8xyzQStigD0lYMFqfzdAfB0lYtonmAxIcSaHrbD4VWoHy0r3Ikosf8pedXGgLXgB0lYtonmAxIsjQhwjkuVEj0DACKKtsWNn5bODjQfi2ica]] )

    storeDefault( [[SimC Shadow: vf]], 'actionLists', 20261206.2, [[dmKpHaqifIUeLqYMujnkqXPuv1Qui9kfc3cuk7IidJO6yQultbEMIcnnffDnkbBtrbFJsiACuP6CucPwhLqO5rr09aLSpkchKI0cPe9qkPMiLq1fvjSrkHGtQO0njk7KkgkOuzPkQEQOPsLSvQu(Qkr2lQ)cYGL6WclMcpMQMmHldTzvv(ScA0QkNgXRvOMTkUTQSBGFJ0WbvhhuQA5K65KmDLUUISDkQVtPA8ucLZtPSEvIA(us2VK5B2fNwC8xmDw2soDIhYzsEwxD(fcQDlIvB(hNM6xcfOyxSZn7IttnihYAJt1KwJabQHwk0leauP4CwGG4JLQ5eqbiNoXd5mN0AeiqD1UOvlleauP48cqyCqbBjNPxtGVCUXbbRKAsRrGa1qlf6fcaQusiimoOO6RvtaQaqwBs(jTgbB1MawvpWcvFTAyQ2tPhb1oqYmLiGmONvAcE1wzv1Ek9iO2bsMPeb0s1AeSstWR2kRQ2tPhb1oqs9fcQDi7uTasGX(jnbVARSQAJPF)KuFHGA3gebOid)wPj4v)V6RvVHEiUsl5HqlfsqWQnjSQ2COjHXbLudE(p0pUAyRAyQMaubGS2Ge6GaGuB4hRQ(pNYOc3cTt8qo5CoQOtApQyx8Y5C8GHczNbYVD)woNYOcN4HCYP1FOFSmQz8HGLn4LDgWU40udYHS24uroiWJColqq8Xs1CcOaKtN4HCMKdc8iNxacJdkydoT2M)GUc9qCvSLCAQEOItVn)bH2qpexfSU5m9Ac8Lte2prGdhfske(30Lvqk0RXT6Rvdt1BOhIRerbfcr1wzv1BOhIRKanM(9tYhQLagknbV6)vFTApLEeu7ajJPF)Kui8VPlRGuOxJR0e8QVw9iR2y63pjfc)B6Ykif614knbV6RvtaQaqwBqcDqaqQn8JvvBIQVLZPmQWTq7epKtoNJk6K2Jk2fVCohpyOq2zG8B3VLZPmQWjEiNCA9h6hlJAgFiyzdEzNzKDXPPgKdzTXPzkrazqplNZceeFSunNaka50jEiNUrjIQTKEwoVaeghuWwYPmQWTq7epKtoNJk6K2Jk2fVCohpyOq2zG8B3VLZPmQWjEiNCA9h6hlJAgFiyzdEzNzYU40udYHS24u9fcQDi7uTasGX(X5SabXhlvZjGcqoDIhYz(fcQ9QVevlQ2IJX(X5fGW4Gc2sotVMaF5eH9te4WrH0LXXki0ITO(raXoPQ(A1iSFIahokKEbyyC5qb9cbavQQVwTX0VFsxghRGql2I6hbe7KsAcoNYOc3cTt8qo5CoQOtApQyx8Y5C8GHczNbYVD)woNYOcN4HCYP1FOFSmQz8HGLn4LDSa7IttnihYAJZhbiGmOpdoNfii(yPAobuaYPt8qoLraIQTK(m48cqyCqbBWP128h0vOhIRITKtt1dvC6T5pi0g6H4QG1nNPxtGVCIW(jcC4OqsHW)MUScsHEnUvFT6n0dXvIOGcHO6Rv7P0JGAhizm97hKcH)nDzfKc9ACL04liav1MS67QVw9iR2y63pjfc)B6Ykif614knbV6RvtaQaqwBqcDqaqQn8JvvBIQVLZPmQWTq7epKtoNJk6K2Jk2fVCohpyOq2zG8B3VLZPmQWjEiNCA9h6hlJAgFiyzdEzNzGDXPPgKdzTXP6leu7qEDO(4CwGG4JLQ5eqbiNoXd5m)cb1E1wRd1hNxacJdkyl5m9Ac8LZnoiyLuFHGAhYRd1NeccJdk4ugv4wODIhYjNZrfDs7rf7IxoNJhmui7mq(T73Y5ugv4epKtoT(d9JLrnJpeSSbVSJfj7IttnihYAJtZuIaAPAncwoNfii(yPAobuaYPt8qoDJsev7IQ1iy58cqyCqbBjNPxtGVCkORK6leu7q2PAbe8GaK04liav1MOAlizHQVwTGUsMJhCIM4Hw6K)tsJVGauvBIQTGKfQ(A1Wu9iREJdcwj1KwJabQHwk0leauPKqqyCqr1wzv1Wu9gheSsQjTgbcudTuOxiaOsjHGW4GIQVw9g6H4kTKhcTuibbR2evBo0KW4GsQbp)h6hxnSvnmvtaQaqwBqcDqaqQn8Jvv)V6ru9miV6)v)NtzuHBH2jEiNCohv0jThvSlE5CoEWqHSZa53UFlNtzuHt8qo506p0pwg1m(qWYg8YoUZU40udYHS248racdeiqnNZceeFSunNaka50jEiNYiaHbceOMZlaHXbfSLCMEnb(YjbOcazTbj0bbaP2WpwvTjGv1WuT5qtcJdk5fql5HvpIQHPAZHMeghu6lulcHMJt1JwnmvFxnSvTcxidkysjTeupqo0mH7R(F1)REevdt1wOAyR6zS6rRwHlKbfmPKwcQhihAMW9v)V6rR2y63pjJdLkotQvIanbV6ru9GQhT6noiyL(r1Rgvki6pO9dHEeGqIaHGW4GIQhTAfUqguWKsAjOEGCOzc3x9)QVwnmvpYQ34GGvsnP1iqGAOLc9cbavkjeeghuuTvwvnmvVXbbRKAsRrGa1qlf6fcaQusiimoOO6RvVHEiUsl5HqlfsqWQnr1MdnjmoOKAWZ)H(XvdBvtaQaqwBqcDqaqQn8Jvv)V6)CkJkCl0oXd5KZ5OIoP9OIDXlNZXdgkKDgi)29B5CkJkCIhYjNw)H(XYOMXhcw2Gx2XIMDXPPgKdzTXjCQDudra)MuekGZzbcIpwQMtafGC6epKtyh1oQREwWVjfHc48cqyCqbBjNPxtGVCsaQaqwBqcDqaqQn8JvvBcyvnmvBo0KW4GsEb0sEy1JOAlu9OvBm97NKXHsfNj1krGMGx9Ovdt13vpIQVRE0Qv4czqbtkPLG6bYHMjCF1)R(F1xRgMQhz1BCqWkPM0Aeiqn0sHEHaGkLeccJdkQ2kRQgMQ34GGvsnP1iqGAOLc9cbavkjeeghuu91Q3qpexPL8qOLcjiy1MOAZHMeghusn45)q)4QHTQHPAcqfaYAdsOdcasTHFSQ6)vpIQNH7Q)x9FoLrfUfAN4HCY5CurN0EuXU4LZ54bdfYodKF7(TCoLrfoXd5KtR)q)yzuZ4dblBWl7ClNDXPPgKdzTXPbQvOEmbmKZzbcIpwQMtafGC6epKtlrTc1JjGHCEbimoOGTKZ0RjWxonM(9tYmLi(r1pj1g(XvBcyv9T8QVwnbOcazTbj0bbaP2WpwvTjHv1dKx91QHP6rw9gheSsQjTgbcudTuOxiaOsjHGW4GIQTYQQHP6noiyLutAnceOgAPqVqaqLscbHXbfvFT6n0dXvAjpeAPqccwTjQ2COjHXbLudE(p0pUAyRAyQMaubGS2Ge6GaGuB4hRQ(F1JO6zqE1)R(pNYOc3cTt8qo5CoQOtApQyx8Y5C8GHczNbYVD)woNYOcN4HCYP1FOFSmQz8HGLn4LDUVzxCAQb5qwBCQ(cb1oKDQwajWy)4CwGG4JLQ5eqbiNoXd5m)cb1E1xIQfvBXXy)48cqyCqbBjNPxtGVCct1HFjMrieGpcQQ2KWQ6zwTvwvnmvVXbbRKgd4OgI(dsrNokjeeghuu91Qd)smJqiaFeuvTjHv1dQ(F1)R(A1(jTgblebOcazTbj0bbu9Ovp0lQ2evtaQaqwBs(jTgbB1xRgMQjavaiRnj)KwJGTAyRAyQ2pP1iyHiavaiRniHoiGQhT6HEr1)REevdt13wO6ru9TfQE0Q34GGvsJbCudr)bPOthLebcbHXbfv)V6)vBYQVLlNtzuHBH2jEiNCohv0jThvSlE5CoEWqHSZa53UFlNtzuHt8qo506p0pwg1m(qWYg8Yo3dyxCAQb5qwBCApilNZceeFSunNaka50jEiNxkilNxacJdkyl58sbzt0tbcfNEk9iO2bsMPebKb9SsA8feGItt1dvCQqpS8u6rqTdKmtjcid6zL04liafNPxtGVC6P0JGAhizMseqg0ZkPXxqaQQnr1YR(A1Ek9iO2bsMPebKb9SsA8feGQAtw9qVO6rRwU0a35ugv4wODIhYjNZrfDs7rf7IxoNJhmui7mq(T73Y5ugv4epKtoT(d9JLrnJpeSSbVSZ9mYU40udYHS248raciJtOwoNfii(yPAobuaYPt8qoLraIQT8eQLZlaHXbfSLCMEnb(Yz4xIzecb4JGQQnjSQEMCkJkCl0oXd5KZ5OIoP9OIDXlNZXdgkKDgi)29B5CkJkCIhYjNw)H(XYOMXhcw2Gx25EMSlon1GCiRnoThKLZzbcIpwQMtafGC6epKZlfKLZlaHXbfSLCEPGSj6PaHItpLEeu7aPhbiGmoHAL04liafNMQhQ4uHEy5P0JGAhi9iabKXjuRKgFbbO4m9Ac8LtpLEeu7aPhbiGmoHAL04liav1MOA5vFTApLEeu7aPhbiGmoHAL04liav1MS6HEr1JwTCPbUx91Qd)smJqiaFeuvTjHv1ZKtzuHBH2jEiNCohv0jThvSlE5CoEWqHSZa53UFlNtzuHt8qo506p0pwg1m(qWYg8Yo3wGDXPPgKdzTXP6leu7q2PAbKaJ9JZzbcIpwQMtafGC6epKZ8leu7vFjQwuTfhJ9JZlaHXbfSLCMEnb(Yjmvh(LygHqa(iOQAtcRQNz1wzv1Wu9gheSsAmGJAi6pifD6OKqqyCqr1xRo8lXmcHa8rqv1MewvpO6)v)V6Rv7P0JGAhiP(cb1oKDQwajWy)K8FHEiQQgwvpOARSQAyQgH9te4WrH0LXXki0ITO(raXoPQ(A1gt)(jDzCSccTylQFeqStkPj4v)NtzuHBH2jEiNCohv0jThvSlE5CoEWqHSZa53UFlNtzuHt8qo506p0pwg1m(qWYg8Yo3Za7IttnihYAJt1xiO2)rqGGZzbcIpwQMtafGC6epKZ8leu7)iiqW5fGW4Gc2sotVMaF5CKvVXbbR0JaegiqGAjeeghuu91QnM(9tYmLi(r1pj1g(XvBIQVTaNYOc3cTt8qo5CoQOtApQyx8Y5C8GHczNbYVD)woNYOcN4HCYP1FOFSmQz8HGLn4LDUTizxCAQb5qwBCQ(cb1oKDQwazMseColqq8Xs1CcOaKtN4HCMFHGAV6lr1IQDJseCEbimoOGTKZ0RjWxo34GGvs9fcQDi7uTaYmLiKqqyCqr1xRgMQjavaiRnj)KwJGTAyRAyQ2pP1iyHiavaiRniHoiGQhT6HEr1)REevpWcv)VAtw9TC5CkJkCl0oXd5KZ5OIoP9OIDXlNZXdgkKDgi)29B5CkJkCIhYjNw)H(XYOMXhcw2Gx252D2fNMAqoK1gNQVqqTdzNQfqWdcGZzbcIpwQMtafGC6epKZ8leu7vFjQwunSliaoVaeghuWwYP128h0vOhIRITKtt1dvC6T5pi0g6H4QG1nNPxtGVCUXbbR0JOqTnjeeghuu91Qf0vs9fcQDi7uTacEqasA8feGQAtw9qVO6Rv)OMjGHCkJkCl0oXd5KZ5OIoP9OIDXlNZXdgkKDgi)29B5CkJkCIhYjNw)H(XYOMXhcw2Gx252IMDXPPgKdzTXP54bNOjEOLo5)4CwGG4JLQ5eqbiNoXd50T4bNOj(QDrN8FCEbimoOGTKtRT5pORqpexfBjNMQhQ40BZFqOn0dXvbRBotVMaF5CJdcwPhrHABsiimoOO6Rvdt1c6kzoEWjAIhAPt(pjn(ccqvTjREgRE0Qh6fvBLvvlORK6leu7q2PAbe8GaK04liav1MS6zS6rREOxu9)QVw9g6H4kTKhcTuibbR2evBHQhT6HEbNYOc3cTt8qo5CoQOtApQyx8Y5C8GHczNbYVD)woNYOcN4HCYP1FOFSmQz8HGLn4LDgiNDXPPgKdzTXP6leu7q2PAbe8Ga4CwGG4JLQ5eqbiNoXd5m)cb1E1xIQfvd7ccGZlaHXbfSLCMEnb(Y5iREJdcwPhrHABsiimoOO6RvpYQxIFmbmS6Rvdt1HFjMrieGpcQQ2KvBHQTYQQ34GGvkMuWjEcDsbPGt0KvjHGW4GIQTYQQ34GGvs9fcQDBqeGIm8BLqqyCqr1wzv1HEj)c)kPG)HAeI(dIaubGS2KqqyCqr1)5ugv4wODIhYjNZrfDs7rf7IxoNJhmui7mq(T73Y5ugv4epKtoT(d9JLrnJpeSSbVSZGB2fNMAqoK1gNMJhCIM4Hw6K)JZzbcIpwQMtafGC6epKt3IhCIM4R2fDY)X5fGW4Gc2sotVMaF5CKvVXbbR0JOqTnjeeghuu91Qhz1lXpMagw91QHP6WVeZiecWhbvvBYQNz1wzv1BCqWkPcWjSbKqqyCqr1wzv1Wu9gheSsXKcoXtOtkifCIMSkjeeghuu91Qd9s(f(vAcCWq9bTFiK6leu7kjeeghuu9)Q)ZPmQWTq7epKtoNJk6K2Jk2fVCohpyOq2zG8B3VLZPmQWjEiNCA9h6hlJAgFiyzdEzNbdyxCAQb5qwBCAoEWjAIhAPt(poNfii(yPAobuaYPt8qoDlEWjAIVAx0j)hNxacJdkyl50AB(d6k0dXvXwYPP6Hko928heAd9qCvW6MZ0RjWxod)smJqiaFeuvTjQ(U6RvpYQ34GGv6ruO2MeccJdkQ(A1JS6L4htadR(A1WunmvFx9iQwUK8bvpA1gt)(jzMse)O6NKAd)4Q)x9OvBo0KW4Gsc6czEHeWh6fvpA1BOhIR0sEi0sHeeSAlQQHP6HEr1JwnmvFBHzO6ruT5qtcJdkPWqdjGp0lQE0QHP6WVeZiecWhbvvdBvFx9)Q)x9)Q)xTjQ(MtzuHBH2jEiNCohv0jThvSlE5CoEWqHSZa53UFlNtzuHt8qo506p0pwg1m(qWYg8YodMr2fNMAqoK1gNQVqqTdzNQfqWdcGZzbcIpwQMtafGC6epKZ8leu7vFjQwunSliaoVaeghuWwYP128h0vOhIRITKtt1dvC6T5pi0g6H4QG1nNPxtGVCg(LygHqa(iOQAtu9D1xREKvVXbbR0JOqTnjeeghuu91Qhz1lXpMagw91QHPAyQ(U6ruTCj5dQE0QnM(9tYmLi(r1pj1g(Xv)V6rR2COjHXbLe0fszhoKa(qVO6rREd9qCLwYdHwkKGGvBrvnmvp0lQE0QHP67B3REevBo0KW4Gskm0qc4d9IQhTAyQo8lXmcHa8rqv1Ww13v)V6)v)V6)vBIQV5ugv4wODIhYjNZrfDs7rf7IxoNJhmui7mq(T73Y5ugv4epKtoT(d9JLrnJpeSSbVSZGzYU40udYHS248racOFNWgNZceeFSunNaka50jEiNYiar1weoHnoVaeghuWwYPP6Hko9FbbaRBoLrfUfAN4HCY5CurN0EuXU4LZ54bdfYodKF7(TCoLrfoXd5KtR)q)yzuZ4dblBWl7mWcSlon1GCiRnovFHGAhYovlGGheaNZceeFSunNaka50jEiN5xiO2R(suTOAyxqaCEbimoOGTKtzuHBH2jEiNCohv0jThvSlE5CoEWqHSZa53UFlNtzuHt8qo506p0pwg1m(qWYg8YlNZXdgkKDgiFWmCpq(minGZeo6jXHC5yjua7mWcUZlZa]] )

    -- HekiliTauri: displays

    storeDefault( [[Shadow AOE]], 'displays', 20261206.1, [[dStTgaGFkPdsLwOI8qPutecXfLkBKi9rPiJeb1jrOxIuXmLI6MivANu8tPQHIklLi6PQMkuUksv2kekgoIggeTwiu66i54eHPR0EfNNsnykXHLSyu6XOyYqQldAZOQpdjJgQonjFNOETuOBjf42kQDt43ahJkwge8mPGMgeQUgsvTneK2oszCqiz8iW6qqSEPKNtQLtv7ccPMTchNGLRXbYC04Yuob988A4sNjDmo5mf5Qac3HcLiVDNbRtYC0kn5OSXSjH5m5schWsdJbbKiqOoiGKqr0o5fLVWSjH5Su885sqPyAeXO0FThWC2CjOGuq0TlYvbe6mLpReUuligK5nY6kyWb(CSEojj2eHXY3YJcUC06cBUMeogshLgpS51GeVooqMJwxmo52X0aeAiY8T8OGRuGy)ApG590dRzIMUCcIPbonK(5ACGmDG2SkbALaLot5KEidyMTwxUMZVAUTvlhVqdKjeRwi9qgWmBT5sqbPGOjkqRyQf41zkVgK4fw5rbxoACX4KRXbYUDHnFwjC7IPH5ZfbUuligK52988A42UixfqOJbzob988A42UixfqOJbzEniXR2Gz2A5O1fJtEniXl3HCzR5O1fJtEnKlBnhnUmLJgYxuJ1LR58RMBB1YXl0azcXQf0q(IAS5ACGmrbAftTaVot5sqbPGiIYdzwfqKljXMimwUhoYB3zW6KmNDOA1QPbqoS52988A4suGwXulWRJbzUIbiozXOeOIH(5fLVCfm4aF(upgwpDBUtkwotrUkGqkqSFThW8E6H1mrtxodyMTwoACHnVrwPaXMZHz1YlH2Qft59a5CMICvaHRGbh4ZN6XW6PBEJSsbI9R9aM3tpSMjA6Y14azxkFruWdcBEniXlSYJcUC06IXjNGEEEnCjkqRyQf41XGmxckifenDM0zkFlpk4kfi2RAbJXbHCnoqgR8OGRot5fLVojCmiIiXGmVgK41XbYC04IXj3uZW8JxObYwT423LRyacelamhJd9ZRbjE5oKlBnhnUyCYRHCzR5O1LPCFjqbXSjH5fRAOw78tczu1q1Qwfqedc0hrLZdeBohMvlVeARwmL3dKZ3YJcUsbInNdZQLxcTvlMY7bY52988A4sNjDmnWjxRMjhq3(UyqixJdK5O1LPCgWmBTC06cBotrUkGqkqSx1cgJdc50uAfRAOwBmBsyoBUeuqkiAPaXEvlymoiKB3ZZRHlw5rbxDmiZT7551W1LYxXGmxtchdPJsJ3gma(GL7JXjVIXjNngNCuX4KnFUi4yX4KZuKRciKceBohMvlVeARwmL3dKZj9Q5YBtKbiUQfmgehzUsGwXulW7kyWb(Cjj2eHXY3YJcUUcgCGpFQhdRNUssSjcJL7lbkyBCitJzkVrwPaXEvlymoiKpxe42fdY8AqIxTbZS1YrJlgNCnoqUDrUkGqh2CsVAU82sbI9QwWyCqixJdKVSAzWD7cBUGAMidqOJXjxJdKpwMY7ef7aIot5fLVORsaZuEr5lIcEaMnjmNLINpVO8f9eQnNCu2qFUghi7sTGWMtqppVgUyLhfC1XGmFlpk4YrJlS5e0ZZRHRlLVIbz(SsCSyqMlbfKc6ouOeZqXMZKJiq(IASzkxJdKVSAzWDPwqMYzhQwTAAaKDhJWMlbfKcIMidqCvlymioYSja]] )

    storeDefault( [[Shadow Primary]], 'displays', 20261206.1, [[dSJTgaGFkLdkflusEOKQjkvkxuQAJKuFusXirQ4Ki0lrqntPsUjjHDsXpvudfflLK0tvnvOCvKkTvPsLJJu1Wr0AbrPHbsBJKitxP9kopLmykvhMQftIhJstguUmKnJkFgunAO60e9Du1RLu6wGO62kYUj8BGJjLwgi8meetJKOUgiY1rY2rkJdefJhbwhcsRxQ45KA5sSlPsvZwHtBWYzDYvceQbI9YoOyAHiNEkjBTDNu)1AGY9CFqI7hhWZqRpM2C6PquiyeUsNQCnoGNOaMK1xqrNQCvrdKRrXabuiuPwiGQsDFB(KuCSyGMp5e00hd081lWrRAGyZzWSz)UqBZUXlfaFonPwQihY1cZIeLRK7dsC)4aEgAmX0MRjrJH6HRXJsohqS5my2SFxOTz34LcGp)KiwPpKD8vceXabKGm5ACapdnMuL7dsCVzW7wAgA9X0MlzbIt6Ssb8yGuETkncwCqjhBMrvI1qhSCFqI7yEboAzO1htBUghWx3jxjqOJsobXanxqnrKfi0XOY5ovXpjAmi2TyGMxRIAGy)Anq5Z0fRlIM(CTCICGAM7JbICNQ4efCamlsuUcfhxEXfWr1XrS1MQCPaMK1xqPrWIdk5QsSg6GLtWmhNgTnufpgO5ovXvHuGsvUYq2PtndaFuY14a(gQfKQCFqI71btk(YqRpM28EHRmqWsvU1mhNgTefWKS(ck6yGMtWmhNgTefWKS(ck6yGMRXb8yEboA1PkN1jxjq0iyXbL8QzmSzvKxRIAGyZzWSz)UqBZUXlfaFUtv8gbloOKxnJHnRIU6vJLlzbcilamftlKYTM540OTUtUsGqhd0CcM540OTUtUsGqhd08cAKxV3G1RA(Ku0qTGyGM7ufhZIeLRqXXLtpfIcbtnqSx2bftle5RxGJw1aXEzhumTqKtwKtEXsnqSx2bftle5WKAYHBHzrIY9CYcIfmP4Bdtx5xov3M9J7Wa8eQn7KfelysX38jNGgQfed0CYICYlwezbIl7GIbsqZxVahTm0yIsUghWFE5YI3qTGuLRXb8nufNOGdeLCFqI7ndE3sZqJjM2C6PquiyezbIl7GIbsqZNCcowmT5RxGJwgA9rjVBioNASPkF9cC0Qgi2Vwdu(mDX6IOPpN1jxjqOgi2CgmB2Vl02SB8sbWNtpfIc1nzbXUsGixvI1qhSCFW7wAgA9PkV4c4imlsuURihY1kN1jxjqOgi2Vwdu(mDX6IOPp3AMJtJwcxPJbYBZ14a(M(uL7dsCVoysXxgAmX0MB8ju(XDyaEB2zkYjVyLRXb8m06tvUvmqoeec0CNQ40vi3CYHBHk5emZXPrlHR0X0MtWmhNgTyEboA1Xan3AMJtJwmVahT6yGMddX5uJTHPR8lNQBZ(XDyaEc1MDyioNAS5ACa)5LllEtFQYvgYoDQza4BgJOK7dsChZlWrldnMyAZPNcrHGruatY6lOOtvUghWtyKLIuatkGRtvoRtUsGOziHlYR3BW6vnNfmP4ldnMOKxRIAGyVSdkMwiYTM540OTHQ4XanF9cC02iyXbL8QzmSzvOkXAOdw(Ku00hdHKZcMu8LHwFuYPNcrHGv3jxjqOtvo9uikuZqcxmHeBoBUMengQhUgVoyakbl3JPnxjM2C4X0MxIPnBUghWFSuL7dE3sZqJjvzta]] )

end
