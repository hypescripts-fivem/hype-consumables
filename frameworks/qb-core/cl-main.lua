if Framework.Name ~= "qb-core" then return end

RegisterNetEvent("QBCore:Client:OnPlayerLoaded", function()
    TriggerEvent("hype-consumables:client:player-loaded")
end)
