if Lite.off then return end -- the full version runs (shared/lite.lua)

local RES = GetCurrentResourceName()
local lastUse = {}

local function aceOf(cfg, default)
    local ace = (cfg or {}).ace
    return type(ace) == 'string' and ace ~= '' and ace or default
end

-- The console, the ace from Config.Admin.ace or a framework admin.
function IsAdmin(src)
    if src == 0 then return true end
    if math.type(src) ~= 'integer' or src < 0 then return false end
    return Framework.aceAllowed(src, aceOf(Config.Admin, 'tape.admin')) or Framework.isAdmin(src)
end

-- The player's job (its name or its type, e.g. 'leo') is in `jobs`, on duty when Config.Access.onDuty asks for it.
local function inJob(src, jobs)
    local job, onDuty, kind = Framework.job(src)
    if not job then return false end
    if (Config.Access or {}).onDuty ~= false and not onDuty then return false end
    for _, name in ipairs(jobs) do
        if name == job or (kind and name == kind) then return true end
    end
    return false
end

-- -> true, or false and 'denied' | 'no_item'
function CanPlace(src)
    if IsAdmin(src) then return true end

    local access = Config.Access or {}
    local jobs = Framework.listOf(access.jobs, { 'police', 'sheriff', 'bcso', 'sasp', 'ambulance', 'fire' })
    if not Framework.aceAllowed(src, aceOf(access, 'tape.use')) and not inJob(src, jobs) then return false, 'denied' end

    local item = Config.Item or {}
    if item.enabled and Framework.itemCount(src, Tape.word(item.name, 'police_tape')) < 1 then
        return false, 'no_item'
    end
    return true
end

function CanRemoveAny(src)
    return IsAdmin(src) or inJob(src, Framework.listOf((Config.Access or {}).removeAnyJobs, { 'police', 'sheriff', 'bcso', 'sasp' }))
end

-- Every style is open to everyone who may place tape; the player starts with Config.Place.style.
function RightsOf(src)
    return { place = CanPlace(src) == true, removeAny = CanRemoveAny(src), style = Tape.defaultStyle() }
end

-- Tape belongs to the player's licence, so it stays theirs after a reconnect.
function OwnerOf(src)
    return GetPlayerIdentifierByType(src, 'license') or ('player:' .. src)
end

-- True when the player used `scope` less than `ms` ago; otherwise records this use.
function Throttled(src, scope, ms)
    local key = src .. ':' .. scope
    local now = GetGameTimer()
    if lastUse[key] and now - lastUse[key] < ms then return true end
    lastUse[key] = now
    return false
end

function PlayerLabel(src)
    if src == 0 then return 'console' end
    return (GetPlayerName(src) or ('#' .. src)):sub(1, 64)
end

function Log(src, message, ...)
    print(('[%s] %s: %s'):format(RES, PlayerLabel(src), message:format(...)))
end

function Notify(src, key, args, kind)
    if src > 0 then TriggerClientEvent('dqrkuss_tape_lite:client:notify', src, key, args or {}, kind or 'inform') end
end

AddEventHandler('playerDropped', function()
    local prefix = source .. ':'
    for key in pairs(lastUse) do
        if key:sub(1, #prefix) == prefix then lastUse[key] = nil end
    end
end)
