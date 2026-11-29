-- Angler's Guild - bridge to the LayerSwap addon (by Adam5288), if installed.
-- LayerSwap does the layer change itself (a host with LayerSwap invites you and you join his layer).
-- We only call the two public functions it gives for its own key bindings: no code of LayerSwap
-- is copied (its licence forbids it), and it works with every LayerSwap user.
local ADDON, ns = ...
local L = ns.L

local LS = {}
ns.LayerSwap = LS

local function Loaded()
    if C_AddOns and C_AddOns.IsAddOnLoaded then return C_AddOns.IsAddOnLoaded("LayerSwap") end
    if IsAddOnLoaded then return IsAddOnLoaded("LayerSwap") end
    return false
end

-- Its key-binding functions, or else its slash command /ls ("swap", "" = window)
local function Slash(msg)
    local fn = SlashCmdList and SlashCmdList["LAYERSWAP"]
    if type(fn) ~= "function" then return false end
    local ok, err = pcall(fn, msg)
    if not ok then ns.Debug("LayerSwap /ls %s: %s", msg, tostring(err)) end
    return true
end

function LS.Available()
    return type(_G.LayerSwap_SwapKey) == "function"
        or (SlashCmdList and type(SlashCmdList["LAYERSWAP"]) == "function")
        or Loaded()
end

function LS.Describe()
    return ("LayerSwap: loaded=%s, SwapKey=%s, PanelKey=%s, /ls=%s"):format(tostring(Loaded()),
        type(_G.LayerSwap_SwapKey), type(_G.LayerSwap_PanelKey), type(SlashCmdList and SlashCmdList["LAYERSWAP"]))
end

-- Ask a LayerSwap host to take us to another layer
function LS.Swap()
    if type(_G.LayerSwap_SwapKey) == "function" then
        local ok, err = pcall(_G.LayerSwap_SwapKey)
        if not ok then ns.Debug("LayerSwap swap: %s", tostring(err)) end
    elseif not Slash("swap") then
        ns.Print(L.LS_MISSING)
    end
end

-- Open / close the LayerSwap window
function LS.Panel()
    if type(_G.LayerSwap_PanelKey) == "function" then
        local ok, err = pcall(_G.LayerSwap_PanelKey)
        if not ok then ns.Debug("LayerSwap panel: %s", tostring(err)) end
    elseif not Slash("") then
        ns.Print(L.LS_MISSING)
    end
end

-- Hosting state shown in the tooltip (true / false / nil = unknown)
function LS.Hosting()
    local db = _G.LayerSwapDB
    if type(db) == "table" and type(db.hosting) == "boolean" then return db.hosting end
    return nil
end
