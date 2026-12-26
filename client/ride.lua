local EXIT, ENTER, HORN, BRAKE = 75, 23, 86, 72
local HELMET = 35          -- 四輪バギーに乗ると自動でかぶるヘルメット
local pressed = 0
local seatedAt          -- 店や /car に、はじめから座らされた時刻
local ride          -- { veh, net, slot = いまの位置(小数), driver }

local function release()
    if not ride then return end
    local ped, veh, driver, helmet, jump = PlayerPedId(), ride.veh, ride.driver, ride.helmet, ride.jump
    ride = nil
    StopMove(ped)
    if not driver then SetPedCanRagdoll(ped, true) elseif helmet then SetPedConfigFlag(ped, HELMET, true) end
    if driver and GetVehiclePedIsIn(ped, false) == veh then
        local pos, heading = GetOffsetFromEntityInWorldCoords(veh, 0.0, 0.0, Config.PedZ), GetEntityHeading(veh)
        ClearPedTasksImmediately(ped)
        SetEntityCoordsNoOffset(ped, pos.x, pos.y, pos.z, false, false, false)
        SetEntityHeading(ped, heading)
    elseif jump then
        -- 走っている最中に降りた。運転手はゲーム標準の飛び降り、乗客は速さのまま転がる
        if driver then return end
        local speed = GetEntityVelocity(veh)
        DetachEntity(ped, true, false)
        ClearPedTasksImmediately(ped)
        SetPedToRagdoll(ped, 1500, 3000, 0, false, false, false)
        SetEntityVelocity(ped, speed.x, speed.y, speed.z)
    else
        if IsEntityAttached(ped) then DetachEntity(ped, true, false) end
        if not IsEntityDead(ped) and not IsPedRagdoll(ped) then ClearPedTasksImmediately(ped) end
    end
end

local function vehicleOf(net)
    local limit = GetGameTimer() + 5000
    while GetGameTimer() < limit do
        if NetworkDoesNetworkIdExist(net) then
            local veh = NetworkGetEntityFromNetworkId(net)
            if veh ~= 0 and DoesEntityExist(veh) then return veh end
        end
        Wait(0)
    end
end

RegisterNetEvent('densha_gokko_n56:on', function(net, slot)
    local veh = vehicleOf(net)
    if not veh then TriggerServerEvent('densha_gokko_n56:leave') return end
    local ped = PlayerPedId()
    LoadMoves(ped)
    if IsEntityAttached(ped) then DetachEntity(ped, true, false) end
    local seated = GetVehiclePedIsIn(ped, false) == veh          -- 座っているときに降ろすと、店の試乗が終わってしまう
    if not seated then ClearPedTasksImmediately(ped) end
    if not (seated and IsMoving(ped)) then StopMove(ped) end
    ride = { veh = veh, net = net, slot = slot + 0.0, driver = slot == 0, since = GetGameTimer(), standing = seated }
    if ride.driver then
        ShowTrain(veh, true)
        FreezeEntityPosition(veh, false)
        SetVehicleOnGroundProperly(veh)
        ride.helmet = GetPedConfigFlag(ped, HELMET, true)
        SetPedConfigFlag(ped, HELMET, false)
        if not seated then SetPedIntoVehicle(ped, veh, -1) end
        SetVehicleMaxSpeed(veh, Config.MaxSpeedKmh / 3.6)
        SetVehicleEngineOn(veh, true, true, false)
        SetVehRadioStation(veh, 'OFF')
        PlayMove(ped, veh, true)
        -- はじめから座っていた人は隠さない(車を隠す処理と重なると、見えないまま戻らない)
        if not seated then SetEntityLocallyInvisible(ped) end
    end
end)

RegisterNetEvent('densha_gokko_n56:off', release)
RegisterNetEvent('densha_gokko_n56:notify', Notify)

