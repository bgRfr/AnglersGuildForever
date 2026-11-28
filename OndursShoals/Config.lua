-- Ondur's Shoals - default settings
-- Every visual value lives here so it is easy to tweak during tests.
-- Most of them can also be changed in game (/os).
local ADDON, ns = ...

ns.VERSION = "0.1.1"
ns.DB_VERSION = 2
ns.MEDIA = "Interface\\AddOns\\OndursShoals\\Media\\"

ns.FAMILIES = { "fish", "debris", "other" }
-- small red cross usable inside texts
ns.CROSS_ICON = "|T" .. ns.MEDIA .. "cross:12:12:0:0:64:64:0:64:0:64:255:60:50|t"

ns.DEFAULT_COLORS = {
    fished     = { r = 0.20, g = 1.00, b = 0.25 }, -- bright green: I fished in it
    manual     = { r = 0.05, g = 0.55, b = 0.15 }, -- dark green: I validated it by hand
    unverified = { r = 0.85, g = 0.92, b = 1.00 }, -- neutral: known, not seen by me
    low        = { r = 1.00, g = 0.20, b = 0.15 }, -- red: doubtful (low community score, v0.6)
    deleted    = { r = 1.00, g = 0.15, b = 0.10 }, -- red cross: deleted by me
    highlight  = { r = 1.00, g = 0.82, b = 0.20 }, -- halo of search results
}

ns.DEFAULTS = {
    enabled = true,
    debug = false,
    worldmap = {
        show = true,
        size = 22,          -- circle size in pixels at the default zoom
        fillAlpha = 0.22,   -- opacity of the inner veil (0 = fully transparent)
        ringAlpha = 0.95,
        showIcon = true,
        continentDots = true,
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
    search = {
        dimAlpha = 0.25,    -- opacity of the spots that do not match an active search
    },
    -- A spot is considered true by default. It only becomes "doubtful" (red)
    -- when its community score drops under the threshold WITH enough votes. (v0.6)
    reliability = {
        threshold = 0.30,
        minVotes = 5,
    },
    colors = nil, -- filled from DEFAULT_COLORS on load
}
