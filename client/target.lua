if Lite.off then return end -- the full version runs (shared/lite.lua)

-- Taking tape down through the server's target script (Config.Remove.mode): ox_target, else qb-target. Tape is drawn,
-- not an entity, so each piece within reach that the player may take down gets sphere zones every few metres along
-- it (at most 80 zones in all, the nearest pieces first). A target script offers a zone only where its aim ray ends,
-- and that ray goes through the tape and ends on the ground behind it, so the zones are wide and the option shows
-- only while the player really aims at the tape (or at the ground or pole right under it). Choosing it sends the
-- same server removal as holding E (client/remove.lua). Zones follow a piece tied to a car: when an end moved more
-- than 1 m they are made again (checked 4 times a second while the piece is within reach).
local RES = GetCurrentResourceName()
local BACKENDS = { 'ox_target', 'qb-target' }
local SPACING = 3.0   -- metres between zones along a piece
local RADIUS = 4.0    -- zone radius in metres: holds where the aim ray lands behind the tape
local MAX_ZONES = 80  -- zones in all
local RAY_REACH = 7.0 -- metres from the player to where the aim ray may land (the target scripts' default)
local MOVED = 1.0     -- metres an end may move (tied to a car) before the piece gets new zones
local OX_ICON, QB_ICON = 'fa-solid fa-scissors', 'fas fa-cut'

local backend   -- the target script the zones live in; nil = none
local made = {} -- [line id] = { a, b, centres, handles, backend }
local zoneCount = 0
local prompt = Settings.removeMode ~= 'target'
local picked = { at = -1 }

local function started(name)
    return GetResourceState(name) == 'started'
end

-- Calls an export of a target script when it runs. -> ok, result
local function call(name, method, ...)
    if not started(name) then return false end
    local args = table.pack(...)
    return pcall(function() return exports[name][method](exports[name], table.unpack(args, 1, args.n)) end)
end

-- The target script to use now: nil with mode 'prompt' or when none runs.
function TargetBackend()
    if Settings.removeMode == 'prompt' then return nil end
    for _, name in ipairs(BACKENDS) do
        if started(name) then return name end
    end
    return nil
end

-- True when the hold-E prompt takes tape down (mode 'prompt', or 'auto' without a target script).
function UsesPrompt()
    return prompt
end

function TargetZoneCount()
    return zoneCount
end

local function zoneCountFor(a, b)
    return math.max(1, math.ceil(Geometry.distance(a, b) / SPACING)) + 1
end

local function centres(a, b)
    local sag = Geometry.sag(Geometry.distance(a, b), Settings.sag)
    local pieces = zoneCountFor(a, b) - 1
    local out = {}
    for i = 0, pieces do out[#out + 1] = Geometry.along(a, b, i / pieces, sag) end
    return out
end

local function takeDown(id)
    if Lines[id] then TriggerServerEvent('dqrkuss_tape_lite:server:remove', id) end
end

-- The zone the player aims through now (line id, zone number): of the piece aimed at, the zone nearest to where
-- the aim ray landed. Once per frame, so overlapping zones never show the option twice.
local function pick(coords)
    local now = GetGameTimer()
    if picked.at == now then return picked.id, picked.index end
    picked.at, picked.id, picked.index = now, nil, nil
    if IsPlacing() then return nil end

    local line = AimedTape(coords)
    local zone = line and made[line.id]
    if not zone then return nil end
    local best, bestDistance
    for i, c in ipairs(zone.centres) do
        local distance = coords and Geometry.distance(c, coords) or 0
        if not best or distance < bestDistance then best, bestDistance = i, distance end
    end
    picked.id, picked.index = line.id, best
    return line.id, best
end

local function addOx(id, c, index)
    local ok, handle = call('ox_target', 'addSphereZone', {
        coords = vector3(c.x, c.y, c.z),
        radius = RADIUS,
        debug = false,
        drawSprite = false,
        options = { {
            name = RES .. ':remove',
            label = Text('target_remove'),
            icon = OX_ICON,
            distance = RAY_REACH,
            canInteract = function(_, _, coords)
                local line, at = pick(coords)
                return line == id and at == index
            end,
            onSelect = function() takeDown(id) end,
        } },
    })
    return ok and handle or nil
end

-- qb-target shows one zone at a time and passes no aim point, so its option asks for any piece aimed at and takes
-- down the one aimed at when chosen.
local function addQb(id, c, index)
    local name = ('%s:%s:%d'):format(RES, id, index)
    local ok = call('qb-target', 'AddCircleZone', name, vector3(c.x, c.y, c.z), RADIUS,
        { name = name, debugPoly = false, useZ = true },
        {
            options = { {
                icon = QB_ICON,
                label = Text('target_remove'),
                canInteract = function() return not IsPlacing() and AimedTape() ~= nil end,
                action = function()
                    local line = AimedTape()
                    takeDown(line and line.id or id)
                end,
            } },
            distance = RAY_REACH,
            drawDistance = 0,
        })
    return ok and name or nil
end

local function add(line, a, b)
    local zone = { a = a, b = b, centres = centres(a, b), handles = {}, backend = backend }
    local make = backend == 'ox_target' and addOx or addQb
    for i, c in ipairs(zone.centres) do
        local handle = make(line.id, c, i)
        if handle then zone.handles[#zone.handles + 1] = handle end
    end
    made[line.id] = zone
    zoneCount = zoneCount + #zone.handles
end

local function drop(id)
    local zone = made[id]
    if not zone then return end
    made[id] = nil
    zoneCount = zoneCount - #zone.handles
    for _, handle in ipairs(zone.handles) do
        if zone.backend == 'ox_target' then
            call('ox_target', 'removeZone', handle, true)
        else
            call('qb-target', 'RemoveZone', handle)
        end
    end
end

local function clearAll()
    for id in pairs(made) do drop(id) end
end

local function copy(p)
    return { x = p.x, y = p.y, z = p.z }
end

-- `list`: the pieces within reach (client/draw.lua, through NearbyChanged). Makes zones for those the player may take
-- down, nearest first while the cap allows, and removes the rest.
function TargetSync(list)
    local now = TargetBackend()
    prompt = Settings.removeMode == 'prompt' or (Settings.removeMode == 'auto' and now == nil)
    if now ~= backend then
        clearAll()
        backend = now
    end
    if not backend then return end

    local pos = GetEntityCoords(PlayerPedId())
    local wanted, away, ends = {}, {}, {}
    for _, line in ipairs(list) do
        if Lines[line.id] and CanTakeDown(line) then
            local a, b = copy(WorldPoint(line.a)), copy(WorldPoint(line.b))
            wanted[#wanted + 1] = line
            away[line] = (Geometry.toSegment(pos, a, b))
            ends[line] = { a, b }
        end
    end
    table.sort(wanted, function(x, y) return away[x] < away[y] end)

    local keep, fresh, budget = {}, {}, MAX_ZONES
    for _, line in ipairs(wanted) do
        local a, b = ends[line][1], ends[line][2]
        local zone = made[line.id]
        if zone and (Geometry.distance(zone.a, a) > MOVED or Geometry.distance(zone.b, b) > MOVED) then
            drop(line.id)
            zone = nil
        end
        local need = zone and #zone.handles or zoneCountFor(a, b)
        if need <= budget then
            budget = budget - need
            keep[line.id] = true
            if not zone then fresh[#fresh + 1] = line end
        end
    end
    for id in pairs(made) do
        if not keep[id] then drop(id) end
    end
    for _, line in ipairs(fresh) do add(line, ends[line][1], ends[line][2]) end
end

-- A target script that starts again has none of our zones: forget them, the next check makes them again.
AddEventHandler('onClientResourceStart', function(name)
    if name == backend then
        made, zoneCount, backend = {}, 0, nil
    end
end)

AddEventHandler('onResourceStop', function(name)
    if name == RES then clearAll() end
end)
