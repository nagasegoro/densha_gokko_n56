local moving, movedAt = {}, {}

local function dictOf(ped, move)
    return move.dict or IsPedMale(ped) and 'move_m@generic' or 'move_f@generic'
end

-- 前に進む速さ(後ろに下がるときはマイナス)
local function forwardSpeed(veh)
    return GetEntitySpeedVector(veh, true).y
end

local function moveFor(speed, now)
    local best = Config.Moves[1]
    for _, move in ipairs(speed < -0.3 and Config.BackMoves or Config.Moves) do
        local from = move.from
        if now and from <= now.from then from = from * 0.8 end          -- 境目で行ったり来たりしない
        if math.abs(speed) >= from then best = move end
    end
    return best
end

-- 乗る前に、立つ動きを読み込んでおく
function LoadMoves(ped)
    local dict, limit = dictOf(ped, Config.Moves[1]), GetGameTimer() + 1000
    RequestAnimDict(dict)
    while not HasAnimDictLoaded(dict) and GetGameTimer() < limit do Wait(0) end
end

function IsMoving(ped)
    local now = moving[ped]
    return now and IsEntityPlayingAnim(ped, dictOf(ped, now), now.clip, 3)
end

-- 自分の動きを、速さに合わせて選ぶ(ほかの人には、ゲームの同期で届く)
function PlayMove(ped, veh, seated)
    local now = moving[ped]
    local want = moveFor(forwardSpeed(veh), now)
    local dict = dictOf(ped, want)
    RequestAnimDict(dict)
    if not HasAnimDictLoaded(dict) then return end
    local playing = now and IsEntityPlayingAnim(ped, dictOf(ped, now), now.clip, 3)
    if playing and (want.clip == now.clip or GetGameTimer() - movedAt[ped] < 500) then return end
    TaskPlayAnim(ped, dict, want.clip, playing and 3.0 or 1000.0, -0.5, -1, seated and 33 or 1, 0.0, false, false, false)
    if not playing then ForcePedAiAndAnimationUpdate(ped, false, false) end
    moving[ped], movedAt[ped] = want, GetGameTimer()
end

-- 飛び降りる動きのじゃまにならないように、走る動きを止める
function StopRiding(ped)
    local now = moving[ped]
    if now then StopAnimTask(ped, dictOf(ped, now), now.clip, 8.0) end
    StopMove(ped)
end

function StopMove(ped)
    moving[ped], movedAt[ped] = nil, nil
end

-- 見えている全員の足の速さと、縄を持つ手
function DressRider(ped, veh, slot)
    local speed = forwardSpeed(veh)
    for _, move in ipairs(speed < 0.0 and Config.BackMoves or Config.Moves) do
        local dict = dictOf(ped, move)
        if move.natural > 0 and IsEntityPlayingAnim(ped, dict, move.clip, 3) then
            SetEntityAnimSpeed(ped, dict, move.clip, math.max(0.5, math.min(Config.MaxAnimSpeed, math.abs(speed) / move.natural)))
        end
    end
    local y, z = Config.Rope.y - Config.Spacing * slot, Config.Rope.z
    SetIkTarget(ped, 3, veh, 0, -Config.Rope.half, y, z, 0, 0, 0)
    SetIkTarget(ped, 4, veh, 0, Config.Rope.half, y, z, 0, 0, 0)
end

CreateThread(function()
    while true do
        local wait, cam = 200, GetGameplayCamCoord()
        for veh, train in pairs(Trains) do
            if DoesEntityExist(veh) and #(GetEntityCoords(veh) - cam) < 60.0 then
                wait = 0
                for i, rider in ipairs(train.riders) do
                    local ped = PedOf(rider)
                    if ped then
                        if i == 1 and ped ~= PlayerPedId() then
                            ShowPed(ped)
                            SetEntityLocallyVisible(ped)
                        end
                        DressRider(ped, veh, i - 1)
                    end
                end
            end
        end
        Wait(wait)
    end
end)
