-- Angler's Guild - compact fishing panel
-- Appears when fishing (key or cast), hides after a few minutes without fishing.
local ADDON, ns = ...
local L = ns.L
local F = ns.Fishing

local Panel = {}
ns.Panel = Panel

local frame, rows = nil, {}
local lastActivity = 0
local keyAt, shownBeforeKey = 0, false
local ACCENT = { 0.35, 0.75, 1.0 }
local LINES = { "skill", "lure", "pool", "quota", "catch", "session", "pace" }
local WIDTH = 300
local VALUE_X = 84
local VALUE_W = WIDTH - VALUE_X - 26 -- long texts wrap on two lines (the panel grows in height)
local resetRed = false

-- 1.4.1: the panel closes by itself (no fishing for a while, no water, addon off): the sound goes back to
-- normal, as if the speaker had been clicked
function Panel.AutoHide()
    if frame and frame:IsShown() then frame:Hide() end
    if ns.Sound and ns.Sound.IsActive() then ns.Sound.Restore() end
end
local function P() return ns.db.settings.panel end

local function FormatClock(seconds)
    seconds = math.max(0, math.floor(seconds))
    if seconds >= 3600 then
        return ("%d:%02d:%02d"):format(seconds / 3600, (seconds % 3600) / 60, seconds % 60)
    end
    return ("%d:%02d"):format(seconds / 60, seconds % 60)
end

---------------------------------------------------------------------------
-- Values of each line
---------------------------------------------------------------------------
local VALUES = {}

function VALUES.skill()
    local rank, maxRank, mod = F.Skill()
    if not rank then return "|cff888888—|r" end
    local total = rank + (mod or 0)
    local detail = ("%d/%d"):format(rank, maxRank)
    if mod and mod ~= 0 then detail = detail .. (" %+d"):format(mod) end -- real bonus: pole + lure
    local text = ("|cffffffff%d|r  |cff9aa4ae(%s)|r"):format(total, detail)
    local gain = F.SessionGain()                                          -- points gained this session
    if gain > 0 then text = text .. "  |cff33ff55" .. L.PANEL_LVL:format(gain) .. "|r" end
    return text
end

function VALUES.lure()
    local has, left = F.LureState()
    if not has then return "|cff888888" .. L.PANEL_NO_LURE .. "|r" end
    local color = left > 120 and "33ff55" or (left > 30 and "ffaa33" or "ff4433")
    local name = ns.db.settings.fishing.lastLure and F.ItemName(ns.db.settings.fishing.lastLure) or ""
    return ("|cff%s%s|r  |cff9aa4ae%s|r"):format(color, FormatClock(left), name)
end

-- "🐟 Banc de poissons  (bouches-noires huileux)": family first, species in grey
local GLYPH = { fish = "glyph_fish", debris = "glyph_debris", other = "glyph_other" }
local PREFIXES = { "banc de ", "banc d'", "school of ", "swarm of " }

