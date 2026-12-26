local dolls = {}          -- [車] = { [番号] = { ped, slot } }
local MODELS = { `a_m_y_business_01`, `a_f_y_tourist_01`, `a_m_y_beach_01`, `a_f_y_hipster_02`, `a_m_m_farmer_01`, `a_f_y_business_01` }
local real = PedOf
local picked = {}          -- 拾った道ばたの人(これから乗せる)

-- 拾った人は、消さずに歩いて帰らせる。人形は消す
local function dismiss(doll)
    if not doll.picked then return DeleteEntity(doll.ped) end
    if not DoesEntityExist(doll.ped) then return end
    DetachEntity(doll.ped, true, false)
    SetPedCanRagdoll(doll.ped, true)
    StopMove(doll.ped)
    if not IsEntityDead(doll.ped) then ClearPedTasksImmediately(doll.ped) end
    SetBlockingOfNonTemporaryEvents(doll.ped, false)
    TaskWanderStandard(doll.ped, 10.0, 10)
    SetEntityAsNoLongerNeeded(doll.ped)
end

function PedOf(rider)
    if rider < 100000 then return real(rider) end
    for _, list in pairs(dolls) do
        if list[rider] then return list[rider].ped end
    end
end

CreateThread(function()
    while true do
        local wait = 200
        for veh, train in pairs(Trains) do
            for i, rider in ipairs(train.riders) do
                if rider >= 100000 and DoesEntityExist(veh) then
                    wait = 0
                    dolls[veh] = dolls[veh] or {}
                    local doll = dolls[veh][rider]
                    if doll and doll.picked and not DoesEntityExist(doll.ped) then goto next end
                    if not doll and picked[1] then
                        doll = { ped = table.remove(picked, 1), slot = i - 1.0, picked = true }
                        dolls[veh][rider] = doll
                    end
                    if not doll then
                        local model = MODELS[(rider - 1) % #MODELS + 1]
                        if LoadModel(model) then
                            doll = { ped = CreatePed(4, model, GetEntityCoords(veh), 0.0, false, false), slot = i - 1.0 }
                            SetBlockingOfNonTemporaryEvents(doll.ped, true)
                            SetEntityInvincible(doll.ped, true)
                            dolls[veh][rider] = doll
                        end
                    end
                    if doll then
                        HoldRider(doll.ped, veh, doll, i - 1.0)
                        PlayMove(doll.ped, veh, false)
                    end
                end
                ::next::
            end
        end
        for veh, list in pairs(dolls) do
            for rider, doll in pairs(list) do
                if not Trains[veh] or not IndexOf(Trains[veh].riders, rider) then
                    dismiss(doll)
                    list[rider] = nil
                end
            end
        end
        Wait(wait)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    for _, list in pairs(dolls) do for _, doll in pairs(list) do dismiss(doll) end end
end)

local function send(m) TriggerServerEvent('densha_gokko_n56:diag', m) end
local function clip(ped)
    for _, dict in ipairs({ 'move_m@generic', 'move_f@generic', 'move_strafe@generic' }) do
        for _, list in ipairs({ Config.Moves, Config.BackMoves }) do
            for _, move in ipairs(list) do if IsEntityPlayingAnim(ped, dict, move.clip, 3) then return move.clip end end
        end
    end
    return 'none'
end
CreateThread(function()
    Wait(3000)
    for _, m in ipairs({ MODEL, `densha_rope_front`, `densha_rope_side`, `densha_rope_back`, `densha_tail_on`, `densha_head_on` }) do send(('model %s load=%s'):format(m, tostring(LoadModel(m)))) end
    send(('seats=%s'):format(GetVehicleModelNumberOfSeats(MODEL)))
    local last, top, told = 0, 0, ''
    while true do
        local ped = PlayerPedId()
        for veh, train in pairs(Trains) do
            if DoesEntityExist(veh) then
                local now = ('train riders=%d len=%.1f height=%.2f visible=%s nocol=%s me=%s seat=%s pedvisible=%s'):format(#train.riders, train.length, train.height, tostring(IsEntityVisible(veh)), tostring(GetEntityCollisionDisabled(veh)), tostring((IndexOf(train.riders, MyId))), tostring(GetVehiclePedIsIn(ped, false) == veh), tostring(IsEntityVisible(ped)))
                if now ~= told then told = now send(now) end
            end
            local i = DoesEntityExist(veh) and IndexOf(train.riders, MyId)
            if i then
                top = math.max(top, SpeedOf(veh) * 3.6)
                local function off(bone) local p = GetOffsetFromEntityGivenWorldCoords(veh, GetPedBoneCoords(ped, bone, 0.0, 0.0, 0.0)) return ('%.2f %.2f %.2f'):format(p.x, p.y, p.z) end
                local r, o = GetEntityRotation(veh, 2), GetOffsetFromEntityGivenWorldCoords(veh, GetEntityCoords(ped))
                send(('i=%d/%d kmh=%.0f top=%.0f clip=%s inveh=%s ped=(%.2f %.2f %.2f) head=(%s) foot=(%s | %s) hand=(%s) high=%.2f wheels=%d rot=%.0f/%.0f eng=%s len=%.1f'):format(i, #train.riders, SpeedOf(veh) * 3.6, top, clip(ped),
                    tostring(GetVehiclePedIsIn(ped, false) == veh), o.x, o.y, o.z, off(31086), off(14201), off(52301), off(18905), GetEntityHeightAboveGround(veh), GetVehicleNumberOfWheels(veh), r.x, r.y, tostring(GetIsVehicleEngineRunning(veh)), train.length))
                last = veh
            end
        end
        if last ~= 0 and not Trains[last] then last, top = 0, 0 end
        Wait(1000)
    end
end)

CreateThread(function()
    Wait(6000)
    for _, name in ipairs({ 'densha_77zyabws', 'densha_jtchabfd', 'densha_ymswaamg', 'densha_b8ljaak1', 'densha_7f37aa5h' }) do
        local id, start = GetSoundId(), GetGameTimer()
        PlaySoundFromCoord(id, name, GetEntityCoords(PlayerPedId()) - vector3(0.0, 0.0, 150.0), 0, false, 0, false)
        Wait(60)
        while not HasSoundFinished(id) and GetGameTimer() - start < 1500 do Wait(20) end
        send(('sound %s %dms'):format(name, GetGameTimer() - start))
        StopSound(id)
        ReleaseSoundId(id)
    end
end)

-- 開発用: /densha_kowasu <エンジンの残り> = 乗っている電車のエンジンを、この数字にする(1000 = 満タン・0 未満 = 燃える)
RegisterCommand('densha_kowasu', function(_, args)
    local veh = GetVehiclePedIsIn(PlayerPedId(), false)
    if Trains[veh] then SetVehicleEngineHealth(veh, (tonumber(args[1]) or 300) + 0.0) end
end, false)

-- 開発用: 運転中に、15 m 以内の道ばたの人を、近い順に max 人まで拾って乗せる
local function pick(max)
    local me = PlayerPedId()
    local veh = GetVehiclePedIsIn(me, false)
    if not Trains[veh] then return end
    local near = {}
    for _, ped in ipairs(GetGamePool('CPed')) do
        local far = #(GetEntityCoords(ped) - GetEntityCoords(me))
        if ped ~= me and far < 15.0 and not IsPedAPlayer(ped) and IsPedHuman(ped) and not IsEntityDead(ped) and not IsPedInAnyVehicle(ped, true) and not IsEntityAttached(ped) and not IsEntityAMissionEntity(ped) then
            near[#near + 1] = { ped = ped, far = far }
        end
    end
    table.sort(near, function(a, b) return a.far < b.far end)
    local count = 0
    for _, found in ipairs(near) do
        if count >= max then break end
        local limit = GetGameTimer() + 500
        while not NetworkHasControlOfEntity(found.ped) and GetGameTimer() < limit do
            NetworkRequestControlOfEntity(found.ped)
            Wait(0)
        end
        if NetworkHasControlOfEntity(found.ped) then
            SetEntityAsMissionEntity(found.ped, true, true)
            SetBlockingOfNonTemporaryEvents(found.ped, true)
            ClearPedTasksImmediately(found.ped)
            picked[#picked + 1] = found.ped
            count = count + 1
        end
    end
    send(('hirou near=%d picked=%d'):format(#near, count))
    BeginTextCommandThefeedPost('STRING')
    AddTextComponentSubstringPlayerName(count > 0 and (count .. ' 人を乗せました。') or '近くに乗せられる人がいません。')
    EndTextCommandThefeedPostTicker(false, true)
    if count > 0 then TriggerServerEvent('densha_gokko_n56:hirou', count) end
end

-- /densha_hirou <人数>
RegisterCommand('densha_hirou', function(_, args) pick(tonumber(args[1]) or 1) end, false)

-- 止まって E の警笛を鳴らすと、近くの人が 10 人まで乗る
local blow = BlowHorn
function BlowHorn(veh)
    blow(veh)
    if GetVehiclePedIsIn(PlayerPedId(), false) == veh and SpeedOf(veh) * 3.6 <= Config.BoardSpeedKmh then CreateThread(function() pick(10) end) end
end
