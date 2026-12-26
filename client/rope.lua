local FRONT, SIDE, BACK, HEAD, TAIL = `densha_rope_front`, `densha_rope_side`, `densha_rope_back`, `densha_head_on`, `densha_tail_on`
local ropes = {}          -- [車] = { front, back, head, tail, sides = {}, length, height = 最後に置いた長さと高さ }

local function piece(model, veh)
    local obj = CreateObjectNoOffset(model, GetEntityCoords(veh), false, false, false)
    SetEntityCollision(obj, false, false)
    return obj
end

local function put(obj, veh, back, height)
    AttachEntityToEntity(obj, veh, 0, 0.0, Config.Rope.y - back * Config.Spacing, height, 0.0, 0.0, 0.0, false, false, false, false, 2, true)
end

function RemoveRope(veh)
    local rope = ropes[veh]
    if not rope then return end
    DeleteEntity(rope.front)
    DeleteEntity(rope.back)
    if rope.head then DeleteEntity(rope.head) end
    if rope.tail then DeleteEntity(rope.tail) end
    for _, obj in ipairs(rope.sides) do DeleteEntity(obj) end
    ropes[veh] = nil
end

function RopeFront(veh)
    return ropes[veh] and ropes[veh].front
end

function RemoveAllRopes()
    for veh in pairs(ropes) do RemoveRope(veh) end
end

-- length = 運転手より後ろの人数(小数)。後ろの丸みをすべらせ、間をまっすぐな部品でうめる
function DrawRope(veh, length, height)
    local rope = ropes[veh]
    if not rope then
        rope = { front = piece(FRONT, veh), back = piece(BACK, veh), sides = {} }
        ropes[veh] = rope
    end
    if rope.length == length and rope.height == height then return end
    rope.length, rope.height = length, height
    local need = math.ceil(length - 0.001)
    while #rope.sides < need do rope.sides[#rope.sides + 1] = piece(SIDE, veh) end
    while #rope.sides > need do DeleteEntity(table.remove(rope.sides)) end
    for i, obj in ipairs(rope.sides) do put(obj, veh, math.min(i - 1.0, length - 1.0), height) end
    put(rope.front, veh, 0.0, height)
    put(rope.back, veh, length, height)
    if rope.head then put(rope.head, veh, 0.0, height) end
    if rope.tail then put(rope.tail, veh, length, height) end
end

local function lens(veh, rope, key, model, lit, back)
    if lit and not rope[key] then
        rope[key] = piece(model, veh)
        put(rope[key], veh, back, rope.height)
    elseif not lit and rope[key] then
        DeleteEntity(rope[key])
        rope[key] = nil
    end
end

-- 車を見せないので、ライトは縄の側で光らせる。ブレーキ(急に遅くなったとき)で、後ろが明るくなる
local function lamps(veh, train)
    local speed, now, rope = SpeedOf(veh), GetGameTimer(), ropes[veh]
    if now - (train.checked or 0) > 150 then
        if (train.speed or 0) - speed > 0.45 then train.braked = now end
        train.speed, train.checked = speed, now
    end
    local ridden = #train.riders > 0
    local braking = ridden and train.braked and now - train.braked < 350
    local _, low, high = GetVehicleLightsState(veh)
    high = ridden and (high == 1 or high == true)
    local on = high or ridden and (low == 1 or low == true)
    lens(veh, rope, 'head', HEAD, on, 0.0)
    lens(veh, rope, 'tail', TAIL, on or braking, train.length)
    if on then
        local at, to = GetOffsetFromEntityInWorldCoords(rope.front, 0.0, 0.60, 0.03), GetEntityForwardVector(veh)
        DrawSpotLight(at.x, at.y, at.z, to.x, to.y, to.z - 0.10, 255, 244, 214, high and 60.0 or 32.0, high and 9.0 or 6.0, 0.0, high and 26.0 or 32.0, 18.0)
    end
    if on or braking then
        local at = GetOffsetFromEntityInWorldCoords(rope.back, 0.0, -0.62, 0.03)
        DrawLightWithRange(at.x, at.y, at.z, 255, 24, 12, braking and 3.2 or 1.8, braking and 5.0 or 1.6)
    end
    return on or braking
end

-- 落ちた縄が段差や坂に埋まらないように、縄の下でいちばん高い地面に合わせる
local function groundLift(veh)
    local lift = 0.0
    for i = 0, 7 do
        local angle = i * math.pi / 4
        local x, y = Config.Rope.half * math.sin(angle), Config.Rope.y + 0.5 * math.cos(angle)
        local from, to = GetOffsetFromEntityInWorldCoords(veh, x, y, 0.2), GetOffsetFromEntityInWorldCoords(veh, x, y, -0.8)
        local _, hit, at = GetShapeTestResult(StartExpensiveSynchronousShapeTestLosProbe(from.x, from.y, from.z, to.x, to.y, to.z, 1, veh, 4))
        if hit == 1 or hit == true then lift = math.max(lift, GetOffsetFromEntityGivenWorldCoords(veh, at).z + 0.60) end
    end
    return math.min(lift, 0.35)
end

local function near(now, goal, step)
    if math.abs(goal - now) <= step then return goal end
    return now + (goal > now and step or -step)
end

CreateThread(function()
    for _, model in ipairs({ FRONT, SIDE, BACK, HEAD, TAIL }) do LoadModel(model) end
    while true do
        local wait = 150
        for veh, train in pairs(Trains) do
            if DoesEntityExist(veh) then
                local length = math.max(0.0, #train.riders - 1.0)
                local height = Config.Rope.z
                if #train.riders > 0 then
                    train.lift, train.fell = nil, nil
                else
                    local at = GetEntityCoords(veh)
                    if not train.fell or #(at - train.fell) > 0.05 then train.lift, train.fell = groundLift(veh), at end
                    height = Config.Rope.ground + train.lift
                end
                train.length = near(train.length, length, GetFrameTime() * 2.0)
                train.height = near(train.height, height, GetFrameTime() * 3.0)
                if train.length ~= length or train.height ~= height then wait = 0 end
                DrawRope(veh, train.length, train.height)
                if lamps(veh, train) then wait = 0 end
            end
        end
        Wait(wait)
    end
end)
