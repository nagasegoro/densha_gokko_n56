local MODEL = `densha_gokko_n56`
trains = {}          -- [netId] = { veh, riders = { サーバー ID... } }。先頭が運転手
local riding = {}          -- [サーバー ID] = netId
local belled = {}

local function notify(src, key)
    TriggerClientEvent('densha_gokko_n56:notify', src, key)
end

function share(train)
    if DoesEntityExist(train.veh) then Entity(train.veh).state:set('densha', train.riders, true) end
end

local function clear(train)
    for _, src in ipairs(train.riders) do
        riding[src] = nil
        TriggerClientEvent('densha_gokko_n56:off', src)
    end
    train.riders = {}
    share(train)
end

-- 運転できるのは、鍵を持っている人だけ(qbx_vehiclekeys が無いサーバーでは誰でも)。乗客に鍵は要らない
local function mayDrive(src, train)
    if GetResourceState('qbx_vehiclekeys') ~= 'started' then return true end
    local ok, has = pcall(function() return exports.qbx_vehiclekeys:HasKeys(src, train.veh) end)
    return ok and has == true
end

local function locked(veh)
    return Entity(veh).state.doorslockstate == 2 or GetVehicleDoorLockStatus(veh) >= 2
end

local function remove(net)
    local train = trains[net]
    trains[net] = nil
    clear(train)
end

-- どこから出しても(コマンド・店・ガレージ)、このモデルの車は電車にする。
-- Qbox は、仮の車を作って消してから、同じ番号で本物を作ることがある。番号だけでなく、車の状態でも見分ける
local function adopt(veh)
    if not DoesEntityExist(veh) or GetEntityType(veh) ~= 2 or GetEntityModel(veh) ~= MODEL then return end
    local net, state = NetworkGetNetworkIdFromEntity(veh), Entity(veh).state
    if trains[net] then
        if trains[net].veh == veh and state.densha then return end
        remove(net)
    end
    trains[net] = { veh = veh, riders = {} }
    share(trains[net])
    -- 鍵の状態を先に決める。決めないと、qbx_vehiclekeys が近くで F を押した人の画面で、ときどき勝手に鍵をかける
    if state.doorslockstate == nil and GetResourceState('qbx_vehiclekeys') == 'started' then state:set('doorslockstate', 1, true) end
end

-- 運転手が降りたら、全員が降りる。電車(縄)は残る
local function leave(src)
    local train = riding[src] and trains[riding[src]]
    riding[src] = nil
    if not train then return end
    if train.riders[1] == src then return clear(train) end
    for i, rider in ipairs(train.riders) do
        if rider == src then table.remove(train.riders, i) break end
    end
    TriggerClientEvent('densha_gokko_n56:off', src)
    share(train)
end

local function able(src, veh)
    local ped = GetPlayerPed(src)
    if ped == 0 or GetEntityHealth(ped) <= 0 or riding[src] then return end
    local inside = GetVehiclePedIsIn(ped, false)
    if inside == 0 or inside == veh then return ped, inside == veh end
end

RegisterNetEvent('densha_gokko_n56:leave', function() leave(source) end)

RegisterNetEvent('densha_gokko_n56:board', function(net)
    local src, train = source, trains[net]
    if not train or not DoesEntityExist(train.veh) then return end
    local ped, seated = able(src, train.veh)
    if not ped then return end
    -- 店や /car は、はじめから運転席に座らせる。鍵は少しあとで届くので、断っても知らせない
    if seated then
        if #train.riders > 0 or train.wrecked or not mayDrive(src, train) then return end
        train.riders[1], riding[src] = src, net
        share(train)
        return TriggerClientEvent('densha_gokko_n56:on', src, net, 0)
    end
    if GetPlayerRoutingBucket(src) ~= GetEntityRoutingBucket(train.veh) then return end
    if #(GetEntityCoords(ped) - GetEntityCoords(train.veh)) > Config.BoardDistance + 3.0 + Config.Spacing * #train.riders then return end
    if #GetEntityVelocity(train.veh) * 3.6 > Config.BoardSpeedKmh + 5 then return notify(src, 'stop') end
    if train.wrecked then return notify(src, 'busy') end
    if locked(train.veh) then return notify(src, 'locked') end
    if #train.riders == 0 and not mayDrive(src, train) then return notify(src, 'owner') end
    if Config.MaxRiders > 0 and #train.riders >= Config.MaxRiders then return notify(src, 'full') end
    train.riders[#train.riders + 1] = src
    riding[src] = net
    share(train)
    TriggerClientEvent('densha_gokko_n56:on', src, net, #train.riders - 1)
end)

-- 爆発したら全員を降ろす。残骸は、ふつうの車と同じく残る
RegisterNetEvent('densha_gokko_n56:wrecked', function(net)
    local train = trains[net]
    if not train or train.wrecked or not DoesEntityExist(train.veh) or GetVehicleEngineHealth(train.veh) > -3900.0 then return end
    train.wrecked = GetGameTimer()
end)

RegisterNetEvent('densha_gokko_n56:bell', function()
    local src = source
    local train = riding[src] and trains[riding[src]]
    if not train or train.riders[1] ~= src or belled[src] and GetGameTimer() - belled[src] < 1000 then return end
    belled[src] = GetGameTimer()
    Entity(train.veh).state:set('denshaBell', GetGameTimer(), true)
end)

AddEventHandler('playerDropped', function()
    leave(source)
    belled[source] = nil
end)

CreateThread(function()
    while true do
        for _, veh in ipairs(GetAllVehicles()) do adopt(veh) end
        Wait(1000)
        for net, train in pairs(trains) do
            if not DoesEntityExist(train.veh) then
                remove(net)
            elseif train.wrecked then
                if #train.riders > 0 and GetGameTimer() - train.wrecked > 5000 then clear(train) end
                if GetVehicleEngineHealth(train.veh) > 0.0 then train.wrecked = nil end
            else
                for _, src in ipairs({ table.unpack(train.riders) }) do
                    local ped = GetPlayerPed(src)
                    if src < 100000 and (ped == 0 or GetEntityHealth(ped) <= 0) then leave(src) end
                end
            end
        end
    end
end)

AddEventHandler('entityCreated', adopt)

AddEventHandler('entityRemoved', function(entity)
    for net, train in pairs(trains) do
        if train.veh == entity then remove(net) end
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    for _, train in pairs(trains) do
        if DoesEntityExist(train.veh) then DeleteEntity(train.veh) end
    end
end)
