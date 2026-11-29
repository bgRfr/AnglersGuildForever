-- Angler's Guild - shared look of a spot (used by the world map and the minimap)
local ADDON, ns = ...
local Look = {}
ns.Look = Look

local GLYPH = {
    fish = "glyph_fish",
    debris = "glyph_debris",
    other = "glyph_other",
}

function Look.Color(status)
    local c = ns.db.settings.colors[status] or ns.DEFAULT_COLORS[status] or ns.DEFAULT_COLORS.unverified
    return c.r, c.g, c.b
end

function Look.ColorHex(status)
    local r, g, b = Look.Color(status)
    return ("|cff%02x%02x%02x"):format(r * 255, g * 255, b * 255)
end

-- Creates the textures of a circle on any frame (pin or minimap icon).
function Look.Build(frame)
    if frame.osBuilt then return end
    frame.osBuilt = true
    local M = ns.MEDIA
    frame.Fill = frame.Fill or frame:CreateTexture(nil, "BACKGROUND")
    frame.Ring = frame.Ring or frame:CreateTexture(nil, "ARTWORK")
    frame.Icon = frame.Icon or frame:CreateTexture(nil, "OVERLAY")
    frame.Cross = frame.Cross or frame:CreateTexture(nil, "OVERLAY")
    frame.Dot = frame.Dot or frame:CreateTexture(nil, "OVERLAY")
    frame.Glow = frame.Glow or frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    frame.Glow:SetTexture(M .. "glow")
    frame.Glow:ClearAllPoints()
    frame.Glow:SetPoint("CENTER")
    frame.Fill:SetTexture(M .. "fill")
    frame.Ring:SetTexture(M .. "ring")
    frame.Cross:SetTexture(M .. "cross")
    frame.Dot:SetTexture(M .. "dot")
    for _, t in ipairs({ frame.Fill, frame.Ring, frame.Cross, frame.Dot }) do
        t:ClearAllPoints()
        t:SetAllPoints(frame)
    end
    frame.Icon:ClearAllPoints()
    frame.Icon:SetPoint("CENTER")
end

-- mode: "ring" (zoomed zone map / minimap) or "dot" (continent map)
-- opts: { size, fillAlpha, ringAlpha, showIcon, dotSize }
-- An active search highlights matching spots (halo) and dims the others.
function Look.Apply(frame, spot, mode, opts)
    Look.Build(frame)
    local status = ns.Data.Status(spot)
    local r, g, b = Look.Color(status)

    frame.Fill:Hide(); frame.Ring:Hide(); frame.Icon:Hide(); frame.Cross:Hide(); frame.Dot:Hide()
    frame.Glow:Hide()

    local role = ns.Search and ns.Search.Role(spot)
    frame:SetAlpha(role == "dim" and ns.db.settings.search.dimAlpha or 1)
    if role == "hit" then
        local hr, hg, hb = Look.Color("highlight")
        local base = (mode == "dot") and opts.dotSize or opts.size
        frame.Glow:SetSize(base * 2, base * 2)
        frame.Glow:SetVertexColor(hr, hg, hb, 0.9)
        frame.Glow:Show()
    end

    if mode == "dot" then
        frame:SetSize(opts.dotSize, opts.dotSize)
        frame.Dot:SetVertexColor(r, g, b, 1)
        frame.Dot:Show()
        return
    end

    local size = opts.size
    if spot.water then size = math.floor(size * 1.5 + 0.5) end -- a wide spot
    frame:SetSize(size, size)

    if status == "deleted" then
        frame.Cross:SetVertexColor(r, g, b, 0.9)
        frame.Cross:Show()
        return
    end

    frame.Fill:SetVertexColor(r, g, b, spot.approx and opts.fillAlpha * 0.5 or opts.fillAlpha)
    frame.Fill:Show()
    frame.Ring:SetTexture(ns.MEDIA .. (spot.approx and "ring_dashed" or "ring"))
    frame.Ring:SetVertexColor(r, g, b, opts.ringAlpha or 0.95)
    frame.Ring:Show()

    if opts.showIcon and size >= 14 and not spot.water then
        frame.Icon:SetTexture(ns.MEDIA .. (GLYPH[spot.fam] or GLYPH.other))
        local isz = math.floor(size * 0.45 + 0.5)
        frame.Icon:SetSize(isz, isz)
        frame.Icon:SetVertexColor(r, g, b, 0.85)
        frame.Icon:Show()
    end
end

