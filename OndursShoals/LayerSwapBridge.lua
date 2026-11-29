-- Ondur's Shoals - bridge to the LayerSwap addon (by Adam5288), if installed.
-- LayerSwap does the layer change itself (a host with LayerSwap invites you and you join his layer).
-- We only call the two public functions it gives for its own key bindings: no code of LayerSwap
-- is copied (its licence forbids it), and it works with every LayerSwap user.
local ADDON, ns = ...
local L = ns.L

local LS = {}
ns.LayerSwap = LS

function LS.Available()
    return type(_G.LayerSwap_SwapKey) == "function" and type(_G.LayerSwap_PanelKey) == "function"
end

-- Ask a LayerSwap host to take us to another layer
function LS.Swap()
    if not LS.Available() then ns.Print(L.LS_MISSING) return end
    local ok, err = pcall(_G.LayerSwap_SwapKey)
    if not ok then ns.Debug("LayerSwap swap: %s", tostring(err)) end
end

-- Open / close the LayerSwap window
function LS.Panel()
    if not LS.Available() then ns.Print(L.LS_MISSING) return end
    local ok, err = pcall(_G.LayerSwap_PanelKey)
    if not ok then ns.Debug("LayerSwap panel: %s", tostring(err)) end
end

-- Hosting state shown in the tooltip (true / false / nil = unknown)
function LS.Hosting()
    local db = _G.LayerSwapDB
    if type(db) == "table" and type(db.hosting) == "boolean" then return db.hosting end
    return nil
end
