-- TauriCheck.lua
-- Warnt, wenn das Original-Hekili gleichzeitig aktiv ist (beide nutzen intern den Namen "Hekili").

local f = CreateFrame( "Frame" )
f:RegisterEvent( "PLAYER_LOGIN" )
f:SetScript( "OnEvent", function( self )
    self:UnregisterAllEvents()
    if IsAddOnLoaded( "Hekili" ) then
        print( "|cFF00CCFFHekiliTauri:|r Das Original-Addon |cFFFFD100Hekili|r ist ebenfalls aktiv. Bitte im Addon-Menü deaktivieren, sonst kommt es zu Fehlern." )
    end
end )