function Panel.PoolLabel(fam, name)
    fam = fam or "fish"
    local icon = ("|T%s%s:13:13:0:0:32:32:0:32:0:32:120:200:255|t"):format(ns.MEDIA, GLYPH[fam] or GLYPH.other)
    local text = icon .. " " .. L["FAM_" .. fam .. "_LONG"]
    if name then
        local species = name
        local low = name:lower()
        for _, p in ipairs(PREFIXES) do
            if low:sub(1, #p) == p then species = name:sub(#p + 1) break end
        end
        text = text .. "  |cff9aa4ae(" .. species:lower() .. ")|r"
    end
    return text
end

-- "Type": only the family (the species is already in the "Catch" line)
function VALUES.pool()
    local cur = ns.Detection and ns.Detection.current
    if not cur then return "|cff9aa4ae" .. L.PANEL_OPEN_WATER .. "|r" end
    return Panel.PoolLabel(cur.fam, nil)
end

-- Catches in this pool. The game does not say when a pool is empty, so only the number
-- is shown, coloured like a probability of the end: green 1-3, orange 4-7, red from 8.
function VALUES.quota()
    local D = ns.Detection
    local cur = D and D.current
    if not cur then return "|cff888888—|r" end
    local n = cur.catches
    local color = n < 4 and "33ff55" or (n < 8 and "ffaa33" or "ff4433")
    return ("|cff%s%s|r"):format(color, ns.Plural(n, "N_CATCH", "N_CATCHES"))
end

-- last catch: icon + name in its quality colour
function VALUES.catch()
    local id = F.session.lastItem
    if not id then return "|cff888888—|r" end
    local name = F.ItemName(id)
    local quality = C_Item and C_Item.GetItemQualityByID and C_Item.GetItemQualityByID(id)
    local color = quality and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[quality]
    if color and color.hex then name = color.hex .. name .. "|r" end
    return ("|T%s:14:14:0:0|t %s"):format(F.ItemIcon(id), name)
end

function VALUES.session()
    local s = F.session
    local rate = s.casts > 0 and math.floor(s.catches / s.casts * 100 + 0.5) or 0
    return L.PANEL_SESSION_FMT:format(
        ns.Plural(s.casts, "N_CAST", "N_CASTS"), ns.Plural(s.catches, "N_CATCH", "N_CATCHES"), rate)
end

function VALUES.pace()
    local s = F.session
    if not s.first then return "|cff888888—|r" end
    local elapsed = math.max(1, (s.last or time()) - s.first)
    local perHour = math.floor(s.catches / (elapsed / 3600) + 0.5)
    if elapsed < 60 then perHour = 0 end
    return L.PANEL_PACE_FMT:format(perHour, FormatClock(elapsed))
end

---------------------------------------------------------------------------
-- Speaker (movie sound mode) with its volume popup
---------------------------------------------------------------------------
local volPopup

local function UpdateSpeaker()
    if not frame then return end
    local on = ns.Sound.IsActive()
    frame.speaker.icon:SetTexture(ns.MEDIA .. (on and "speaker_on" or "speaker_off"))
    if on then
        frame.speaker.icon:SetVertexColor(0.3, 1, 0.45)
    else
        frame.speaker.icon:SetVertexColor(0.75, 0.78, 0.82)
    end
    if volPopup and volPopup:IsShown() then
        volPopup.busy = true
        volPopup.slider:SetValue(1 - ns.db.settings.sound.fishVolume)
        volPopup.busy = false
        volPopup.text:SetText(math.floor(ns.db.settings.sound.fishVolume * 100 + 0.5) .. " %")
    end
end

local function BuildVolumePopup(anchor)
    volPopup = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    volPopup:SetSize(44, 140)
    volPopup:SetPoint("TOPLEFT", anchor, "TOPRIGHT", 6, 0)
    volPopup:SetFrameStrata("DIALOG")
    volPopup:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    volPopup:SetBackdropColor(0.05, 0.06, 0.08, 0.95)
    volPopup:SetBackdropBorderColor(0.25, 0.30, 0.36, 1)
    local sl = CreateFrame("Slider", nil, volPopup, "BackdropTemplate")
    sl:SetOrientation("VERTICAL")
    sl:SetSize(16, 100)
    sl:SetPoint("TOP", 0, -10)
    sl:SetMinMaxValues(0, 1) -- top = 100 %
    sl:SetValueStep(0.05)
    sl:SetBackdrop({
        bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
        edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
        tile = true, tileSize = 8, edgeSize = 8,
        insets = { left = 3, right = 3, top = 6, bottom = 6 },
    })
    sl:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Vertical")
    sl:SetScript("OnValueChanged", function(_, v)
        if volPopup.busy then return end
        ns.Sound.SetFishVolume(1 - v)
    end)
    sl:EnableMouseWheel(true)
    sl:SetScript("OnMouseWheel", function(_, d) ns.Sound.SetFishVolume(ns.db.settings.sound.fishVolume + d * 0.05) end)
    volPopup.slider = sl
    volPopup.text = volPopup:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    volPopup.text:SetPoint("BOTTOM", 0, 8)
    volPopup:Hide()
end

---------------------------------------------------------------------------
-- Frame
---------------------------------------------------------------------------
local function IconButton(parent, texture, size)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(size, size)
    b.icon = b:CreateTexture(nil, "ARTWORK")
    b.icon:SetAllPoints()
    b.icon:SetTexture(texture)
    local hl = b:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(1, 1, 1, 0.12)
    return b
end

local function SavePosition()
    local point, _, relPoint, x, y = frame:GetPoint()
    P().point = { point, relPoint, x, y }
end

local function Build()
    frame = CreateFrame("Frame", "OndursShoalsPanel", UIParent, "BackdropTemplate")
    frame:SetSize(WIDTH, 40)
    frame:SetFrameStrata("MEDIUM")
    frame:SetClampedToScreen(true)
    frame:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    frame:SetBackdropColor(0.04, 0.05, 0.07, 0.88)
    frame:SetBackdropBorderColor(0.22, 0.26, 0.31, 1)
    frame:EnableMouse(true)
    frame:SetMovable(true)
    frame:RegisterForDrag("LeftButton")
    frame:SetScript("OnDragStart", function(self) if not P().locked then self:StartMoving() end end)
    frame:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); SavePosition() end)
    frame:Hide()

    local title = frame:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("TOPLEFT", 10, -8)
    title:SetText("ANGLER'S GUILD")
    title:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])

    local function Tip(btn, line1, line2)
        btn:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(line1, 1, 1, 1)
            if line2 then GameTooltip:AddLine(line2, 0.7, 0.7, 0.7, true) end
            GameTooltip:Show()
        end)
        btn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    end

    -- close = end of the session (counters back to 0)
    local close = IconButton(frame, ns.MEDIA .. "cross", 12)
    close:SetPoint("TOPRIGHT", -7, -8)
    close.icon:SetVertexColor(0.7, 0.72, 0.76)
    close:SetScript("OnClick", function()
        F.NewSession()
        frame:Hide()
    end)
    Tip(close, L.PANEL_CLOSE, L.PANEL_CLOSE_HELP)

    local reset = IconButton(frame, ns.MEDIA .. "reset", 16)
    reset:SetPoint("RIGHT", close, "LEFT", -9, 0)
    reset.icon:SetVertexColor(0.75, 0.78, 0.82)
    reset:SetScript("OnClick", function()
        F.NewSession()
        resetRed = false
        Panel.UpdateReset()
    end)
    reset:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L.PANEL_RESET, 1, 1, 1)
        if resetRed then GameTooltip:AddLine(L.PANEL_RESET_RED, 1, 0.4, 0.3, true) end
        GameTooltip:AddLine(L.PANEL_RESET_HELP, 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    reset:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.reset = reset

    local speaker = IconButton(frame, ns.MEDIA .. "speaker_off", 18)
    speaker:SetPoint("RIGHT", reset, "LEFT", -8, 0)
    speaker:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    speaker:SetScript("OnClick", function(self, btn)
        if btn == "RightButton" then
            if not volPopup then BuildVolumePopup(self) end
            volPopup:SetShown(not volPopup:IsShown())
            UpdateSpeaker()
        else
            ns.Sound.Toggle()
        end
    end)
    speaker:EnableMouseWheel(true)
    speaker:SetScript("OnMouseWheel", function(_, d)
        ns.Sound.SetFishVolume(ns.db.settings.sound.fishVolume + d * 0.05)
        if GameTooltip:IsOwned(speaker) then speaker:GetScript("OnEnter")(speaker) end
    end)
    speaker:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(ns.Sound.IsActive() and L.SOUND_TT_ON or L.SOUND_TT_OFF, 1, 1, 1)
        GameTooltip:AddLine(L.SOUND_TT_VOLUME:format(math.floor(ns.db.settings.sound.fishVolume * 100 + 0.5)), 0.3, 1, 0.45)
        GameTooltip:AddLine(L.SOUND_TT_HELP, 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    speaker:SetScript("OnLeave", function() GameTooltip:Hide() end)
    frame.speaker = speaker

    local book = IconButton(frame, ns.MEDIA .. "book", 18)
    book:SetPoint("RIGHT", speaker, "LEFT", -8, 0)

    -- discreet "⇄ Layer" text button (only when LayerSwap is installed)
    local layer = CreateFrame("Button", nil, frame)
    layer:SetSize(66, 20)
    layer:SetPoint("RIGHT", book, "LEFT", -8, 0)
    layer:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    layer.text = layer:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    layer.text:SetPoint("RIGHT")
    -- green so that it stands out a little (icon + text)
    layer.text:SetText("|T" .. ns.MEDIA .. "swap:16:16:0:0:32:32:0:32:0:32:70:220:110|t " .. L.LS_BUTTON)
    layer.text:SetTextColor(0.3, 0.85, 0.45)
    layer:SetScript("OnClick", function(_, btn)
        -- 1.0: click = the LayerSwap window (its "Swap layer" button works every time), right-click = quick swap
        if btn == "RightButton" then ns.LayerSwap.Swap() else ns.LayerSwap.Panel() end
    end)
    layer:SetScript("OnEnter", function(self)
        self.text:SetTextColor(0.5, 1, 0.6)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L.LS_TT_TITLE, 1, 1, 1)
        GameTooltip:AddLine(L.LS_TT_LEFT, 0.8, 0.8, 0.8)
        GameTooltip:AddLine(L.LS_TT_RIGHT, 0.8, 0.8, 0.8)
        if ns.Layer then
            if not ns.Layer.Readable() then
                GameTooltip:AddLine(L.LAYER_HIDDEN, 0.7, 0.7, 0.7, true)
            else
                GameTooltip:AddLine(ns.Layer.current and L.LAYER_TT:format(ns.Layer.Text(), ns.Layer.current) or L.LAYER_UNKNOWN, 0.3, 1, 0.45, true)
            end
        end
        if not ns.LayerSwap.Available() then GameTooltip:AddLine(L.LS_MISSING, 1, 0.5, 0.4, true) end
        local h = ns.LayerSwap.Hosting()
        if h ~= nil then GameTooltip:AddLine(L.LS_TT_HOST:format(h and "|cff33ff55ON|r" or "|cff999999OFF|r"), 0.8, 0.8, 0.8) end
        GameTooltip:AddLine(L.LS_TT_CREDIT, 0.5, 0.5, 0.5, true)
        GameTooltip:Show()
    end)
    layer:SetScript("OnLeave", function(self) self.text:SetTextColor(0.3, 0.85, 0.45); GameTooltip:Hide() end)
    -- the current layer, small and centred under the button ("B", "?" when not read yet)
    layer.letter = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    layer.letter:SetPoint("TOP", layer, "BOTTOM", 4, 0)
    layer.letter:SetTextColor(0.3, 0.85, 0.45)
    frame.layer = layer
    book.icon:SetVertexColor(0.75, 0.78, 0.82)
    book:SetScript("OnClick", function() ns.Journal.Toggle() end)
    book:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L.PANEL_JOURNAL, 1, 1, 1)
        GameTooltip:Show()
    end)
    book:SetScript("OnLeave", function() GameTooltip:Hide() end)

    for i, key in ipairs(LINES) do
        local r = {}
        r.label = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        r.label:SetTextColor(0.6, 0.63, 0.67)
        r.label:SetJustifyH("LEFT")
        r.value = frame:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        r.value:SetJustifyH("LEFT")
        r.value:SetWidth(VALUE_W)
        if r.value.SetWordWrap then r.value:SetWordWrap(true) end
        r.label:SetText(L["PANEL_" .. key:upper()])
        rows[key] = r
    end

    -- small icon at the end of the lure line: change the lure
    local swap = IconButton(frame, ns.MEDIA .. "swap", 13)
    swap.icon:SetVertexColor(0.35, 0.75, 1)
    swap:SetScript("OnClick", function() if ns.LureChoice then ns.LureChoice.Show() end end)
    Tip(swap, L.PANEL_CHANGE_LURE)
    rows.lure.swap = swap

    -- mouse over the last catch: the game tooltip of the item
    local catchHover = CreateFrame("Frame", nil, frame)
    catchHover:SetScript("OnEnter", function(self)
        local id = F.session.lastItem
        if not id then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(id)
        GameTooltip:Show()
    end)
    catchHover:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows.catch.hover = catchHover

    -- click on the "Type" line: in the pool <-> open water (when the addon is wrong)
    local poolClick = CreateFrame("Button", nil, frame)
    poolClick:SetScript("OnClick", function() if ns.Detection then ns.Detection.ToggleInPool() end end)
    poolClick:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L.PANEL_TYPE_TT, 1, 1, 1)
        GameTooltip:AddLine(L.PANEL_TYPE_TT2, 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    poolClick:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows.pool.hover = poolClick

    local elapsed = 0
    frame:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed < 0.5 then return end
        elapsed = 0
        Panel.UpdateValues()
        if not F.IsChanneling() and GetTime() - lastActivity > P().autoHide * 60 then
            Panel.AutoHide()
        end
    end)
