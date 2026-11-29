-- Ondur's Shoals - current layer of the player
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

local function Read(unit)
    if not UnitExists or not UnitExists(unit) then return end
    if UnitIsPlayer and UnitIsPlayer(unit) then return end
    local ok, guid = pcall(UnitGUID, unit)
    if not ok or type(guid) ~= "string" then return end -- protected value in combat: ignored
    local id = Layer.FromGUID(guid)
    if id and id ~= Layer.current then
        local old = Layer.current
        Layer.current = id
        ns.Debug("layer %s -> %s (%s)", tostring(old), id, Layer.Letter(id))
        ns.Fire("LAYER_CHANGED", id, old)
    end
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
        ns.Fire("LAYER_CHANGED", nil)
    elseif event == "UPDATE_MOUSEOVER_UNIT" then
        Read("mouseover")
    elseif event == "PLAYER_TARGET_CHANGED" then
        Read("target")
    elseif event == "NAME_PLATE_UNIT_ADDED" then
        Read(a1)
    end
end)
