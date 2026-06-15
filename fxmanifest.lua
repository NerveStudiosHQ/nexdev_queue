fx_version 'cerulean'
game 'gta5'
name 'nex_queue'
author 'NEX Development | Donk'
version '1.0.3'
description 'NEX Queue - Advanced Discord Priority Queue with 8+ customizable themes'
server_only 'yes'
lua54 'yes'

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
