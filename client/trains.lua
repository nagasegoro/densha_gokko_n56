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

-- 車が隠れると、ゲームが乗っている人まで隠す。車を隠すのは他の人の画面や同期のこともあるので、消えていたらいつでも戻す
function ShowPed(ped)
    if not IsEntityVisible(ped) then SetEntityVisible(ped, true, false) end
end

local function hide(veh)
    if not IsEntityVisible(veh) then return end
    local driver = GetPedInVehicleSeat(veh, -1)
    local seen = driver ~= 0 and IsEntityVisible(driver)
    SetEntityVisible(veh, false, false)
    if seen then SetEntityVisible(driver, true, false) end
end

-- 車は見せない(車の下の四角い影も出なくなる)。誰も乗っていない間は、ぶつからないようにする
function ShowTrain(veh, ridden)
    hide(veh)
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
                if display then hide(veh) else ShowTrain(veh, #riders > 0 or not IsVehicleSeatFree(veh, -1) or SpeedOf(veh) > 1.0) end
                local driver = riders[1] and riders[1] ~= MyId and PedOf(riders[1])
                if driver then ShowPed(driver) end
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
