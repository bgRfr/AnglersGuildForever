-- Angler's Guild - automatic detection of fishing pools (v0.2.3, "plan B")
--
-- Test in game (0.2.2): on Forever the loot of a catch comes from the BOBBER, not from the pool.
-- So the pool is found another way:
-- 1. Mouse over a pool (or soft target): its name and an estimated position are known,
--    the spot is created ("to confirm") or found, and it becomes the "focused" pool.
-- 2. Each catch whose bobber lands near the focused pool counts for that pool:
--    counter "X fished · ~Y left", spot validated bright green, position refined.
-- 3. The pool is over when the player fishes elsewhere, or after 2 min without a catch.
--    Its number of catches feeds the median per pool type ("~Y left").
local ADDON, ns = ...
local L = ns.L
local Data, Geo = ns.Data, ns.Geo

local D = {}
ns.Detection = D

local CAST_YARDS = 17       -- distance of the bobber in front of the player
local SNAP_SEEN = 35        -- a mouse-over observation (much less precise)
local SNAP_APPROX = 80      -- a pool spotted from far away can be this far from the real one
local FOCUS_YARDS = 15      -- a bobber this close to the focused pool fishes in it (stricter since 0.4)
local KNOWN_YARDS = 15      -- ... or this close to a known spot hovered recently
local FOCUS_TIME = 10 * 60  -- the focus is forgotten after 10 min
local POOL_GAP = 120        -- 2 min without a catch: the pool is over
local DEFAULT_CATCHES = 15  -- until enough pools are measured (a Forever pool held 16 catches)
local MIN_SAMPLES = 3
local BOBBER_ID = 35591     -- "Fishing Bobber" game object

D.current = nil -- pool being fished: { spotId, name, fam, catches, t, last }
D.focus = nil   -- last pool hovered: { spotId, t }

---------------------------------------------------------------------------
-- Pool names -> family ("fish", "debris", "other"), French and English
---------------------------------------------------------------------------
local PATTERNS = {
    { "debris", { "débris", "debris", "épave", "epave", "wreckage", "flotsam" } },
    { "other",  { "nappe", "oil spill", "eau élémentaire", "elemental water", "eaux boueuses", "muddy", "remous" } },
    { "fish",   { "banc de", "banc d'", "banc d’", "school", "shoal", "swarm" } }, -- 1.4.2: "Banc d'anguilles"
}
local BOBBER_WORDS = { "flotteur", "bobber", "bouchon" }

function D.IsBobberName(name)
    if type(name) ~= "string" or ns.IsSecret(name) then return false end
    if not name then return false end
    local n = name:lower()
    for _, w in ipairs(BOBBER_WORDS) do
        if n:find(w, 1, true) then return true end
    end
    return false
end

function D.FamilyOfName(name)
    if type(name) ~= "string" or ns.IsSecret(name) then return nil end
    if not name or D.IsBobberName(name) then return nil end
    local n = name:lower()
    for _, def in ipairs(PATTERNS) do
        for _, word in ipairs(def[2]) do
            if n:find(word, 1, true) then return def[1] end
        end
    end
    return nil
end

---------------------------------------------------------------------------
-- GUID: "GameObject-0-serverID-instanceID-zoneUID-objectID-spawnUID"
---------------------------------------------------------------------------
function D.ParseGUID(guid)
    if type(guid) ~= "string" or ns.IsSecret(guid) then return nil end
    local kind, _, server, inst, zoneUID, oid, spawn = strsplit("-", guid)
    if kind ~= "GameObject" then return nil end
    return { oid = tonumber(oid), zoneUID = zoneUID, spawn = spawn, inst = inst, server = server }
end

---------------------------------------------------------------------------
-- Catches per pool: median of the measured pools of the same type (by name)
---------------------------------------------------------------------------
local function StatKey(pool) return pool.name or pool.fam or "fish" end

