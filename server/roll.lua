if Lite.off then return end -- the full version runs (shared/lite.lua)

-- Tape rolls (Config.Item.enabled with Config.Item.rollLength above 0). One roll holds rollLength metres; each piece
-- uses its length, measured here on the server between its ends. A roll that runs out is taken from the inventory.
-- Admins use no tape.
-- Where the inventory keeps data on an item (ox_inventory on any framework, qb-inventory on QBCore), every roll keeps
-- its own metres left in its data (`metres`, and a `description` the inventory shows). Where it does not (ESX's own
-- inventory), the player has one roll in use: the metres left on it are kept by this script (resource KVP, per
-- licence, so a restart keeps them) and every other roll they carry counts as full.
Roll = {}

local KVP = 'roll:%s'
local EMPTY = 0.5 -- metres: a roll with less left than the shortest piece (0.5 m) counts as empty and is taken away

local S = Tape.settings()
local FULL = S.rollLength

local function itemName()
    return Tape.word((Config.Item or {}).name, 'police_tape')
end

local function tenth(value)
    return math.floor(value * 10 + 0.5) / 10
end

local function clamp(value)
    value = tonumber(value)
    if not value or value ~= value then return FULL end
    return math.max(0, math.min(FULL, value))
end

-- Players who started placing from a roll: an admin who does uses tape from it too (owner 2026-11-24); only an
-- admin who started with the command places without a roll.
Roll.byRoll = {}

-- True when placing takes tape from this player's rolls.
function Roll.applies(src)
    return (Config.Item or {}).enabled == true and FULL > 0 and math.type(src) == 'integer' and src > 0 and (Roll.byRoll[src] == true or not IsAdmin(src))
end

-- The player's rolls as stacks { slot, count, left, data }: `left` is the metres on the roll in use, every other roll
-- of the stack is full. A slot of nil = the script keeps the metres (inventories without item data).
local function stacks(src)
    local slots = Framework.itemSlots(src, itemName())
    if slots then
        local out = {}
        for _, s in ipairs(slots) do
            local data = type(s.data) == 'table' and s.data or {}
            if s.count >= 1 then out[#out + 1] = { slot = s.slot, count = math.floor(s.count), left = clamp(data.metres), data = data } end
        end
        return out
    end
    local count = math.floor(Framework.itemCount(src, itemName()))
    if count < 1 then return {} end
    return { { count = count, left = clamp(GetResourceKvpString(KVP:format(OwnerOf(src)))) } }
end

local function sum(list)
    local metres = 0
    for _, stack in ipairs(list) do metres = metres + stack.left + (stack.count - 1) * FULL end
    return metres
end

-- Metres of tape the player carries on all their rolls.
function Roll.left(src)
    return sum(stacks(src))
end

local function save(src, stack)
    if stack.slot == nil then
        local key = KVP:format(OwnerOf(src))
        if stack.count < 1 or stack.left >= FULL then return DeleteResourceKvp(key) end
        return SetResourceKvp(key, ('%g'):format(tenth(stack.left)))
    end
    if stack.count < 1 then return end
    local data = {}
    for k, v in pairs(stack.data) do data[k] = v end
    data.metres = tenth(stack.left)
    data.description = Text('roll_left', { metres = ('%g'):format(data.metres) })
    if not Framework.setItemData(src, itemName(), stack.slot, data) then
        Log(src, 'could not write the metres left on a tape roll (slot %s)', tostring(stack.slot))
    end
end

-- Takes `metres` of tape off the player's rolls, partly used rolls first; a roll that runs out is taken away.
-- Call it only after Roll.left showed there is enough. -> true when a roll ran out.
function Roll.use(src, metres)
    local list = stacks(src)
    table.sort(list, function(a, b) return a.left < b.left end)
    local emptied = false
    for _, stack in ipairs(list) do
        if metres <= 0 then break end
        while metres > 0 and stack.count > 0 do
            local take = math.min(metres, stack.left)
            stack.left, metres = stack.left - take, metres - take
            if stack.left < EMPTY then
                Framework.removeItem(src, itemName(), stack.slot)
                stack.count, stack.left, emptied = stack.count - 1, FULL, true
            end
        end
        save(src, stack)
    end
    return emptied
end
