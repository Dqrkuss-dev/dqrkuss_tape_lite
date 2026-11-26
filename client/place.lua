if Lite.off then return end -- the full version runs (shared/lite.lua)

-- Placing tape: aim at the first point and click, walk, aim at the next point and click. Every click ties a piece and
-- the next one starts where it ended. Backspace takes the last piece back, G picks the style, H switches the worn
-- look, right click or Esc stops. The end goes exactly where the player aims (no height steps); the mouse wheel does
-- nothing (and never changes the weapon while placing).
local COMMAND = Tape.word((Config.Place or {}).command, 'tape')
local KEY = (Config.Place or {}).key
local STYLE_KVP = 'style'
local WORN_KVP = 'worn'
-- The end of a piece sits this far inside what it is tied to, so it meets it (collision shapes stand a little proud of
-- what the game draws, and an end in the air would show a gap).
local INSIDE = 0.05
-- A car moving faster than this (m/s) takes no tape; a parked or stopped car does.
local MOVING = 0.5
-- the map, cars, objects and plants: tree trunks are plant collision (256), without it the aim went through a tree
local RAY_FLAGS = 1 | 2 | 16 | 256
-- 4 = skip only things with no collision. Glass and see-through parts are hit: street trees count as see-through
-- (foliage), and skipping them sent the aim through the trunk to the ground (owner 2026-11-25).
local RAY_OPTIONS = 4
local PLACE, STOP, UNDO, PICK, ESC, WORN = 24, 25, 194, 47, 200, 74
-- Attack, aim, G, melee, Backspace, pause, H; the weapon wheel and weapon switching (so scrolling keeps the weapon).
local BLOCKED = { 24, 25, 47, 140, 141, 142, 194, 199, 200, 257, 263, 74, 14, 15, 16, 17, 37, 99, 100, 115, 116, 261, 262 }

local placing = false
local registered = false
local anchor
local chain = {}
local style = GetResourceKvpString(STYLE_KVP)
local worn = GetResourceKvpInt(WORN_KVP) == 1
local lastHint
-- Metres left on the player's rolls (from the server); nil when placing takes no tape from them.
local rollLeft

function IsPlacing()
    return placing
end

function StopPlacing()
    placing = false
end

-- Every style is open to everyone who may place tape.
function MayUseStyle(name)
    return Tape.style(name) ~= nil
end

-- The last picked style while it exists, else the one the server says to start with.
local function currentStyle()
    if not MayUseStyle(style) then
        style = MayUseStyle(Rights.style) and Rights.style or Tape.defaultStyle()
    end
    return style
end

local function hit(value)
    return value == true or value == 1
end

local function attachable(entity)
    local kind = GetEntityType(entity)
    return (kind == 2 or kind == 3) and NetworkGetEntityIsNetworked(entity)
end

local function probe(fx, fy, fz, tx, ty, tz)
    local ray = StartExpensiveSynchronousShapeTestLosProbe(fx, fy, fz, tx, ty, tz, RAY_FLAGS, PlayerPedId(), RAY_OPTIONS)
    local _, found, coords, normal, entity = GetShapeTestResult(ray)
    if not hit(found) then return nil end
    return coords, normal, entity
end

-- The point under the crosshair. Tape is tied to something: a pole, a tree, a wall, a fence, an object or a car, never
-- to the open ground, a floor, a person or a moving car (no end in the air). The point is where the crosshair hits
-- the surface, just inside it; on a car or a networked object it hangs on that entity. -> point or nil, and true when
-- it is a moving car.
local function aim()
    local from = GetGameplayCamCoord()
    local to = from + CameraDirection() * Settings.aimDistance
    local coords, normal, entity = probe(from.x, from.y, from.z, to.x, to.y, to.z)
    if not coords then return nil end

    local kind = entity ~= 0 and GetEntityType(entity) or 0
    if kind == 1 then return nil end -- a person
    if kind == 2 and GetEntitySpeed(entity) > MOVING then return nil, true end -- a moving car
    if kind ~= 2 and kind ~= 3 and normal.z > 0.7 then return nil end -- the ground or a floor

    local pos = coords - normal * INSIDE
    local point = { x = pos.x, y = pos.y, z = pos.z }
    if entity ~= 0 and attachable(entity) then
        local offset = GetOffsetFromEntityGivenWorldCoords(entity, pos.x, pos.y, pos.z)
        point.net, point.ox, point.oy, point.oz = NetworkGetNetworkIdFromEntity(entity), offset.x, offset.y, offset.z
    end
    return point
end

