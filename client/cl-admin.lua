RegisterNetEvent("hype-consumables:client:settings", function(overrides)
    if type(overrides) == "table" then ApplySettings(overrides) end
end)

CreateThread(function()
    local overrides = lib.callback.await("hype-consumables:server:settings", false)
    if type(overrides) == "table" then ApplySettings(overrides) end
end)

local adminOpen = false

local function setAdminOpen(open)
    adminOpen = open
    SetNuiFocus(open, open)
    SendNUIMessage({ action = open and "nui/admin:open" or "nui/admin:close" })
end

RegisterNetEvent("hype-consumables:client:open-admin", function()
    setAdminOpen(true)
end)

RegisterNUICallback("nui/admin:close", function(_, cb)
    if adminOpen then
        adminOpen = false
        SetNuiFocus(false, false)
    end
    cb({ success = true })
end)

for _, name in ipairs({ "data", "save", "reset", "give" }) do
    RegisterNUICallback("nui/admin:" .. name, function(data, cb)
        if not adminOpen then return cb({ success = false, error = "no_permission" }) end

        local response = lib.callback.await("hype-consumables:server:admin-" .. name, false, data)
        cb(response or { success = false, error = "generic" })
    end)
end

AddEventHandler("onResourceStop", function(resource)
    if resource == cache.resource and adminOpen then SetNuiFocus(false, false) end
end)
