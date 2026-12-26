-- 開発用: /densha_npc <人数> = 自分が運転している電車の人形を、この人数にする。番号 100000 以上が人形
RegisterCommand('densha_npc', function(src, args)
    for _, train in pairs(trains) do
        if train.riders[1] == src then
            local want, have, top = math.min(40, tonumber(args[1]) or 1), 0, 100000
            for _, rider in ipairs(train.riders) do if rider >= 100000 then have, top = have + 1, math.max(top, rider) end end
            for i = #train.riders, 1, -1 do
                if have > want and train.riders[i] >= 100000 then
                    table.remove(train.riders, i)
                    have = have - 1
                end
            end
            for i = 1, want - have do train.riders[#train.riders + 1] = top + i end
            share(train)
        end
    end
end, false)

RegisterNetEvent('densha_gokko_n56:diag', function(msg)
    print(('[densha diag] [%s] %s'):format(source, tostring(msg):sub(1, 400)))
end)

-- 開発用: 拾った人の分だけ、番号を足す
RegisterNetEvent('densha_gokko_n56:hirou', function(count)
    for _, train in pairs(trains) do
        if train.riders[1] == source then
            local top = 100000
            for _, rider in ipairs(train.riders) do top = math.max(top, rider) end
            for i = 1, math.min(40, tonumber(count) or 0) do train.riders[#train.riders + 1] = top + i end
            share(train)
        end
    end
end)
