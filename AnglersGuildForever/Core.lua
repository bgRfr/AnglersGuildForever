-- Angler's Guild - core: saved variables, events, slash commands, on/off
local ADDON, ns = ...
local L = ns.L

OndursShoals = ns -- global handle, handy for /dump and other addons

---------------------------------------------------------------------------
-- Utilities
---------------------------------------------------------------------------
local PREFIX = "|cff33ccaaAngler's Guild|r: "

function ns.Print(fmt, ...)
    local msg = select("#", ...) > 0 and fmt:format(...) or fmt
    DEFAULT_CHAT_FRAME:AddMessage(PREFIX .. msg)
end

-- 1.4.1: the game can hand protected ("secret") values to addons (names, GUIDs): they must not be read
function ns.IsSecret(v)
    return issecretvalue ~= nil and issecretvalue(v) and true or false
end

function ns.Debug(fmt, ...)
    if ns.db and ns.db.settings.debug then
        local msg = select("#", ...) > 0 and fmt:format(...) or tostring(fmt)
        DEFAULT_CHAT_FRAME:AddMessage("|cff888888[OS debug]|r " .. msg)
    end
end

local function CopyDefaults(src, dst)
    if type(dst) ~= "table" then dst = {} end
    for k, v in pairs(src) do
        if type(v) == "table" then
            dst[k] = CopyDefaults(v, dst[k])
        elseif dst[k] == nil then
            dst[k] = v
        end
    end
    return dst
end
ns.CopyDefaults = CopyDefaults

function ns.FormatAge(seconds)
    seconds = math.max(0, seconds or 0)
    if seconds < 60 then return L.T_SEC:format(seconds) end
    if seconds < 3600 then return L.T_MIN:format(math.floor(seconds / 60)) end
    if seconds < 86400 then return L.T_HOUR:format(math.floor(seconds / 3600)) end
    return L.T_DAY:format(math.floor(seconds / 86400))
end

-- "1 spot" / "3 spots": picks the singular or plural text
function ns.Plural(n, one, many)
    return L[n == 1 and one or many]:format(n)
end

function ns.PlayerName()
    local name = UnitName("player")
    return name or "?"
end

---------------------------------------------------------------------------
-- Tiny callback system so modules can react to data / setting changes
---------------------------------------------------------------------------
local callbacks = {}
function ns.On(event, fn)
    callbacks[event] = callbacks[event] or {}
    table.insert(callbacks[event], fn)
end
function ns.Fire(event, ...)
    local list = callbacks[event]
    if not list then return end
    for _, fn in ipairs(list) do
        local ok, err = pcall(fn, ...)
        if not ok then geterrorhandler()(err) end
    end
end

-- Call whenever a setting or a spot changes: every display refreshes.
function ns.Refresh()
    ns.Fire("REFRESH")
end

---------------------------------------------------------------------------
-- Enable / disable everything (/os on, /os off)
---------------------------------------------------------------------------
function ns.IsEnabled()
    return ns.db and ns.db.settings.enabled
end

function ns.SetEnabled(on)
    ns.db.settings.enabled = on and true or false
    ns.Print(on and L.MSG_ON or L.MSG_OFF)
    ns.Refresh()
end

---------------------------------------------------------------------------
-- Slash commands
---------------------------------------------------------------------------
local FAMILY_WORDS = {
    fish = "fish", poisson = "fish",
    debris = "debris", ["débris"] = "debris", wreckage = "debris", epave = "debris",
    other = "other", autre = "other",
}

local function SlashHandler(msg)
    local cmd, arg = (msg or ""):lower():match("^%s*(%S*)%s*(.-)%s*$")
    if cmd == "on" then
        ns.SetEnabled(true)
    elseif cmd == "off" then
        ns.SetEnabled(false)
    elseif cmd == "add" then
        ns.AddSpotAtPlayer(FAMILY_WORDS[arg] or "fish")
    elseif cmd == "undo" or cmd == "annuler" then
        ns.History.Undo()
    elseif cmd == "redo" or cmd == "retablir" or cmd == "rétablir" then
        ns.History.Redo()
    elseif cmd == "panel" or cmd == "panneau" then
        ns.Panel.Toggle()
    elseif cmd == "sound" or cmd == "son" then
        ns.Sound.Toggle()
    elseif cmd == "layer" or cmd == "couche" then
        ns.Print(ns.LayerSwap.Describe())
        ns.LayerSwap.Swap()
    elseif cmd == "import" then
        ns.Prefill.Import(true)
    elseif cmd == "zones" then -- 1.2: zones without a known fishing level
        local list = ns.Data.ZonesWithoutLevel()
        if #list == 0 then ns.Print(L.ZONES_ALL_KNOWN) end
        for _, z in ipairs(list) do
            ns.Print(L.ZONES_LINE:format(z.name or "?", z.mapID, z.estimate and L.ZONE_LVL_EST:format(z.estimate) or "?"))
        end
    elseif cmd == "niveau" or cmd == "level" then -- /os niveau 150: level of the zone where I am
        local n = tonumber(arg)
        local mapID = ns.Geo.PlayerPos()
        if mapID and n then
            ns.db.zoneLevels = ns.db.zoneLevels or {}
            ns.db.zoneLevels[mapID] = n > 0 and n or nil
            ns.Print(L.ZONE_LVL_SET:format(ns.Data.ZoneName(mapID), n))
            ns.Refresh()
        else
            ns.Print(L.ZONE_LVL_USAGE)
        end
    elseif cmd == "tuto" or cmd == "tutorial" or cmd == "tutoriel" then
        ns.Tutorial.Show(1)
    elseif cmd == "journal" then
        ns.Journal.Toggle()
    elseif cmd == "search" or cmd == "recherche" then
        ns.Search.Open()
    elseif cmd == "stats" then
        local total, mine, deleted = ns.Data.Counts()
        ns.Print(L.MSG_STATS, total, mine, deleted)
    elseif cmd == "debug" then
        ns.db.settings.debug = not ns.db.settings.debug
        ns.Print(L.MSG_DEBUG, ns.db.settings.debug and "ON" or "OFF")
    elseif cmd == "help" or cmd == "?" then
        for _, line in ipairs(L.HELP) do ns.Print(line) end
    else
        ns.OpenOptions()
    end
