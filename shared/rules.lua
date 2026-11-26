-- Rules the server and the client share: settings within their limits, the styles, the check of a placed piece.
Tape = {}

local function number(value, low, high, default)
    value = tonumber(value)
    if not value or value ~= value then return default end
    return math.min(high, math.max(low, value))
end

local function finite(value)
    return type(value) == 'number' and value == value and value > -100000 and value < 100000
end

local function round(value)
    return math.floor(value * 1000 + 0.5) / 1000
end

-- A command or item name from the config: one word of letters, digits and _, else `default`.
function Tape.word(value, default)
    return type(value) == 'string' and value:match('^[%w_]+$') and value or default
end

-- Metres on one tape roll: 0 = rolls never run out, else 10 to 1000 (default 100).
local function rollLength(value)
    if tonumber(value) == 0 then return 0 end
    return number(value, 10, 1000, 100)
end

function Tape.settings()
    local place, limits, remove = Config.Place or {}, Config.Limits or {}, Config.Remove or {}
    local expire, adv = Config.Expire or {}, Config.Advanced or {}
    return {
        maxLength = number(place.maxLength, 2, 50, 25),
        minLength = 0.5,
        perPlayer = math.floor(number(limits.perPlayer, 1, 100, 30)),
        total = math.floor(number(limits.total, 10, 1000, 300)),
        drawDistance = number((Config.Draw or {}).distance, 20, 150, 60),
        drawMax = math.floor(number((Config.Draw or {}).max, 10, 300, 60)),
        holdMs = math.floor(number(remove.holdSeconds, 0.3, 5, 1) * 1000),
        removeMode = (remove.mode == 'target' or remove.mode == 'prompt') and remove.mode or 'auto',
        expireSeconds = math.floor(number(expire.minutes, 0, 10080, 60) * 60),
        rollLength = rollLength((Config.Item or {}).rollLength),
        aimDistance = number(adv.aimDistance, 3, 30, 12),
        reach = number(adv.reach, 3, 30, 12),
        width = number(adv.width, 0.03, 0.2, 0.08),
        sag = number(adv.sag, 0, 0.05, 0.015),
        removeReach = number(adv.removeReach, 1, 6, 3),
        snapFactor = number(adv.snapFactor, 1, 3, 1.5),
    }
end

-- Valid styles in config order: { name, texture, label? }. Every player who may place tape may use each of them.
function Tape.styles()
    local out, seen = {}, {}
    for _, style in ipairs(type(Config.Styles) == 'table' and Config.Styles or {}) do
        local name, texture = style.name, style.texture
        local valid = type(name) == 'string' and name:match('^[%w_]+$') and type(texture) == 'string' and texture:match('^[%w_]+$')
        if valid and not seen[name] then
            seen[name] = true
            out[#out + 1] = { name = name, texture = texture, label = type(style.label) == 'string' and style.label or nil }
        end
    end
    return out
end

function Tape.style(name)
    for _, style in ipairs(Tape.styles()) do
        if style.name == name then return style end
    end
    return nil
end

function Tape.defaultStyle()
    local style = Tape.style((Config.Place or {}).style) or Tape.styles()[1]
    return style and style.name
end

-- A point as a client sends it: world x, y, z and, when it hangs on a networked entity, that entity's network id
-- and the offset on it. Game vectors are taken as plain world points. Returns a clean copy or nil.
function Tape.point(p)
    local kind = type(p)
    if kind == 'vector3' or kind == 'vector4' then
        p = { x = p.x, y = p.y, z = p.z }
    elseif kind ~= 'table' then
        return nil
    end
    if not (finite(p.x) and finite(p.y) and finite(p.z)) then return nil end
    local out = { x = round(p.x), y = round(p.y), z = round(p.z) }
    local net = type(p.net) == 'number' and math.tointeger(p.net)
    local offset = finite(p.ox) and finite(p.oy) and finite(p.oz)
        and math.abs(p.ox) <= 10 and math.abs(p.oy) <= 10 and math.abs(p.oz) <= 10
    if net and net > 0 and offset then
        out.net, out.ox, out.oy, out.oz = net, round(p.ox), round(p.oy), round(p.oz)
    end
    return out
end

-- -> a, b (clean copies) or nil, 'invalid' | 'short' | 'long'
function Tape.segment(a, b, settings)
    a, b = Tape.point(a), Tape.point(b)
    if not a or not b then return nil, 'invalid' end
    local length = Geometry.distance(a, b)
    if length < settings.minLength then return nil, 'short' end
    if length > settings.maxLength then return nil, 'long' end
    return a, b
end

-- nil when one more piece fits, else 'full' (the server) or 'limit' (the player's own).
function Tape.room(own, total, settings)
    if total >= settings.total then return 'full' end
    if own >= settings.perPlayer then return 'limit' end
    return nil
end

function Tape.expired(line, now, seconds)
    return seconds > 0 and now - line.at >= seconds
end