local function seat(ped, veh, slot)
    SetPedCanRagdoll(ped, false)
    AttachEntityToEntity(ped, veh, 0, 0.0, -Config.Spacing * slot, Config.PedZ, 0.0, 0.0, 0.0, false, false, true, true, 2, true)
end

-- 乗客を縄の中の決まった位置に置く。事故で倒れたり、ずれたりしたら戻す。state = { slot, off = ずれ始めた時刻 }
function HoldRider(ped, veh, state, goal)
    local step = GetFrameTime() * 2.0
    local slot = math.abs(goal - state.slot) <= step and goal or state.slot + (goal > state.slot and step or -step)
    local at, now = GetOffsetFromEntityGivenWorldCoords(veh, GetEntityCoords(ped)), GetGameTimer()
    local shifted = math.abs(at.x) > 0.35 or math.abs(at.z - Config.PedZ) > 0.35 or math.abs(at.y + Config.Spacing * slot) > 0.35 + SpeedOf(veh) * 0.05
    state.off = shifted and (state.off or now) or nil
    local fallen = IsPedRagdoll(ped) or state.off and now - state.off > 250
    if fallen and not IsEntityDead(ped) then
        if IsEntityAttached(ped) then DetachEntity(ped, true, false) end
        ClearPedTasksImmediately(ped)
        StopMove(ped)
        state.off = nil
    end
    if fallen or slot ~= state.slot or not IsEntityAttachedToEntity(ped, veh) then
        state.slot = slot
        seat(ped, veh, slot)
    end
end

-- 倒れたまま止まったら起こす(SetVehicleOnGroundProperly だけでは、横倒しから起きない)
local function standUp(veh)
    local forward, _, up = GetEntityMatrix(veh)
    local now = GetGameTimer()
    if SpeedOf(veh) > 3.0 or up.z > 0.85 or up.z > 0.6 and IsVehicleOnAllWheels(veh) then
        ride.lying = nil
        return
    end
    ride.lying = ride.lying or now
    if now - ride.lying < 700 then return end
    ride.lying = nil
    local at = GetEntityCoords(veh)
    local found, ground = GetGroundZFor_3dCoord(at.x, at.y, at.z + 1.0, false)
    SetEntityRotation(veh, 0.0, 0.0, GetHeadingFromVector_2d(forward.x, forward.y), 2, true)
    SetEntityCoordsNoOffset(veh, at.x, at.y, (found and math.abs(ground - at.z) < 3.0 and ground or at.z) + 0.65, false, false, false)
    SetEntityVelocity(veh, 0.0, 0.0, 0.0)
    SetEntityAngularVelocity(veh, 0.0, 0.0, 0.0)
    SetVehicleOnGroundProperly(veh)
end

local function drive(ped, veh)
    DisableControlAction(0, HORN, true)
    if IsDisabledControlJustPressed(0, HORN) then TriggerServerEvent('densha_gokko_n56:bell') end
    if GetVehiclePedIsIn(ped, false) ~= veh then
        if ride.jump or GetGameTimer() - ride.since > 2000 then
            TriggerServerEvent('densha_gokko_n56:leave')
            release()
        end
        return
    end
    if ride.jump then
        if GetGameTimer() - ride.jump > 2500 then ride.jump = nil end
        return
    end
    if GetGameTimer() - ride.since < 3000 and ride.standing and not IsEntityVisible(ped) then SetEntityVisible(ped, true, false) end
    standUp(veh)
    if GetEntitySpeedVector(veh, true).y * 3.6 < -Config.ReverseKmh then DisableControlAction(0, BRAKE, true) end
    PlayMove(ped, veh, true)
    -- 立つ動きになるまでの数フレームは、車に座る姿勢を見せない
    if not ride.standing then
        if IsMoving(ped) or GetGameTimer() - ride.since > 500 then ride.standing = true else SetEntityLocallyInvisible(ped) end
    end
end

