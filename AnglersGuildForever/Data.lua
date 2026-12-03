-- Angler's Guild - spot database and geometry helpers
local ADDON, ns = ...
local L = ns.L

local Data = {}
ns.Data = Data
local Geo = {}
ns.Geo = Geo

---------------------------------------------------------------------------
-- Geometry
-- A spot is stored on a uiMapID with normalised coordinates (0..1).
-- World positions (yards) are derived with C_Map.GetWorldPosFromMapPos.
---------------------------------------------------------------------------
local basisCache = {}

-- Returns instanceID, origin(x,y), vector of map X axis, vector of map Y axis
-- (all in world yards), or nil when the map has no world position.
local function GetBasis(mapID)
    local b = basisCache[mapID]
    if b ~= nil then return b or nil end
    if not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then
        basisCache[mapID] = false
        return nil
    end
    local inst, p0 = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(0, 0))
    local _, p1 = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(1, 0))
    local _, p2 = C_Map.GetWorldPosFromMapPos(mapID, CreateVector2D(0, 1))
    if not (inst and p0 and p1 and p2) then
        basisCache[mapID] = false
        return nil
    end
    local ox, oy = p0:GetXY()
    local ax, ay = p1:GetXY()
    local bx, by = p2:GetXY()
    b = {
        inst = inst, ox = ox, oy = oy,
        ux = ax - ox, uy = ay - oy, -- map X axis (towards east)
        vx = bx - ox, vy = by - oy, -- map Y axis (towards south)
    }
    b.ulen = math.sqrt(b.ux * b.ux + b.uy * b.uy)
    b.vlen = math.sqrt(b.vx * b.vx + b.vy * b.vy)
    if b.ulen == 0 or b.vlen == 0 then
        basisCache[mapID] = false
        return nil
    end
    basisCache[mapID] = b
    return b
end
Geo.GetBasis = GetBasis

-- World position (instanceID, wx, wy) of a map point.
function Geo.WorldPos(mapID, x, y)
    local b = GetBasis(mapID)
    if not b then return nil end
    return b.inst, b.ox + x * b.ux + y * b.vx, b.oy + x * b.uy + y * b.vy
end

-- Inverse: normalised map coordinates of a world position (ignores the instance)
function Geo.FromWorld(mapID, wx, wy)
    local b = GetBasis(mapID)
    if not b then return nil end
    local dx, dy = wx - b.ox, wy - b.oy
    local det = b.ux * b.vy - b.vx * b.uy
    if det == 0 then return nil end
    return (dx * b.vy - dy * b.vx) / det, (b.ux * dy - b.uy * dx) / det
end

-- Converts a world displacement into (east, south) yards using a map's axes.
function Geo.ToEastSouth(mapID, dwx, dwy)
    local b = GetBasis(mapID)
    if not b then return nil end
    local east = (dwx * b.ux + dwy * b.uy) / b.ulen
    local south = (dwx * b.vx + dwy * b.vy) / b.vlen
    return east, south
end

-- Distance in yards between two points of the same map.
function Geo.Distance(mapID, x1, y1, x2, y2)
    local i1, a1, b1 = Geo.WorldPos(mapID, x1, y1)
    local i2, a2, b2 = Geo.WorldPos(mapID, x2, y2)
    if not (i1 and i2) or i1 ~= i2 then return nil end
    return math.sqrt((a1 - a2) ^ 2 + (b1 - b2) ^ 2)
end

-- Moves a map point by (east, north) yards. Returns the new x, y.
function Geo.Offset(mapID, x, y, east, north)
    local b = GetBasis(mapID)
    if not b then return x, y end
    return x + east / b.ulen, y - north / b.vlen
end

-- Player position: mapID, x, y (nil inside instances / unknown places)
function Geo.PlayerPos()
    local mapID = C_Map.GetBestMapForUnit("player")
    if not mapID then return nil end
    local pos = C_Map.GetPlayerMapPosition(mapID, "player")
    if not pos then return nil end
    local x, y = pos:GetXY()
    if not x or (x == 0 and y == 0) then return nil end
    return mapID, x, y
end

---------------------------------------------------------------------------
-- Spot model
--   id        unique string (safe for future sharing between players)
--   m, x, y   uiMapID + normalised coordinates
--   fam       family of the last type seen: "fish" | "debris" | "other"
--   tname     exact pool name of the last type seen (game text), optional
--   seen      time() of the last sighting
--   created   time() of creation,  creator = player name
--   types     { [fam] = number of sightings }
--   val       { [playerName] = { t = time(), how = "manual"|"fished" } }
--   mine      my own state: nil | "manual" | "fished" | "deleted"
--   src       "me" (later: id of an import / community source)
---------------------------------------------------------------------------
local MERGE_YARDS = 6 -- a new spot closer than this to an existing one is the same spot