end

-- Places the visible lines (a long value takes two lines, the panel grows in height)
function Panel.Arrange()
    if not frame then return end
    local p = P()
    local y = -36 -- room for the layer letter under the header
    for _, key in ipairs(LINES) do
        local r = rows[key]
        if p.lines[key] then
            r.label:ClearAllPoints()
            r.label:SetPoint("TOPLEFT", 10, y)
            r.value:ClearAllPoints()
            r.value:SetPoint("TOPLEFT", VALUE_X, y)
            r.label:Show(); r.value:Show()
            local h = math.max(14, math.ceil(r.value:GetStringHeight() or 14))
            if r.swap then
                r.swap:ClearAllPoints()
                r.swap:SetPoint("TOPRIGHT", frame, "TOPRIGHT", -8, y + 1)
                r.swap:Show()
            end
            if r.hover then
                r.hover:ClearAllPoints()
                r.hover:SetPoint("TOPLEFT", VALUE_X, y)
                r.hover:SetSize(VALUE_W, h)
                r.hover:Show()
            end
            y = y - h - 2
        else
            r.label:Hide(); r.value:Hide()
            if r.swap then r.swap:Hide() end
            if r.hover then r.hover:Hide() end
        end
    end
    frame:SetHeight(-y + 6)
end

-- Applies scale / transparency / position
function Panel.Layout()
    if not frame then return end
    local p = P()
    Panel.Arrange()
    frame:SetScale(p.scale)
    frame:SetAlpha(p.alpha)
    frame:ClearAllPoints()
    if p.point then
        frame:SetPoint(p.point[1], UIParent, p.point[2], p.point[3], p.point[4])
    else
        frame:SetPoint("CENTER", UIParent, "CENTER", 260, -120)
    end
