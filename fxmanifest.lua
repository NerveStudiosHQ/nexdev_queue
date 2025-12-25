fx_version 'cerulean'
game 'gta5'

name 'Illusion Queue'
author 'T from Illusion Services'
version '1.0.0'
description 'Advanced Discord Queue for your FiveM Server'

server_only 'yes'
lua54 'yes'

server_scripts {
    'config.lua',
    'server.lua'
}

escrow_ignore {
    'config.lua'
}