---------------------------------------------------------------------------
-- Tooltip lines for one spot
---------------------------------------------------------------------------
function Look.TooltipLines(tt, spot, compact)
    local L = ns.L
    local status = ns.Data.Status(spot)
    if spot.water then -- 1.3: orange circle
        if compact then
            tt:AddDoubleLine("• " .. L.WATER_TITLE, ns.Plural(spot.n or 0, "N_CATCH", "N_CATCHES"), 1, 1, 1, Look.Color("water"))
            return
        end
        tt:AddLine(L.WATER_TITLE, Look.Color("water"))
        tt:AddLine(L.WATER_SUB, 0.8, 0.8, 0.8, true)
        tt:AddLine(L.WATER_COUNT:format(ns.Plural(spot.n or 0, "N_CATCH", "N_CATCHES")), 1, 1, 1)
        tt:AddLine(("%s  %.1f, %.1f"):format(ns.Data.ZoneName(spot.m), spot.x * 100, spot.y * 100), 0.5, 0.5, 0.5)
        return
    end
    local title = spot.tname or L["FAM_" .. (spot.fam or "other") .. "_LONG"]
    if compact then
        tt:AddDoubleLine("• " .. title, L["STATUS_" .. status], 1, 1, 1, Look.Color(status))
        return
    end
    tt:AddLine(title, 1, 1, 1)
    tt:AddLine(L["STATUS_" .. status], Look.Color(status))
    local who = ns.Data.ValidatorsText(spot)
    if who then tt:AddLine(who, 0.8, 0.8, 0.8, true) end
    if spot.seen then
        tt:AddLine(L.LAST_SEEN:format(ns.FormatAge(time() - spot.seen)), 0.7, 0.7, 0.7)
    else
        tt:AddLine(L.NEVER_SEEN, 0.7, 0.7, 0.7)
    end
    tt:AddLine(("%s  %.1f, %.1f"):format(ns.Data.ZoneName(spot.m), spot.x * 100, spot.y * 100), 0.5, 0.5, 0.5)
    if spot.approx then tt:AddLine(L.APPROX, 1, 0.65, 0.2, true) end
    if spot.possible then
        local list = {}
        for _, fam in ipairs(ns.FAMILIES) do
            if spot.possible[fam] then table.insert(list, L["FAM_" .. fam .. "_LONG"]) end
        end
        if #list > 0 then tt:AddLine(L.POSSIBLE:format(table.concat(list, ", ")), 0.6, 0.8, 1, true) end
    end
    if spot.src == "prefill" then tt:AddLine(L.PREFILL_TT, 0.6, 0.6, 0.6, true) end
end

---------------------------------------------------------------------------
-- Background pictures of the windows (journal, options, search, spot sheet)
-- The picture fills the window without being distorted (cropped to fit).
-- settings.bgMode: "random" | "color" | "bw" | "none" (one setting for every window)
-- 1.3: the journal, options and search show one of bgR's pictures ("random"), drawn again each time the
-- window opens and every 5 minutes while it stays open; in "random" mode, colour or black and white too.
---------------------------------------------------------------------------
Look.PICS = { "pic1", "pic2", "pic3", "pic4", "pic5", "pic6" }
Look.BG_ASPECT = { cart = 1.152, swirl = 1.437, fish = 1.281, bobber = 1.088, debris = 1.304,
    pic1 = 1.327, pic2 = 1.327, pic3 = 1.327, pic4 = 1.327, pic5 = 1.327, pic6 = 1.327 }
Look.SHEET_IMAGES = { "fish", "cart", "debris", "swirl", "bobber" }
Look.SHEET_DEFAULT = { fish = "fish", debris = "debris", other = "cart" } -- picture of each tab
local PIC = {}
for _, k in ipairs(Look.PICS) do PIC[k] = true end
local REDRAW_EVERY = 5 * 60
local bgFrames = {}
local bgTex, bgKey, bgRandom, bgBW, bgAt = {}, {}, {}, {}, {} -- frame -> texture / picture / random? / b&w / drawn at
local lastPic

local function FitCover(frame)
    local t = bgTex[frame]
    local key = bgKey[frame]
    local w, h = frame:GetWidth(), frame:GetHeight()
    if not (t and key and w and h and w > 0 and h > 0) then return end
    local a, f = Look.BG_ASPECT[key] or 1, w / h
    if f > a then
        local frac = a / f
        t:SetTexCoord(0, 1, (1 - frac) / 2, 1 - (1 - frac) / 2)
    else
        local frac = f / a
        t:SetTexCoord((1 - frac) / 2, 1 - (1 - frac) / 2, 0, 1)
    end
end

