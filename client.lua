local zones = {
    { name = "SafeZone", x = -442.0, y = -912.0, z = 30.0, radius = 100.0, type = "safe" },
    { name = "RedZone 1", x = 1500.0, y = 3500.0, z = 30.0, radius = 200.0, type = "red" },
    { name = "RedZone 2", x = -40.0, y = -1100.0, z = 30.0, radius = 150.0, type = "red" }  
}

local inZone = false
local currentZoneType = nil

Citizen.CreateThread(function()
    for _, zone in ipairs(zones) do
        local blip = AddBlipForRadius(zone.x, zone.y, zone.z, zone.radius)
        SetBlipColour(blip, zone.type == "safe" and 69 or 1)
        SetBlipAlpha(blip, 128)
        SetBlipAsShortRange(blip, false)
    end

    while true do
        local sleep = 500
        local playerPed = PlayerPedId()
        local playerCoords = GetEntityCoords(playerPed)
        local foundZone = false

        for _, zone in ipairs(zones) do
            local distance = #(playerCoords - vector3(zone.x, zone.y, zone.z))

            if distance < zone.radius then
                foundZone = true
                
                if not inZone or currentZoneType ~= zone.type then
                    inZone = true
                    currentZoneType = zone.type
                    
                    -- On informe le HUD si c'est une RedZone
                    SendNUIMessage({
                        action = "setRedZone",
                        active = (zone.type == "red")
                    })

                    local color = (zone.type == "safe" and 18 or 27)
                    exports['az_notify']:ShowNotification('You are entering a ' .. zone.name, color)
                end

                if zone.type == "safe" then
                    sleep = 0
                    NetworkSetFriendlyFireOption(false)
                    SetCanAttackFriendly(playerPed, false, false)

                    local players = GetActivePlayers()
                    for i = 1, #players do
                        local targetPlayer = GetPlayerPed(players[i])
                        if targetPlayer ~= playerPed then
                            SetEntityNoCollisionEntity(playerPed, targetPlayer, true)
                        end
                    end
                end
                break
            end
        end

        if not foundZone and inZone then
            SendNUIMessage({
                action = "setRedZone",
                active = false
            })

            local color = (currentZoneType == "safe" and 27 or 18)
            exports['az_notify']:ShowNotification('You are leaving the ' .. (currentZoneType or "Zone"), color)
            
            NetworkSetFriendlyFireOption(true)
            SetCanAttackFriendly(playerPed, true, false)

            if currentZoneType == "safe" then
                local players = GetActivePlayers()
                for i = 1, #players do
                    local targetPlayer = GetPlayerPed(players[i])
                    if targetPlayer ~= playerPed then
                        -- Restore collisions
                        SetEntityNoCollisionEntity(playerPed, targetPlayer, false)
                    end
                end
            end

            inZone = false
            currentZoneType = nil
        end

        Citizen.Wait(sleep)
    end
end)