-- 開発用: /densha_untenshu = NPC が運転する電車を 2 台並べる。もう一度打つと片付ける
-- どちらも「車が先に見えなくなって届いた」状態を作る。左 = 対策が働かない(v0.1.0 と同じ)・右 = 対策あり
local LEFT, RIGHT = 300001, 300002
local list = {}
local before = PedOf

function PedOf(rider)
    if rider < LEFT then return before(rider) end
    if rider == RIGHT then return list[RIGHT] and list[RIGHT].ped end
end

local function send(text) TriggerServerEvent('densha_gokko_n56:npcdiag', text) end

local function clear()
    for _, one in pairs(list) do
        if DoesEntityExist(one.ped) then StopMove(one.ped) DeleteEntity(one.ped) end
        if DoesEntityExist(one.veh) then DeleteEntity(one.veh) end
    end
    list = {}
end

local function make(id, model, x)
    local me = PlayerPedId()
    local at = GetOffsetFromEntityInWorldCoords(me, x, 6.0, 0.0)
    local veh = CreateVehicle(MODEL, at.x, at.y, at.z, GetEntityHeading(me), true, false)
    if veh == 0 then return send(id .. ' 車を作れない') end
    local ped = CreatePedInsideVehicle(veh, 4, model, -1, true, false)
    SetEntityAsMissionEntity(veh, true, true)
    SetEntityAsMissionEntity(ped, true, true)
    SetBlockingOfNonTemporaryEvents(ped, true)
    SetPedConfigFlag(ped, 35, false)
    local first = IsEntityVisible(ped)
    SetEntityVisible(veh, false, false)
    send(('%d 作成 席=%s 隠す前=%s 隠した直後=%s'):format(id, tostring(GetPedInVehicleSeat(veh, -1) == ped), tostring(first), tostring(IsEntityVisible(ped))))
    list[id] = { veh = veh, ped = ped }
    TriggerServerEvent('densha_gokko_n56:npc', NetworkGetNetworkIdFromEntity(veh), id)
end

local function seen(when)
    for _, id in ipairs({ LEFT, RIGHT }) do
        local one = list[id]
        if one and DoesEntityExist(one.ped) then
            send(('%s %s 運転手が見える=%s 車が見える=%s 乗客名簿=%d'):format(when, id == LEFT and '左(対策なし)' or '右(対策あり)', tostring(IsEntityVisible(one.ped)), tostring(IsEntityVisible(one.veh)), #(Entity(one.veh).state.densha or {})))
        end
    end
end

RegisterCommand('densha_untenshu', function()
    if next(list) then return clear() end
    local model = `a_m_y_business_01`
    if not LoadModel(MODEL) or not LoadModel(model) then return send('模型を読めない') end
    make(LEFT, model, -3.0)
    make(RIGHT, model, 3.0)
    SetModelAsNoLongerNeeded(model)
    local mine = list
    Wait(3000)
    if list ~= mine then return end
    seen('3秒後')
    Wait(5000)
    if list ~= mine then return end
    if list[RIGHT] then SetEntityVisible(list[RIGHT].ped, false, false) end
    seen('途中で消した直後')
    Wait(1000)
    if list ~= mine then return end
    seen('その1秒後')
    Wait(6000)
    if list ~= mine then return end
    for _, one in pairs(list) do
        SetVehicleEngineOn(one.veh, true, true, false)
        TaskVehicleDriveWander(one.ped, one.veh, 4.0, 786603)
    end
    Wait(8000)
    if list == mine then seen('走行中') end
end, false)

CreateThread(function()
    while true do
        for _, one in pairs(list) do
            if DoesEntityExist(one.ped) and GetVehiclePedIsIn(one.ped, false) == one.veh then PlayMove(one.ped, one.veh, true) end
        end
        Wait(next(list) and 0 or 200)
    end
end)

AddEventHandler('onResourceStop', function(name) if name == GetCurrentResourceName() then clear() end end)
