-- Optional (Qbox): add this entry to qbx_core/shared/vehicles.lua, inside the returned table.
-- It removes the harmless server warning "No vehicle type found for model: densha_gokko_n56" when the train is
-- spawned with /car, and lets shops / garages know the train. Change `price` and `category` as you like.
-- 任意(Qbox): qbx_core/shared/vehicles.lua の、返している table の中に足します。
-- /car densha_gokko_n56 のときの、サーバーの警告(害はない)が出なくなり、ショップ・ガレージが、この電車を知ることができます。

    densha_gokko_n56 = {
        name = 'Densha GOkko N56',
        brand = 'N.GORO',
        model = 'densha_gokko_n56',
        price = 15000,
        category = 'compacts',
        type = 'automobile',
        hash = `densha_gokko_n56`,
    },
