Framework = {}

local function started(name)
    return GetResourceState(name) == 'started'
end

-- IsPlayerAceAllowed answers true or 1 depending on the server build.
function Framework.aceAllowed(src, ace)
    local allowed = IsPlayerAceAllowed(src, ace)
    return allowed == true or allowed == 1
end

function Framework.listOf(value, default)
    local out = {}
    for _, item in ipairs(type(value) == 'table' and value or default) do
        if type(item) == 'string' then out[#out + 1] = item end
    end
    return out
end

-- 'qbx' | 'qb' | 'esx' | nil. Checked on every call, so a framework started late is still found.
function Framework.name()
    if started('qbx_core') then return 'qbx' end
    if started('qb-core') then return 'qb' end
    if started('es_extended') then return 'esx' end
    return nil
end

-- Using the tape roll from the inventory calls `use(src)`. ox_inventory runs the item's own client event (the
-- entry in items/ox_inventory.lua), so nothing is registered for it; QBCore and ESX get a usable item.
-- -> 'ox' | 'qb' | 'esx' | nil (no inventory took it yet: called again when one starts)
function Framework.registerUsable(item, use)
    if started('ox_inventory') then return 'ox' end
    if started('qb-core') and not started('qbx_core') then
        local ok, core = pcall(function() return exports['qb-core']:GetCoreObject() end)
        if ok and type(core) == 'table' and core.Functions and core.Functions.CreateUseableItem then
            core.Functions.CreateUseableItem(item, function(src) use(src) end)
            return 'qb'
        end
    end
    if started('es_extended') then
        local ok, esx = pcall(function() return exports.es_extended:getSharedObject() end)
        if ok and type(esx) == 'table' and esx.RegisterUsableItem then
            esx.RegisterUsableItem(item, function(src) use(src) end)
            return 'esx'
        end
    end
    return nil
end

local function qbCore()
    return exports['qb-core']:GetCoreObject()
end

local function esxPlayer(src)
    return exports.es_extended:getSharedObject().GetPlayerFromId(src)
end

-- Qbox gives its permission groups to players as aces (add_ace group.admin admin allow).
local function qbxAdmin(src, groups)
    for _, group in ipairs(groups) do
        if Framework.aceAllowed(src, group) then return true end
    end
    return false
end

local function qbAdmin(src, groups)
    local QBCore = qbCore()
    for _, group in ipairs(groups) do
        if QBCore.Functions.HasPermission(src, group) then return true end
    end
    return false
end

local function esxAdmin(src, groups)
    local xPlayer = esxPlayer(src)
    if not xPlayer then return false end
    local group = xPlayer.getGroup()
    for _, name in ipairs(groups) do
        if group == name then return true end
    end
    return false
end

function Framework.isAdmin(src)
    local admin = Config.Admin or {}
    if admin.framework == false then return false end

    local name = Framework.name()
    local check = name == 'qbx' and qbxAdmin or name == 'qb' and qbAdmin or name == 'esx' and esxAdmin
    if not check then return false end

    local groups = name == 'esx' and Framework.listOf(admin.esxGroups, { 'owner', 'admin', 'superadmin' })
        or Framework.listOf(admin.groups, { 'admin', 'god' })
    local ok, result = pcall(check, src, groups)
    return ok and result == true
end

local function qbxJob(src)
    local player = exports.qbx_core:GetPlayer(src)
    return player and player.PlayerData.job
end

local function qbJob(src)
    local player = qbCore().Functions.GetPlayer(src)
    return player and player.PlayerData.job
end

-- ESX 1.11+ keeps duty in job.onDuty (Config.DefaultJobDuty); an ESX without it gives nil, which counts as on duty.
local function esxJob(src)
    local xPlayer = esxPlayer(src)
    local job = xPlayer and xPlayer.getJob()
    return job and { name = job.name, onduty = job.onDuty }
end

-- -> job name, on duty, job type (Qbox / QBCore 'leo', 'ems', ...; nil on ESX); nil without a framework or player.
-- Duty: true or 1; no duty flag at all counts as on duty.
function Framework.job(src)
    local name = Framework.name()
    local read = name == 'qbx' and qbxJob or name == 'qb' and qbJob or name == 'esx' and esxJob
    if not read then return nil end

    local ok, job = pcall(read, src)
    if not ok or type(job) ~= 'table' or type(job.name) ~= 'string' then return nil end
    local duty = job.onduty
    return job.name, duty == nil or duty == true or duty == 1, type(job.type) == 'string' and job.type or nil
