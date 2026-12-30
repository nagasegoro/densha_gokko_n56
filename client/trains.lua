AddTextEntry('DENSHA', 'Densha GOkko N56')
AddTextEntry('DENSHAMAKE', 'N.GORO')

MODEL = `densha_gokko_n56`
Trains = {}          -- [車] = { riders = { サーバー ID... }, length = 縄の長さ(人), display = 店の展示品 }
MyId = GetPlayerServerId(PlayerId())

function T(key)
    return (GetCurrentLanguage() == 10 and Text.ja or Text.en)[key] or key
end

function Notify(key)
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(T(key))
    EndTextCommandThefeedPostTicker(false, true)
end

function LoadModel(model)
    if not IsModelInCdimage(model) then return false end
    RequestModel(model)
    local limit = GetGameTimer() + 5000
    while not HasModelLoaded(model) and GetGameTimer() < limit do Wait(0) end
    return HasModelLoaded(model)
end

function IndexOf(riders, id)
    for i, rider in ipairs(riders) do
        if rider == id then return i end
    end
end

function PedOf(rider)
    local player = GetPlayerFromServerId(rider)
    if player == -1 then return end
    local ped = GetPlayerPed(player)
    return ped ~= 0 and ped or nil
end

function SpeedOf(veh)
    return #GetEntityVelocity(veh)
end

-- 自分が消えていたら戻す
function ShowPed(ped)
    if not IsEntityVisible(ped) then SetEntityVisible(ped, true, false) end
end

-- 土台の車は、模型が 4 mm の点なので見えない。SetEntityVisible で隠すと、ほかの人の画面で運転手と縄まで消えるので、隠さない
-- 誰も乗っていない間は、ぶつからないようにする
function ShowTrain(veh, ridden)
    if not ridden and NetworkHasControlOfEntity(veh) and not IsEntityPositionFrozen(veh) then SetVehicleOnGroundProperly(veh) end
    if (GetEntityCollisionDisabled(veh) and true or false) == ridden then SetEntityCollision(veh, ridden, ridden) end
    if NetworkHasControlOfEntity(veh) then FreezeEntityPosition(veh, not ridden) end
end

function RingBell(veh, count)
    local far = #(GetGameplayCamCoord() - GetEntityCoords(veh))
    if far < 40.0 then SendNUIMessage({ type = 'bell', count = count, volume = Config.BellVolume * (1.0 - far / 40.0) }) end
end

CreateThread(function()
    while true do
        local me, seen = GetEntityCoords(PlayerPedId()), {}
        for _, veh in ipairs(GetGamePool('CVehicle')) do
            if GetEntityModel(veh) == MODEL and #(GetEntityCoords(veh) - me) < Config.DrawDistance then
                local riders, display = Entity(veh).state.densha or {}, not NetworkGetEntityIsNetworked(veh)
                seen[veh] = true
                -- 走っている最中に運転手が降りたら、ふつうの車と同じく、止まるまで転がる
                if not display then ShowTrain(veh, #riders > 0 or not IsVehicleSeatFree(veh, -1) or SpeedOf(veh) > 1.0) end
                local train = Trains[veh]
                if not train then
                    train = { riders = riders, display = display, length = math.max(0.0, #riders - 1.0), height = #riders > 0 and Config.Rope.z or Config.Rope.ground, bell = Entity(veh).state.denshaBell }
                    Trains[veh] = train
                end
                local bell = Entity(veh).state.denshaBell
                if #riders > #train.riders then RingBell(veh, 2) elseif bell ~= train.bell then BlowHorn(veh) end
                train.riders, train.bell = riders, bell
                train.died = IsEntityDead(veh) and (train.died or GetGameTimer()) or nil
                if train.died and not display and NetworkHasControlOfEntity(veh) and GetGameTimer() - (train.told or 0) > 1000 then
                    train.told = GetGameTimer()
                    TriggerServerEvent('densha_gokko_n56:wrecked', NetworkGetNetworkIdFromEntity(veh))
                end
            end
        end
        for veh in pairs(Trains) do
            if not seen[veh] then
                RemoveRope(veh)
                Trains[veh] = nil
            end
        end
        Wait(200)
    end
end)