local function Stats(key)
    ns.db.poolStats = ns.db.poolStats or {}
    ns.db.poolStats[key] = ns.db.poolStats[key] or { samples = {} }
    return ns.db.poolStats[key]
end

function D.ExpectedCatches(key)
    local st = key and ns.db.poolStats and ns.db.poolStats[key]
    if not st or #st.samples < MIN_SAMPLES then return DEFAULT_CATCHES end
    local s = {}
    for i, v in ipairs(st.samples) do s[i] = v end
    table.sort(s)
    local n = #s
    if n % 2 == 1 then return s[(n + 1) / 2] end
    return math.floor((s[n / 2] + s[n / 2 + 1]) / 2 + 0.5)
end

-- The pool is over: keep its number of catches
local function Finish(pool)
    if not pool then return end
    if pool.catches >= 2 then
        local st = Stats(StatKey(pool))
        table.insert(st.samples, pool.catches)
        while #st.samples > 50 do table.remove(st.samples, 1) end
        ns.Debug("pool %s over after %d catches (median now %d)", StatKey(pool), pool.catches,
            D.ExpectedCatches(StatKey(pool)))
    end
end

---------------------------------------------------------------------------
-- Positions
---------------------------------------------------------------------------
-- turn: extra angle (radians, positive = to the left of the character)
local function EstimatePosition(distance, turn)
    local mapID, x, y = Geo.PlayerPos()
    if not mapID then return nil end
    local facing = GetPlayerFacing and GetPlayerFacing()
    if facing then
        facing = facing + (turn or 0)
        local east, north = -math.sin(facing) * distance, math.cos(facing) * distance
        x, y = Geo.Offset(mapID, x, y, east, north)
    end
    return mapID, x, y
end

-- Mouse-over estimate from the cursor on the screen (camera assumed behind the character):
-- left / right of the screen = left / right of the character, higher = farther.
local function CursorEstimate()
    if not (GetCursorPosition and UIParent) then return 25, 0 end
    local cx, cy = GetCursorPosition()
    local s = UIParent:GetEffectiveScale()
    local w, h = UIParent:GetWidth() * s, UIParent:GetHeight() * s
    if not (w and h and w > 0 and h > 0) then return 25, 0 end
    local nx = math.max(-1, math.min(1, (cx - w / 2) / (w / 2)))
    local ny = cy / h -- 0 = bottom, 1 = top
    local turn = -math.atan(nx)
    local t = math.max(0, math.min(1, (ny - 0.2) / 0.4))
    return 10 + t * 75, turn
end

-- After a precise observation, removes the "spotted from far away" duplicates around it
local function MergeApprox(keep)
    for id, s in Data.All() do
        if s ~= keep and s.approx and s.m == keep.m and not s.mine then
            local d = Geo.Distance(s.m, s.x, s.y, keep.x, keep.y)
            if d and d <= SNAP_APPROX then
                ns.db.spots[id] = nil
                if D.focus and D.focus.spotId == id then D.focus.spotId = keep.id end
                ns.Debug("approximate duplicate %s merged into %s", id, keep.id)
            end
        end
    end
end

-- Same pool name, same family, within `radius` yards: the nearest one
local function FindSameName(mapID, x, y, name, radius)
    local best, bestD
    for _, s in Data.All() do
        if s.m == mapID and s.mine ~= "deleted" and Data.HasPoolName(s, name) then
            local d = Geo.Distance(mapID, s.x, s.y, x, y)
            if d and d <= radius and (not bestD or d < bestD) then best, bestD = s, d end
        end
    end
    return best
end

local RANK = { fished = 4, manual = 3 }
local SPAWN_YARDS = 20 -- 1.0: circles this close are one spawn point, whatever the pool (fish change)
local function Rank(s)
    if RANK[s.mine] then return RANK[s.mine] end
    if Data.FishedBy(s) > 0 then return 2 end -- fished by another player
    return s.approx and 0 or 1
