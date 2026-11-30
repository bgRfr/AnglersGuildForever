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
-- The picture fills the window without being distorted (cropped to fit); black and white is made by the game.
-- Each window has its own setting (1.3): settings.bgWin[window] = { mode, lock }
--   mode: "random" | "color" | "bw" | "none"
--   random: one of bgR's pictures, drawn again each time the window opens and every 5 minutes, in colour or
--           black and white at random; lock = { pic, bw }: the picture the player kept (right-click)
-- The spot sheet keeps its picture of each tab (random = colour or black and white at random).
---------------------------------------------------------------------------
Look.PICS = { "pic1", "pic2", "pic3", "pic4", "pic5", "pic6" }
Look.BG_ASPECT = { cart = 0.585, swirl = 1.437, fish = 0.585, bobber = 1.088, debris = 0.576,
    pic1 = 1.327, pic2 = 1.327, pic3 = 1.327, pic4 = 1.327, pic5 = 1.327, pic6 = 1.327 }
Look.SHEET_IMAGES = { "fish", "cart", "debris", "swirl", "bobber" }
Look.SHEET_DEFAULT = { fish = "fish", debris = "debris", other = "cart" } -- picture of each tab
local PIC = {}
for _, k in ipairs(Look.PICS) do PIC[k] = true end
local REDRAW_EVERY = 5 * 60
local bgFrames = {}
-- frame -> texture / picture / window name / random picture? / black and white / drawn at
local bgTex, bgKey, bgWin, bgRandom, bgBW, bgAt = {}, {}, {}, {}, {}, {}
local lastPic

local function Win(frame)
    local s = ns.db.settings
    s.bgWin = s.bgWin or {}
    local w = bgWin[frame] or "journal"
    s.bgWin[w] = s.bgWin[w] or { mode = "random" }
    return s.bgWin[w]
end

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

-- draws again the picture (and colour / black and white) of a window; a kept picture never changes
local function Redraw(frame)
    local w = Win(frame)
    local lock = w.mode == "random" and w.lock
    if bgRandom[frame] then bgKey[frame] = (lock and lock.pic) or DrawPic() end
    if lock then
        bgBW[frame] = lock.bw and true or false
    else
        bgBW[frame] = (w.mode == "bw") or (w.mode == "random" and math.random(2) == 1)
    end
    bgAt[frame] = GetTime()
end

local function Paint(frame)
    local tex, key = bgTex[frame], bgKey[frame]
    if Win(frame).mode == "none" or not key then tex:Hide() return end
    tex:SetTexture(ns.MEDIA .. "bg_" .. key)
    if tex.SetDesaturated then tex:SetDesaturated(bgBW[frame] and true or false) end
    tex:Show()
    FitCover(frame)
end