local function NewId()
    return ("%x%04x"):format(time(), math.random(0, 0xffff))
end

function Data.Get(id)
    return ns.db.spots[id]
end

function Data.All()
    return pairs(ns.db.spots)
end

---------------------------------------------------------------------------
-- Community reliability (prepared for v0.6: votes come with the sharing)
-- Returns score (0..1) and number of votes, or nil when there are no votes.
---------------------------------------------------------------------------
function Data.Reliability(spot)
    if not spot.votes then return nil end
    local yes, no = spot.votes.yes or 0, spot.votes.no or 0
    local n = yes + no
    if n == 0 then return nil end
    return yes / n, n
end

-- A spot is true by default; it is "doubtful" only under the threshold WITH enough votes.
function Data.IsDoubtful(spot)
    local score, n = Data.Reliability(spot)
    if not score then return false end
    local r = ns.db.settings.reliability
    return n >= r.minVotes and score < r.threshold
end

-- Number of OTHER players (sharing / imports) who said they fished this spot.
function Data.FishedBy(spot)
    local n = 0
    for _, v in pairs(spot.votesBy or {}) do
        if v == 2 then n = n + 1 end
    end
    return n
end

-- Status from the point of view of the current player.
function Data.Status(spot)
    if spot.water then return "water" end
    if spot.mine == "deleted" then return "deleted" end
    if spot.mine == "fished" then return "fished" end
    if spot.mine == "manual" then return "manual" end
    -- fished by another player: his addon saw the bobber land in the pool, no vote needed
    if Data.FishedBy(spot) > 0 then return "others" end
    if Data.IsDoubtful(spot) then return "low" end
    return "unverified"
end

---------------------------------------------------------------------------
-- Sources: "me" (my own spots) or an imported source (v0.6 import)
--   db.sources[id] = { id, name, author, date, count, enabled }
-- A spot I validated myself is always visible, even if its source is unticked.
---------------------------------------------------------------------------
function Data.SourceEnabled(src)
    if src == nil or src == "me" then return true end
    local s = ns.db.sources[src]
    return s and s.enabled ~= false
end

function Data.IsVisible(spot)
    if spot.mine == "manual" or spot.mine == "fished" then return true end
    return Data.SourceEnabled(spot.src)
end

function Data.Sources()
    local list = {}
    for _, s in pairs(ns.db.sources) do table.insert(list, s) end
    table.sort(list, function(a, b) return (a.date or 0) > (b.date or 0) end)
    return list
end

function Data.SetSourceEnabled(id, on)
    local s = ns.db.sources[id]
    if s then s.enabled = on and true or false; ns.Refresh() end
end

function Data.RenameSource(id, name)
    local s = ns.db.sources[id]
    name = name and name:gsub("^%s+", ""):gsub("%s+$", "") or ""
    if not s or name == "" then return false end
    s.name = name:sub(1, 40)
    ns.Fire("SOURCE_RENAMED", id)
    return true
end

