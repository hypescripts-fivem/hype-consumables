if Framework.Name ~= "es_extended" then return end

RegisterNetEvent("esx:playerLoaded", function()
    TriggerEvent("hype-consumables:client:player-loaded")
end)
