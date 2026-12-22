fx_version 'cerulean'
game 'gta5'
lua54 'yes'

author 'Tobko'
description 'NPC mechanic'
version '1.0.0'

shared_scripts {
    '@ox_lib/init.lua',
    'config.lua',
    'locales.lua'
}

client_script 'client.lua'

server_scripts {
    'sv_config.lua',
    'server.lua'
}
