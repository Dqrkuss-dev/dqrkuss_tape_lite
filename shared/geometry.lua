-- Plain vector maths on anything with x, y, z (game vectors or tables).
Geometry = {}

local sqrt, min, max, ceil, rad, sin, cos = math.sqrt, math.min, math.max, math.ceil, math.rad, math.sin, math.cos

function Geometry.distance(a, b)
    local dx, dy, dz = b.x - a.x, b.y - a.y, b.z - a.z
    return sqrt(dx * dx + dy * dy + dz * dz)
end

-- Distance from p to the segment a-b, and where the closest point lies on it (0 at a, 1 at b).
function Geometry.toSegment(p, a, b)
    local abx, aby, abz = b.x - a.x, b.y - a.y, b.z - a.z
    local length2 = abx * abx + aby * aby + abz * abz
    local t = 0
    if length2 > 0 then
        t = max(0, min(1, ((p.x - a.x) * abx + (p.y - a.y) * aby + (p.z - a.z) * abz) / length2))
    end
    local dx, dy, dz = a.x + abx * t - p.x, a.y + aby * t - p.y, a.z + abz * t - p.z
    return sqrt(dx * dx + dy * dy + dz * dz), t
end

-- Closest distance between the segments p1-q1 and p2-q2, and the spot on each (0 to 1).
function Geometry.betweenSegments(p1, q1, p2, q2)
    local d1x, d1y, d1z = q1.x - p1.x, q1.y - p1.y, q1.z - p1.z
    local d2x, d2y, d2z = q2.x - p2.x, q2.y - p2.y, q2.z - p2.z
    local rx, ry, rz = p1.x - p2.x, p1.y - p2.y, p1.z - p2.z
    local a = d1x * d1x + d1y * d1y + d1z * d1z
    local e = d2x * d2x + d2y * d2y + d2z * d2z
    local f = d2x * rx + d2y * ry + d2z * rz
    local s, t = 0, 0

    if a <= 1e-9 then
        t = e > 1e-9 and max(0, min(1, f / e)) or 0
    else
        local c = d1x * rx + d1y * ry + d1z * rz
        if e <= 1e-9 then
            s = max(0, min(1, -c / a))
        else
            local b = d1x * d2x + d1y * d2y + d1z * d2z
            local denom = a * e - b * b
            s = denom > 1e-9 and max(0, min(1, (b * f - c * e) / denom)) or 0
            t = (b * s + f) / e
            if t < 0 then
                s, t = max(0, min(1, -c / a)), 0
            elseif t > 1 then
                s, t = max(0, min(1, (b - c) / a)), 1
            end
        end
    end

    local dx = (p1.x + d1x * s) - (p2.x + d2x * t)
    local dy = (p1.y + d1y * s) - (p2.y + d2y * t)
    local dz = (p1.z + d1z * s) - (p2.z + d2z * t)
    return sqrt(dx * dx + dy * dy + dz * dz), s, t
end

-- How far the middle of a tape of `length` metres hangs down.
function Geometry.sag(length, perMetre)
    return min(0.3, length * perMetre)
end

-- The point at t (0 at a, 1 at b) on a tape from a to b whose middle hangs `sag` metres down.
function Geometry.along(a, b, t, sag)
    return { x = a.x + (b.x - a.x) * t, y = a.y + (b.y - a.y) * t, z = a.z + (b.z - a.z) * t - sag * 4 * t * (1 - t) }
end

-- Closest distance between the segment p-q and the hanging tape a-b (sag included), checked in straight pieces of
-- at most `step` metres.
function Geometry.toTape(p, q, a, b, sag, step)
    local pieces = max(1, ceil(Geometry.distance(a, b) / step))
    local best, prev = math.huge, Geometry.along(a, b, 0, sag)
    for i = 1, pieces do
        local point = Geometry.along(a, b, i / pieces, sag)
        best = min(best, (Geometry.betweenSegments(p, q, prev, point)))
        prev = point
    end
    return best
end

-- Points along a hanging tape from a to b: one where each repeat of the texture starts (every `tile` metres) and one
-- at b. Fills `out` (its tables are reused from frame to frame) and returns the number of points. Each point has
-- x, y, z and d, the metres from a.
function Geometry.strip(a, b, tile, sag, out)
    local length = Geometry.distance(a, b)
    local pieces = max(1, ceil(length / tile))
    for i = 0, pieces do
        local d = min(i * tile, length)
        local t = length > 0 and d / length or 0
        local p = out[i + 1] or {}
        out[i + 1] = p
        p.x = a.x + (b.x - a.x) * t
        p.y = a.y + (b.y - a.y) * t
        p.z = a.z + (b.z - a.z) * t - sag * 4 * t * (1 - t)
        p.d = d
    end
    return pieces + 1
end

-- True when `eye` is on the right of the tape, looking along it from a to b.
function Geometry.fromRight(a, b, eye)
    return (eye.x - a.x) * (b.y - a.y) - (eye.y - a.y) * (b.x - a.x) > 0
end

-- World position of an offset on an entity standing at `origin`, turned by `heading` degrees.
function Geometry.offset(origin, heading, ox, oy, oz)
    local h = rad(heading)
    local c, s = cos(h), sin(h)
    return { x = origin.x + ox * c - oy * s, y = origin.y + ox * s + oy * c, z = origin.z + oz }
end
