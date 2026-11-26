if Lite.off then return end -- the full version runs (shared/lite.lua)

-- Taking tape down: aim at a tape within reach and hold E, or, with a target script (Config.Remove.mode,
-- client/target.lua), choose "Take down tape" in it; then no prompt shows and no control is blocked.
-- Runs only while a tape is within reach. While the prompt shows, the game's own E actions (pick up, context, horn)
-- are blocked, so holding E only takes the tape down.
local HOLD = 38
local E_CONTROLS = { 38, 51, 86 }
local AIM_SLACK = 0.3
local UNDER_SLACK = 0.6
local AIM_STEP = 3
local RIGHTS_EVERY = 15000

local reach = {}
local watching = false
local holdStart
local waitRelease = false
local shown
local nextRights = 0

-- The player may take this piece down: their own, or any with a job or admin right (the server checks again).
function CanTakeDown(line)
    return IsMine(line) or Rights.removeAny
end

-- `coords` (where a target script's aim ray landed) lies on the ground or a pole right under the tape a-b.
local function under(coords, a, b)
    local distance = Geometry.toSegment({ x = coords.x, y = coords.y, z = 0 }, { x = a.x, y = a.y, z = 0 }, { x = b.x, y = b.y, z = 0 })
    return distance <= UNDER_SLACK and coords.z <= math.max(a.z, b.z) + 0.3 and coords.z >= math.min(a.z, b.z) - 3
end

-- The piece within reach the player aims at (where it hangs, sag included) and may take down, or nil. With `coords`,
-- aiming at the ground or pole right under a piece counts too.
function AimedTape(coords)
    local from = GetGameplayCamCoord()
    local to = from + CameraDirection() * (Settings.removeReach + 4)
    local best, bestScore
    for _, line in ipairs(reach) do
        if Lines[line.id] and CanTakeDown(line) then
            local a, b = WorldPoint(line.a), WorldPoint(line.b)
            local score = Geometry.toTape(from, to, a, b, Geometry.sag(Geometry.distance(a, b), Settings.sag), AIM_STEP)
            if score >= AIM_SLACK then score = coords and under(coords, a, b) and AIM_SLACK or nil end
            if score and (not best or score < bestScore) then best, bestScore = line, score end
        end
    end
    return best
end

local function prompt(progress)
    local step = progress and math.floor(math.min(1, progress) * 20) / 20
    if step == shown then return end
    shown = step
    SendUi('prompt', step and { progress = step } or nil)
end

local function hold(line)
    for _, control in ipairs(E_CONTROLS) do DisableControlAction(0, control, true) end
    if not IsDisabledControlPressed(0, HOLD) then
        holdStart, waitRelease = nil, false
        return prompt(0)
    end
    if waitRelease then return end

    holdStart = holdStart or GetGameTimer()
    local progress = (GetGameTimer() - holdStart) / Settings.holdMs
    prompt(progress)
    if progress >= 1 then
        TriggerServerEvent('dqrkuss_tape_lite:server:remove', line.id)
        holdStart, waitRelease = nil, true
    end
end

local function watch()
    while #reach > 0 and UsesPrompt() and not Lite.off do
        local line = not IsPlacing() and not PickerOpen() and AimedTape()
        if line then
            hold(line)
        else
            holdStart, waitRelease = nil, false
            prompt(nil)
        end
        Wait(0)
    end
    prompt(nil)
    watching = false
end

function NearbyChanged(list)
    reach = list
    TargetSync(list)
    if #reach == 0 or watching then return end

    local now = GetGameTimer()
    if now >= nextRights then
        nextRights = now + RIGHTS_EVERY
        TriggerServerEvent('dqrkuss_tape_lite:server:rights')
    end
    if not UsesPrompt() then return end
    watching = true
    CreateThread(watch)
end
