-- QBCore with qb-inventory: paste the police_tape line below into qb-core/shared/items.lua, inside QBShared.Items,
-- and restart the server. Only needed with Config.Item.enabled = true (config/main.lua).
-- unique = true: every roll gets its own slot and keeps its own metres left (item info `metres`).
-- If you changed Config.Item.name, use that name here too. Picture: copy police_tape.png (this folder) into qb-inventory/html/images/.
return {
    police_tape = { name = 'police_tape', label = 'Barrier tape', weight = 300, type = 'item', image = 'police_tape.png', unique = true, useable = true, shouldClose = true, description = 'A roll of barrier tape for any scene: police line, crime scene or caution.' },
}
