-- Angler's Guild - default settings
-- Every visual value lives here so it is easy to tweak during tests.
-- Most of them can also be changed in game (/os).
local ADDON, ns = ...

ns.VERSION = "1.3.11"
ns.DB_VERSION = 2
ns.MEDIA = "Interface\\AddOns\\AnglersGuildForever\\Media\\"

ns.FAMILIES = { "fish", "debris", "other" }
-- small red cross usable inside texts
ns.CROSS_ICON = "|T" .. ns.MEDIA .. "cross:12:12:0:0:64:64:0:64:0:64:255:60:50|t"
-- small icons for the menus
local function Icon(file, r, g, b) return ("|T%s%s:14:14:0:0:32:32:0:32:0:32:%d:%d:%d|t"):format(ns.MEDIA, file, r, g, b) end
ns.ICON_SEARCH = Icon("magnifier", 120, 200, 255)
ns.ICON_GEAR = Icon("gear", 200, 200, 210)
ns.ICON_PLUS = Icon("plus", 60, 230, 90)
ns.ICON_BOOK = Icon("book", 120, 200, 255)

ns.DEFAULT_COLORS = {
    fished     = { r = 0.20, g = 1.00, b = 0.25 }, -- bright green: I fished in it
    manual     = { r = 0.05, g = 0.55, b = 0.15 }, -- dark green: I validated it by hand
    others     = { r = 0.62, g = 0.92, b = 0.30 }, -- light green: fished by another player (detected by his addon)
    unverified = { r = 0.85, g = 0.92, b = 1.00 }, -- neutral: known, not seen by me
    water      = { r = 1.00, g = 0.55, b = 0.12 }, -- orange: wide spot, open water (outside the pools)
    low        = { r = 1.00, g = 0.20, b = 0.15 }, -- red: doubtful (low community score, v0.6)
    deleted    = { r = 1.00, g = 0.15, b = 0.10 }, -- red cross: deleted by me
    highlight  = { r = 1.00, g = 0.82, b = 0.20 }, -- halo of search results
}

ns.DEFAULTS = {
    enabled = true,
    debug = false,
    language = "auto",
    autoArrange = true,     -- 1.3.4: windows and map placed by the addon (sheet, "Go there"); false = I place them
    tutoHidden = 0,         -- version of the tutorial the player chose not to see again      -- "auto" (game language) | "frFR" | "enUS"
    worldmap = {
        show = true,
        size = 22,          -- circle size in pixels at the default zoom
        fillAlpha = 0.22,   -- opacity of the inner veil (0 = fully transparent)
        ringAlpha = 0.95,
        showIcon = true,
        continentDots = true,
        water = true,       -- 1.3: orange circles "wide spot, open water"
        dotSize = 9,
        zoomMin = 0.75,     -- scale when the zone map is zoomed out
        zoomMax = 1.6,      -- scale when the zone map is fully zoomed in
        button = { x = nil, y = nil }, -- saved position (fraction of the map), nil = default
    },
    minimap = {
        show = true,
        size = 14,
        fillAlpha = 0.25,
        button = true,      -- logo button on the minimap edge
        buttonAngle = 200,  -- position of that button around the minimap (degrees)
    },
    showDeleted = false,
    -- 0.6: sharing between players (guild + group + hidden public channel)
    sync = { enabled = true, public = true, guild = true, group = true, anonymous = false, ignore = {} },
    bgMode = "random",      -- (before 1.3-beta4: one setting for every window)
    -- background picture of each window: mode "random" | "color" | "bw" | "none", lock = picture kept
    bgWin = { journal = { mode = "random" }, options = { mode = "random" }, search = { mode = "random" }, sheet = { mode = "random" } },
    sheetImages = { fish = "fish", debris = "debris", other = "cart" }, -- picture of each tab of the spot sheet
    market = { autoScan = true, share = true }, -- 1.1: auction house prices read when it opens, shared
    detectSeen = true,      -- pools seen (mouse-over / soft target) update the known spots
    seenCreate = true,      -- ... and create new spots "to confirm" (approximate position)
    search = {
        dimAlpha = 0.4,     -- opacity of the spots that do not match an active search
        clearOnClose = true, -- closing the search window clears the search
    },
    -- A spot is considered true by default. It only becomes "doubtful" (red)
    -- when its community score drops under the threshold WITH enough votes. (v0.6)
    reliability = {
        threshold = 0.30,
        minVotes = 5,
    },
    colors = nil, -- filled from DEFAULT_COLORS on load

    -- 0.2a: one-key fishing, fishing panel, movie sound mode
    fishing = {
        keyActive = true,   -- the fishing key is bound
        key = nil,          -- e.g. "RIGHT"; set in the options ("Fishing" tab)
        equipPole = true,   -- first press equips the fishing pole from the bags
        rememberLure = false, -- no lure left: put the last lure again without asking (else: choice window)
        softInteract = true,-- adjusts the "interact" settings so the key can reel in the bobber
        lastLure = nil,     -- item ID of the last lure used
    },
    panel = {
        enabled = true,
        autoHide = 3,       -- minutes without fishing before the panel hides
        scale = 1.0,
        alpha = 0.92,
        locked = false,
        point = nil,        -- saved position
        lines = { skill = true, lure = true, pool = true, quota = true, catch = true, session = true, pace = true },
    },
    sound = {
        fishVolume = 1.0,   -- volume of the bobber splash (sound effects) in movie mode
        othersLevel = 0.03, -- music / ambience / dialogs in movie mode (very low, not muted)
    },
}