end
-- Merges circles of the same pool into one: same name closer than `radius` yards,
-- or any two circles closer than SPAWN_YARDS (a spawn point hosts several kinds of pools)
function D.MergeDuplicates(radius, onlyAround)
    radius = radius or 25
    local merged = 0
    local list = {}
    for _, s in Data.All() do
        if s.mine ~= "deleted" and (not onlyAround or s.m == onlyAround.m) then table.insert(list, s) end
    end
    for i = 1, #list do
        local a = list[i]
        if ns.db.spots[a.id] then
            for j = i + 1, #list do
                local b = list[j]
                if ns.db.spots[b.id] and a.m == b.m then
                    local d = Geo.Distance(a.m, a.x, a.y, b.x, b.y)
                    local limit = (a.tname and a.tname == b.tname) and radius or math.min(radius, SPAWN_YARDS)
                    if d and d <= limit then
                        -- keep the best one (fished > seen by hand > fished by another > to confirm, then the most observed)
                        local keep, drop = a, b
                        local ra, rb = Rank(a), Rank(b)
                        if rb > ra or (rb == ra and (b.obs or 1) > (a.obs or 1)) then keep, drop = b, a end
                        Data.MergeInto(keep, drop)
                        if D.focus and D.focus.spotId == drop.id then D.focus.spotId = keep.id end
                        if D.current and D.current.spotId == drop.id then D.current.spotId = keep.id end
                        merged = merged + 1
                        if keep == b then a = b end
                    end
                end
            end
        end
    end
    if merged > 0 then ns.Debug("%d duplicate circle(s) merged", merged) end
    return merged
end

local function DistanceTo(spot, mapID, x, y)
    if not spot or spot.m ~= mapID then return nil end
    return Geo.Distance(mapID, spot.x, spot.y, x, y)
end

---------------------------------------------------------------------------
-- 1. Seen: mouse-over tooltip or soft target
---------------------------------------------------------------------------
local lastSeen = {}

-- fromCursor: mouse-over (use the cursor position), else soft target (close, in front)
local function Seen(name, fromCursor)
    if not ns.IsEnabled() or not ns.db.settings.detectSeen then return end
    if type(name) ~= "string" or ns.IsSecret(name) then return end
    local fam = D.FamilyOfName(name)
    if not fam then return end -- not a fishing pool (or the bobber)

    local distance, turn = 15, 0
    if fromCursor then distance, turn = CursorEstimate() end
    local mapID, x, y = EstimatePosition(distance, turn)
    if not mapID then return end

    -- 1. a circle with the same name nearby (the estimate from the cursor varies a lot)
    local spot = FindSameName(mapID, x, y, name, SNAP_APPROX * 2) -- 1.4.2: 160 yd (far pools, camera from above)
    -- 2. any circle very close, or an approximate one
    if not spot then spot = Data.FindNear(mapID, x, y, SNAP_SEEN) end
    if not spot then
        local far = Data.FindNear(mapID, x, y, SNAP_APPROX)
        if far and far.approx then spot = far end
    end

    local key = name .. (spot and spot.id or "")
    local recently = lastSeen[key] and GetTime() - lastSeen[key] < 15
    lastSeen[key] = GetTime()

    if spot then
        spot.hovered = time()
        D.forceWater = false
        D.focus = { spotId = spot.id, t = time(), seenAt = time(), rough = fromCursor and distance > 35, name = name, fam = fam }
        if not recently then
            Data.Observe(spot, fam, name)
            ns.Debug("seen %s -> spot %s (%.0f yd)", name, spot.id, distance)
            ns.Refresh()
        end
    elseif ns.db.settings.seenCreate and not recently then
        -- new spot "seen, to confirm": neutral colour, dashed, approximate position
        spot = Data.Add(mapID, x, y, fam, "seen", name)
        spot.approx = true
        spot.hovered = time()
        D.focus = { spotId = spot.id, t = time(), seenAt = time(), rough = fromCursor and distance > 35, name = name, fam = fam }
        -- 1.4.2: announced once per pool name and zone in a session
        D.announced = D.announced or {}
        local akey = name .. "@" .. mapID
        if not D.announced[akey] then
            D.announced[akey] = true
            ns.Print(L.DETECT_NEW_SEEN:format(name, Data.ZoneName(mapID)))
        end
    end
