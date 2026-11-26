-- ox_inventory (Qbox, QBCore or ESX with ox_inventory): paste the police_tape entry below into
-- ox_inventory/data/items.lua, inside its table, and restart ox_inventory. Needed while Config.Item.enabled = true
-- (config/main.lua, the default). Using the roll from the inventory starts placing tape.
-- stack = false: every roll keeps its own metres left (metadata `metres`, shown in its description).
-- If you changed Config.Item.name, use that name here too. Picture: copy police_tape.png (this folder) into ox_inventory/web/images/.
-- Moving to the full Tape later: keep the item, only change the event to the full version's (its items/ox_inventory.lua).
return {
    ['police_tape'] = {
        label = 'Barrier tape',
        weight = 300,
        stack = false,
        close = true,
        description = 'A roll of barrier tape for any scene: police line, crime scene or caution.',
        client = { event = 'dqrkuss_tape:client:useRoll' }, -- using the roll starts (or stops) placing tape; the same entry works for the full version
    },
}