-- Shows a picture behind a window: key = a picture name, or "random" (one of bgR's pictures);
-- window = "journal" | "options" | "search" | "sheet" (each one has its own setting)
function Look.SetBackground(frame, key, window)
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
    if window then bgWin[frame] = window end
    if key == "random" then
        if not bgRandom[frame] then bgRandom[frame] = true; Redraw(frame) end
    elseif key then
        bgRandom[frame] = nil
        if bgKey[frame] ~= key then bgKey[frame] = key; Redraw(frame) end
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
-- left-click: next mode for this window (a kept picture is let go)
function Look.NextBgMode(frame)
    local w = Win(frame)
    local i = 1
    for k, v in ipairs(MODES) do if v == w.mode then i = k end end
    w.mode = MODES[i % #MODES + 1]
    w.lock = nil
    Redraw(frame); Paint(frame)
    ns.Fire("BG_CHANGED")
end

-- right-click: keeps the picture shown now (and its colour / black and white); clicking again changes nothing
function Look.KeepBg(frame)
    local w = Win(frame)
    if w.mode ~= "random" or w.lock or not bgKey[frame] then return end
    w.lock = { pic = bgKey[frame], bw = bgBW[frame] and true or false }
    ns.Fire("BG_CHANGED")
end

function Look.BgModeText(frame)
    return ns.L.J_BG:format(ns.L["J_BG_" .. Win(frame).mode])
end

-- Small button "Background: random" of a window (left-click: random / colour / black & white / none;
-- right-click: keep the picture: the whole text is struck through)
function Look.BgButton(parent)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(140, 18)
    b.text = b:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    b.text:SetPoint("LEFT")
    b.strike = b:CreateTexture(nil, "OVERLAY")
    b.strike:SetHeight(1)
    b.strike:SetPoint("LEFT", b.text, "LEFT", -1, 0)
    b.strike:SetPoint("RIGHT", b.text, "RIGHT", 1, 0)
    b.strike:SetColorTexture(1, 0.82, 0, 0.95)
    b.text:SetTextColor(0.6, 0.63, 0.67)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    b:SetScript("OnClick", function(_, btn)
        if btn == "RightButton" then Look.KeepBg(parent) else Look.NextBgMode(parent) end
    end)
    b:SetScript("OnEnter", function(self)
        self.text:SetTextColor(1, 1, 1)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(ns.L.BG_TT, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function(self) self.text:SetTextColor(0.6, 0.63, 0.67); GameTooltip:Hide() end)
    local function paint()
        b.text:SetText(Look.BgModeText(parent))
        b.strike:SetShown(Win(parent).mode == "random" and Win(parent).lock ~= nil)
    end
    paint()
    ns.On("BG_CHANGED", paint)
    return b
end

---------------------------------------------------------------------------
-- 1.3.6: our big windows and the world map share the front: the one clicked comes in front.
-- Our windows sit on a higher display layer than the map; clicking the map puts them just under it,
-- clicking one of them brings it back to the front.
---------------------------------------------------------------------------
local STRATA = { "BACKGROUND", "LOW", "MEDIUM", "HIGH", "DIALOG", "FULLSCREEN", "FULLSCREEN_DIALOG", "TOOLTIP" }
local FRONT = "DIALOG"
local layered = {}

function Look.Front(frame)
    for _, f in ipairs(layered) do
        if f:GetFrameStrata() ~= FRONT then f:SetFrameStrata(FRONT) end
    end
    if frame and frame.Raise then frame:Raise() end
end

function Look.BehindMap()
    local map = WorldMapFrame
    if not map then return end
    local ms, below = map:GetFrameStrata(), "LOW"
    for i, s in ipairs(STRATA) do if s == ms then below = STRATA[math.max(1, i - 1)] end end
    for _, f in ipairs(layered) do
        if f:IsShown() and f:GetFrameStrata() ~= below then f:SetFrameStrata(below) end
    end
end

-- frame: one of our big windows (journal, spot sheet, search, options, import / export)
function Look.Layered(frame)
    table.insert(layered, frame)
    if frame.SetToplevel then frame:SetToplevel(true) end
    frame:HookScript("OnShow", function(self) Look.Front(self) end)
end

-- a click anywhere: the map or one of our windows comes in front (only when one is under the mouse, not both)
local clicks = CreateFrame("Frame")
local function OnClick(_, event)
    if event ~= "GLOBAL_MOUSE_DOWN" then return end
    local map = WorldMapFrame
    local overMap = map and map.IsMouseOver and map:IsShown() and map:IsMouseOver()
    local over
    for _, f in ipairs(layered) do
        if f:IsShown() and f:IsMouseOver() then over = f break end
    end
    if overMap and not over then Look.BehindMap()
    elseif over and not overMap then Look.Front(over) end
end
if C_EventUtils == nil or (C_EventUtils.IsEventValid and C_EventUtils.IsEventValid("GLOBAL_MOUSE_DOWN")) then
    pcall(clicks.RegisterEvent, clicks, "GLOBAL_MOUSE_DOWN")
end
clicks:SetScript("OnEvent", OnClick)
-- the map opened (by the player, or "Go there"): in front
ns.On("LOGIN", function()
    if WorldMapFrame and WorldMapFrame.HookScript then
        WorldMapFrame:HookScript("OnShow", function() Look.BehindMap() end)
        WorldMapFrame:HookScript("OnMouseDown", function() Look.BehindMap() end)
    end
end)
