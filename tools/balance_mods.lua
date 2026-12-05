
        -- ===== HekiliTauri: Gleichgewicht – Anpassung gemeinsamer Fähigkeiten =====

        -- Zorn / Sonnenzorn
        modifyAbility( "solar_wrath", "id", function( x )
            if spec.balance then return 190984 end
            return x
        end )
        class.abilities[ 190984 ] = class.abilities.solar_wrath

        modifyAbility( "solar_wrath", "spend", function( x )
            if spec.balance then return -8 * ap_mult() end
            return x
        end )

        modifyAbility( "solar_wrath", "spend_type", function( x )
            if spec.balance then return "astral_power" end
            return x
        end )

        modifyAbility( "solar_wrath", "cast", function( x )
            if talent.starlord.enabled and buff.solar_empowerment.up then x = x * 0.8 end
            return x * haste
        end )

        addHandler( "solar_wrath", function ()
            if spec.balance then
                shift( "moonkin_form" )
                removeStack( "solar_empowerment" )
            else
                removeBuff( "cat_form" )
                removeBuff( "travel_form" )
                removeBuff( "bear_form" )
            end
        end )


        -- Sternensog
        modifyAbility( "starsurge", "id", function( x )
            if spec.balance then return 78674 end
            return x
        end )
        class.abilities[ 78674 ] = class.abilities.starsurge

        modifyAbility( "starsurge", "spend", function( x )
            if spec.balance then
                if buff.oneths_intuition.up then return 0 end
                return max( 0, 40 - 5 * buff.the_emerald_dreamcatcher.stack )
            end
            return x
        end )

        modifyAbility( "starsurge", "spend_type", function( x )
            if spec.balance then return "astral_power" end
            return x
        end )

        modifyAbility( "starsurge", "cast", function( x )
            if spec.balance then return 0 end
            return x * haste
        end )

        modifyAbility( "starsurge", "cooldown", function( x )
            if spec.balance then return 0 end
            return x
        end )

        addHandler( "starsurge", function ()
            if spec.balance then
                shift( "moonkin_form" )
                removeBuff( "oneths_intuition" )
                addStack( "solar_empowerment", 40, 1 )
                addStack( "lunar_empowerment", 40, 1 )
                if equipped.the_emerald_dreamcatcher then addStack( "the_emerald_dreamcatcher", 5, 1 ) end
                if set_bonus.tier20_4pc > 0 then addStack( "astral_acceleration", 20, 1 ) end
            else
                applyBuff( "starsurge" )
            end
        end )


        -- Sonnenfeuer
        modifyAbility( "sunfire", "id", function( x )
            if spec.balance then return 93402 end
            return x
        end )
        class.abilities[ 93402 ] = class.abilities.sunfire

        modifyAbility( "sunfire", "spend", function( x )
            if spec.balance then return -3 end
            return x
        end )

        modifyAbility( "sunfire", "spend_type", function( x )
            if spec.balance then return "astral_power" end
            return x
        end )

        modifyAbility( "sunfire", "known", function( x )
            if spec.balance then return true end
            return talent.balance_affinity.enabled
        end )

        class.abilities.sunfire.elem.cycle = "sunfire"

        addHandler( "sunfire", function ()
            if spec.balance then shift( "moonkin_form" ) end
            applyDebuff( "target", "sunfire", 18 )
        end )


        -- Mondkingestalt
        modifyAbility( "moonkin_form", "id", function( x )
            if spec.balance then return 24858 end
            return x
        end )
        class.abilities[ 24858 ] = class.abilities.moonkin_form

        class.abilities.moonkin_form.elem.usable = setfenv( function ()
            return buff.moonkin_form.down and ( spec.balance or talent.balance_affinity.enabled )
        end, state )


        -- Inkarnation: Auserwählter von Elune
        modifyAbility( "incarnation", "id", function( x )
            if spec.guardian then return 102558 end
            if spec.balance then return 102560 end
            return x
        end )
        class.abilities[ 102560 ] = class.abilities.incarnation
        class.abilities.incarnation_chosen_of_elune = class.abilities.incarnation

        modifyAura( "incarnation", "id", function( x )
            if spec.guardian then return 102558 end
            if spec.balance then return 102560 end
            return x
        end )

        addHandler( "incarnation", function ()
            if spec.feral then
                applyBuff( "incarnation", 30 )
                applyBuff( 'jungle_stalker', 30 )
                energy.max = energy.max + 50
                shift( "cat_form" )
            end

            if spec.guardian then
                applyBuff( "incarnation", 30 )
                shift( "bear_form" )
            end

            if spec.balance then
                applyBuff( "incarnation", 30 )
                shift( "moonkin_form" )
            end
        end )

        -- ===== Ende Gleichgewicht-Anpassungen =====

