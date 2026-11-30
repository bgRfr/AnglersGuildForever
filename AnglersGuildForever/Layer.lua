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
function Layer.FromGUID(guid)
    if type(guid) ~= "string" then return nil end
    local kind, _, server = strsplit("-", guid)
    if kind ~= "Creature" and kind ~= "Vehicle" then return nil end
    if not server or server == "" or server == "0" then return nil end
    return server
end

-- 1.3.8: one creature alone is not enough (some creatures carry another number without any layer change):
-- the layer changes only when at least 3 different creatures seen in the last 2 minutes agree, and they are
-- more than the ones agreeing with the current layer.
local WINDOW, NEEDED, FIRST_NEEDED = 120, 3, 2
local seen = {} -- [creature GUID] = { id = layer id, t = time }

local function Vote()
    local now, counts = GetTime(), {}
    for guid, v in pairs(seen) do
        if now - v.t > WINDOW then seen[guid] = nil else counts[v.id] = (counts[v.id] or 0) + 1 end
    end
    local best, bestN = nil, 0
    for id, n in pairs(counts) do if n > bestN then best, bestN = id, n end end
    local cur = Layer.current and (counts[Layer.current] or 0) or 0
    local need = Layer.current and NEEDED or FIRST_NEEDED
    if best and best ~= Layer.current and bestN >= need and bestN > cur then
        local old = Layer.current
        Layer.current = best
        ns.Debug("layer %s -> %s (%s), %d creatures agree", tostring(old), best, Layer.Letter(best), bestN)
        ns.Fire("LAYER_CHANGED", best, old)
    end
end
Layer._Vote, Layer._seen = Vote, seen -- tests

local function Read(unit)
    if not UnitExists or not UnitExists(unit) then return end
    if UnitIsPlayer and UnitIsPlayer(unit) then return end
    local ok, guid = pcall(UnitGUID, unit)
    if not ok or type(guid) ~= "string" then return end -- protected value in combat: ignored
    local id = Layer.FromGUID(guid)
    if not id then return end
    seen[guid] = { id = id, t = GetTime() }
    Vote()
end

function Layer.Text()
    return Layer.current and Layer.Letter(Layer.current) or "?"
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
