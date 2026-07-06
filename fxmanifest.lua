fx_version 'cerulean'
game 'gta5'
lua54 'yes'
server_only 'yes'

name 'nex_queue'
author 'NEX.dev (donk, wreckz, 6disr)'
version '1.0.4'
description 'NEX Queue - Advanced Discord Priority Queue with 8+ customizable themes'

files {
    'locales/*.json',
}

server_scripts {
    'config.lua',
    'server/*.lua',
}

escrow_ignore {
    'config.lua',
}
