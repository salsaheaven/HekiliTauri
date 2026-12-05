
        -- ====================================================================
        -- HekiliTauri: Gleichgewicht (Balance) – neu für 7.3.5
        -- Werte aus der SimC-Spelldatenbank (Legion 7.3.5).
        -- ====================================================================

        addResource( "astral_power", SPELL_POWER_LUNAR_POWER, true )

        -- Talente: Gleichgewicht
        addTalent( "force_of_nature", 205636 )
        addTalent( "warrior_of_elune", 202425 )
        addTalent( "starlord", 202345 )
        addTalent( "stellar_flare", 202347 )
        addTalent( "shooting_stars", 202342 )
        addTalent( "astral_communion", 202359 )
        addTalent( "blessing_of_the_ancients", 202360 )
        addTalent( "fury_of_elune", 202770 )
        addTalent( "stellar_drift", 202354 )
        addTalent( "natures_balance", 202430 )

        -- Artefakt
        addGearSet( 'scythe_of_elune', 128858 )
        addTrait( "new_moon", 202767 )
        addTrait( "power_of_goldrinn", 214508 )

        -- Ausrüstung (Gleichgewicht + Wächter)
        addGearSet( 'the_emerald_dreamcatcher', 137062 )
        addGearSet( 'oneths_intuition', 137092 )
        addGearSet( 'lady_and_the_child', 144295 )
        addGearSet( 'fury_of_nature', 151802 )

        -- Auren
        addAura( "celestial_alignment", 194223, "duration", 15 )
        class.auras[ 102560 ] = class.auras.incarnation
        class.auras[ 24858 ] = class.auras.moonkin_form
        addAura( "sunfire", 164815, "duration", 18 )
        addAura( "stellar_flare", 202347, "duration", 24 )
        addAura( "solar_empowerment", 164545, "duration", 40, "max_stack", 3 )
        addAura( "lunar_empowerment", 164547, "duration", 40, "max_stack", 3 )
        addAura( "warrior_of_elune", 202425, "duration", 3600, "max_stack", 3 )
        addAura( "owlkin_frenzy", 157228, "duration", 10 )
        addAura( "oneths_intuition", 209406, "duration", 3600 )
        addAura( "oneths_overconfidence", 209407, "duration", 3600 )
        addAura( "astral_acceleration", 242232, "duration", 20, "max_stack", 5 )
        addAura( "solar_solstice", 252767, "duration", 6 )
        addAura( "the_emerald_dreamcatcher", 224706, "duration", 5, "max_stack", 2 )
        addAura( "fury_of_elune", 202770, "duration", 3600 )
        addAura( "blessing_of_elune", 202737, "duration", 3600 )
        addAura( "blessing_of_anshe", 202739, "duration", 3600 )
        addAura( "starfall", 191034, "duration", 8 )
        addAura( "galactic_guardian", 213708, "duration", 15 )

        modifyAura( "moonfire", "duration", function( x )
            if spec.balance then return 22 end
            return x
        end )

        -- Hilfsfunktion: Multiplikator für Astralmacht-Erzeugung
        -- (Himmlische Ausrichtung/Inkarnation +50 %, Segen von Elune +25 %).
        state.ap_mult = setfenv( function()
            local m = 1
            if buff.celestial_alignment.up or ( spec.balance and buff.incarnation.up ) then m = m * 1.5 end
            if buff.blessing_of_elune.up then m = m * 1.25 end
            return m
        end, state )

        -- Mondphase (Neumond -> Halbmond -> Vollmond): 1, 2, 3.
        state.moon_stage = 1
        local real_moon_stage = 1

        RegisterUnitEvent( "UNIT_SPELLCAST_SUCCEEDED", function( _, unit, spell, _, _, spellID )
            if unit ~= 'player' then return end
            if spellID == 202767 then real_moon_stage = 2
            elseif spellID == 202768 then real_moon_stage = 3
            elseif spellID == 202771 then real_moon_stage = 1 end
            if spellID == 191034 then state.last_starfall = GetTime() end
        end )

        state.last_starfall = 0

        ns.balanceResetPrecast = function()
            state.moon_stage = real_moon_stage
            -- Sternenregen ist ein Bodeneffekt ohne Spieler-Buff: aus dem letzten Cast ableiten.
            local sf = state.last_starfall or 0
            if sf > 0 and state.now - sf < 8 then
                state.buff.starfall.name = class.abilities.starfall.name
                state.buff.starfall.count = 1
                state.buff.starfall.applied = sf
                state.buff.starfall.expires = sf + 8
                state.buff.starfall.caster = 'player'
            end
        end


        -- Fähigkeiten: Gleichgewicht

        addAbility( "lunar_strike", {
            id = 194153,
            spend = -12,
            spend_type = "astral_power",
            cast = 2.5,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 40,
            known = function () return spec.balance end,
        } )

        modifyAbility( "lunar_strike", "spend", function( x )
            return x * ap_mult()
        end )

        modifyAbility( "lunar_strike", "cast", function( x )
            if buff.warrior_of_elune.up or buff.owlkin_frenzy.up then return 0 end
            if talent.starlord.enabled and buff.lunar_empowerment.up then x = x * 0.8 end
            return x * haste
        end )

        addHandler( "lunar_strike", function ()
            shift( "moonkin_form" )
            if buff.warrior_of_elune.up then removeStack( "warrior_of_elune" )
            elseif buff.owlkin_frenzy.up then removeBuff( "owlkin_frenzy" ) end
            removeStack( "lunar_empowerment" )
        end )


        addAbility( "starfall", {
            id = 191034,
            spend = 60,
            spend_type = "astral_power",
            cast = 0,
            gcdType = "spell",
            cooldown = 0,
            min_range = 0,
            max_range = 40,
            known = function () return spec.balance end,
        } )

        modifyAbility( "starfall", "spend", function( x )
            if buff.oneths_overconfidence.up then return 0 end
            if talent.soul_of_the_forest.enabled then x = x - 20 end
            return x
        end )

        addHandler( "starfall", function ()
            shift( "moonkin_form" )
            removeBuff( "oneths_overconfidence" )
            applyBuff( "starfall", 8 )
            if set_bonus.tier20_4pc > 0 then addStack( "astral_acceleration", 20, 1 ) end
        end )


        addAbility( "stellar_flare", {
            id = 202347,
            spend = 10,
            spend_type = "astral_power",
            cast = 1.5,
            gcdType = "spell",
            cooldown = 0,
            talent = "stellar_flare",
            min_range = 0,
            max_range = 40,
            cycle = "stellar_flare",
        } )

        modifyAbility( "stellar_flare", "cast", function( x ) return x * haste end )

        addHandler( "stellar_flare", function ()
            shift( "moonkin_form" )
            applyDebuff( "target", "stellar_flare", 24 )
        end )


        local function addMoon( key, id, stage, cast, gainAP )
            addAbility( key, {
                id = 202767,
                name = GetSpellInfo( id ),
                texture = GetSpellTexture( id ),
                spend = -gainAP,
                spend_type = "astral_power",
                cast = cast,
                gcdType = "spell",
                cooldown = 15,
                charges = 3,
                recharge = 15,
                min_range = 0,
                max_range = 40,
                known = function () return spec.balance and IsPlayerSpell( 202767 ) end,
                usable = function () return moon_stage == stage end,
            }, id )

            modifyAbility( key, "cast", function( x ) return x * haste end )

            addHandler( key, function ()
                shift( "moonkin_form" )
                moon_stage = ( stage % 3 ) + 1
            end )
        end

        addMoon( "new_moon", 202767, 1, 1, 10 )
        addMoon( "half_moon", 202768, 2, 2, 20 )
        addMoon( "full_moon", 202771, 3, 3, 40 )

        -- Halb- und Vollmond teilen sich die Aufladungen mit Neumond.
        class.abilities.moon_cd = class.abilities.new_moon


        addAbility( "celestial_alignment", {
            id = 194223,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 180,
            toggle = "cooldowns",
            notalent = "incarnation",
            known = function () return spec.balance end,
        } )

        addHandler( "celestial_alignment", function ()
            applyBuff( "celestial_alignment", 15 )
        end )


        addAbility( "astral_communion", {
            id = 202359,
            spend = -75,
            spend_type = "astral_power",
            cast = 0,
            gcdType = "off",
            cooldown = 80,
            talent = "astral_communion",
            toggle = "cooldowns",
        } )


        addAbility( "warrior_of_elune", {
            id = 202425,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 45,
            talent = "warrior_of_elune",
        } )

        addHandler( "warrior_of_elune", function ()
            applyBuff( "warrior_of_elune", 3600, 3 )
        end )


        addAbility( "force_of_nature", {
            id = 205636,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 60,
            talent = "force_of_nature",
            known = function () return spec.balance and talent.force_of_nature.enabled end,
        } )

        addHandler( "force_of_nature", function ()
            summonPet( "treants", 10 )
        end )


        addAbility( "fury_of_elune", {
            id = 202770,
            spend = 6,
            spend_type = "astral_power",
            cast = 0,
            gcdType = "spell",
            cooldown = 90,
            talent = "fury_of_elune",
            toggle = "cooldowns",
        } )

        addHandler( "fury_of_elune", function ()
            applyBuff( "fury_of_elune", 8 )
        end )


        addAbility( "blessing_of_elune", {
            id = 202360,
            name = GetSpellInfo( 202737 ),
            texture = GetSpellTexture( 202737 ),
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 15,
            talent = "blessing_of_the_ancients",
            usable = function () return buff.blessing_of_elune.down end,
        }, 202737 )

        addHandler( "blessing_of_elune", function ()
            removeBuff( "blessing_of_anshe" )
            applyBuff( "blessing_of_elune", 3600 )
        end )


        addAbility( "blessing_of_anshe", {
            id = 202360,
            name = GetSpellInfo( 202739 ),
            texture = GetSpellTexture( 202739 ),
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 15,
            talent = "blessing_of_the_ancients",
            usable = function () return buff.blessing_of_anshe.down end,
        }, 202739 )

        addHandler( "blessing_of_anshe", function ()
            removeBuff( "blessing_of_elune" )
            applyBuff( "blessing_of_anshe", 3600 )
        end )


        addAbility( "solar_beam", {
            id = 78675,
            spend = 0,
            cast = 0,
            gcdType = "off",
            cooldown = 60,
            toggle = "interrupts",
            min_range = 0,
            max_range = 40,
            known = function () return spec.balance end,
            usable = function () return target.casting end,
        } )

        addHandler( "solar_beam", function ()
            interrupt()
        end )

        registerInterrupt( "solar_beam" )


        -- Wächter: Mondstrahl (fehlte bisher)
        addAbility( "lunar_beam", {
            id = 204066,
            spend = 0,
            cast = 0,
            gcdType = "spell",
            cooldown = 90,
            talent = "lunar_beam",
        } )

        addHandler( "lunar_beam", function ()
            applyBuff( "lunar_beam", 8 )
        end )

        addAura( "lunar_beam", 204066, "duration", 8 )

        -- ===== Ende Gleichgewicht-Block =====