-- 1.0: two circles of the same spawn point become one: everything of `drop` goes to `keep`
-- (observations, validations, votes, my catches, the loot shared by others, possible types, names).
function Data.MergeInto(keep, drop)
    if keep == drop then return end
    for fam, n in pairs(drop.types or {}) do
        keep.types = keep.types or {}
        keep.types[fam] = (keep.types[fam] or 0) + n
    end
    for name, v in pairs(drop.val or {}) do
        keep.val = keep.val or {}
        keep.val[name] = keep.val[name] or v
    end
    for key, v in pairs(drop.votesBy or {}) do
        keep.votesBy = keep.votesBy or {}
        local cur = keep.votesBy[key]
        if cur == nil or v > cur then keep.votesBy[key] = v end -- "fished" wins over "seen"
    end
    if drop.possible then
        keep.possible = keep.possible or {}
        for k in pairs(drop.possible) do keep.possible[k] = true end
    end
    local names = {}
    for _, n in ipairs(keep.pnames or {}) do names[n] = true end
    for _, n in ipairs(drop.pnames or {}) do names[n] = true end
    if drop.tname and drop.tname ~= keep.tname then names[drop.tname] = true end
    if next(names) then
        keep.pnames = {}
        for n in pairs(names) do table.insert(keep.pnames, n) end
        table.sort(keep.pnames)
    end
    keep.tname = keep.tname or drop.tname
    keep.seen = math.max(keep.seen or 0, drop.seen or 0)
    keep.hovered = math.max(keep.hovered or 0, drop.hovered or 0)
    keep.obs = (keep.obs or 1) + (drop.obs or 0)
    -- my catches, the loot of the others, the links of their spot ids
    for _, c in ipairs(ns.db.catches or {}) do
        if c.sp == drop.id then c.sp = keep.id end
    end
    for _, spots in pairs(ns.db.shared or {}) do
        local from = spots[drop.id]
        if from then
            local to = spots[keep.id]
            if to then
                for _, e in ipairs(from) do table.insert(to, e) end
                if from.sk then
                    to.sk = to.sk or {}
                    for i, v in pairs(from.sk) do to.sk[i] = to.sk[i] or v end
                end
            else
                spots[keep.id] = from
            end
            spots[drop.id] = nil
        end
    end
    for k, id in pairs(ns.db.aliases or {}) do
        if id == drop.id then ns.db.aliases[k] = keep.id end
    end
    ns.db.spots[drop.id] = nil
    if ns.Share and ns.Share.RecomputeVotes then ns.Share.RecomputeVotes(keep) end
end

-- Removes an imported source. My own spots and the spots I validated are kept.
function Data.DeleteSource(id)
    for sid, spot in pairs(ns.db.spots) do
        if spot.src == id then
            if spot.mine == "manual" or spot.mine == "fished" then
                spot.src = "me"
            else
                ns.db.spots[sid] = nil
            end
        end
    end
    ns.db.sources[id] = nil
    -- the loot that came with it
    if ns.db.shared then
        for key in pairs(ns.db.shared) do
            local isImport = key:sub(1, 4) == "imp:"
            if (id == "sync" and not isImport) or key == "imp:" .. id then ns.db.shared[key] = nil end
        end
    end
    if id == "sync" and ns.db.water then -- 1.3: orange circles only known from the other players
        for wid, w in pairs(ns.db.water) do
            if w.src == "sync" and (w.n or 0) == 0 then ns.db.water[wid] = nil end
        end
    end
    if id == "sync" and ns.db.chestShared then -- 1.2: chest statistics of the other players
        for key in pairs(ns.db.chestShared) do
            if key:sub(1, 4) ~= "imp:" then ns.db.chestShared[key] = nil end
        end
    end
    ns.Fire("SOURCE_DELETED", id)
    ns.Refresh()
end

function Data.FindNear(mapID, x, y, yards)
    yards = yards or MERGE_YARDS
    local best, bestD
    for _, spot in pairs(ns.db.spots) do
        if spot.m == mapID then
            local d = Geo.Distance(mapID, x, y, spot.x, spot.y)
            if not d then
                -- no world data: fall back to map distance (~0.3% of the map)
                local dx, dy = spot.x - x, spot.y - y
                if math.sqrt(dx * dx + dy * dy) < 0.003 then d = 0 end
            end
            if d and d <= yards and (not bestD or d < bestD) then
                best, bestD = spot, d
            end
        end
    end
    return best
end

local function Touch(spot, fam)
    local now = time()
    spot.seen = now
    if fam then
        spot.fam = fam
        spot.types = spot.types or {}
        spot.types[fam] = (spot.types[fam] or 0) + 1
    end
end

-- how: "manual" | "fished"
function Data.Validate(spot, how)
    how = how or "manual"
    local me = ns.PlayerName()
    spot.val = spot.val or {}
    local prev = spot.val[me]
    -- "fished" is stronger than "manual": never downgrade it
    if not (prev and prev.how == "fished" and how == "manual") then
        spot.val[me] = { t = time(), how = how }
    else
        prev.t = time()
    end
    if not (spot.mine == "fished" and how == "manual") then
        spot.mine = how
    end
    Touch(spot)
    ns.Refresh()
end

function Data.Unvalidate(spot)
    spot.mine = nil
    if spot.val then spot.val[ns.PlayerName()] = nil end
    ns.Refresh()
end

function Data.Delete(spot)
    spot.mine = "deleted"
    if spot.val then spot.val[ns.PlayerName()] = nil end
    ns.Refresh()
end

function Data.Restore(spot)
    spot.mine = nil
    ns.Refresh()
end

function Data.SetSeenType(spot, fam, tname)
    Touch(spot, fam)
    spot.tname = tname
    ns.Refresh()
