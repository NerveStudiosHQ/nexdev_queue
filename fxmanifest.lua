fx_version 'cerulean'
game 'gta5'
lua54 'yes'
server_only 'yes'

name 'nexdev_queue'
author 'NEX.dev (donk, 6disr)'
version '1.0.0'
description 'NEX.dev Queue - Advanced Discord Priority Queue with 8+ customizable themes'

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