end

-- Mouse over a world object: its tooltip title is its name
local function OnTooltip(tt)
    if tt ~= GameTooltip then return end
    if tt.GetUnit and tt:GetUnit() then return end
    local line = _G.GameTooltipTextLeft1
    local name = line and line:GetText()
    if name and not ns.IsSecret(name) then Seen(name, true) end
end

local function HookTooltips()
    if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType
        and Enum.TooltipDataType.Object then
        TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Object, OnTooltip)
    else
        GameTooltip:HookScript("OnShow", function(tt)
            if tt:GetOwner() == UIParent then OnTooltip(tt) end
        end)
    end
end

---------------------------------------------------------------------------
-- 2. A catch: which pool (if any) did the bobber land in?
---------------------------------------------------------------------------
-- The pool `hovered` is really under the bobber: the known circle there (renamed), or a new circle.
local function PoolAtBobber(mapID, bx, by, hovered)
    local spot = Data.FindNear(mapID, bx, by, KNOWN_YARDS)
    if spot and spot.mine == "deleted" then spot = nil end
    local name = (D.focus and D.focus.name) or (hovered and hovered.tname)
    local fam = (D.focus and D.focus.fam) or (hovered and hovered.fam) or "fish"
    if spot then
        if name then Data.Observe(spot, fam, name) end
    else
        spot = Data.Add(mapID, bx, by, fam, "seen", name)
    end
    spot.hovered = time()
    D.focus = { spotId = spot.id, t = time(), name = name, fam = fam }
    ns.Debug("focus moved to the circle under the bobber: %s", spot.id)
    return spot
end

local function PoolOfCatch(mapID, bx, by)
    if D.forceWater then return nil end
    if D.forcePool then -- forced by the player: this pool, here
        local spot = Data.Get(D.forcePool)
        D.forcePool = nil
        if spot then
            local d = DistanceTo(spot, mapID, bx, by)
            if d and d > FOCUS_YARDS and not spot.approx then return PoolAtBobber(mapID, bx, by, spot) end
            return spot
        end
    end
    -- still the pool being fished: keep it (no restart of the counter)
    local cur = D.current
    if cur then
        local spot = Data.Get(cur.spotId)
        local d = DistanceTo(spot, mapID, bx, by)
        -- 1.3.12: a pool that already gave more than its learned size has gone (it was fished out)
        local st = ns.db.poolStats and ns.db.poolStats[StatKey(cur)]
        local learned = st and #st.samples >= MIN_SAMPLES and D.ExpectedCatches(StatKey(cur))
        if learned and cur.catches >= learned + 2 then
            ns.Debug("pool %s gave %d catches (it holds about %d): over", cur.name or "?", cur.catches, learned)
            Finish(cur)
            D.current, D.focus = nil, nil
            return nil
        end
        if d and d <= FOCUS_YARDS then return spot end
    end
    -- the pool hovered just before
    local f = D.focus
    if f and time() - f.t < FOCUS_TIME then
        local spot = Data.Get(f.spotId)
        local d = DistanceTo(spot, mapID, bx, by)
        local limit = (spot and spot.approx) and SNAP_APPROX or FOCUS_YARDS
        if d and d <= limit then return spot end
    end
    -- a known spot right under the bobber, hovered recently
    local spot = Data.FindNear(mapID, bx, by, KNOWN_YARDS)
    if spot and spot.mine ~= "deleted" and spot.hovered and time() - spot.hovered < FOCUS_TIME then return spot end
    -- 1.0: a pool was hovered just before, but the mouse-over estimate (very rough when the cursor is
    -- high on the screen) linked it to another circle of the same name, farther away.
    if f and time() - (f.seenAt or f.t) < 45 then
        -- a known circle under the bobber: that is the pool
        if spot and spot.mine ~= "deleted" then return PoolAtBobber(mapID, bx, by, Data.Get(f.spotId)) end
        -- no circle there, but the hover was too rough to be trusted: a new circle at the bobber
        -- (1.4.2: only near where the pool was hovered: fishing far away stays open water)
        if f.rough then
            local hovered = Data.Get(f.spotId)
            local d = DistanceTo(hovered, mapID, bx, by)
            if d and d <= SNAP_APPROX * 2 then return PoolAtBobber(mapID, bx, by, hovered) end
        end
    end
    return nil
