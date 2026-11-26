if Lite.off then return end -- the full version runs (shared/lite.lua)

-- Draws the tape near the player. A check once a second (4 times a second with tape within reach) picks the lines
-- within the draw distance, at most Config.Draw.max of them (the nearest); the frame loop only runs while there are
-- any, and draws a line only when it is on screen.
-- A new name on every start: a runtime txd name used again after a restart holds no textures.
local RES = GetCurrentResourceName()
local TXD = ('dqrkuss_tape_lite_%d'):format(GetGameTimer() % 100000000)
local TILE = Settings.width * 16 -- the textures are 16 times as long as they are wide
local FAR_MS = 1000
local CLOSE_MS = 250

local textures = {} -- [style name] = { clean = texture, worn = texture }
local near = {}
local points = {}
local shade = 255
local drawing = false
local checking = false

-- Each style's picture and its worn look (textures/<texture>_worn.png; without it the clean one is used).
local function loadTextures()
    local txd = CreateRuntimeTxd(TXD)
    for _, style in ipairs(Tape.styles()) do
        CreateRuntimeTextureFromImage(txd, style.texture, ('textures/%s.png'):format(style.texture))
        local worn = style.texture .. '_worn'
        local path = ('textures/%s.png'):format(worn)
        if LoadResourceFile(RES, path) then
            CreateRuntimeTextureFromImage(txd, worn, path)
        else
            worn = style.texture
        end
        textures[style.name] = { clean = style.texture, worn = worn }
    end
end

local function textureOf(style, worn)
    local set = textures[style]
    return set and (worn and set.worn or set.clean)
end

-- Tape is not lit by the game, so it is drawn darker at night.
local function daylight()
    local hour = GetClockHours()
    if hour >= 7 and hour < 20 then return 255 end
    if hour == 6 or hour == 20 then return 200 end
    return 150
end

function WorldPoint(p)
    if p.net and NetworkDoesNetworkIdExist(p.net) then
        local entity = NetworkGetEntityFromNetworkId(p.net)
        if DoesEntityExist(entity) then return GetOffsetFromEntityInWorldCoords(entity, p.ox, p.oy, p.oz) end
    end
    return vector3(p.x, p.y, p.z)
end

-- One repeat of the texture from p (bottom b, top t) to q, u1 -> u2 along it. Both windings are drawn so it shows
-- from either side. Plain numbers, so the frame loop makes no tables.
local function quad(pbx, pby, pbz, ptx, pty, ptz, qbx, qby, qbz, qtx, qty, qtz, u1, u2, texture, alpha)
    local c = shade
    DrawSpritePoly(pbx, pby, pbz, qbx, qby, qbz, qtx, qty, qtz, c, c, c, alpha, TXD, texture, u1, 1.0, 1.0, u2, 1.0, 1.0, u2, 0.0, 1.0)
    DrawSpritePoly(pbx, pby, pbz, qtx, qty, qtz, ptx, pty, ptz, c, c, c, alpha, TXD, texture, u1, 1.0, 1.0, u2, 0.0, 1.0, u1, 0.0, 1.0)
    DrawSpritePoly(qtx, qty, qtz, qbx, qby, qbz, pbx, pby, pbz, c, c, c, alpha, TXD, texture, u2, 0.0, 1.0, u2, 1.0, 1.0, u1, 1.0, 1.0)
    DrawSpritePoly(ptx, pty, ptz, qtx, qty, qtz, pbx, pby, pbz, c, c, c, alpha, TXD, texture, u1, 0.0, 1.0, u2, 0.0, 1.0, u1, 1.0, 1.0)
end

-- A hanging strip from a to b, one quad per repeat of the texture, the texture mirrored on the far side so the text
-- always reads left to right.
function DrawTape(a, b, style, alpha, worn)
    local texture = textureOf(style, worn)
    if not texture then return end

    local count = Geometry.strip(a, b, TILE, Geometry.sag(Geometry.distance(a, b), Settings.sag), points)
    local mirror = not Geometry.fromRight(a, b, GetFinalRenderedCamCoord())
    local half = Settings.width / 2

    for i = 1, count - 1 do
        local p, q = points[i], points[i + 1]
        local u1, u2 = 0.0, (q.d - p.d) / TILE
        if mirror then u1, u2 = 1.0 - u1, 1.0 - u2 end
        quad(p.x, p.y, p.z - half, p.x, p.y, p.z + half, q.x, q.y, q.z - half, q.x, q.y, q.z + half, u1, u2, texture, alpha)
    end
end

local function drawNear()
    local stretched = Settings.maxLength * Settings.snapFactor
    for _, line in ipairs(near) do
        local a, b = WorldPoint(line.a), WorldPoint(line.b)
        local length = Geometry.distance(a, b)
        local mid = (a + b) / 2
        if length <= stretched and IsSphereVisible(mid.x, mid.y, mid.z, length / 2 + 0.5) then
            DrawTape(a, b, line.style, 255, line.worn)
        end
    end
end

local function startFrames()
    if drawing then return end
    drawing = true
    CreateThread(function()
        while #near > 0 and not Lite.off do
            drawNear()
            Wait(0)
        end
        drawing = false
    end)
end

-- -> true when a line is within reach (the caller looks again sooner).
local function refresh()
    local origin = GetEntityCoords(PlayerPedId())
    local inSight, inReach, away = {}, {}, {}
    for _, line in pairs(Lines) do
        local distance = Geometry.toSegment(origin, WorldPoint(line.a), WorldPoint(line.b))
        if distance <= Settings.drawDistance then
            inSight[#inSight + 1] = line
            away[line] = distance
        end
        if distance <= Settings.removeReach + 1 then inReach[#inReach + 1] = line end
    end
    if #inSight > Settings.drawMax then
        table.sort(inSight, function(x, y) return away[x] < away[y] end)
        for i = #inSight, Settings.drawMax + 1, -1 do inSight[i] = nil end
    end

    near = inSight
    shade = daylight()
    if #near > 0 then startFrames() end
    NearbyChanged(inReach)
    return #inReach > 0
end

function LinesChanged()
    refresh()
end

-- The check loop, started once the server answered (client/main.lua); it ends when the full version starts.
function StartDrawing()
    if checking then return end
    checking = true
    CreateThread(function()
        while not Lite.off do
            Wait(refresh() and CLOSE_MS or FAR_MS)
        end
        checking = false
    end)
end

loadTextures()
