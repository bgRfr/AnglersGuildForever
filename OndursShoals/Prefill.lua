-- Ondur's Shoals - import of the pre-filled pool spots (optional module OndursShoals_Data)
-- The spots arrive "to confirm" (neutral colour) in the source "Community data",
-- which can be unticked or deleted in the Data tab like any imported source.
local ADDON, ns = ...
local L = ns.L
local Data = ns.Data

local P = {}
ns.Prefill = P
local SOURCE = "prefill"
local NEAR_MINE = 15 -- a spot of mine closer than this is the same pool

-- A known place to check the order of the world coordinates: Goldshire, Elwynn Forest
local ANCHOR = { continent = 0, x = -9460, y = 40, zone = 1429 }

local function ToMap(continent, a, b, swap)
    if not (C_Map and C_Map.GetMapPosFromWorldPos and CreateVector2D) then return nil end
    local v = swap and CreateVector2D(b, a) or CreateVector2D(a, b)
    local ok, mapID, pos = pcall(C_Map.GetMapPosFromWorldPos, continent, v)
    if not ok or not mapID or not pos then return nil end
    local x, y = pos:GetXY()
    if not x or x < 0 or x > 1 or y < 0 or y > 1 then return nil end
    return mapID, x, y
end

-- Which order does this client use for world positions? (nil = cannot convert)
local function DetectSwap()
    local m = ToMap(ANCHOR.continent, ANCHOR.x, ANCHOR.y, false)
    if m == ANCHOR.zone then return false end
    m = ToMap(ANCHOR.continent, ANCHOR.x, ANCHOR.y, true)
    if m == ANCHOR.zone then return true end
    -- the anchor may be in a sub-map: accept any result whose parent is Elwynn
    for _, swap in ipairs({ false, true }) do
        local id = ToMap(ANCHOR.continent, ANCHOR.x, ANCHOR.y, swap)
        local info = id and C_Map.GetMapInfo(id)
        if info and info.parentMapID == ANCHOR.zone then return swap end
    end
    return nil
end

function P.Import(force)
    local data = OndursShoals_PrefillData
    if not data then return 0 end
    local state = ns.db.state
    if not force and (state.prefillVersion == data.version or state.prefillDeleted) then return 0 end
    local swap = DetectSwap()
    if swap == nil then
        ns.Debug("prefill: world positions cannot be converted on this client")
        return 0
    end
    local added, skipped = 0, 0
    for _, s in ipairs(data.spawns) do
        local continent, wx, wy = s[1], s[2], s[3]
        local mapID, x, y = ToMap(continent, wx, wy, swap)
        if mapID then
            local id = ("pf%d_%d_%d"):format(continent, wx, wy)
            local possible, names, fam = {}, {}, nil
            for i = 4, #s do
                local t = data.types[s[i]]
                if t then
                    possible[t[2]] = true
                    names[t[1]] = true
                    fam = fam or t[2]
                end
            end
            local mine = Data.FindNear(mapID, x, y, NEAR_MINE)
            if mine and mine.src ~= SOURCE then
                -- one of my spots is already there: just learn the possible types
                mine.possible = mine.possible or {}
                for k in pairs(possible) do mine.possible[k] = true end
                skipped = skipped + 1
            elseif not ns.db.spots[id] then
                local list = {}
                for n in pairs(names) do table.insert(list, n) end
                table.sort(list)
                ns.db.spots[id] = {
                    id = id, m = mapID, x = x, y = y, fam = fam or "fish",
                    types = {}, val = {}, possible = possible, pnames = list,
                    src = SOURCE, created = 0,
                }
                added = added + 1
            end
        end
    end
    ns.db.sources[SOURCE] = ns.db.sources[SOURCE] or { id = SOURCE, enabled = true }
    local src = ns.db.sources[SOURCE]
    src.name, src.author, src.date = L.PREFILL_NAME, data.source or "VMaNGOS", time()
    local count = 0
    for _, sp in pairs(ns.db.spots) do if sp.src == SOURCE then count = count + 1 end end
    src.count = count
    state.prefillVersion = data.version
    state.prefillDeleted = nil
    if added > 0 then ns.Print(L.PREFILL_DONE:format(added)) end
    ns.Debug("prefill: %d added, %d already known", added, skipped)
    ns.Refresh()
    return added
end

-- Deleting the source from the Data tab: do not import it again automatically
ns.On("SOURCE_DELETED", function(id)
    if id == SOURCE then ns.db.state.prefillDeleted = true end
end)

ns.On("LOGIN", function() P.Import(false) end)
