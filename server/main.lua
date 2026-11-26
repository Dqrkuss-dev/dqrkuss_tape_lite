-- The full version runs (shared/lite.lua): one console line, nothing registered.
if Lite.off then return print(Lite.MESSAGE) end

local RES = GetCurrentResourceName()
local S = Tape.settings()
local CLEAR_COMMAND = Tape.word((Config.Remove or {}).command, 'tapeclear')
local CLEAR_MAX = 200
local CHECK_MS = 5000
local ATTACH_SLACK = 2
local BUCKET_MS = 1000

-- Tape lives in the routing bucket (instance) of the player who put it up: players get and touch only the tape of the
-- bucket they are in. FiveM has no event for a bucket change (any resource may call SetPlayerRoutingBucket), so once a
-- second the server compares each player's bucket with the one their tape was sent for: one cheap native per player,
-- and a changed bucket gets that bucket's tape.
local sentBucket = {} -- [server id] = the bucket the player was last sent the tape of

-- A net event that does nothing once the full version started (Lite went off).
local function onNet(name, fn)
    RegisterNetEvent(name, function(...)
        if not Lite.off then fn(...) end
    end)
end

-- The routing bucket a player is in; 0 for the console.
local function bucketOf(src)
    if math.type(src) ~= 'integer' or src <= 0 then return 0 end
    return math.tointeger(tonumber(GetPlayerRoutingBucket(src))) or 0
end

-- A line as clients see it. A live add names the placer's server id (`by`) so the placer's game knows its own piece;
-- the sync for a joining player says `mine` instead, because a server id from before may now be someone else's.
local function public(line, mine)
    return {
        id = line.id, style = line.style, a = line.a, b = line.b, worn = line.worn or nil,
        by = mine == nil and line.by or nil, mine = mine or nil,
    }
end

