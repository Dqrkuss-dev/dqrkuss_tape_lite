if Lite.off then return end -- the full version runs (shared/lite.lua)

-- The tape lines the server sends, the player's rights and notices. The command, the key and the chat suggestions
-- are made only once the server answered (it stays silent while the full version runs), see Activate.
Lines = {}
Rights = { place = false, removeAny = false } -- from the server, also style (the one to start with)
Settings = Tape.settings()

local myId = GetPlayerServerId(PlayerId())
local active = false
local COMMAND = '/' .. Tape.word((Config.Place or {}).command, 'tape')
local CLEAR = '/' .. Tape.word((Config.Remove or {}).command, 'tapeclear')

local NOTICES = {
    denied = true, no_item = true, too_far = true, invalid = true, short = true, long = true, limit = true, full = true,
    not_yours = true, removed = true, cleared = true, none = true, roll_short = true, roll_empty = true, use_roll = true, moving = true,
}

function SendUi(action, data)
    SendNUIMessage({ action = action, data = data, locale = Locale() })
end

-- Popups: the server's notifications when one runs (Config.Notify 'auto', client/handoff.lua), else the own toast.
function Toast(text, kind)
    kind = kind or 'inform'
    if not Handoff.notify(text, kind, Text('title')) then SendUi('toast', { text = text, kind = kind }) end
end

function IsMine(line)
    return line.mine == true or line.by == myId
end

function StyleLabel(name)
    local key = 'style_' .. name
    local text = Text(key)
    if text ~= key then return text end
    local style = Tape.style(name)
    return style and style.label or name
end

function CameraDirection()
    local rot = GetGameplayCamRot(2)
    local pitch, yaw = math.rad(rot.x), math.rad(rot.z)
    local flat = math.abs(math.cos(pitch))
    return vector3(-math.sin(yaw) * flat, math.cos(yaw) * flat, math.sin(pitch))
end

-- The first answer of the server: Lite runs, so the command, the key, the chat suggestions and the drawing start.
local function activate()
    if active or Lite.off then return end
    active = true
    RegisterPlacing()
    StartDrawing()
    TriggerEvent('chat:addSuggestion', COMMAND, Text('help_tape'))
    TriggerEvent('chat:addSuggestion', CLEAR, Text('help_clear'), {
        { name = 'radius', help = Text('help_clear_arg') },
        { name = 'all', help = Text('help_clear_all') },
    })
end

-- The full version started: no tape, no placing, no prompts; the command and the key do nothing from now on.
local function goOff()
    if Lite.off then return end
    Lite.off = true
    Lines = {}
    StopPlacing()
    LinesChanged()
    SendUi('hint', nil)
    SendUi('prompt', nil)
    if active then
        TriggerEvent('chat:removeSuggestion', COMMAND)
        TriggerEvent('chat:removeSuggestion', CLEAR)
    end
end

-- A net event that does nothing once Lite went off.
local function onNet(name, fn)
    RegisterNetEvent(name, function(...)
        if not Lite.off then fn(...) end
    end)
end

onNet('dqrkuss_tape_lite:client:notify', function(key, args, kind)
    if not NOTICES[key] then key = 'invalid' end
    Toast(Text('fb_' .. key, args), kind)
end)

onNet('dqrkuss_tape_lite:client:sync', function(list, rights)
    Lines = {}
    for _, line in ipairs(list) do Lines[line.id] = line end
    Rights = rights
    activate()
    LinesChanged()
end)

onNet('dqrkuss_tape_lite:client:add', function(line)
    Lines[line.id] = line
    if line.by == myId then OnPlaced(line) end
    LinesChanged()
end)

onNet('dqrkuss_tape_lite:client:remove', function(ids)
    for _, id in ipairs(ids) do Lines[id] = nil end
    LinesChanged()
end)

onNet('dqrkuss_tape_lite:client:rights', function(rights)
    Rights = rights
end)

RegisterNetEvent('dqrkuss_tape_lite:client:off', goOff)

AddEventHandler('onClientResourceStart', function(resource)
    if resource == Lite.FULL and GetCurrentResourceName() ~= Lite.FULL then goOff() end
end)

TriggerServerEvent('dqrkuss_tape_lite:server:hello')
