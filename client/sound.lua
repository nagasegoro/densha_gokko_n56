-- ゲームの列車(metrotrain)が使っている音。ゲームのデータには番号しか無いので、同じ番号になる文字列で呼ぶ
local CLACK, CARRIAGE, MOTOR, BRAKE, RELEASE = 'densha_77zyabws', 'densha_jtchabfd', 'densha_ymswaamg', 'densha_b8ljaak1', 'densha_7f37aa5h'
local HORN = 'densha_l2g3adve'
local HEAR = 60.0
local playing = {}          -- [車] = { loops = { [音] = 番号 }, next = 次のガタンの時刻, moving }

function BlowHorn(veh)
    CreateThread(function()
        local id, limit = GetSoundId(), GetGameTimer() + 5000
        PlaySoundFromEntity(id, HORN, veh, 0, false, 0)
        Wait(100)
        while not HasSoundFinished(id) and GetGameTimer() < limit do Wait(100) end
        StopSound(id)
        ReleaseSoundId(id)
    end)
end

local function loop(veh, state, name, on)
    local id = state.loops[name]
    if on and not id then
        id = GetSoundId()
        PlaySoundFromEntity(id, name, veh, 0, false, 0)
        state.loops[name] = id
    elseif not on and id then
        StopSound(id)
        ReleaseSoundId(id)
        state.loops[name] = nil
    end
end

local function silence(veh)
    local state = playing[veh]
    if not state then return end
    for name in pairs(state.loops) do loop(veh, state, name, false) end
    playing[veh] = nil
end

local function sound(veh, train)
    local state, now, speed = playing[veh] or { loops = {}, next = 0 }, GetGameTimer(), SpeedOf(veh)
    playing[veh] = state
    local moving = speed > 0.8
    loop(veh, state, CARRIAGE, moving)
    loop(veh, state, MOTOR, moving)
    loop(veh, state, BRAKE, speed > 3.0 and train.braked and now - train.braked < 350)
    if state.moving and not moving then PlaySoundFromEntity(-1, RELEASE, veh, 0, false, 0) end
    state.moving = moving
    if moving and now >= state.next then
        PlaySoundFromEntity(-1, CLACK, veh, 0, false, 0)
        state.next = now + math.floor(math.max(380, math.min(1500, 9000 / speed)))
    end
end

CreateThread(function()
    while Config.TrainSound do
        local cam, wait = GetGameplayCamCoord(), 300
        for veh, train in pairs(Trains) do
            if DoesEntityExist(veh) and #train.riders > 0 and #(cam - GetEntityCoords(veh)) < HEAR then
                wait = 30
                sound(veh, train)
            end
        end
        for veh in pairs(playing) do
            local train = Trains[veh]
            if not train or #train.riders == 0 or not DoesEntityExist(veh) or #(cam - GetEntityCoords(veh)) >= HEAR then silence(veh) end
        end
        Wait(wait)
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name ~= GetCurrentResourceName() then return end
    for veh in pairs(playing) do silence(veh) end
end)