local function showHint(target, length, moving)
    local tooLong = length ~= nil and length > Settings.maxLength
    local short = rollLeft ~= nil and length ~= nil and not tooLong and length > rollLeft
    local key = ('%s|%s|%s|%s|%s|%s|%s|%s'):format(anchor ~= nil, target ~= nil, length and ('%.1f'):format(length) or '-',
        #chain, style, worn, moving == true, rollLeft or '-')
    if key == lastHint then return end
    lastHint = key
    SendUi('hint', {
        anchored = anchor ~= nil,
        aiming = target ~= nil,
        length = length,
        max = Settings.maxLength,
        tooLong = tooLong,
        roll = rollLeft,
        short = short,
        undo = anchor ~= nil or #chain > 0,
        style = StyleLabel(currentStyle()),
        worn = worn,
        moving = moving == true,
    })
end

local function undo()
    local last = table.remove(chain)
    if last then
        anchor = last.a
        TriggerServerEvent('dqrkuss_tape_lite:server:undo', last.id)
    else
        anchor = nil
    end
end

local function pickStyle()
    OpenPicker(currentStyle(), function(name)
        style = name
        SetResourceKvp(STYLE_KVP, name)
    end)
end

local function toggleWorn()
    worn = not worn
    SetResourceKvpInt(WORN_KVP, worn and 1 or 0)
end

local function tie(target, length)
    if not anchor then
        anchor = target
    elseif length > Settings.maxLength then
        Toast(Text('fb_long', { max = Settings.maxLength }), 'error')
    elseif length >= 0.5 then
        TriggerServerEvent('dqrkuss_tape_lite:server:place', anchor, target, currentStyle(), worn)
        anchor = target
    end
end

local function step()
    local target, moving = aim()
    local from = anchor and WorldPoint(anchor)
    local to = target and vector3(target.x, target.y, target.z)
    local length = from and to and #(to - from)

    if from and to then DrawTape(from, to, currentStyle(), length > Settings.maxLength and 90 or 170, worn) end
    if to then
        local red = length and length > Settings.maxLength
        DrawMarker(28, to.x, to.y, to.z, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.06, 0.06, 0.06,
            255, red and 70 or 255, red and 70 or 255, 220, false, false, 2, false, nil, nil, false)
    end
    showHint(target, length, moving)

    if IsDisabledControlJustPressed(0, PLACE) and target then
        tie(target, length)
    elseif IsDisabledControlJustPressed(0, UNDO) then
        undo()
    elseif IsDisabledControlJustPressed(0, PICK) then
        pickStyle()
    elseif IsDisabledControlJustPressed(0, WORN) then
        toggleWorn()
    elseif IsDisabledControlJustPressed(0, STOP) or IsDisabledControlJustPressed(0, ESC) then
        placing = false
    end
end

local function setPlacingState(on)
    if LocalPlayer and LocalPlayer.state then LocalPlayer.state:set('dqPlacing', on, false) end
end

local function loop()
    setPlacingState(true)
    while placing and not Lite.off do
        for _, control in ipairs(BLOCKED) do DisableControlAction(0, control, true) end
        if IsEntityDead(PlayerPedId()) then placing = false end
        if placing and not PickerOpen() then step() end
        Wait(0)
    end

    placing = false
    setPlacingState(false)
    anchor, chain, lastHint = nil, {}, nil
    SendUi('hint', nil)
    -- placing stopped with the picker open (the player died): close it, or it keeps the mouse and keyboard
    if PickerOpen() then ClosePicker() end
    -- The Esc that stopped placing must not open the pause menu.
    local untilAt = GetGameTimer() + 400
    while not placing and GetGameTimer() < untilAt do
        DisableControlAction(0, 199, true)
        DisableControlAction(0, ESC, true)
        Wait(0)
    end
end

-- The metres left after a piece took tape (nil: placing takes none).
RegisterNetEvent('dqrkuss_tape_lite:client:roll', function(roll)
    rollLeft = tonumber(roll)
end)

function OnPlaced(line)
    if not placing then return end
    chain[#chain + 1] = { id = line.id, a = line.a }
end

RegisterNetEvent('dqrkuss_tape_lite:client:begin', function(rights, roll)
    if Lite.off then return end
    Rights = rights
    rollLeft = tonumber(roll)
    if placing then return end
    placing = true
    chain = {}
    CreateThread(loop)
end)

-- Start or stop placing: the command (and its key) and the tape roll used from the inventory (ox_inventory calls the
-- client event from the item entry, QBCore and ESX through the server). Both stay silent once Lite went off.
local function toggle(event)
    if Lite.off then return end
    if placing then
        placing = false
        return
    end
    TriggerServerEvent(event)
end

RegisterNetEvent('dqrkuss_tape_lite:client:useRoll', function()
    toggle('dqrkuss_tape_lite:server:beginRoll')
end)
-- The full version's item entry fires this event: one ox_inventory entry works for either script (Lite only listens
-- while the full version is not running, see the top of this file).
AddEventHandler('dqrkuss_tape:client:useRoll', function()
    toggle('dqrkuss_tape_lite:server:beginRoll')
end)

AddEventHandler('onResourceStop', function(name)
    if name == GetCurrentResourceName() and placing then
        setPlacingState(false)
    end
end)

-- The command and its key, made once the server answered (client/main.lua): while the full version runs Lite adds
-- neither.
function RegisterPlacing()
    if registered then return end
    registered = true
    RegisterCommand(COMMAND, function() toggle('dqrkuss_tape_lite:server:begin') end, false)
    RegisterKeyMapping(COMMAND, Text('key_tape'), 'keyboard', type(KEY) == 'string' and KEY or '')
end