end

-- QBCore 1.3.0 players have no item functions (qb-inventory 2.x keeps the items in PlayerData.items, slot -> item).
local function qbItemCount(src, item)
    local player = qbCore().Functions.GetPlayer(src)
    local items = player and player.PlayerData and player.PlayerData.items
    local count = 0
    for _, slot in pairs(type(items) == 'table' and items or {}) do
        if type(slot) == 'table' and slot.name == item then count = count + (tonumber(slot.amount or slot.count) or 0) end
    end
    return count
end

local function esxItemCount(src, item)
    local xPlayer = esxPlayer(src)
    local found = xPlayer and xPlayer.getInventoryItem(item)
    return found and found.count or 0
end

-- How many of `item` the player carries. ox_inventory first, then the framework's own inventory.
function Framework.itemCount(src, item)
    local read
    if started('ox_inventory') then
        read = function() return exports.ox_inventory:Search(src, 'count', item) end
    elseif Framework.name() == 'qb' then
        read = function() return qbItemCount(src, item) end
    elseif Framework.name() == 'esx' then
        read = function() return esxItemCount(src, item) end
    end
    if not read then return 0 end

    local ok, count = pcall(read)
    return ok and tonumber(count) or 0
end

-- === Tape rolls (server/roll.lua) ===

-- The player's `item` slots with the data each keeps: list of { slot, count, data }. nil when the inventory keeps no
-- data on an item (ESX's own inventory, or no inventory found): then the script keeps the metres itself.
function Framework.itemSlots(src, item)
    local read
    if started('ox_inventory') then
        read = function()
            local out = {}
            for _, slot in pairs(exports.ox_inventory:Search(src, 'slots', item) or {}) do
                if type(slot) == 'table' then
                    out[#out + 1] = { slot = slot.slot, count = tonumber(slot.count) or 0, data = slot.metadata }
                end
            end
            return out
        end
    elseif Framework.name() == 'qb' and started('qb-inventory') then
        read = function()
            local player = qbCore().Functions.GetPlayer(src)
            local items = player and player.PlayerData and player.PlayerData.items
            local out = {}
            for key, slot in pairs(type(items) == 'table' and items or {}) do
                if type(slot) == 'table' and slot.name == item then
                    out[#out + 1] = { slot = tonumber(slot.slot) or key, count = tonumber(slot.amount or slot.count) or 0, data = slot.info }
                end
            end
            table.sort(out, function(a, b) return a.slot < b.slot end)
            return out
        end
    end
    if not read then return nil end
    local ok, slots = pcall(read)
    return ok and slots or {}
end

-- Writes the data kept on one item (ox_inventory metadata, qb-inventory info). -> true when it was written.
function Framework.setItemData(src, item, slot, data)
    local write
    if started('ox_inventory') then
        write = function() return exports.ox_inventory:SetMetadata(src, slot, data) end
    elseif Framework.name() == 'qb' and started('qb-inventory') then
        write = function() return exports['qb-inventory']:SetItemData(src, item, 'info', data, slot) end
    end
    if not write then return false end
    local ok, done = pcall(write)
    return ok and done ~= false
end

-- Takes one `item` from the player (from `slot` when the inventory has slots). -> true when one was taken.
function Framework.removeItem(src, item, slot)
    local take
    if started('ox_inventory') then
        take = function() return exports.ox_inventory:RemoveItem(src, item, 1, nil, slot) end
    elseif Framework.name() == 'qb' then
        take = function()
            if started('qb-inventory') then return exports['qb-inventory']:RemoveItem(src, item, 1, slot, 'tape roll used up') end
            local player = qbCore().Functions.GetPlayer(src)
            return player and player.Functions.RemoveItem and player.Functions.RemoveItem(item, 1, slot) or false
        end
    elseif Framework.name() == 'esx' then
        take = function()
            local xPlayer = esxPlayer(src)
            if not xPlayer then return false end
            xPlayer.removeInventoryItem(item, 1)
            return true
        end
    end
    if not take then return false end
    local ok, done = pcall(take)
    return ok and done ~= false
end