-- one of the pictures, never the same twice in a row
local function DrawPic()
    local k
    repeat k = Look.PICS[math.random(#Look.PICS)] until k ~= lastPic or #Look.PICS < 2
    lastPic = k
    return k
end

local function Mode() return ns.db.settings.bgMode or "random" end

-- draws again the picture (and colour / black and white) of a "random" window;
-- a picture fixed by the player (right-click on the button) never changes
local function Redraw(frame)
    local lock = ns.db.settings.bgLock
    if bgRandom[frame] then bgKey[frame] = (lock and lock.pic) or DrawPic() end
    if lock and Mode() == "random" then
        bgBW[frame] = lock.bw and true or false
    else
        bgBW[frame] = (Mode() == "bw") or (Mode() == "random" and math.random(2) == 1)
    end
    bgAt[frame] = GetTime()
end


local function Paint(frame)
    local tex, key = bgTex[frame], bgKey[frame]
    if Mode() == "none" or not key then tex:Hide() return end
    if PIC[key] then
        tex:SetTexture(ns.MEDIA .. "bg_" .. key)
        if tex.SetDesaturated then tex:SetDesaturated(bgBW[frame] and true or false) end
    else
        -- the pictures of the spot sheet have their own black and white file
        if tex.SetDesaturated then tex:SetDesaturated(false) end
        tex:SetTexture(ns.MEDIA .. "bg_" .. key .. "_" .. (bgBW[frame] and "bw" or "color"))
    end
    tex:Show()
    FitCover(frame)
end

-- Shows a picture behind a window: `key` = a picture name, or "random" (one of bgR's pictures)
function Look.SetBackground(frame, key)
    local tex = bgTex[frame]
    if not tex then
        tex = frame:CreateTexture(nil, "BACKGROUND", nil, 1)
        tex:SetPoint("TOPLEFT", 1, -1)
        tex:SetPoint("BOTTOMRIGHT", -1, 1)
        bgTex[frame] = tex
        frame:HookScript("OnSizeChanged", FitCover)
        -- a new picture each time the window opens
        frame:HookScript("OnShow", function(self) Redraw(self); Paint(self) end)
        table.insert(bgFrames, frame)
    end
    if key == "random" then
        if not bgRandom[frame] then bgRandom[frame] = true; Redraw(frame) end
    elseif key then
        bgRandom[frame] = nil
        bgKey[frame] = key
        bgBW[frame] = (Mode() == "bw") or (Mode() == "random" and math.random(2) == 1)
    end
    Paint(frame)
end

-- every 5 minutes, the open windows change their picture
local ticker = CreateFrame("Frame")
local acc = 0
ticker:SetScript("OnUpdate", function(_, dt)
    acc = acc + dt
    if acc < 10 then return end
    acc = 0
    for _, f in ipairs(bgFrames) do
        if f:IsShown() and GetTime() - (bgAt[f] or 0) >= REDRAW_EVERY then Redraw(f); Paint(f) end
    end
end)

local MODES = { "random", "color", "bw", "none" }
function Look.NextBgMode()
    local cur = Mode()
    local i = 1
    for k, v in ipairs(MODES) do if v == cur then i = k end end
    ns.db.settings.bgMode = MODES[i % #MODES + 1]
    for _, f in ipairs(bgFrames) do Redraw(f); Paint(f) end
    ns.Fire("BG_CHANGED")
end

-- right-click on the button: keeps the picture of this window (and its colour / black and white) everywhere
function Look.ToggleBgLock(frame)
    local s = ns.db.settings
    if s.bgLock then
        s.bgLock = nil
    elseif bgKey[frame] and PIC[bgKey[frame]] then
        s.bgLock = { pic = bgKey[frame], bw = bgBW[frame] and true or false }
    end
    for _, f in ipairs(bgFrames) do Redraw(f); Paint(f) end
    ns.Fire("BG_CHANGED")
end

function Look.BgModeText()
    return ns.L.J_BG:format(ns.L["J_BG_" .. Mode()])
end

-- Small button "Background: random" (left-click: random / colour / black & white / none;
-- right-click: keep the picture). A kept picture: the word "random" is struck through.
function Look.BgButton(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(130, 18)
    b.text = b:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT")
    b.word = b:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    b.word:SetPoint("LEFT", b.text, "RIGHT", 0, 0)
    b.strike = b:CreateTexture(nil, "OVERLAY")
    b.strike:SetHeight(1)
    b.strike:SetPoint("LEFT", b.word, "LEFT", -1, 0)
    b.strike:SetPoint("RIGHT", b.word, "RIGHT", 1, 0)
    b.strike:SetColorTexture(1, 0.82, 0, 0.95)
    local function color(r, g, bl) b.text:SetTextColor(r, g, bl); b.word:SetTextColor(r, g, bl) end
    color(0.6, 0.63, 0.67)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", function(_, btn)
        if btn == "RightButton" then Look.ToggleBgLock(parent) else Look.NextBgMode() end
    end)
    b:SetScript("OnEnter", function(self)
        color(1, 1, 1)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(ns.L.BG_TT, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() color(0.6, 0.63, 0.67); GameTooltip:Hide() end)
    local function paint()
        local full = Look.BgModeText()
        local word = ns.L["J_BG_" .. Mode()]
        b.text:SetText(full:sub(1, #full - #word))
        b.word:SetText(word)
        b.strike:SetShown(ns.db.settings.bgLock ~= nil and Mode() == "random")
    end
    paint()
    ns.On("BG_CHANGED", paint)
    return b
end