-- Fishing lures of Classic (item ID -> skill bonus, duration in minutes).
-- The real values are always shown by the game tooltip.
ns.LURES = {
    [6529] = { bonus = 25, min = 10 },  -- Shiny Bauble / Babiole brillante
    [6530] = { bonus = 50, min = 10 },  -- Nightcrawlers / Vers de terre
    [6811] = { bonus = 50, min = 10 },  -- Aquadynamic Fish Lens / Lentille aquadynamique
    [6532] = { bonus = 75, min = 10 },  -- Bright Baubles / Babioles brillantes
    [7307] = { bonus = 75, min = 10 },  -- Flesh Eating Worm / Ver mangeur de chair
    [6533] = { bonus = 100, min = 5 },  -- Aquadynamic Fish Attractor / Attracteur de poissons
}

ns.FISHING_SPELL = 7620 -- "Fishing" (the highest known rank is cast by name)

-- Fishing level of each zone in the original game (area ID -> base skill), from the CMaNGOS
-- database table skill_fishing_base_level. No fish gets away from base + 95 ("Région niv.").
-- Forever's new zones are not in it (shown "?").
-- 1.2: levels of the zones that only exist on Forever (zone name -> skill with which nothing gets away),
-- filled with what bgR gives (until then: /os niveau in game, or an estimate)
ns.FOREVER_ZONE_LEVELS = {
}

ns.ZONE_FISHING_BASE = {
    [1] = -70, [8] = 130, [10] = 55, [11] = 55, [12] = -70, [14] = -70, [15] = 130, [16] = 205,
    [17] = -20, [28] = 205, [33] = 130, [36] = 130, [38] = -20, [40] = -20, [41] = 330, [44] = 55,
    [45] = 130, [46] = 330, [47] = 205, [85] = -70, [130] = -20, [139] = 330, [141] = -70, [148] = -20,
    [215] = -70, [267] = 55, [297] = 205, [331] = 55, [357] = 205, [361] = 205, [400] = 130, [405] = 130,
    [406] = 55, [440] = 205, [490] = 205, [493] = 205, [618] = 330, [718] = -20, [719] = -20, [796] = 130,
    [1112] = 330, [1222] = 330, [1227] = 330, [1377] = 330, [1417] = 205, [1497] = -20, [1519] = -20,
    [1537] = -20, [1581] = -20, [1637] = -20, [1638] = -20, [1657] = -20, [1977] = 330, [2017] = 330,
    [2057] = 330, [2100] = 205, [3140] = 330,
}
