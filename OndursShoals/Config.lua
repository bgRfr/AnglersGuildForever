-- Ondur's Shoals - default settings
-- Every visual value lives here so it is easy to tweak during tests.
-- Most of them can also be changed in game (/os).
local ADDON, ns = ...

ns.VERSION = "0.1.0"
ns.MEDIA = "Interface\\AddOns\\OndursShoals\\Media\\"

ns.FAMILIES = { "fish", "debris", "other" }

ns.DEFAULT_COLORS = {
    fished     = { r = 0.20, g = 1.00, b = 0.25 }, -- bright green: I fished in it
    manual     = { r = 0.05, g = 0.55, b = 0.15 }, -- dark green: I validated it by hand
    unverified = { r = 0.85, g = 0.92, b = 1.00 }, -- neutral: known, not seen by me
    low        = { r = 1.00, g = 0.20, b = 0.15 }, -- red: low community score (v0.6)
    deleted    = { r = 1.00, g = 0.15, b = 0.10 }, -- red cross: deleted by me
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
        buttonCorner = "TOPRIGHT",
    },
    minimap = {
        show = true,
        size = 14,
        fillAlpha = 0.25,
    },
    showDeleted = false,
    colors = nil, -- filled from DEFAULT_COLORS on load
}