end

-- Moves a spot by hand (menu "Move this circle")
function Data.MoveTo(spot, mapID, x, y)
    spot.m, spot.x, spot.y = mapID, x, y
    spot.approx = nil
    spot.obs = 1
    ns.Refresh()
end

function Data.Erase(spot)
    ns.db.spots[spot.id] = nil
    ns.Refresh()
end

-- Automatic observations (not in the undo history):
-- moves the circle a little towards a precise observation (weighted average)
function Data.Refine(spot, x, y)
    local w = math.min(spot.obs or 1, 10)
    spot.x = (spot.x * w + x) / (w + 1)
    spot.y = (spot.y * w + y) / (w + 1)
    spot.obs = (spot.obs or 1) + 1
end

-- a pool seen again: last type, name and time
-- 1.4.1: a spawn point hosts several kinds of pools: every name seen there is kept (pnames)
function Data.HasPoolName(spot, name)
    if spot.tname == name then return true end
    for _, n in ipairs(spot.pnames or {}) do if n == name then return true end end
    return false
end

function Data.Observe(spot, fam, tname)
    spot.seen = time()
    if fam then
        spot.fam = fam
        spot.types = spot.types or {}
        spot.types[fam] = (spot.types[fam] or 0) + 1
    end
    if tname then
        if spot.tname and spot.tname ~= tname then
            spot.pnames = spot.pnames or {}
            local known = false
            for _, n in ipairs(spot.pnames) do if n == spot.tname then known = true end end
            if not known then table.insert(spot.pnames, spot.tname) end
        end
        spot.tname = tname
    end
end

-- Only spots that come from me alone can be erased for good.
function Data.CanErase(spot)
    return (spot.src or "me") == "me"
end

-- Adds a new spot, or validates the existing one when it is very close.
-- how: "manual" | "fished" | "seen" (seen = added without my validation, "to confirm")
function Data.Add(mapID, x, y, fam, how, tname)
    local spot = Data.FindNear(mapID, x, y)
    if spot then
        Touch(spot, fam)
        if tname then spot.tname = tname end
        if how ~= "seen" then Data.Validate(spot, how) else ns.Refresh() end
        return spot, false
    end
    local now = time()
    spot = {
        id = NewId(),
        m = mapID, x = x, y = y,
        fam = fam or "fish",
        tname = tname,
        seen = now,
        created = now,
        creator = ns.PlayerName(),
        types = { [fam or "fish"] = 1 },
        val = {},
        src = "me",
    }
    while ns.db.spots[spot.id] do spot.id = NewId() end
    ns.db.spots[spot.id] = spot
    if how ~= "seen" then Data.Validate(spot, how or "manual") else ns.Refresh() end
    return spot, true
end

-- total, validated by me, deleted by me (kept for /os stats)
function Data.Counts()
    local c = Data.DetailedCounts()
    return c.total, c.mine, c.deleted
end

-- Everything the "Data" tab shows.
function Data.DetailedCounts()
    local c = { total = 0, mine = 0, created = 0, imported = 0, deleted = 0, players = 0 }
    local players = {}
    for _, s in pairs(ns.db.spots) do
        c.total = c.total + 1
        if s.mine == "deleted" then
            c.deleted = c.deleted + 1
        elseif s.mine then
            c.mine = c.mine + 1
        end
        if (s.src or "me") == "me" then
            c.created = c.created + 1
        else
            c.imported = c.imported + 1
        end
        if s.creator then players[s.creator] = true end
        if s.val then for name in pairs(s.val) do players[name] = true end end
    end
    for _ in pairs(players) do c.players = c.players + 1 end
    return c
end

-- Zones that contain at least one visible spot: { {mapID, name, count}, ... } sorted by name
function Data.Zones()
    local byMap = {}
    for _, s in pairs(ns.db.spots) do
        if Data.IsVisible(s) and s.mine ~= "deleted" then
            byMap[s.m] = (byMap[s.m] or 0) + 1
        end
    end
    local list = {}
    for m, n in pairs(byMap) do
        table.insert(list, { mapID = m, name = Data.ZoneName(m), count = n })
    end
    table.sort(list, function(a, b) return a.name < b.name end)
    return list
end

