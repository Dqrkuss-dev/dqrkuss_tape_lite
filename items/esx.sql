-- ESX with its own inventory: run this once on your database, then restart es_extended. Only needed with
-- Config.Item.enabled = true (config/main.lua). ESX's own inventory keeps no data on an item, so the script keeps
-- the metres left on the roll in use itself (per player); every other roll counts as full. With ox_inventory on ESX,
-- use items/ox_inventory.lua instead.
INSERT IGNORE INTO `items` (`name`, `label`, `weight`) VALUES ('police_tape', 'Barrier tape', 1);