-- Removals go to everyone: a player in another bucket has no such id and ignores it, and one who just changed bucket
-- keeps nothing stale.
local function removeLines(list)
    if #list == 0 then return end
    local ids = {}
    for _, line in ipairs(list) do
        Store.remove(line.id)
        ids[#ids + 1] = line.id
    end
    TriggerClientEvent('dqrkuss_tape_lite:client:remove', -1, ids)
end

-- Tape hangs on cars (2) and objects (3), never on peds: a cheater must not tie it to another player.
local function hangable(entity)
    if entity == 0 then return false end
    local exists = DoesEntityExist(entity) -- server natives answer 1 / 0
    if exists ~= true and exists ~= 1 then return false end
    local kind = GetEntityType(entity)
    return kind == 2 or kind == 3
end

-- Where a point is now: on its entity when it hangs on one, nil when that entity is gone.
local function worldPoint(p)
    if not p.net then return p end
    local entity = NetworkGetEntityFromNetworkId(p.net)
    if not hangable(entity) then return nil end
    return Geometry.offset(GetEntityCoords(entity), GetEntityHeading(entity), p.ox, p.oy, p.oz)
end

-- A point claimed to hang on an entity keeps that only when the entity is really there, in the piece's bucket.
local function settle(p, bucket)
    if not p.net then return p end
    local now = worldPoint(p)
    local inBucket = now ~= nil and GetEntityRoutingBucket(NetworkGetEntityFromNetworkId(p.net)) == bucket
    if inBucket and Geometry.distance(now, p) <= ATTACH_SLACK then return p end
    return { x = p.x, y = p.y, z = p.z }
end

local function ends(line)
    return worldPoint(line.a) or line.a, worldPoint(line.b) or line.b
end

local function playerPos(src)
    local ped = GetPlayerPed(src)
    if ped == 0 then return nil end
    return GetEntityCoords(ped)
end

local function near(src, a, b, metres)
    local pos = playerPos(src)
    return pos ~= nil and Geometry.toSegment(pos, a, b) <= metres
end

-- The piece is in the bucket the player is in now.
local function here(src, line)
    return line.bucket == bucketOf(src)
end

-- A new piece goes to the players in its bucket: one broadcast while nobody is in another bucket.
local function sendAdd(line)
    local payload = public(line)
    local inBucket, elsewhere = {}, false
    for _, id in ipairs(GetPlayers()) do
        local src = math.tointeger(tonumber(id))
        if src and bucketOf(src) == line.bucket then inBucket[#inBucket + 1] = src else elsewhere = true end
    end
    if not elsewhere then return TriggerClientEvent('dqrkuss_tape_lite:client:add', -1, payload) end
    for _, src in ipairs(inBucket) do TriggerClientEvent('dqrkuss_tape_lite:client:add', src, payload) end
end

-- The player gets every piece of the bucket they are in now (on hello and after a bucket change).
local function sendSync(src)
    local bucket = bucketOf(src)
    sentBucket[src] = bucket
    local owner = OwnerOf(src)
    local list = {}
    for _, line in ipairs(Store.select(function(line) return line.bucket == bucket end)) do
        list[#list + 1] = public(line, line.owner == owner)
    end
    TriggerClientEvent('dqrkuss_tape_lite:client:sync', src, list, RightsOf(src))
end

-- The metres left on the player's rolls for the placing hint, cut to 0.1 m (down, like the roll_short notice, so the
-- hint never says a piece fits that the server refuses); nil when placing takes no tape from them (no item, an admin
-- with the command, rollLength 0).
local function rollLeft(src)
    if math.type(src) ~= 'integer' or src <= 0 or not Roll.applies(src) then return nil end
    return math.floor(Roll.left(src) * 10 + 1e-6) / 10
end

-- The placer's hint gets the metres left after a change (a piece, or a roll that was shorter than they thought).
local function sendRoll(src)
    if math.type(src) ~= 'integer' or src <= 0 then return end
    TriggerClientEvent('dqrkuss_tape_lite:client:roll', src, rollLeft(src))
end

-- Why one more piece of `metres` cannot go out (nil when it can) and the notice's args: the limits, then the tape
-- left on the placer's rolls.
local function refusal(owner, by, metres)
    local full = Tape.room(Store.countOf(owner), Store.total(), S)
    if full then return full end
    if Roll.applies(by) then
        local left = Roll.left(by)
        if left < metres then return 'roll_short', { left = ('%g'):format(math.floor(left * 10) / 10) } end
    end
    return nil
end

local function refusalArgs(why)
    if why == 'long' then return { max = S.maxLength } end
    if why == 'limit' then return { max = S.perPlayer } end
    return nil
end

-- Adds a piece that passed its checks, tells its bucket and takes its tape off the placer's rolls.
local function placeLine(src, style, a, b, worn)
    a, b = Tape.segment(a, b, S)
    if not a then return nil, b end
    if not Tape.style(style) then return nil, 'invalid' end
    local metres = Geometry.distance(a, b)
    local owner, bucket = OwnerOf(src), bucketOf(src)
    local why, args = refusal(owner, src, metres)
    if why then
        if why == 'roll_short' then sendRoll(src) end
        return nil, why, args
    end
    local line = Store.add(owner, src, style, settle(a, bucket), settle(b, bucket), nil, { worn = worn == true, bucket = bucket })
    sendAdd(line)
    -- only the placer is told their roll is empty: they are holding it; their hint shows what is left
    if Roll.applies(src) then
        if Roll.use(src, metres) then Notify(src, 'roll_empty', nil, 'inform') end
        sendRoll(src)
    end
    return line
end

-- `bucket`: only that bucket's tape; nil = every bucket.
local function clearArea(coords, radius, bucket)
    local list = Store.select(function(line)
        if bucket ~= nil and line.bucket ~= bucket then return false end
        local a, b = ends(line)
        return Geometry.toSegment(coords, a, b) <= radius
    end)
    removeLines(list)
    return #list
end

onNet('dqrkuss_tape_lite:server:hello', function()
    local src = source
    if Throttled(src, 'hello', 2000) then return end
    sendSync(src)
end)

onNet('dqrkuss_tape_lite:server:rights', function()
    local src = source
    if Throttled(src, 'rights', 5000) then return end
    TriggerClientEvent('dqrkuss_tape_lite:client:rights', src, RightsOf(src))
end)

-- The command is for admins while players carry tape rolls (Config.Place.commandFor 'admins' with the item on);
-- everyone else starts placing by using a roll. Without the item, or with 'everyone', the command works for anyone
-- who may place tape.
local COMMAND_FOR_ALL = (Config.Place or {}).commandFor == 'everyone' or (Config.Item or {}).enabled ~= true

local function begin(src, byRoll)
    if Throttled(src, 'begin', 500) then return end
    if not byRoll and not COMMAND_FOR_ALL and not IsAdmin(src) then return Notify(src, 'use_roll', nil, 'inform') end
    local ok, why = CanPlace(src)
    if not ok then return Notify(src, why, nil, 'error') end
    Roll.byRoll[src] = byRoll == true or nil
    TriggerClientEvent('dqrkuss_tape_lite:client:begin', src, RightsOf(src), rollLeft(src))
end

onNet('dqrkuss_tape_lite:server:begin', function()
    begin(source, false)
end)

-- Placing started from a tape roll (CanPlace still checks the player carries one).
onNet('dqrkuss_tape_lite:server:beginRoll', function()
    begin(source, true)
end)

-- Using the tape roll from the inventory starts placing, or stops it when it is on (the client decides, it knows).
local ROLL = Tape.word((Config.Item or {}).name, 'police_tape')
local usableBy
local function makeUsable()
    if usableBy or Lite.off then return end
    usableBy = Framework.registerUsable(ROLL, function(src)
        if not Lite.off then TriggerClientEvent('dqrkuss_tape_lite:client:useRoll', src) end
    end)
end
makeUsable()
AddEventHandler('onServerResourceStart', function(res)
    if res == 'ox_inventory' or res == 'qb-core' or res == 'es_extended' then SetTimeout(500, makeUsable) end
end)

-- A point on a car that is moving (faster than 1 m/s): tape is never tied to a moving car.
local MOVING = 1.0
local function moving(p)
    if not p.net then return false end
    local entity = NetworkGetEntityFromNetworkId(p.net)
    if not hangable(entity) or GetEntityType(entity) ~= 2 then return false end
    local v = GetEntityVelocity(entity)
    return v ~= nil and math.sqrt(v.x * v.x + v.y * v.y + v.z * v.z) > MOVING
end

onNet('dqrkuss_tape_lite:server:place', function(a, b, style, worn)
    local src = source
    if Throttled(src, 'place', 250) then return end
    local ok, why = CanPlace(src)
    if not ok then return Notify(src, why, nil, 'error') end

    local pa, pb = Tape.point(a), Tape.point(b)
    if not pa or not pb then return Notify(src, 'invalid', nil, 'error') end
    if not near(src, pa, pb, S.reach) then return Notify(src, 'too_far', nil, 'error') end
    if moving(pa) or moving(pb) then return Notify(src, 'moving', nil, 'error') end

    local line, refused, args = placeLine(src, style, pa, pb, worn)
    if not line then Notify(src, refused, args or refusalArgs(refused), 'error') end
end)

-- Backspace while placing: the player's own piece, wherever they stand in its bucket.
onNet('dqrkuss_tape_lite:server:undo', function(id)
    local src = source
    if Throttled(src, 'undo', 200) then return end
    local line = Store.get(id)
    if line and line.owner == OwnerOf(src) and here(src, line) then removeLines({ line }) end
end)

onNet('dqrkuss_tape_lite:server:remove', function(id)
    local src = source
    if Throttled(src, 'remove', 300) then return end
    local line = Store.get(id)
    if not line or not here(src, line) then return end
    if line.owner ~= OwnerOf(src) and not CanRemoveAny(src) then return Notify(src, 'not_yours', nil, 'error') end

    local a, b = ends(line)
    if not near(src, a, b, S.removeReach + 2) then return Notify(src, 'too_far', nil, 'error') end
    removeLines({ line })
    Notify(src, 'removed', nil, 'success')
end)

RegisterCommand(CLEAR_COMMAND, function(src, args)
    if Lite.off then return end
    if src > 0 and Throttled(src, 'clear', 1000) then return end

    if src == 0 then
        local list = Store.select()
        removeLines(list)
        return print(('[%s] %d pieces of tape taken down'):format(RES, #list))
    end

    -- admins: /tapeclear <radius> in their own bucket, /tapeclear <radius> all in every bucket
    local radius = tonumber(args[1])
    if radius and radius == radius and IsAdmin(src) then
        radius = math.min(CLEAR_MAX, math.max(1, radius))
        local every = type(args[2]) == 'string' and args[2]:lower() == 'all'
        local bucket = bucketOf(src)
        local count = clearArea(playerPos(src), radius, not every and bucket or nil)
        Log(src, 'cleared %d pieces within %d m %s', count, math.floor(radius), every and 'in every bucket' or ('in bucket ' .. bucket))
        return Notify(src, count > 0 and 'cleared' or 'none', { count = count }, count > 0 and 'success' or 'inform')
    end

    local owner, bucket = OwnerOf(src), bucketOf(src)
    local list = Store.select(function(line) return line.owner == owner and line.bucket == bucket end)
    removeLines(list)
    Notify(src, #list > 0 and 'cleared' or 'none', { count = #list }, #list > 0 and 'success' or 'inform')
end, false)

local function expiredOrSnapped(line, now)
    if Tape.expired(line, now, S.expireSeconds) then return true end
    if not line.a.net and not line.b.net then return false end
    local a, b = worldPoint(line.a), worldPoint(line.b)
    return not a or not b or Geometry.distance(a, b) > S.maxLength * S.snapFactor
end

CreateThread(function()
    while not Lite.off do
        Wait(CHECK_MS)
        if Lite.off then return end
        local now = os.time()
        removeLines(Store.select(function(line) return expiredOrSnapped(line, now) end))
    end
end)

-- A player moved to another bucket (an apartment, a job instance, back outside) gets the tape of that bucket.
CreateThread(function()
    while not Lite.off do
        Wait(BUCKET_MS)
        if Lite.off then return end
        for src, bucket in pairs(sentBucket) do
            if bucketOf(src) ~= bucket then sendSync(src) end
        end
    end
end)

AddEventHandler('playerDropped', function()
    Roll.byRoll[source] = nil
    sentBucket[source] = nil
end)

-- The full version started after Lite: Lite takes its tape down, tells every player to stop, and goes quiet.
AddEventHandler('onResourceStart', function(resource)
    if resource ~= Lite.FULL or Lite.off or RES == Lite.FULL then return end
    removeLines(Store.select())
    Lite.off = true
    sentBucket = {}
    TriggerClientEvent('dqrkuss_tape_lite:client:off', -1)
    print(Lite.MESSAGE)
end)
