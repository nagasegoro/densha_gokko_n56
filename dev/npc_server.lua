RegisterNetEvent('densha_gokko_n56:npc', function(net, id)
    for _ = 1, 50 do
        local train = trains[net]
        if train then
            train.riders = { id }
            return share(train)
        end
        Wait(100)
    end
    print('[densha npc] 登録されない ' .. tostring(net))
end)

RegisterNetEvent('densha_gokko_n56:npcdiag', function(text) print('[densha npc] ' .. tostring(text):sub(1, 300)) end)