end

SLASH_ONDURSSHOALS1 = "/os"
SLASH_ONDURSSHOALS2 = "/ondursshoals"
SLASH_ONDURSSHOALS3 = "/ag"           -- Angler's Guild
SLASH_ONDURSSHOALS4 = "/anglersguild"
SlashCmdList.ONDURSSHOALS = SlashHandler

---------------------------------------------------------------------------
-- Saved data upgrades between versions (spots are never lost)
---------------------------------------------------------------------------
function ns.Migrate(db)
    if db.dbVersion < 2 then
        -- 0.1.0 -> 0.1.1: every spot gets a source, the button corner becomes a free position
        for _, spot in pairs(db.spots) do
            spot.src = spot.src or "me"
            spot.val = spot.val or {}
            spot.types = spot.types or { [spot.fam or "fish"] = 1 }
        end
        if db.settings.worldmap then db.settings.worldmap.buttonCorner = nil end
        db.dbVersion = 2
    end
    -- 0.4.3: the fish picture is the first choice of the spot sheet; dimmed spots less pale
    if not db.state.v043 then
        db.settings.sheetImage = nil -- replaced by one picture per tab (sheetImages)
        if db.settings.search and db.settings.search.dimAlpha == 0.25 then db.settings.search.dimAlpha = 0.4 end
        db.state.v043 = true
    end
    -- 0.4.2: the journal background setting becomes common to every window
    if db.settings.journalBg then
        db.settings.bgMode = db.settings.journalBg
        db.settings.journalBg = nil
    end
end

---------------------------------------------------------------------------
-- Startup
---------------------------------------------------------------------------
local frame = CreateFrame("Frame")
frame:RegisterEvent("ADDON_LOADED")
frame:RegisterEvent("PLAYER_LOGIN")
frame:SetScript("OnEvent", function(_, event, arg1)
    if event == "ADDON_LOADED" and arg1 == ADDON then
        -- 0.6.2: the folder became "AnglersGuildForever": the saved file of the old "OndursShoals" folder is not read
        -- any more. Empty data -> tell how to get it back (once).
        if OndursShoalsDB == nil then ns.freshDB = true end
        OndursShoalsDB = OndursShoalsDB or {}
        local db = OndursShoalsDB
        db.dbVersion = db.dbVersion or 1
        db.settings = CopyDefaults(ns.DEFAULTS, db.settings)
        db.settings.colors = CopyDefaults(ns.DEFAULT_COLORS, db.settings.colors)
        db.spots = db.spots or {}
        db.sources = db.sources or {}
        db.state = db.state or {}     -- temporary states (movie sound mode, interact settings)
        db.catches = db.catches or {} -- fishing log (loot statistics, v0.3)
        db.stats = db.stats or { casts = 0, zoneCasts = {} } -- casts counted since 0.3
        db.settings.panel.lines = CopyDefaults(ns.DEFAULTS.panel.lines, db.settings.panel.lines)
        ns.db = db
        -- language chosen in the options ("auto" = game language), then the texts set at load time
        if ns.ApplyLanguage then ns.ApplyLanguage(db.settings.language) end
        BINDING_NAME_ONDURSSHOALS_UNDO = L.BIND_UNDO
        BINDING_NAME_ONDURSSHOALS_REDO = L.BIND_REDO
        BINDING_NAME_ONDURSSHOALS_SEARCH = L.BIND_SEARCH
        ns.Migrate(db)
        -- 1.3: the pictures change at random (colour / black and white too) unless the player chose otherwise
        if not db.state.bgRandom13 then
            db.state.bgRandom13 = true
            if db.settings.bgMode == "color" then db.settings.bgMode = "random" end
        end
        -- 1.3-beta4: one background setting per window (from the common one)
        if not db.state.bgWin13 then
            db.state.bgWin13 = true
            for _, w in pairs(db.settings.bgWin) do w.mode = db.settings.bgMode or "random"; w.lock = nil end
        end
        ns.Fire("DB_READY")
    elseif event == "PLAYER_LOGIN" then
        ns.Fire("LOGIN")
        ns.Print(L.MSG_LOADED, ns.VERSION)
        if not ns.IsEnabled() then ns.Print(L.MSG_OFF) end
        if ns.freshDB then ns.Print(L.MSG_OLD_DATA) end
    end
end)