end

-- 1.3: where the bobber is (in front of the player): mapID, x, y
function D.BobberPos() return EstimatePosition(CAST_YARDS) end

-- Called by Fishing.lua for every catch. Returns the pool info (or nil = open water).
function D.OnFishingLoot()
    if not ns.IsEnabled() then return nil end
    local mapID, bx, by = EstimatePosition(CAST_YARDS)
    local cur = D.current
    if cur and time() - cur.last > POOL_GAP then
        Finish(cur)
        cur, D.current = nil, nil
    end
    local spot = mapID and PoolOfCatch(mapID, bx, by)
    ns.Debug("catch: %s", spot and ("pool " .. (spot.tname or spot.fam) .. " (" .. spot.id .. ")") or "open water")

    if not spot then
        Finish(cur)
        D.current = nil
        D.UpdatePanel()
        return nil
    end

    if cur and cur.spotId == spot.id then
        cur.catches = cur.catches + 1
        cur.last = time()
    else
        Finish(cur)
        cur = { spotId = spot.id, name = spot.tname, fam = spot.fam or "fish", catches = 1, t = time(), last = time() }
        D.current = cur
        -- first catch in this pool: precise position, bright green
        if spot.approx then
            spot.x, spot.y, spot.obs = bx, by, 1
            spot.approx = nil
        else
            Data.Refine(spot, bx, by)
        end
        MergeApprox(spot)
        D.MergeDuplicates(25, spot)
        spot = Data.Get(cur.spotId) or spot
        if spot.mine ~= "fished" then Data.Validate(spot, "fished") else ns.Refresh() end
        if ns.Panel and ns.Panel.OnPoolChanged then ns.Panel.OnPoolChanged() end
    end
    if D.focus then D.focus.t = time() end
    D.UpdatePanel()
    return cur
end

-- never below what was already fished: 17 catches -> "17 / 17"
function D.ExpectedFor(pool) return math.max(D.ExpectedCatches(StatKey(pool)), pool.catches) end

-- Manual switch (click on the "Type" line of the panel): in the pool <-> open water
D.forceWater = false
function D.ToggleInPool()
    if D.current then
        Finish(D.current)
        D.current = nil
        D.forceWater = true -- the next catches are open water, until the next pool is hovered
        ns.Print(L.MSG_FORCE_WATER)
    elseif D.focus and Data.Get(D.focus.spotId) then
        local spot = Data.Get(D.focus.spotId)
        D.forceWater = false
        D.forcePool = spot.id -- the next catch counts for this pool, wherever the bobber lands
        ns.Print(L.MSG_FORCE_POOL:format(spot.tname or L["FAM_" .. (spot.fam or "fish") .. "_LONG"]))
    else
        -- 1.4.2: no pool hovered: the circle nearest to where the bobber falls (within 40 yards)
        local mapID, bx, by = EstimatePosition(CAST_YARDS)
        local spot = mapID and Data.FindNear(mapID, bx, by, 40)
        if spot and spot.mine ~= "deleted" then
            D.forceWater = false
            D.forcePool = spot.id
            D.focus = { spotId = spot.id, t = time(), seenAt = time(), name = spot.tname, fam = spot.fam }
            ns.Print(L.MSG_FORCE_POOL:format(spot.tname or L["FAM_" .. (spot.fam or "fish") .. "_LONG"]))
        else
            ns.Print(L.MSG_FORCE_NONE)
        end
    end
    D.UpdatePanel()
