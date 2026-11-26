fx_version 'cerulean'
game 'gta5'
lua54 'yes'

name 'dqrkuss_tape_lite'
author 'dqrkuss'
description 'Tape Lite: free police, crime scene and caution tape between two points, synced, removable, expires on its own'
version '1.0.1'

shared_scripts {
    'shared/lite.lua',
    'shared/i18n.lua',
    'config/main.lua',
    'config/styles.lua',
    'config/advanced.lua',
    'shared/geometry.lua',
    'shared/rules.lua',
}

server_scripts {
    'server/framework.lua',
    'server/access.lua',
    'server/store.lua',
    'server/roll.lua',
    'server/main.lua',
}

client_scripts {
    'client/handoff.lua',
    'client/main.lua',
    'client/draw.lua',
    'client/picker.lua',
    'client/place.lua',
    'client/target.lua',
    'client/remove.lua',
}

dependencies { '/onesync' }

ui_page 'web/dist/index.html'

files {
    'locales/*.json',
    'textures/*.png',
    'web/dist/index.html',
    'web/dist/assets/*',
}
