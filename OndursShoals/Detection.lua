-- Ondur's Shoals - automatic detection of fishing pools (v0.2b)
--
-- 1. Fishing in a pool: the loot window tells which game object the catch comes from
--    (GameObject GUID). The spot is created or validated as "fished" (bright green),
--    its position refined and its exact name stored.
-- 2. Mouse over a pool / soft target: the pool name is read and the spot is marked as seen
--    (or added as "seen, to confirm" when no known spot is close).
-- 3. Counter "3 / ~6": catches in the current pool / median learned per pool type.
local ADDON, ns = ...
local L = ns.L
local Data, Geo = ns.Data, ns.Geo

local D = {}
ns.Detection = D

local CAST_YARDS = 17       -- distance of the bobber in front of the player
local SNAP_FISHED = 15      -- a fishing observation closer than this belongs to a known spot
local SNAP_SEEN = 35        -- a mouse-over observation (much less precise)
local SNAP_APPROX = 80      -- a pool spotted from far away can be this far from the real one
local DEFAULT_CATCHES = 6   -- "~6" until enough pools are measured
local MIN_SAMPLES = 3

D.current = nil -- { guid, oid, catches, t, fam, name, spotId }

---------------------------------------------------------------------------
-- Pool names -> family ("fish", "debris", "other"), French and English
---------------------------------------------------------------------------
local PATTERNS = {
    { "debris", { "débris", "debris", "épave", "epave", "wreckage", "flotsam" } },
    { "other",  { "nappe", "oil spill", "eau élémentaire", "elemental water", "eaux boueuses", "muddy", "remous" } },
    { "fish",   { "banc de", "school", "shoal", "swarm" } },
}

function D.FamilyOfName(name)
    if not name then return nil end
    local n = name:lower()
    for _, def in ipairs(PATTERNS) do
        for _, word in ipairs(def[2]) do
            if n:find(word, 1, true) then return def[1] end
        end
    end
    return nil
end

local function KnownTypes()
    ns.db.poolTypes = ns.db.poolTypes or {}
    return ns.db.poolTypes
end

-- Learns "this object ID is a pool called X"
local function Learn(oid, name, fam)
    if not oid then return end
    local t = KnownTypes()
    local entry = t[oid] or {}
    if name then entry.name = name end
    entry.fam = fam or entry.fam or D.FamilyOfName(name) or "fish"
    t[oid] = entry
    return entry
end

---------------------------------------------------------------------------
-- GUID: "GameObject-0-serverID-instanceID-zoneUID-objectID-spawnUID"
---------------------------------------------------------------------------
function D.ParseGUID(guid)
    if type(guid) ~= "string" then return nil end
    local kind, _, server, inst, zoneUID, oid, spawn = strsplit("-", guid)
    if kind ~= "GameObject" then return nil end
    return { oid = tonumber(oid), zoneUID = zoneUID, spawn = spawn, inst = inst, server = server }
end

---------------------------------------------------------------------------
-- Catches per pool: median of the measured pools of the same type
---------------------------------------------------------------------------
local function Stats(oid)
    ns.db.poolStats = ns.db.poolStats or {}
    ns.db.poolStats[oid] = ns.db.poolStats[oid] or { samples = {} }
    return ns.db.poolStats[oid]
end

function D.ExpectedCatches(oid)
    local st = oid and ns.db.poolStats and ns.db.poolStats[oid]
    if not st or #st.samples < MIN_SAMPLES then return DEFAULT_CATCHES end
    local s = {}
    for i, v in ipairs(st.samples) do s[i] = v end
    table.sort(s)
    local n = #s
    if n % 2 == 1 then return s[(n + 1) / 2] end
    return math.floor((s[n / 2] + s[n / 2 + 1]) / 2 + 0.5)
end

-- The previous pool is over (another source or open water): keep its catch count
local function Finish(pool)
    if not pool or not pool.oid then return end
    if pool.catches >= 2 and time() - pool.last < 300 then
        local st = Stats(pool.oid)
        table.insert(st.samples, pool.catches)
        while #st.samples > 50 do table.remove(st.samples, 1) end
        ns.Debug("pool %d finished after %d catches (median now %d)", pool.oid, pool.catches, D.ExpectedCatches(pool.oid))
    end
end

---------------------------------------------------------------------------
-- Where is the pool? Player position + facing * bobber distance
---------------------------------------------------------------------------
-- turn: extra angle (radians, positive = to the left of the character)
local function EstimatePoolPosition(distance, turn)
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
    local turn = -math.atan(nx)             -- cursor on the left -> pool on the left
    local t = math.max(0, math.min(1, (ny - 0.2) / 0.4))
    local distance = 10 + t * 75            -- low on the screen = close, near the horizon = far
    return distance, turn
end

-- After a precise observation, removes the "spotted from far away" duplicates around it
local function MergeApprox(keep)
    for id, s in Data.All() do
        if s ~= keep and s.approx and s.m == keep.m and not s.mine then
            local d = Geo.Distance(s.m, s.x, s.y, keep.x, keep.y)
            if d and d <= SNAP_APPROX then
                ns.db.spots[id] = nil
                ns.Debug("approximate duplicate %s merged into %s", id, keep.id)
            end
        end
    end
end

---------------------------------------------------------------------------
-- 1. Fishing loot
---------------------------------------------------------------------------
local function LootSourceGUID()
    if not GetLootSourceInfo then return nil end
    for slot = 1, (GetNumLootItems and GetNumLootItems() or 0) do
        local guid = GetLootSourceInfo(slot)
        if guid then return guid end
    end
