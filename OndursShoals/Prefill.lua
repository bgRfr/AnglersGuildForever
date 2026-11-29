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

-- Continent maps of the original world (0 = Eastern Kingdoms, 1 = Kalimdor)
local CONTINENT_MAP = { [0] = 1415, [1] = 1414 }

local function IsZone(info)
    local T = Enum and Enum.UIMapType
    return info and T and info.mapType and info.mapType >= T.Zone
end

-- World position -> (zone mapID, x, y), using the same maths as the minimap circles.
-- swap: the database stores (x, y) in the other order than this client.
local function ToMap(continent, a, b, swap)
    local cont = CONTINENT_MAP[continent]
    local wx, wy = a, b
    if swap then wx, wy = b, a end
    local cx, cy = ns.Geo.FromWorld(cont, wx, wy)
    if not cx or cx < 0 or cx > 1 or cy < 0 or cy > 1 then return nil end
    local zone = C_Map.GetMapInfoAtPosition and C_Map.GetMapInfoAtPosition(cont, cx, cy)
    if not (zone and zone.mapID ~= cont and IsZone(zone)) then
        -- pools out at sea are often just outside the zone drawing: look around a little
        zone = nil
        for _, r in ipairs({ 0.004, 0.008, 0.015 }) do
            for _, d in ipairs({ { r, 0 }, { -r, 0 }, { 0, r }, { 0, -r }, { r, r }, { -r, -r }, { r, -r }, { -r, r } }) do
                local z = C_Map.GetMapInfoAtPosition(cont, cx + d[1], cy + d[2])
                if z and z.mapID ~= cont and IsZone(z) then zone = z break end
            end
            if zone then break end
        end
        if not zone then return nil end
    end
    -- the zone level (not a city district or a sub-map)
    local T = Enum.UIMapType
    while zone and zone.mapType and zone.mapType > T.Zone and zone.parentMapID do
        zone = C_Map.GetMapInfo(zone.parentMapID)
    end
    if not zone then return nil end
    local x, y = ns.Geo.FromWorld(zone.mapID, wx, wy)
    if not x or x < 0 or x > 1 or y < 0 or y > 1 then return nil end
    return zone.mapID, x, y
end

-- Which order of the world coordinates works on this client? The one that puts the most
-- spawn points inside a zone wins. Returns swap (true/false), or nil + reason.
local function DetectSwap(data)
    if not (C_Map and C_Map.GetWorldPosFromMapPos and C_Map.GetMapInfoAtPosition) then
        return nil, "API"
    end
    for c, m in pairs(CONTINENT_MAP) do
        if not ns.Geo.GetBasis(m) then return nil, "MAP" .. m end
    end
    local ok = { [false] = 0, [true] = 0 }
    for i = 1, math.min(#data.spawns, 120) do
        local s = data.spawns[i]
        for _, swap in ipairs({ false, true }) do
            if ToMap(s[1], s[2], s[3], swap) then ok[swap] = ok[swap] + 1 end
        end
    end
    ns.Debug("prefill: order test %d (x, y) / %d (y, x)", ok[false], ok[true])
    if ok[false] == 0 and ok[true] == 0 then return nil, "ZONE" end
    return ok[true] > ok[false]
end

function P.Import(force)
    local data = OndursShoals_PrefillData
    if not data then return 0 end
    local state = ns.db.state
    if not force and (state.prefillVersion == data.version or state.prefillDeleted) then return 0 end
    local swap, why = DetectSwap(data)
    if swap == nil then
        ns.Print(L.PREFILL_FAIL:format(why or "?"))
        return 0
    end
    local added, skipped, failed = 0, 0, 0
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
        else
            failed = failed + 1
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
    ns.Debug("prefill: %d added, %d already known, %d outside any zone", added, skipped, failed)
    if added == 0 and skipped == 0 then ns.Print(L.PREFILL_FAIL:format("0/" .. #data.spawns)) end
    ns.Refresh()
    return added
end

-- Deleting the source from the Data tab: do not import it again automatically
ns.On("SOURCE_DELETED", function(id)
    if id == SOURCE then ns.db.state.prefillDeleted = true end
end)

ns.On("LOGIN", function() P.Import(false) end)
