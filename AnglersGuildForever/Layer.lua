-- Angler's Guild - current layer of the player
-- The layer is read from the GUID of the creatures around (mouse-over, target, name plates):
-- "Creature-0-<server>-<instance>-<zone>-<npc>-<spawn>". On Forever the <server> part tells
-- the layer (measured by the LayerSwap author: two players on one layer share it).
-- The long numbers change after a maintenance, so they get short letters A, B, C... in the
-- order they are met, reset at each connection.
local ADDON, ns = ...
local L = ns.L

local Layer = {}
ns.Layer = Layer
-- 1.3.11: since game build 71037 (20 Nov 2026) every creature of WoW Forever carries a number of its own in its
-- GUID (checked by bgR in game: 4 creatures, 4 numbers in both parts): the layer cannot be read any more.
-- On those builds the reading is off and no letter is shown (the Layer button still works with LayerSwap).
Layer.UNREADABLE_BUILD = 71037
function Layer.Readable()
    if Layer.readable == nil then
        Layer.readable = true
        if type(GetBuildInfo) == "function" then
            local ok, _, build, _, toc = pcall(GetBuildInfo)
            if ok and (tonumber(toc) or 0) >= 16000 and (tonumber(toc) or 0) < 20000
                and (tonumber(build) or 0) >= Layer.UNREADABLE_BUILD then
                Layer.readable = false
            end
        end
    end
    return Layer.readable
end
Layer.current = nil -- layer id (string), nil = not read yet

local function State()
    ns.db.state.layers = ns.db.state.layers or { letters = {}, count = 0 }
    return ns.db.state.layers
end

function Layer.Letter(id)
    if not id then return "?" end
    local st = State()
    if not st.letters[id] then
        -- A, B, ... Z, then A again (the layer that had this letter loses it)
        st.count = st.count % 26 + 1
        local letter = string.char(64 + st.count)
        for other, l in pairs(st.letters) do
            if l == letter then st.letters[other] = nil end
        end
        st.letters[id] = letter
    end
    return st.letters[id]
end

-- Layer id from a creature GUID, or nil (players, pets, objects...)
-- "Creature-0-<server>-<instance>-<zone>-<npc>-<spawn>": on Forever it is not certain which part tells the
-- layer (1.3.8 showed every creature with another <server>). 1.3.10: both candidates are read, and the part
-- that is the same on the creatures around wins (see Vote).
local FIELDS = { server = 3, zone = 5 }
function Layer.Parts(guid)
    if type(guid) ~= "string" then return nil end
    local p = { strsplit("-", guid) }
    if p[1] ~= "Creature" and p[1] ~= "Vehicle" then return nil end
    local out = {}
    for name, i in pairs(FIELDS) do
        local v = p[i]
        if v and v ~= "" and v ~= "0" then out[name] = v end
    end
    return next(out) and out or nil
end

function Layer.FromGUID(guid)
    local parts = Layer.Parts(guid)
    return parts and parts[Layer.field or "server"] or nil
end

-- 1.3.8: one creature alone is not enough (some creatures carry another number without any layer change):
-- the layer changes only when at least 3 different creatures seen in the last 2 minutes agree, and they are
-- more than the ones agreeing with the current layer.
local WINDOW, NEEDED, FIRST_NEEDED = 120, 3, 2
local seen = {} -- [creature GUID] = { parts = { server = .., zone = .. }, t = time }

local function Vote()
    local now = GetTime()
    local counts = { server = {}, zone = {} }
    local total = 0
    for guid, v in pairs(seen) do
        if now - v.t > WINDOW then
            seen[guid] = nil
        else
            total = total + 1
            for name, val in pairs(v.parts) do counts[name][val] = (counts[name][val] or 0) + 1 end
        end
    end
    -- the part where the creatures agree the most is the layer
    local field, best, bestN = nil, nil, 0
    for name, c in pairs(counts) do
        for val, n in pairs(c) do
            if n > bestN or (n == bestN and name == Layer.field) then field, best, bestN = name, val, n end
        end
    end
    if not field then return end
    if Layer.field ~= field and bestN >= FIRST_NEEDED then
        ns.Debug("layer: read from the %s part of the creatures (%d agree)", field, bestN)
        Layer.field = field
        ns.db.state.layerField = field
    end
    local cur = Layer.current and (counts[Layer.field or field][Layer.current] or 0) or 0
    local need = Layer.current and NEEDED or FIRST_NEEDED
    if best and field == (Layer.field or field) and best ~= Layer.current and bestN >= need and bestN > cur then
        local old = Layer.current
        Layer.current = best
        ns.Debug("layer %s -> %s (%s), %d creatures agree", tostring(old), best, Layer.Letter(best), bestN)
        ns.Fire("LAYER_CHANGED", best, old)
    end
end
Layer._Vote, Layer._seen = Vote, seen -- tests

local function Read(unit)
    if not Layer.Readable() then return end
    if not UnitExists or not UnitExists(unit) then return end
    if UnitIsPlayer and UnitIsPlayer(unit) then return end
    local ok, guid = pcall(UnitGUID, unit)
    if not ok or type(guid) ~= "string" or ns.IsSecret(guid) then return end -- protected value: ignored
    local parts = Layer.Parts(guid)
    if not parts then return end
    seen[guid] = { parts = parts, t = GetTime() }
    Vote()
end

function Layer.Text()
    if not Layer.Readable() then return "" end
    return Layer.current and Layer.Letter(Layer.current) or "" -- 1.3.12: nothing when unknown
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("UPDATE_MOUSEOVER_UNIT")
ev:RegisterEvent("PLAYER_TARGET_CHANGED")
ev:RegisterEvent("NAME_PLATE_UNIT_ADDED")
ev:SetScript("OnEvent", function(_, event, a1, a2)
    if event == "PLAYER_ENTERING_WORLD" then
        -- new connection: the letters start again (the numbers may have changed)
        if a1 == true then ns.db.state.layers = { letters = {}, count = 0 } end
        Layer.field = Layer.field or ns.db.state.layerField
        Layer.current = nil -- a loading screen may change the layer: read it again
        for k in pairs(seen) do seen[k] = nil end
        ns.Fire("LAYER_CHANGED", nil)
    elseif event == "UPDATE_MOUSEOVER_UNIT" then
        Read("mouseover")
    elseif event == "PLAYER_TARGET_CHANGED" then
        Read("target")
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        Read(a1)
    end
end)