end

---------------------------------------------------------------------------
-- Panel line "Pool": "Banc de lutjans · 3 fished · ~2 left"
---------------------------------------------------------------------------
function D.UpdatePanel()
    if not ns.Panel then return end
    local cur = D.current
    if not cur then
        ns.Panel.poolText = "|cff9aa4ae" .. L.PANEL_OPEN_WATER .. "|r"
    else
        local name = cur.name or L["FAM_" .. (cur.fam or "fish") .. "_LONG"]
        local left = math.max(0, D.ExpectedCatches(StatKey(cur)) - cur.catches)
        local leftText = L.PANEL_LEFT:format(left)
        if left == 0 then leftText = "|cffff8844" .. leftText .. "|r" end
        ns.Panel.poolText = ("%s · |cffffffff%s|r · %s"):format(name, ns.Plural(cur.catches, "N_FISHED", "N_FISHED_N"), leftText)
    end
    ns.Fire("FISHING_UPDATE")
end

---------------------------------------------------------------------------
-- Clean-up of the 0.2.1 / 0.2.2 mistake: the bobber was taken for a pool
---------------------------------------------------------------------------
function D.CleanBobbers()
    local fixed = 0
    local bogus = {}
    for oid, t in pairs(ns.db.poolTypes or {}) do
        if oid == BOBBER_ID or not t.name or D.IsBobberName(t.name) then bogus[oid] = true end
    end
    ns.db.poolTypes = nil -- no longer used
    for id, spot in pairs(ns.db.spots) do
        local wrong = D.IsBobberName(spot.tname) or (spot.oid and bogus[spot.oid])
        if wrong then
            fixed = fixed + 1
            spot.oid = nil
            if D.IsBobberName(spot.tname) then spot.tname = nil end
            -- created only from the bobber position (one "fish" observation, never hovered):
            -- it may be open water, remove it. Spots seen another way are kept.
            local t = spot.types or {}
            local onlyBobber = (t.fish or 0) <= 1 and not t.debris and not t.other
            if onlyBobber and spot.mine == "fished" then ns.db.spots[id] = nil end
        end
    end
    return fixed
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_SOFT_INTERACT_CHANGED")
ev:SetScript("OnEvent", function(_, event, _, newTarget)
    if event == "PLAYER_LOGIN" then
        HookTooltips()
        if not ns.db.state.bobberCleaned then
            local n = D.CleanBobbers()
            ns.db.state.bobberCleaned = true
            if n > 0 then ns.Print(L.MSG_BOBBER_CLEAN:format(n)) end
        end
        if not ns.db.state.spawnMerged then
            -- 1.0: circles of one spawn point (different pools, other players, community data) become one
            local n = D.MergeDuplicates(25)
            ns.db.state.spawnMerged = true
            ns.db.state.duplicatesMerged = true
            if n > 0 then ns.Print(L.MSG_DUP_MERGED:format(n)) end
        end
        if not ns.db.state.duplicatesMerged then
            -- 0.2.3 could create several circles for one pool: merge them once
            local n = D.MergeDuplicates(40)
            ns.db.state.duplicatesMerged = true
            if n > 0 then ns.Print(L.MSG_DUP_MERGED:format(n)) end
        end
    elseif event == "PLAYER_SOFT_INTERACT_CHANGED" then
        local src = D.ParseGUID(newTarget)
        if src and src.oid and src.oid ~= BOBBER_ID then
            local name = UnitName and UnitName("softinteract")
            if ns.IsSecret(name) then return end
            ns.Debug("soft target %s (%s)", tostring(newTarget), tostring(name))
            Seen(name, false)
        end
    end
end)