local function follow(ped, veh)
    for _, control in ipairs({ 21, 22, 24, 25, 30, 31, 44, 140, 141, 142, 257, 263 }) do DisableControlAction(0, control, true) end
    local index = IndexOf(Entity(veh).state.densha or {}, MyId)
    if index then HoldRider(ped, veh, ride, index - 1.0) end
    PlayMove(ped, veh, false)
end

CreateThread(function()
    while true do
        local wait = 200
        if ride then
            wait = 0
            local ped, veh = PlayerPedId(), ride.veh
            DisableControlAction(0, EXIT, true)
            DisableControlAction(0, ENTER, true)
            if not DoesEntityExist(veh) or IsEntityDead(ped) or IsEntityInWater(ped) and GetEntitySubmergedLevel(ped) > 0.7 then
                TriggerServerEvent('densha_gokko_n56:leave')
                release()
            else
                if ride.driver then drive(ped, veh) else follow(ped, veh) end
                if ride and IsDisabledControlJustPressed(0, ride.driver and EXIT or ENTER) then
                    if SpeedOf(veh) * 3.6 <= Config.BoardSpeedKmh then
                        TriggerServerEvent('densha_gokko_n56:leave')
                    elseif not ride.jump then
                        ride.jump = GetGameTimer()
                        if ride.driver then
                            StopRiding(ped)
                            TaskLeaveVehicle(ped, veh, 4160)
                        else
                            TriggerServerEvent('densha_gokko_n56:leave')
                        end
                    end
                end
            end
        else
            local ped = PlayerPedId()
            -- ゲーム標準の乗り方では、誰でも運転席に座れてしまうので止める
            if Trains[GetVehiclePedIsTryingToEnter(ped)] then ClearPedTasksImmediately(ped) end
            local inside = GetVehiclePedIsIn(ped, false)
            if inside ~= 0 and GetEntityModel(inside) == MODEL then
                seatedAt = seatedAt or GetGameTimer()
                if GetGameTimer() - seatedAt > 5000 then
                    ClearPedTasksImmediately(ped)
                    StopMove(ped)
                    Notify('owner')
                else
                    TriggerServerEvent('densha_gokko_n56:board', NetworkGetNetworkIdFromEntity(inside))
                end
            else
                seatedAt = nil
            end
            if not IsPedInAnyVehicle(ped, true) and not IsEntityDead(ped) then
                local me = GetEntityCoords(ped)
                for veh, train in pairs(Trains) do
                    if DoesEntityExist(veh) and not train.display then
                        local at = GetOffsetFromEntityGivenWorldCoords(veh, me)
                        local back = -Config.Spacing * train.length
                        local far = #vector2(at.x, at.y - math.max(back, math.min(0.0, at.y)))
                        if far < Config.BoardDistance and math.abs(at.z - Config.PedZ) < 1.5 then
                            wait = 0
                            DisableControlAction(0, ENTER, true)
                            if IsDisabledControlJustPressed(0, ENTER) and GetGameTimer() - pressed > 500 then
                                pressed = GetGameTimer()
                                if SpeedOf(veh) * 3.6 > Config.BoardSpeedKmh then Notify('stop') else TriggerServerEvent('densha_gokko_n56:board', NetworkGetNetworkIdFromEntity(veh)) end
                            end
                            break
                        end
                    end
                end
            end
        end
        Wait(wait)
    end
end)

-- はじめから座らされたとき(/car・店・ガレージ)、運転手になるのを待つ間も、座る姿勢を見せない
CreateThread(function()
    LoadMoves(PlayerPedId())
    while true do
        local ped = PlayerPedId()
        local veh = not ride and GetVehiclePedIsIn(ped, false) or 0
        if veh ~= 0 and GetEntityModel(veh) == MODEL and not IsEntityDead(ped) then PlayMove(ped, veh, true) end
        Wait(0)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    local veh = ride and ride.driver and ride.veh
    release()
    RemoveAllRopes()
    if veh and DoesEntityExist(veh) then DeleteEntity(veh) end
end)