end

function Panel.UpdateValues()
    if not (frame and frame:IsShown()) then return end
    if ns.Layer then frame.layer.letter:SetText(ns.Layer.Text()) end
    for _, key in ipairs(LINES) do
        if P().lines[key] then rows[key].value:SetText(VALUES[key]()) end
    end
    Panel.Arrange()
    UpdateSpeaker()
end

-- The ↺ arrow turns red when a new pool starts (the player decides to start a new session or not)
function Panel.UpdateReset()
    if not (frame and frame.reset) then return end
    if resetRed then
        frame.reset.icon:SetVertexColor(1, 0.25, 0.2)
    else
        frame.reset.icon:SetVertexColor(0.75, 0.78, 0.82)
    end
end

function Panel.OnPoolChanged()
    if F.session.catches > 1 then resetRed = true end
    Panel.UpdateReset()
end

function Panel.Show()
    if not (ns.IsEnabled() and P().enabled) then return end
    if not frame then Build(); Panel.Layout() end
    -- the button is always there (it shows the layer); clicking needs LayerSwap
    frame.layer:Show()
    lastActivity = GetTime()
    frame:Show()
    Panel.UpdateValues()
end

function Panel.ShowFromKey()
    shownBeforeKey = frame and frame:IsShown() or false
    keyAt = GetTime()
    Panel.Show()
end

-- No water in front of the player: the panel opened by this key press closes again
function Panel.OnCastFailed()
    if frame and not shownBeforeKey and GetTime() - keyAt < 2 then Panel.AutoHide() end
end

function Panel.IsShown() return frame ~= nil and frame:IsShown() end

function Panel.Toggle()
    if frame and frame:IsShown() then frame:Hide() else Panel.Show() end
end

function Panel.ResetPosition()
    P().point = nil
    Panel.Layout()
end

ns.On("FISHING_UPDATE", function()
    lastActivity = GetTime()
    Panel.UpdateValues()
end)
ns.On("SOUND_UPDATE", UpdateSpeaker)
ns.On("LAYER_CHANGED", function() Panel.UpdateValues() end)
ns.On("REFRESH", function()
    if not frame then return end
    Panel.Layout()
    if not (ns.IsEnabled() and P().enabled) then Panel.AutoHide() end
    Panel.UpdateValues()
end)
