fx_version 'cerulean'
game {'gta5'}

author 'vezironi'
description 'Hype Consumables is a portion based food & drink system for FiveM servers. Food is eaten bite by bite (grams / ml are kept in the item metadata), can be put away and continued later, given to nearby players, placed on the ground and spoils in real time by category.'

scriptname 'hype-consumables'
version '1.2.0'

dependencies {
    'ox_lib',
    'oxmysql',
}

shared_scripts {
    '@ox_lib/init.lua',
    'shared/*.lua',
    'frameworks/main.lua',
    'modules/main.lua',
}

client_scripts {
    'frameworks/**/cl-main.lua',
    'modules/notify/cl-main.lua',
    'modules/target/**/cl-main.lua',
    'client/*.lua',
}

server_scripts {
    '@oxmysql/lib/MySQL.lua',
    'frameworks/**/sv-main.lua',
    'modules/inventory/main.lua',
    'modules/inventory/**/sv-main.lua',
    'server/*.lua',
}

escrow_ignore {
    'config/*.lua',
    'shared/*.lua',
    'frameworks/main.lua',
    'frameworks/**/*.lua',
    'modules/main.lua',
    'modules/**/*.lua',
    'INSTALL/*.lua',
}

files {
    'config/*.lua',
    'web/build/*.*',
    'web/build/**/*.*',
    'locales/*.json',
}

ui_page 'web/build/index.html'

lua54 'yes'
use_experimental_fxv2_oal 'yes'