-- "Validated by Teth Ondur and 34 others": me first, then friends, then a count.
function Data.ValidatorsText(spot)
    if not spot.val then return nil end
    local me = ns.PlayerName()
    local names, others = {}, 0
    if spot.val[me] then table.insert(names, me) end
    for name in pairs(spot.val) do
        if name ~= me then
            local isFriend = C_FriendList and C_FriendList.IsFriend
                and C_FriendList.GetFriendInfo and C_FriendList.GetFriendInfo(name)
            if isFriend and #names < 3 then
                table.insert(names, name)
            else
                others = others + 1
            end
        end
    end
    if #names == 0 then
        if others == 0 then return nil end
        if others == 1 then return L.VALIDATED_BY_N_1 end
        return L.VALIDATED_BY_N:format(others)
    end
    local list = table.concat(names, ", ")
    if others == 1 then return L.VALIDATED_BY_MORE_1:format(list) end
    if others > 0 then return L.VALIDATED_BY_MORE:format(list, others) end
    return L.VALIDATED_BY:format(list)
end

-- Fishing level of a zone ("no fish gets away" skill), or nil when unknown (new zones)
local zoneLevelByName
function Data.ZoneFishingLevel(mapID)
    if not zoneLevelByName then
        zoneLevelByName = {}
        if C_Map and C_Map.GetAreaInfo then
            for areaID, base in pairs(ns.ZONE_FISHING_BASE or {}) do
                local name = C_Map.GetAreaInfo(areaID)
                if name then zoneLevelByName[name] = math.max(1, base + 95) end
            end
        end
    end
    -- the zone itself, or its parent zone (cities, sub-maps)
    local id = mapID
    for _ = 1, 3 do
        local info = id and C_Map.GetMapInfo(id)
        if not info then return nil end
        -- 1.2: levels given for the zones of Forever (set in game with /os niveau, or known by the addon)
        local manual = (ns.db.zoneLevels and ns.db.zoneLevels[id]) or (ns.FOREVER_ZONE_LEVELS and ns.FOREVER_ZONE_LEVELS[info.name])
        if manual then return manual end
        local lvl = zoneLevelByName[info.name]
        if lvl then return lvl end
        id = info.parentMapID
    end
    return nil
end

-- 1.2: no known level: the lowest skill with which someone caught something in the zone
function Data.ZoneLevelEstimate(mapID)
    local best
    for _, c in ipairs(ns.db.catches or {}) do
        if c.m == mapID and c.sk and (not best or c.sk < best) then best = c.sk end
    end
    return best
end

-- "150", "~150 (estimated)" or "?"
function Data.ZoneLevelText(mapID)
    local lvl = Data.ZoneFishingLevel(mapID)
    if lvl then return tostring(lvl) end
    local est = Data.ZoneLevelEstimate(mapID)
    if est then return ns.L.ZONE_LVL_EST:format(est) end
    return "?"
end

-- zones with spots or catches but no known level: { { mapID, name, estimate }, ... }
function Data.ZonesWithoutLevel()
    local seen, list = {}, {}
    local function add(m)
        if m and not seen[m] then
            seen[m] = true
            if not Data.ZoneFishingLevel(m) then
                table.insert(list, { mapID = m, name = Data.ZoneName(m), estimate = Data.ZoneLevelEstimate(m) })
            end
        end
    end
    for _, s in pairs(ns.db.spots) do add(s.m) end
    for _, c in ipairs(ns.db.catches or {}) do add(c.m) end
    table.sort(list, function(a, b) return (a.name or "") < (b.name or "") end)
    return list
end

function Data.ZoneName(mapID)
    local info = mapID and C_Map.GetMapInfo(mapID)
    return info and info.name or "?"
end

---------------------------------------------------------------------------
-- Convenience used by /os add and the menus
---------------------------------------------------------------------------
function ns.AddSpotAtPlayer(fam)
    local mapID, x, y = Geo.PlayerPos()
    if not mapID then
        ns.Print(L.MSG_NO_POS)
        return
    end
    -- 1.4.2: the pool is in the water, where the bobber falls (in front of the player), not under his feet
    if ns.Detection and ns.Detection.BobberPos then
        local bm, bx, by = ns.Detection.BobberPos()
        if bm == mapID and bx then x, y = bx, by end
    end
    local spot = Data.Add(mapID, x, y, fam, "manual")
    -- the next catches count for it, as if it had been hovered
    if spot and ns.Detection then
        spot.hovered = time()
        ns.Detection.forceWater = false
        ns.Detection.focus = { spotId = spot.id, t = time(), seenAt = time(), fam = fam }
    end
    ns.Print(L.MSG_ADDED, L["FAM_" .. fam], Data.ZoneName(mapID))
end
