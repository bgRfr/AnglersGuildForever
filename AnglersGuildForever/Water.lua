-- Angler's Guild - orange circles "wide spot, open water" (1.3): the catches made outside the pools,
-- grouped by sector. A catch joins the nearest orange circle closer than 250 yards (its centre follows the
-- average of its catches), or starts a new one; two circles that come closer than 250 yards merge.
-- They have the same sheet as a pool (loot, %, skill, lure). Shown on the world map only.
local ADDON, ns = ...
local L = ns.L
local Geo = ns.Geo

local W = {}
ns.Water = W

W.RADIUS = 250

function W.All()
    ns.db.water = ns.db.water or {}
    return ns.db.water
end

function W.Get(id) return id and W.All()[id] end

local function Dist(a, m, x, y)
    if a.m ~= m then return nil end
    local d = Geo.Distance(m, a.x, a.y, x, y)
    if d then return d end
    -- no world data for this map: about 2 % of the map
    local dx, dy = a.x - x, a.y - y
    return math.sqrt(dx * dx + dy * dy) < 0.02 and 0 or nil
end

local function Nearest(m, x, y, except)
    local best, bestD
    for _, w in pairs(W.All()) do
        if w ~= except then
            local d = Dist(w, m, x, y)
            if d and d <= W.RADIUS and (not bestD or d < bestD) then best, bestD = w, d end
        end
    end
    return best
end

-- everything of `drop` goes to `keep`
function W.Merge(keep, drop)
    if keep == drop then return end
    local n1, n2 = keep.n or 0, drop.n or 0
    if n1 + n2 > 0 then
        keep.x = (keep.x * n1 + drop.x * n2) / (n1 + n2)
        keep.y = (keep.y * n1 + drop.y * n2) / (n1 + n2)
    end
    keep.n = n1 + n2
    for _, c in ipairs(ns.db.catches or {}) do
        if c.ws == drop.id then c.ws = keep.id end
    end
    for _, spots in pairs(ns.db.shared or {}) do
        local from = spots[drop.id]
        if from then
            local to = spots[keep.id]
            if to then
                for _, e in ipairs(from) do table.insert(to, e) end
            else
                spots[keep.id] = from
            end
            spots[drop.id] = nil
        end
    end
    for k, id in pairs(ns.db.aliases or {}) do
        if id == drop.id then ns.db.aliases[k] = keep.id end
    end
    W.All()[drop.id] = nil
end

-- after a circle moved: merge it with any other one now too close
local function MergeAround(w)
    local other = Nearest(w.m, w.x, w.y, w)
    while other do
        local keep, drop = w, other
        if (other.n or 0) > (w.n or 0) then keep, drop = other, w end
        W.Merge(keep, drop)
        w = keep
        other = Nearest(w.m, w.x, w.y, w)
    end
    return w
end

local counter = 0
local function NewId(m)
    counter = counter + 1
    local id
    repeat
        id = ("w%d_%d_%d"):format(m, time(), counter)
        counter = counter + 1
    until not W.All()[id]
    return id
end

-- A catch in open water (no pool) gets its orange circle
function W.Assign(c)
    if c.sp or c.ws or c.src or not (c.m and c.x and c.y) then return nil end
    local w = Nearest(c.m, c.x, c.y)
    if w then
        local n = w.n or 0
        w.x = (w.x * n + c.x) / (n + 1)
        w.y = (w.y * n + c.y) / (n + 1)
        w.n = n + 1
    else
        w = { id = NewId(c.m), m = c.m, x = c.x, y = c.y, n = 1, water = true }
        W.All()[w.id] = w
    end
    c.ws = w.id
    w = MergeAround(w)
    c.ws = w.id
    return w
end

-- the catches made before 1.3 (they have a position): grouped at once
function W.AssignAll()
    local n = 0
    for _, c in ipairs(ns.db.catches or {}) do
        if W.Assign(c) then n = n + 1 end
    end
    if n > 0 then ns.Debug("open water: %d catches grouped", n) end
    return n
end

-- one orange circle per sector: only the ones with catches (mine, or shared loot)
function W.Visible(w)
    if (w.n or 0) > 0 then return true end
    for _, spots in pairs(ns.db.shared or {}) do
        if spots[w.id] then return true end
    end
    return false
end

-- receiving an orange circle from another player: joined to mine if close, else a new one
function W.Receive(rec, key)
    ns.db.aliases = ns.db.aliases or {}
    local aliasKey = key .. ":" .. rec.id
    local w = W.Get(ns.db.aliases[aliasKey]) or Nearest(rec.m, rec.x, rec.y)
    if not w then
        w = { id = NewId(rec.m), m = rec.m, x = rec.x, y = rec.y, n = 0, water = true, src = "sync" }
        W.All()[w.id] = w
    end
    ns.db.aliases[aliasKey] = w.id
    return w
end