end

-- Called by Fishing.lua for every fishing loot. Returns the pool info (or nil = open water).
function D.OnFishingLoot()
    if not ns.IsEnabled() then return nil end
    local guid = LootSourceGUID()
    local src = D.ParseGUID(guid)
    ns.Debug("fishing loot from %s", tostring(guid))

    if not (src and src.oid) then
        Finish(D.current)
        D.current = nil
        D.UpdatePanel(true)
        return nil
    end

    local cur = D.current
    if cur and cur.guid == guid then
        cur.catches = cur.catches + 1
        cur.last = time()
    else
        Finish(cur)
        local known = KnownTypes()[src.oid]
        local entry = Learn(src.oid, known and known.name, known and known.fam)
        cur = { guid = guid, oid = src.oid, catches = 1, t = time(), last = time(),
                fam = entry.fam, name = entry.name, zoneUID = src.zoneUID }
        D.current = cur

        -- first catch in this pool: create / validate the spot
        local mapID, x, y = EstimatePoolPosition(CAST_YARDS)
        if mapID then
            local spot = Data.FindNear(mapID, x, y, SNAP_FISHED)
            if not spot then
                -- a pool spotted from a distance ("to confirm") is probably this one
                local far = Data.FindNear(mapID, x, y, SNAP_APPROX)
                if far and far.approx then
                    spot = far
                    spot.x, spot.y, spot.obs = x, y, 1
                end
            end
            if spot then
                Data.Refine(spot, x, y)
                spot.approx = nil
                Data.Observe(spot, cur.fam, cur.name)
                if spot.mine ~= "fished" then Data.Validate(spot, "fished") else ns.Refresh() end
            else
                spot = Data.Add(mapID, x, y, cur.fam, "fished", cur.name)
                spot.oid = src.oid
                ns.Print(L.DETECT_NEW_FISHED:format(cur.name or L["FAM_" .. cur.fam .. "_LONG"], Data.ZoneName(mapID)))
            end
            spot.oid = spot.oid or src.oid
            spot.approx = nil
            MergeApprox(spot)
            cur.spotId = spot.id
        end
    end
    D.UpdatePanel()
    return cur
end

---------------------------------------------------------------------------
-- 2. Seen without fishing: mouse-over tooltip, soft target
---------------------------------------------------------------------------
local lastSeen = {}

-- fromCursor: mouse-over (use the cursor position), else soft target (close, in front)
local function Seen(name, oid, fromCursor)
    if not ns.IsEnabled() or not ns.db.settings.detectSeen then return end
    local known = oid and KnownTypes()[oid]
    local fam = (known and known.fam) or D.FamilyOfName(name)
    if not fam then return end -- not a fishing pool
    if oid then Learn(oid, name, fam) end
    local key = (oid or name or "?")
    if lastSeen[key] and GetTime() - lastSeen[key] < 15 then return end
    lastSeen[key] = GetTime()

    local distance, turn = 15, 0
    if fromCursor then distance, turn = CursorEstimate() end
    local mapID, x, y = EstimatePoolPosition(distance, turn)
    if not mapID then return end
    local spot = Data.FindNear(mapID, x, y, SNAP_SEEN)
    if not spot then
        local far = Data.FindNear(mapID, x, y, SNAP_APPROX)
        if far and far.approx then spot = far end
    end
    if spot then
        Data.Observe(spot, fam, name)
        ns.Debug("seen %s -> known spot %s (%.0f yd)", tostring(name), spot.id, distance)
        ns.Refresh()
    elseif not ns.db.settings.seenCreate then
        ns.Debug("seen %s: no known spot, not created (option)", tostring(name))
    else
        -- new spot "seen, to confirm": neutral colour, not validated
        spot = Data.Add(mapID, x, y, fam, "seen", name)
        spot.approx = true
        spot.oid = oid
        ns.Print(L.DETECT_NEW_SEEN:format(name or L["FAM_" .. fam .. "_LONG"], Data.ZoneName(mapID)))
    end
end

-- Mouse over a world object: its tooltip title is its name
local function OnTooltip(tt, data)
    if tt ~= GameTooltip then return end
    if tt.GetUnit and tt:GetUnit() then return end
    local oid
    if data and data.guid then
        local src = D.ParseGUID(data.guid)
        oid = src and src.oid
    end
    local line = _G.GameTooltipTextLeft1
    local name = line and line:GetText()
    if name then Seen(name, oid, true) end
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
-- Panel line "Pool"
---------------------------------------------------------------------------
function D.UpdatePanel(openWater)
    if not ns.Panel then return end
    local cur = D.current
    if openWater or not cur then
        ns.Panel.poolText = "|cff9aa4ae" .. L.PANEL_OPEN_WATER .. "|r"
    else
        local name = cur.name or L["FAM_" .. (cur.fam or "fish") .. "_LONG"]
        local expected = D.ExpectedCatches(cur.oid)
        local color = cur.catches >= expected and "ff8844" or "ffffff"
        ns.Panel.poolText = ("%s  |cff%s%d|r|cff9aa4ae / ~%d|r"):format(name, color, cur.catches, expected)
    end
    ns.Fire("FISHING_UPDATE")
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
    elseif event == "PLAYER_SOFT_INTERACT_CHANGED" then
        local src = D.ParseGUID(newTarget)
        if src and src.oid then
            local name = UnitName and UnitName("softinteract")
            ns.Debug("soft target %s (%s)", tostring(newTarget), tostring(name))
            Seen(name, src.oid)
        end
    end
end)
