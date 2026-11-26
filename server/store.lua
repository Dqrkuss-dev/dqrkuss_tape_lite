if Lite.off then return end -- the full version runs (shared/lite.lua)

-- Every tape line on the server, in memory only: a restart clears all tape (keeping it is a full-version feature).
-- bucket = the routing bucket it is in.
Store = {}

local lines = {}
local total = 0
local lastId = 0

-- A routing bucket: a whole number from 0, anything else = 0.
local function bucketOf(value)
    local number = tonumber(value)
    local bucket = number and math.tointeger(number)
    return bucket and bucket >= 0 and bucket or 0
end

-- `extra` (optional): { worn, bucket }.
function Store.add(owner, by, style, a, b, at, extra)
    extra = extra or {}
    lastId = lastId + 1
    local line = { id = lastId, owner = owner, by = by, style = style, a = a, b = b, at = at or os.time(), worn = extra.worn == true or nil,
        bucket = bucketOf(extra.bucket) }
    lines[line.id] = line
    total = total + 1
    return line
end

function Store.remove(id)
    local line = lines[id]
    if not line then return nil end
    lines[id] = nil
    total = total - 1
    return line
end

function Store.get(id)
    return lines[id]
end

function Store.total()
    return total
end

function Store.countOf(owner)
    local count = 0
    for _, line in pairs(lines) do
        if line.owner == owner then count = count + 1 end
    end
    return count
end

-- Lines matching `keep(line)`, oldest first.
function Store.select(keep)
    local out = {}
    for _, line in pairs(lines) do
        if not keep or keep(line) then out[#out + 1] = line end
    end
    table.sort(out, function(a, b) return a.id < b.id end)
    return out
end
