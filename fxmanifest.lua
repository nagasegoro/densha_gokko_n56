fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'densha_gokko_n56'
author 'N.GORO & Claude'
description 'Densha GOkko N56 - run together inside a loop of rope that grows with every rider. / 縄の輪に入って、みんなで走る乗り物。乗る人が増えると、縄が伸びる。'
version '0.1.0'
license 'MIT'

dependencies { '/onesync' }

files {
    'data/vehicles.meta',
    'data/handling.meta',
    'data/carvariations.meta',
    'web/index.html',
}

data_file 'HANDLING_FILE'          'data/handling.meta'
data_file 'VEHICLE_METADATA_FILE'  'data/vehicles.meta'
data_file 'VEHICLE_VARIATION_FILE' 'data/carvariations.meta'
data_file 'DLC_ITYP_REQUEST'       'stream/densha_gokko_n56.ytyp'

ui_page 'web/index.html'

shared_script 'config.lua'
client_scripts {
    'client/trains.lua',
    'client/anim.lua',
    'client/rope.lua',
    'client/sound.lua',
    'client/smoke.lua',
    'client/ride.lua',
}
server_script 'server/main.lua'
