-- 車を見せないので、ゲームが車に付ける煙と火も見えない。同じころ合いで、縄の先に付ける
local SMOKE, FIRE = 'ent_amb_smoke_general', 'fire_wrecked_bike'
local effects = {}          -- [縄の前の部品] = { [効果] = 番号 }

local function effect(front, list, name, on, scale)
    local id = list[name]
    if on and not (id and DoesParticleFxLoopedExist(id)) then
        UseParticleFxAssetNextCall('core')
        list[name] = StartParticleFxLoopedOnEntity(name, front, 0.0, 0.42, 0.0, 0.0, 0.0, 0.0, scale, false, false, false)
    elseif not on and id then
        StopParticleFxLooped(id, false)
        list[name] = nil
    end
end

local function clear(front)
    for name in pairs(effects[front]) do effect(front, effects[front], name, false) end
    effects[front] = nil
end

CreateThread(function()
    RequestNamedPtfxAsset('core')
    while true do
        local seen = {}
        for veh, train in pairs(Trains) do
            local front = DoesEntityExist(veh) and RopeFront(veh)
            local engine = front and GetVehicleEngineHealth(veh)
            if engine and engine < 400.0 and not (train.died and GetGameTimer() - train.died > 20000) and HasNamedPtfxAssetLoaded('core') then
                seen[front] = true
                effects[front] = effects[front] or {}
                effect(front, effects[front], SMOKE, true, 0.35)
                effect(front, effects[front], FIRE, engine < 0.0 and engine > -3999.0 or IsEntityDead(veh), 0.6)
            end
        end
        for front in pairs(effects) do if not seen[front] then clear(front) end end
        Wait(300)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    for front in pairs(effects) do clear(front) end
end)