-- "W|id,mapID,x,y"
function W.Encode(w)
    return ("%s,%d,%.4f,%.4f"):format(w.id, w.m, w.x, w.y)
end

function W.Decode(text)
    local id, m, x, y = text:match("^([^,]+),(%d+),([%d%.]+),([%d%.]+)$")
    if not id then return nil end
    return { id = id, m = tonumber(m), x = tonumber(x), y = tonumber(y) }
end

-- my orange circles worth sharing (with my own catches)
function W.Mine()
    local list = {}
    for _, w in pairs(W.All()) do
        if (w.n or 0) > 0 then table.insert(list, w) end
    end
    return list
end

---------------------------------------------------------------------------
-- Where to draw an orange circle (1.3): out in the open water, clear of the pools
--  * the water side is given by the bobbers (player -> bobber), or for older catches by the pools nearby
--    (they are in the water);
--  * catches all around (a lake): in the middle of the water points;
--  * catches along a shore: beyond the water points, pushed out until no pool circle is touched.
---------------------------------------------------------------------------
local OFFSET, CLEAR, STEP, MAX_PUSH = 30, 55, 8, 140
local scale = {}
local function Scale(m) -- yards per map unit, x and y
    if not scale[m] then
        local sx, sy = Geo.Distance(m, 0, 0, 1, 0), Geo.Distance(m, 0, 0, 0, 1)
        scale[m] = { sx or 1000, sy or 1000 }
    end
    return scale[m][1], scale[m][2]
end

local function NearestPool(m, x, y, within, sx, sy)
    local best, bestD
    for _, s in pairs(ns.db.spots) do
        if s.m == m and s.mine ~= "deleted" then
            local dx, dy = (s.x - x) * sx, (s.y - y) * sy
            local d = math.sqrt(dx * dx + dy * dy)
            if d <= within and (not bestD or d < bestD) then best, bestD = s, d end
        end
    end
    return best, bestD
end

-- the water point of a catch (its bobber, or the nearest pool), worked out once per catch
local target = setmetatable({}, { __mode = "k" })
local function WaterPoint(c, m, sx, sy)
    if c.bx and c.by then return c.bx, c.by end
    local t = target[c]
    if t == nil then
        local pool = c.x and NearestPool(m, c.x, c.y, 60, sx, sy)
        t = pool and { pool.x, pool.y } or false
        target[c] = t
    end
    if t then return t[1], t[2] end
end

function W.DisplayPos(w, catches)
    local m = w.m
    local sx, sy = Scale(m)
    local dirX, dirY, n, wx, wy = 0, 0, 0, 0, 0
    for _, c in ipairs(catches or {}) do
        local tx, ty = WaterPoint(c, m, sx, sy)
        if tx and c.x then
            local dx, dy = (tx - c.x) * sx, (ty - c.y) * sy
            local len = math.sqrt(dx * dx + dy * dy)
            if len > 1 then
                dirX, dirY, n = dirX + dx / len, dirY + dy / len, n + 1
                wx, wy = wx + tx, wy + ty
            end
        end
    end
    if n == 0 then return w.x, w.y end
    wx, wy = wx / n, wy / n
    local rx, ry = dirX / n, dirY / n
    local r = math.sqrt(rx * rx + ry * ry)
    if r < 0.45 then return wx, wy end -- fished from all sides: the middle of the water
    local ux, uy = rx / r, ry / r
    local push = OFFSET
    local px, py = wx + ux * push / sx, wy + uy * push / sy
    while push < MAX_PUSH do
        local _, d = NearestPool(m, px, py, CLEAR, sx, sy)
        if not d then break end
        push = push + STEP
        px, py = wx + ux * push / sx, wy + uy * push / sy
    end
    return px, py
end

-- display positions of the orange circles of a map: { [id] = { x, y } }
local posCache, posKey
function W.DisplayPositions(mapID)
    -- computed again only when the catches, the circles or the pools change (the map redraws often)
    local cs = ns.db.catches or {}
    local nW, nS = 0, 0
    for _ in pairs(W.All()) do nW = nW + 1 end
    for _ in pairs(ns.db.spots) do nS = nS + 1 end
    local key = #cs .. ":" .. (cs[#cs] and cs[#cs].t or 0) .. ":" .. nW .. ":" .. nS .. ":" .. tostring(mapID)
    if posCache and key == posKey then return posCache end
    local byW = {}
    for _, c in ipairs(ns.db.catches or {}) do
        if c.ws then
            byW[c.ws] = byW[c.ws] or {}
            table.insert(byW[c.ws], c)
        end
    end
    local out = {}
    for id, w in pairs(W.All()) do
        if not mapID or w.m == mapID then
            local x, y = W.DisplayPos(w, byW[id])
            out[id] = { x, y }
        end
    end
    posCache, posKey = out, key
    return out
end

ns.On("LOGIN", function() W.AssignAll() end)
