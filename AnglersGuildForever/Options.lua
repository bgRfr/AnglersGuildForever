-- Angler's Guild - options panel with tabs
-- (Game Menu > Options > AddOns > Angler's Guild, or /os)
local ADDON, ns = ...
local L = ns.L
local Data = ns.Data

local panel = CreateFrame("Frame", "OndursShoalsOptionsPanel")
local optWin -- 1.3: our own options window (see ns.OpenOptions)
panel.name = "Angler's Guild"
panel:Hide()
local refreshers = {}
local category

local function S() return ns.db.settings end
local function RunRefreshers() for _, fn in ipairs(refreshers) do fn() end end

---------------------------------------------------------------------------
-- Small widget helpers (built by hand to work on every client version)
---------------------------------------------------------------------------
local function SoonTooltip(frame, text)
    frame.soonText = text
    if frame.SetMotionScriptsWhileDisabled then frame:SetMotionScriptsWhileDisabled(true) end
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L.SOON, 1, 0.82, 0)
        if self.soonText then GameTooltip:AddLine(self.soonText, 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Header(parent, text, x, y)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetText(text)
    local line = parent:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(0.2, 0.8, 0.67, 0.4)
    line:SetSize(300, 1)
    line:SetPoint("TOPLEFT", fs, "BOTTOMLEFT", 0, -3)
    return y - 30
end

local function Text(parent, text, x, y, template)
    local fs = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    fs:SetPoint("TOPLEFT", x, y)
    fs:SetJustifyH("LEFT")
    fs:SetText(text or "")
    return fs
end

local function Check(parent, text, x, y, get, set)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    cb:SetPoint("TOPLEFT", x, y)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    fs:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    fs:SetText(text)
    fs:SetWidth(290)
    fs:SetJustifyH("LEFT")
    cb:SetScript("OnClick", function(self)
        set(self:GetChecked() and true or false)
        ns.Refresh()
    end)
    table.insert(refreshers, function() cb:SetChecked(get()) end)
    return y - 28, cb
end

local function Slider(parent, text, x, y, minV, maxV, step, fmt, get, set)
    local label = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    label:SetPoint("TOPLEFT", x + 4, y)
    local sl = CreateFrame("Slider", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
    sl:SetOrientation("HORIZONTAL")
    sl:SetSize(220, 16)
    sl:SetPoint("TOPLEFT", x + 4, y - 18)
    sl:SetMinMaxValues(minV, maxV)
    sl:SetValueStep(step)
    if sl.SetObeyStepOnDrag then sl:SetObeyStepOnDrag(true) end
    if sl.SetBackdrop then
        sl:SetBackdrop({
            bgFile = "Interface\\Buttons\\UI-SliderBar-Background",
            edgeFile = "Interface\\Buttons\\UI-SliderBar-Border",
            tile = true, tileSize = 8, edgeSize = 8,
            insets = { left = 3, right = 3, top = 6, bottom = 6 },
        })
    end
    sl:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Horizontal")
    sl:EnableMouseWheel(true)
    sl:SetScript("OnMouseWheel", function(self, delta)
        if self:IsEnabled() then self:SetValue(self:GetValue() + delta * step) end
    end)
    local busy = false
    local function fmtv(v) return type(fmt) == "function" and fmt(v) or fmt:format(v) end
    local function paint(v) label:SetText(text .. " : |cffffffff" .. fmtv(v) .. "|r") end
    sl:SetScript("OnValueChanged", function(self, v)
        v = math.floor(v / step + 0.5) * step
        paint(v)
        if busy then return end
        set(v)
        ns.Refresh()
    end)
    table.insert(refreshers, function()
        busy = true
        sl:SetValue(get())
        paint(get())
        busy = false
    end)
    sl.label = label
    return y - 48, sl
end

local function Button(parent, text, x, y, width, onClick)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(width or 160, 22)
    b:SetPoint("TOPLEFT", x + 2, y)
    b:SetText(text)
    if onClick then b:SetScript("OnClick", onClick) end
    return y - 30, b
end

local function OpenColorPicker(c, onChange)
    local prev = { r = c.r, g = c.g, b = c.b }
    local function apply()
        local r, g, b = ColorPickerFrame:GetColorRGB()
        c.r, c.g, c.b = r, g, b
        onChange()
    end
    local function cancel()
        c.r, c.g, c.b = prev.r, prev.g, prev.b
        onChange()
    end
    if ColorPickerFrame.SetupColorPickerAndShow then
        ColorPickerFrame:SetupColorPickerAndShow({ r = c.r, g = c.g, b = c.b, swatchFunc = apply, cancelFunc = cancel })
    else
        ColorPickerFrame.func = apply
        ColorPickerFrame.cancelFunc = cancel
        ColorPickerFrame.hasOpacity = false
        ColorPickerFrame:SetColorRGB(c.r, c.g, c.b)
        ShowUIPanel(ColorPickerFrame)
    end
end

local function ColorSwatch(parent, key, x, y)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(22, 22)
    b:SetPoint("TOPLEFT", x + 2, y)
    local ring = b:CreateTexture(nil, "ARTWORK")
    ring:SetAllPoints()
    ring:SetTexture(ns.MEDIA .. "ring")
    local fill = b:CreateTexture(nil, "BACKGROUND")
    fill:SetAllPoints()
    fill:SetTexture(ns.MEDIA .. "fill")
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    fs:SetPoint("LEFT", b, "RIGHT", 8, 0)
    fs:SetText(L["OPT_COL_" .. key])
    local function paint()
        local c = S().colors[key]
        ring:SetVertexColor(c.r, c.g, c.b, 1)
        fill:SetVertexColor(c.r, c.g, c.b, 0.35)
    end
    b:SetScript("OnClick", function()
        OpenColorPicker(S().colors[key], function() paint(); ns.Refresh() end)
    end)
    table.insert(refreshers, paint)
    return y - 28
end

---------------------------------------------------------------------------
-- Pages
---------------------------------------------------------------------------
local pages, tabs = {}, {}
local currentTab = 1
local COL2 = 360

local function BuildGeneral(p)
    local x, y = 0, 0
    y = Header(p, L.OPT_GENERAL, x, y)
    y = Check(p, L.OPT_ENABLED, x, y,
        function() return S().enabled end,
        function(v) S().enabled = v; ns.Print(v and L.MSG_ON or L.MSG_OFF) end)
    y = Check(p, L.OPT_SHOW_DELETED, x, y,
        function() return S().showDeleted end, function(v) S().showDeleted = v end)
    y = Check(p, L.OPT_SEARCH_CLEAR_CLOSE, x, y,
        function() return S().search.clearOnClose end, function(v) S().search.clearOnClose = v end)
    -- fishing key on / off (green / grey)
    local _, keyBtn = Button(p, "", x, y - 2, 300, function()
        local f = S().fishing
        f.keyActive = not f.keyActive
        ns.Refresh()
    end)
    local function PaintKey()
        local f = S().fishing
        local keyName = f.key and (GetBindingText and GetBindingText(f.key) or f.key) or L.KEY_UNSET
        keyBtn:SetText(L.OPT_KEY_TOGGLE:format(keyName,
            f.keyActive and "|cff33ff55ON|r" or "|cff999999OFF|r"))
    end
    table.insert(refreshers, PaintKey)
    keyBtn:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L.OPT_KEY_TOGGLE_TT, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    keyBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
    y = y - 38
    y = Header(p, L.OPT_RELIABILITY, x, y)
    local note = Text(p, L.OPT_RELIABILITY_NOTE, x + 4, y, "GameFontHighlightSmall")
    note:SetWidth(310)
    y = y - 44
    local sl
    y, sl = Slider(p, L.OPT_RELIABILITY_THRESHOLD, x, y, 0.05, 0.8, 0.05,
        function(v) return ("%d %%"):format(math.floor(v * 100 + 0.5)) end,
        function() return S().reliability.threshold end,
        function(v) S().reliability.threshold = v; ns.Refresh() end)
    sl:HookScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L.OPT_RELIABILITY_TT:format(S().reliability.minVotes), 1, 1, 1, true)
        GameTooltip:Show()
    end)
    sl:HookScript("OnLeave", function() GameTooltip:Hide() end)

    -- language (needs a reload: every text is built when the interface loads)
    y = y - 6
    y = Header(p, L.OPT_LANGUAGE, x, y)
    local LANGS = { "auto", "frFR", "enUS" }
    local langBtn
    local function LangLabel()
        local v = S().language or "auto"
        return L.OPT_LANGUAGE_BTN:format(L["LANG_" .. v] or v)
    end
    y, langBtn = Button(p, LangLabel(), x + 4, y, 220, function()
        local cur, nextV = S().language or "auto", "auto"
        for i, v in ipairs(LANGS) do if v == cur then nextV = LANGS[i % #LANGS + 1] end end
        S().language = nextV
        langBtn:SetText(LangLabel())
        StaticPopup_Show("ONDURSSHOALS_RELOAD_LANG")
    end)
    table.insert(refreshers, function() langBtn:SetText(LangLabel()) end)
    y = y - 6
    y = Header(p, L.TUTO_OPT, x, y)
    y = Button(p, L.TUTO_OPT_BTN, x + 4, y, 220, function() ns.Tutorial.Show(1) end)
    -- 1.3.4: the addon places the windows (spot sheet, "Go there" with the map), or the player does
    y = Check(p, L.OPT_AUTO_ARRANGE, x, y, function() return S().autoArrange ~= false end,
        function(v) S().autoArrange = v end)
    local note = Text(p, L.OPT_AUTO_ARRANGE_NOTE, x + 28, y + 6, "GameFontDisableSmall")
    note:SetWidth(300)
    y = y - 16

    x, y = COL2, 0
    y = Header(p, L.OPT_COLORS, x, y)
    for _, key in ipairs({ "fished", "manual", "others", "unverified", "low", "deleted", "water", "highlight" }) do
        y = ColorSwatch(p, key, x, y)
    end
    y = Button(p, L.OPT_RESET_COLORS, x, y - 4, 170, function()
        S().colors = ns.CopyDefaults(ns.DEFAULT_COLORS, {})
        RunRefreshers()
        ns.Refresh()
    end)
    -- language flags, same size as in the tutorial: Français · English
    y = y - 14
    y = Header(p, L.OPT_LANGUAGE, x, y)
    local flags = {}
    for i, def in ipairs({ { "frFR", "flag_fr", "Français" }, { "enUS", "flag_gb", "English" } }) do
        local b = CreateFrame("Button", nil, p, "BackdropTemplate")
        b:SetSize(104, 22)
        b:SetPoint("TOPLEFT", x + 4 + (i - 1) * 110, y)
        b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        local flag = b:CreateTexture(nil, "ARTWORK")
        flag:SetSize(30, 15)
        flag:SetPoint("LEFT", 6, 0)
        flag:SetTexture(ns.MEDIA .. def[2])
        local t = b:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        t:SetPoint("LEFT", flag, "RIGHT", 6, 0)
        t:SetText(def[3])
        b:SetScript("OnClick", function()
            S().language = def[1]
            RunRefreshers()
            if ns.LANG ~= def[1] then StaticPopup_Show("ONDURSSHOALS_RELOAD_LANG") end
        end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(L.TUTO_LANG_TT, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b.lang = def[1]
        flags[i] = b
    end
    table.insert(refreshers, function()
        local chosen = S().language
        if chosen ~= "frFR" and chosen ~= "enUS" then chosen = ns.LANG end
        for _, b in ipairs(flags) do
            local on = b.lang == chosen
            b:SetBackdropColor(0.35, 0.75, 1, on and 0.35 or 0.06)
            b:SetBackdropBorderColor(0.35, 0.75, 1, on and 0.9 or 0.3)
        end
    end)
end

local function BuildWorldMap(p)
    local x, y = 0, 0
    local w = function() return S().worldmap end
    y = Header(p, L.OPT_WORLDMAP, x, y)
    y = Check(p, L.OPT_MAP_SHOW, x, y, function() return w().show end, function(v) w().show = v end)
    y = Check(p, L.OPT_MAP_ICON, x, y, function() return w().showIcon end, function(v) w().showIcon = v end)
    y = Check(p, L.OPT_MAP_CONTINENT, x, y,
        function() return w().continentDots end, function(v) w().continentDots = v end)
    y = Check(p, L.OPT_MAP_WATER, x, y, function() return w().water ~= false end, function(v) w().water = v end)
    y = y - 6
    y = Slider(p, L.OPT_MAP_SIZE, x, y, 10, 48, 1, "%d px",
        function() return w().size end, function(v) w().size = v end)
    y = Slider(p, L.OPT_MAP_FILL, x, y, 0, 0.8, 0.02, "%.2f",
        function() return w().fillAlpha end, function(v) w().fillAlpha = v end)

    x, y = COL2, 0
    y = Header(p, L.OPT_MAP_BUTTON, x, y)
    local help = Text(p, L.OPT_MAP_BUTTON_HELP, x + 4, y, "GameFontHighlightSmall")
    help:SetWidth(310)
    y = y - 40
    Button(p, L.OPT_RESET_POSITION, x, y, 200, function() ns.MapButton.ResetPosition() end)

    -- Search: a centred block across the whole page
    local box = CreateFrame("Frame", nil, p, BackdropTemplateMixin and "BackdropTemplate" or nil)
    box:SetSize(560, 170)
    box:SetPoint("TOP", p, "TOP", 0, -268)
    if box.SetBackdrop then
        box:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        box:SetBackdropColor(0.05, 0.08, 0.10, 0.6)
        box:SetBackdropBorderColor(0.2, 0.8, 0.67, 0.5)
    end
    local title = box:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOP", 18, -14)
    title:SetText(L.OPT_SEARCH)
    local icon1 = box:CreateTexture(nil, "ARTWORK")
    icon1:SetSize(26, 26)
    icon1:SetPoint("RIGHT", title, "LEFT", -34, 0)
    icon1:SetTexture("Interface\\Icons\\Trade_Fishing")
    icon1:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local icon2 = box:CreateTexture(nil, "ARTWORK")
    icon2:SetSize(24, 24)
    icon2:SetPoint("LEFT", icon1, "RIGHT", 4, 0)
    icon2:SetTexture(ns.MEDIA .. "glyph_debris")
    icon2:SetVertexColor(1, 0.82, 0.3)
    local desc = box:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    desc:SetPoint("TOP", 0, -44)
    desc:SetWidth(500)
    desc:SetText(L.OPT_SEARCH_DESC)
    local open = CreateFrame("Button", nil, box, "UIPanelButtonTemplate")
    open:SetSize(240, 28)
    open:SetPoint("TOP", 0, -86)
    open:SetText(L.OPT_SEARCH_OPEN)
    open:SetScript("OnClick", function() ns.Search.Open() end)
    local _, dim = Slider(box, L.OPT_DIM, 160, -124, 0, 1, 0.05, "%.2f",
        function() return S().search.dimAlpha end, function(v) S().search.dimAlpha = v end)
end

local function BuildMinimap(p)
    local x, y = 0, 0
    y = Header(p, L.OPT_MINIMAP, x, y)
    y = Check(p, L.OPT_MINI_SHOW, x, y,
        function() return S().minimap.show end, function(v) S().minimap.show = v end)
    y = y - 6
    y = Slider(p, L.OPT_MINI_SIZE, x, y, 8, 32, 1, "%d px",
        function() return S().minimap.size end, function(v) S().minimap.size = v end)
    y = Slider(p, L.OPT_MAP_FILL, x, y, 0, 0.8, 0.02, "%.2f",
        function() return S().minimap.fillAlpha end, function(v) S().minimap.fillAlpha = v end)

    x, y = COL2, 0
    y = Header(p, L.OPT_MINI_BUTTON, x, y)
    y = Check(p, L.OPT_MINI_BUTTON_SHOW, x, y,
        function() return S().minimap.button end, function(v) S().minimap.button = v end)
    local help = Text(p, L.OPT_MINI_BUTTON_HELP, x + 4, y - 4, "GameFontHighlightSmall")
    help:SetWidth(310)
    y = y - 44
    Button(p, L.OPT_RESET_POSITION, x, y, 200, function() ns.MinimapButton.ResetPosition() end)
end

-- Button that captures a key: click, then press the key (Escape = cancel, right-click = clear)
local function KeyButton(parent, x, y)
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(200, 26)
    b:SetPoint("TOPLEFT", x + 2, y)
    b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local function paint()
        local key = S().fishing.key
        if b.listening then
            b:SetText("|cffffd100" .. L.KEY_PRESS .. "|r")
        else
            b:SetText(key and (GetBindingText and GetBindingText(key) or key) or L.KEY_NONE)
        end
    end
    local function stop()
        b.listening = false
        b:EnableKeyboard(false)
        paint()
    end
    b:SetScript("OnClick", function(self, btn)
        if InCombatLockdown() then return end
        if btn == "RightButton" then
            ns.Fishing.SetKey(nil)
            stop()
            return
        end
        self.listening = true
        self:EnableKeyboard(true)
        if self.SetPropagateKeyboardInput then self:SetPropagateKeyboardInput(false) end
        paint()
    end)
    b:SetScript("OnKeyDown", function(self, key)
        if not self.listening then return end
        if key == "ESCAPE" then stop() return end
        if key:find("SHIFT") or key:find("CTRL") or key:find("ALT") or key == "UNKNOWN" then return end
        local combo = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "")
            .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
        ns.Fishing.SetKey(combo)
        stop()
    end)
    b:SetScript("OnHide", stop)
    b:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L.KEY_TT, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    b:SetScript("OnLeave", function() GameTooltip:Hide() end)
    table.insert(refreshers, paint)
    return y - 34
end

local function BuildFishing(p)
    local x, y = 0, 0
    local f = function() return S().fishing end
    y = Header(p, L.OPT_FISH_KEY, x, y)
    y = KeyButton(p, x, y)
    y = Check(p, L.OPT_FISH_KEY_ACTIVE, x, y, function() return f().keyActive end, function(v) f().keyActive = v end)
    y = Check(p, L.OPT_FISH_EQUIP, x, y, function() return f().equipPole end, function(v) f().equipPole = v end)
    y = Check(p, L.OPT_FISH_REMEMBER, x, y, function() return f().rememberLure end, function(v) f().rememberLure = v end)
    y = Check(p, L.OPT_FISH_INTERACT, x, y, function() return f().softInteract end, function(v)
        f().softInteract = v
        if not v then ns.Fishing.RestoreInteractCVars() end
    end)
    y = Check(p, L.OPT_DETECT_SEEN, x, y, function() return S().detectSeen end, function(v) S().detectSeen = v end)
    y = Check(p, L.OPT_SEEN_CREATE, x + 20, y, function() return S().seenCreate end, function(v) S().seenCreate = v end)
    y = y - 10
    y = Header(p, L.OPT_SOUND, x, y)
    y = Slider(p, L.OPT_SOUND_FISH, x, y, 0, 1, 0.05,
        function(v) return ("%d %%"):format(math.floor(v * 100 + 0.5)) end,
        function() return S().sound.fishVolume end, function(v) ns.Sound.SetFishVolume(v) end)
    y = Slider(p, L.OPT_SOUND_OTHERS, x, y, 0, 0.3, 0.01,
        function(v) return ("%d %%"):format(math.floor(v * 100 + 0.5)) end,
        function() return S().sound.othersLevel end, function(v) ns.Sound.SetOthersLevel(v) end)

    x, y = COL2, 0
    local pn = function() return S().panel end
    y = Header(p, L.OPT_PANEL, x, y)
    y = Check(p, L.OPT_PANEL_ENABLED, x, y, function() return pn().enabled end, function(v) pn().enabled = v end)
    y = Check(p, L.OPT_PANEL_LOCK, x, y, function() return pn().locked end, function(v) pn().locked = v end)
    y = Slider(p, L.OPT_PANEL_HIDE, x, y, 1, 15, 1, "%d min",
        function() return pn().autoHide end, function(v) pn().autoHide = v end)
    y = Slider(p, L.OPT_PANEL_SCALE, x, y, 0.6, 1.6, 0.05, "%.2f",
        function() return pn().scale end, function(v) pn().scale = v end)
    y = Slider(p, L.OPT_PANEL_ALPHA, x, y, 0.3, 1, 0.05, "%.2f",
        function() return pn().alpha end, function(v) pn().alpha = v end)
    local lines = Text(p, L.OPT_PANEL_LINES, x + 4, y, "GameFontNormal")
    y = y - 20
    for i, key in ipairs({ "skill", "lure", "pool", "quota", "catch", "session", "pace" }) do
        local col = (i - 1) % 2
        Check(p, L["PANEL_" .. key:upper()], x + col * 150, y,
            function() return pn().lines[key] end, function(v) pn().lines[key] = v end)
        if col == 1 or i == 7 then y = y - 28 end
    end
    y = Button(p, L.OPT_PANEL_SHOW, x, y - 4, 200, function() ns.Panel.Toggle() end)
    Button(p, L.OPT_RESET_POSITION, x, y, 200, function() ns.Panel.ResetPosition() end)
end

local function BuildData(p)
    local x, y = 0, 0
    y = Header(p, L.OPT_DATA, x, y)
    local count = Text(p, "", x + 4, y, "GameFontNormalLarge")
    local detail = Text(p, "", x + 4, y - 26, "GameFontHighlight")
    table.insert(refreshers, function()
        local c = Data.DetailedCounts()
        count:SetText(L[c.total == 1 and "DATA_COUNT_1" or "DATA_COUNT_N"]:format(
            ns.Plural(c.total, "N_SPOT", "N_SPOTS"), ns.Plural(c.players, "N_PLAYER", "N_PLAYERS")))
        detail:SetText(L.DATA_DETAIL:format(c.created, c.imported, c.mine, c.deleted))
    end)
    y = y - 54

    -- quick filter of the list: zone, coordinates, type, status, loot... (every word must match)
    local filterText = ""
    local fbox = CreateFrame("EditBox", nil, p, "InputBoxTemplate")
    fbox:SetSize(300, 20)
    fbox:SetPoint("TOPLEFT", x + 10, y)
    fbox:SetAutoFocus(false)
    fbox:SetMaxLetters(60)
    local fhint = fbox:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
    fhint:SetPoint("LEFT", 4, 0)
    fhint:SetText(L.SL_FILTER_HINT)
    local fclear = CreateFrame("Button", nil, fbox)
    fclear:SetSize(14, 14)
    fclear:SetPoint("RIGHT", -4, 0)
    local fct = fclear:CreateTexture(nil, "ARTWORK")
    fct:SetAllPoints()
    fct:SetTexture(ns.MEDIA .. "cross")
    fct:SetVertexColor(0.8, 0.8, 0.8)
    fclear:SetHighlightTexture(ns.MEDIA .. "glow")
    fclear:Hide()
    local fcount = Text(p, "", x + 324, y - 4, "GameFontHighlightSmall")
    y = y - 28

    -- list of every spot: zone, coordinates, type, status, rarest loot (click = map)
    local NROWS, offset = 8, 0
    local sortKey, sortDesc = "zone", false
    local SCOLS = {
        { key = "lure", label = "|cffffd100A|r", x = 4, w = 20, tip = L.SL_LURE_TT },
        { key = "zone", label = L.SL_ZONE, x = 28, w = 120 },
        { key = "coord", label = L.SL_COORD, x = 150, w = 70 },
        { key = "type", label = L.SL_TYPE, x = 222, w = 160 },
        { key = "status", label = L.SL_STATUS, x = 386, w = 90 },
        { key = "rare", label = L.SL_RARE, x = 478, w = 118 },
    }
    local listFrame = CreateFrame("Frame", nil, p)
    listFrame:SetPoint("TOPLEFT", x, y)
    listFrame:SetSize(630, 18 + NROWS * 20)
    local spotRows, sorted = {}, {}
    local RefreshList
    for _, c in ipairs(SCOLS) do
        local h = CreateFrame("Button", nil, listFrame)
        h:SetSize(c.w, 16)
        h:SetPoint("TOPLEFT", c.x, 0)
        h.text = h:CreateFontString(nil, "ARTWORK", "GameFontNormalSmall")
        h.text:SetPoint("LEFT")
        h.text:SetText(c.label)
        h:SetScript("OnClick", function()
            if sortKey == c.key then sortDesc = not sortDesc else sortKey, sortDesc = c.key, false end
            RefreshList()
        end)
        if c.tip then
            h:SetScript("OnEnter", function(self)
                GameTooltip:SetOwner(self, "ANCHOR_TOP")
                GameTooltip:AddLine(c.tip, 1, 1, 1)
                GameTooltip:Show()
            end)
            h:SetScript("OnLeave", function() GameTooltip:Hide() end)
        end
    end
    local STATUS_ORDER = { fished = 1, others = 2, manual = 3, unverified = 4, low = 5, deleted = 6 }
    -- status shown in the list: like the map, plus "fished by N" (other players) in yellow
    local function ListStatus(s)
        local st = Data.Status(s)
        if st ~= "deleted" and st ~= "fished" then
            local n = Data.FishedBy(s)
            if n > 0 then return "others", n end
        end
        return st, 0
    end
    -- everything shown on a line (and the loot of the spot) can be searched
    local function SpotMatches(s, words)
        local st, n = ListStatus(s)
        local stText = st == "others" and L.SL_ST_others:format(n) or L["SL_ST_" .. st]
        local fam = s.fam or "fish"
        local rare = ns.Loot.RarestOnSpot(s)
        local cx, cy = ("%.1f"):format(s.x * 100), ("%.1f"):format(s.y * 100)
        local hay = ns.Search.Normalize(table.concat({
            Data.ZoneName(s.m) or "", cx, cy, cx .. "," .. cy, cx:gsub("%.", ","), cy:gsub("%.", ","),
            s.tname or "", L["FAM_" .. fam], L["FAM_" .. fam .. "_LONG"], stText or "", L["STATUS_" .. Data.Status(s)] or "",
            rare and ns.Fishing.ItemName(rare) or "",
        }, " "))
        for _, w in ipairs(words) do
            if not hay:find(w, 1, true) then
                local found = ns.Loot.ItemShareOnSpot(s, function(name)
                    return ns.Search.Normalize(name):find(w, 1, true) ~= nil
                end)
                if not found then return false end
            end
        end
        return true
    end
    local function SortValue(s, key)
        if key == "zone" then return Data.ZoneName(s.m) end
        if key == "coord" then return s.x end
        if key == "type" then return s.tname or L["FAM_" .. (s.fam or "fish") .. "_LONG"] end
        if key == "status" then
            local st, n = ListStatus(s)
            return (STATUS_ORDER[st] or 9) * 1000 - n
        end
        if key == "rare" then return -(ns.Loot.Quality(ns.Loot.RarestOnSpot(s) or 0) or -1) end
        if key == "lure" then
            local l = ns.Loot.BestLureOnSpot(s)
            return -((l and ns.LURES[l] and ns.LURES[l].bonus) or 0)
        end
    end
    for i = 1, NROWS do
        local r = CreateFrame("Button", nil, listFrame)
        r:SetSize(598, 20) -- stops before the scroll bar
        r:SetPoint("TOPLEFT", 0, -18 - (i - 1) * 20)
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.04 or 0)
        local hl = r:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(0.35, 0.75, 1, 0.12)
        r.cells = {}
        for k, c in ipairs(SCOLS) do
            local fs = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
            fs:SetPoint("LEFT", c.x, 0)
            fs:SetWidth(c.w)
            fs:SetJustifyH("LEFT")
            fs:SetWordWrap(false)
            r.cells[k] = fs
        end
        -- column "A": icon of the best lure used for the rarest loot
        r.lureIcon = r:CreateTexture(nil, "ARTWORK")
        r.lureIcon:SetSize(16, 16)
        r.lureIcon:SetPoint("LEFT", 4, 0)
        r.lureHover = CreateFrame("Frame", nil, r)
        r.lureHover:SetAllPoints(r.lureIcon)
        r.lureHover:SetScript("OnEnter", function(self)
            local row = self:GetParent()
            if not row.lure then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetItemByID(row.lure)
            GameTooltip:Show()
        end)
        r.lureHover:SetScript("OnLeave", function() GameTooltip:Hide() end)
        local function ShowOnMap(spot)
            ns.Search.Apply(Data.ZoneName(spot.m), { [spot.id] = true })
            if not WorldMapFrame:IsShown() then
                if ToggleWorldMap then pcall(ToggleWorldMap) else pcall(ShowUIPanel, WorldMapFrame) end
            end
            pcall(WorldMapFrame.SetMapID, WorldMapFrame, spot.m)
        end
        r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        r:SetScript("OnClick", function(self, btn)
            local spot = self.spot
            if not spot then return end
            if btn == "RightButton" and MenuUtil and MenuUtil.CreateContextMenu then
                MenuUtil.CreateContextMenu(self, function(_, root)
                    root:CreateTitle(spot.tname or L["FAM_" .. (spot.fam or "fish") .. "_LONG"])
                    root:CreateButton(L.SL_M_MAP, function() ShowOnMap(spot) end)
                    root:CreateButton(L.M_LOOT, function() ns.SpotSheet.Open(spot) end)
                    root:CreateButton(L.M_MOVE, function() ShowOnMap(spot); ns.WorldMap.StartMove(spot) end)
                    if Data.Status(spot) == "deleted" then
                        root:CreateButton(L.M_RESTORE, function() Data.Restore(spot) end)
                    else
                        root:CreateButton("|cffff5544" .. L.M_DELETE .. "|r", function() Data.Delete(spot) end)
                    end
                end)
            else
                -- the spot sheet, docked to the right of the options window (a Blizzard window:
                -- it is not moved; the sheet stays on the screen)
                local host = ns.OptionsHost() or p
                ns.SpotSheet.Toggle(spot, host, "restore")
            end
        end)
        r:SetScript("OnEnter", function(self)
            if not self.spot then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if self.rare then GameTooltip:SetItemByID(self.rare) else ns.Look.TooltipLines(GameTooltip, self.spot, false) end
            GameTooltip:AddLine(L.SL_CLICK_TT, 0.4, 0.8, 1, true)
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        spotRows[i] = r
    end
    local listEmpty = Text(listFrame, L.SL_EMPTY, 8, -26, "GameFontDisable")
    local scrollHint = Text(listFrame, "", 4, -18 - NROWS * 20 - 2, "GameFontDisableSmall")
    -- visible scroll bar + mouse wheel
    local BAR_X = 610
    local function Scroll(delta)
        offset = math.max(0, math.min(math.max(0, #sorted - NROWS), offset - delta))
        RefreshList()
    end
    local function Arrow(dir, yPos)
        local b = CreateFrame("Button", nil, listFrame)
        b:SetSize(18, 18)
        b:SetPoint("TOPLEFT", BAR_X - 3, yPos)
        local base = "Interface\\Buttons\\UI-ScrollBar-Scroll" .. dir .. "Button-"
        b:SetNormalTexture(base .. "Up")
        b:SetPushedTexture(base .. "Down")
        b:SetDisabledTexture(base .. "Disabled")
        b:SetHighlightTexture(base .. "Highlight", "ADD")
        -- held down: keeps scrolling
        local elapsed
        b:SetScript("OnMouseDown", function(self)
            Scroll(dir == "Up" and 1 or -1)
            elapsed = -0.35
            self:SetScript("OnUpdate", function(_, dt)
                elapsed = elapsed + dt
                if elapsed > 0.06 then elapsed = 0; Scroll(dir == "Up" and 1 or -1) end
            end)
        end)
        b:SetScript("OnMouseUp", function(self) self:SetScript("OnUpdate", nil) end)
        b:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end)
        return b
    end
    local upBtn = Arrow("Up", -18)
    local downBtn = Arrow("Down", -18 - NROWS * 20 + 18)
    local bar = CreateFrame("Slider", nil, listFrame, BackdropTemplateMixin and "BackdropTemplate" or nil)
    bar:SetOrientation("VERTICAL")
    bar:SetSize(12, NROWS * 20 - 36)
    bar:SetPoint("TOPLEFT", listFrame, "TOPLEFT", BAR_X, -36)
    if bar.SetBackdrop then
        bar:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8" })
        bar:SetBackdropColor(1, 1, 1, 0.06)
    end
    bar:SetThumbTexture("Interface\\Buttons\\UI-SliderBar-Button-Vertical")
    bar:SetValueStep(1)
    local barBusy = false
    bar:SetScript("OnValueChanged", function(_, v)
        if barBusy then return end
        offset = math.floor(v + 0.5)
        RefreshList()
    end)
    listFrame:EnableMouseWheel(true)
    listFrame:SetScript("OnMouseWheel", function(_, delta)
        Scroll(delta * 3)
    end)
    RefreshList = function()
        sorted = {}
        local words = ns.Search.Words(filterText)
        local total = 0
        for _, s in Data.All() do
            total = total + 1
            if #words == 0 or SpotMatches(s, words) then table.insert(sorted, s) end
        end
        fcount:SetText(#words > 0 and L.SL_FILTER_COUNT:format(#sorted, total) or "")
        table.sort(sorted, function(a, b)
            local va, vb = SortValue(a, sortKey), SortValue(b, sortKey)
            if va == vb then return a.id < b.id end
            if sortDesc then return va > vb end
            return va < vb
        end)
        offset = math.min(offset, math.max(0, #sorted - NROWS))
        for i, r in ipairs(spotRows) do
            local s = sorted[offset + i]
            if s then
                local status = Data.Status(s)
                local rare = ns.Loot.RarestOnSpot(s)
                local lure = ns.Loot.BestLureOnSpot(s)
                r.spot, r.rare, r.lure = s, rare, lure
                if lure then r.lureIcon:SetTexture(ns.Fishing.ItemIcon(lure)); r.lureIcon:Show() else r.lureIcon:Hide() end
                r.cells[1]:SetText("")
                r.cells[2]:SetText(Data.ZoneName(s.m))
                r.cells[3]:SetText(("%.1f, %.1f"):format(s.x * 100, s.y * 100))
                r.cells[4]:SetText(s.tname or L["FAM_" .. (s.fam or "fish") .. "_LONG"])
                local lst, nby = ListStatus(s)
                if lst == "others" then
                    r.cells[5]:SetText(ns.Look.ColorHex("others") .. L.SL_ST_others:format(nby) .. "|r")
                else
                    r.cells[5]:SetText(ns.Look.ColorHex(status) .. L["SL_ST_" .. status] .. "|r")
                end
                r.cells[6]:SetText(rare and ns.Loot.ColoredName(rare) or "|cff888888—|r")
                r:Show()
            else
                r.spot, r.rare, r.lure = nil, nil, nil
                r:Hide()
            end
        end
        listEmpty:SetShown(#sorted == 0)
        local maxOff = math.max(0, #sorted - NROWS)
        barBusy = true
        bar:SetMinMaxValues(0, maxOff)
        bar:SetValue(offset)
        barBusy = false
        bar:SetShown(maxOff > 0)
        upBtn:SetShown(maxOff > 0); downBtn:SetShown(maxOff > 0)
        upBtn:SetEnabled(offset > 0); downBtn:SetEnabled(offset < maxOff)
        scrollHint:SetText(#sorted > NROWS and L.SL_SCROLL:format(offset + 1, math.min(#sorted, offset + NROWS), #sorted) or "")
    end
    table.insert(refreshers, RefreshList)
    fbox:SetScript("OnTextChanged", function(self)
        filterText = self:GetText() or ""
        fhint:SetShown(filterText == "")
        fclear:SetShown(filterText ~= "")
        offset = 0
        RefreshList()
    end)
    fbox:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    fbox:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    fclear:SetScript("OnClick", function() fbox:SetText(""); fbox:ClearFocus() end)
    fbox:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L.SL_FILTER_TT, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    fbox:SetScript("OnLeave", function() GameTooltip:Hide() end)
    y = y - 18 - NROWS * 20 - 24

    Button(p, L.DATA_IMPORT, x, y, 150, function() ns.ImportExport.Open("import") end)
    Button(p, L.DATA_EXPORT, x + 160, y, 150, function() ns.ImportExport.Open("export") end)
    local _, re = Button(p, L.DATA_REIMPORT, x + 330, y, 230, function()
        if ns.Prefill then ns.Prefill.Import(true) end
    end)
    table.insert(refreshers, function() re:SetEnabled(OndursShoals_PrefillData ~= nil) end)
    -- 1.3: start again from nothing (settings kept), after a confirmation
    local erase = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    erase:SetSize(200, 22)
    erase:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -4, 4)
    erase:SetText("|cffff5544" .. L.DATA_ERASE_ALL .. "|r")
    erase:SetScript("OnClick", function() StaticPopup_Show("ONDURSSHOALS_ERASE_ALL") end)
    erase:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L.DATA_ERASE_ALL_TT, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    erase:SetScript("OnLeave", function() GameTooltip:Hide() end)
    y = y - 40

    y = Header(p, L.DATA_SOURCES, x, y)
    local cols = {
        { L.DATA_COL_NAME, 30 }, { L.DATA_COL_AUTHOR, 250 }, { L.DATA_COL_DATE, 390 }, { L.DATA_COL_SPOTS, 470 },
    }
    for _, c in ipairs(cols) do Text(p, c[1], x + c[2], y, "GameFontNormalSmall") end
    y = y - 18
    local listTop = y
    local empty = Text(p, L.DATA_NO_SOURCE, x + 30, y - 6, "GameFontDisable")
    local rows = {}

    local function Row(i)
        local r = rows[i]
        if r then return r end
        r = CreateFrame("Frame", nil, p)
        r:SetSize(600, 24)
        r:SetPoint("TOPLEFT", x, listTop - (i - 1) * 24)
        r.check = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
        r.check:SetSize(22, 22)
        r.check:SetPoint("LEFT", 2, 0)
        r.name = r:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        r.name:SetPoint("LEFT", 30, 0)
        r.name:SetWidth(210)
        r.name:SetJustifyH("LEFT")
        r.author = r:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        r.author:SetPoint("LEFT", 250, 0)
        r.date = r:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        r.date:SetPoint("LEFT", 390, 0)
        r.spots = r:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        r.spots:SetPoint("LEFT", 470, 0)
        -- rename: click on the name, or on the pencil
        local function Hint(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:AddLine(L.DATA_RENAME_TT, 1, 1, 1, true)
            GameTooltip:Show()
        end
        r.nameBtn = CreateFrame("Button", nil, r)
        r.nameBtn:SetPoint("TOPLEFT", r.name, "TOPLEFT", -2, 4)
        r.nameBtn:SetPoint("BOTTOMRIGHT", r.name, "BOTTOMRIGHT", 2, -4)
        r.nameBtn:SetHighlightTexture(ns.MEDIA .. "glow")
        r.nameBtn:SetScript("OnEnter", Hint)
        r.nameBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r.ren = CreateFrame("Button", nil, r)
        r.ren:SetSize(16, 16)
        r.ren:SetPoint("LEFT", 516, 0)
        local pt = r.ren:CreateTexture(nil, "ARTWORK")
        pt:SetAllPoints()
        pt:SetTexture("Interface\\Buttons\\UI-GuildButton-PublicNote-Up")
        r.ren:SetHighlightTexture(ns.MEDIA .. "glow")
        r.ren:SetScript("OnEnter", Hint)
        r.ren:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r.del = CreateFrame("Button", nil, r)
        r.del:SetSize(16, 16)
        r.del:SetPoint("LEFT", 540, 0)
        local t = r.del:CreateTexture(nil, "ARTWORK")
        t:SetAllPoints()
        t:SetTexture(ns.MEDIA .. "cross")
        t:SetVertexColor(1, 0.25, 0.2)
        r.del:SetHighlightTexture(ns.MEDIA .. "glow")
        rows[i] = r
        return r
    end

    table.insert(refreshers, function()
        local list = Data.Sources()
        empty:SetShown(#list == 0)
        for i, src in ipairs(list) do
            local r = Row(i)
            r.name:SetText(src.name or "?")
            r.author:SetText(src.author or "?")
            r.date:SetText(src.date and date("%d/%m/%y", src.date) or "")
            r.spots:SetText(src.count or 0)
            r.check:SetChecked(src.enabled ~= false)
            r.check:SetScript("OnClick", function(self) Data.SetSourceEnabled(src.id, self:GetChecked()) end)
            local function Rename()
                StaticPopup_Show("ONDURSSHOALS_RENAME_SOURCE", src.name or "?", nil, src.id)
            end
            r.nameBtn:SetScript("OnClick", Rename)
            r.ren:SetScript("OnClick", Rename)
            r.del:SetScript("OnClick", function()
                StaticPopup_Show("ONDURSSHOALS_DELETE_SOURCE", src.name or "?", nil, src.id)
            end)
            r:Show()
        end
        for i = #list + 1, #rows do rows[i]:Hide() end
    end)
end

local function PopupEdit(self) return self.editBox or self.EditBox or (self.GetEditBox and self:GetEditBox()) end
StaticPopupDialogs["ONDURSSHOALS_RENAME_SOURCE"] = {
    text = "Angler's Guild\n\n" .. L.DATA_RENAME,
    button1 = ACCEPT or "OK",
    button2 = CANCEL or "Cancel",
    hasEditBox = true,
    maxLetters = 40,
    OnShow = function(self, id)
        local eb = PopupEdit(self)
        local src = ns.db.sources[id or self.data]
        if eb then eb:SetText(src and src.name or ""); eb:HighlightText(); eb:SetFocus() end
    end,
    OnAccept = function(self, id)
        local eb = PopupEdit(self)
        if eb and Data.RenameSource(id or self.data, eb:GetText()) then RunRefreshers() end
    end,
    EditBoxOnEnterPressed = function(self)
        local parent = self:GetParent()
        if Data.RenameSource(parent.data, self:GetText()) then RunRefreshers() end
        parent:Hide()
    end,
    EditBoxOnEscapePressed = function(self) self:GetParent():Hide() end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

-- 1.3: erase every spot, catch, session, price... (the settings are kept), then reload
function ns.EraseAllData()
    local db = ns.db
    for _, k in ipairs({ "spots", "catches", "sessions", "shared", "water", "openings", "chestShared", "prices",
        "aliases", "sources", "poolStats" }) do
        db[k] = (k == "spots" or k == "catches" or k == "sources") and {} or nil
    end
    db.stats = { casts = 0, zoneCasts = {} }
    db.state.prefillVersion, db.state.prefillDeleted, db.state.session = nil, nil, nil
end
StaticPopupDialogs["ONDURSSHOALS_ERASE_ALL"] = {
    text = "Angler's Guild\n\n" .. L.DATA_ERASE_ALL_CONFIRM,
    button1 = YES or "Yes",
    button2 = NO or "No",
    OnAccept = function() ns.EraseAllData(); ReloadUI() end,
    timeout = 0, whileDead = true, hideOnEscape = true, showAlert = true, preferredIndex = 3,
}

StaticPopupDialogs["ONDURSSHOALS_RELOAD_LANG"] = {
    text = "Angler's Guild\n\n" .. L.OPT_LANGUAGE_RELOAD,
    button1 = RELOADUI or "Reload",
    button2 = LATER or "Later",
    OnAccept = function() ReloadUI() end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

StaticPopupDialogs["ONDURSSHOALS_DELETE_SOURCE"] = {
    text = "Angler's Guild\n\n" .. L.DATA_DELETE_CONFIRM,
    button1 = YES or "Yes",
    button2 = NO or "No",
    OnAccept = function(self, id) Data.DeleteSource(id or self.data) end,
    timeout = 0, whileDead = true, hideOnEscape = true, preferredIndex = 3,
}

-- Sharing between players (0.6)
local function BuildSync(p)
    local x, y = 0, 0
    local sy = function() return S().sync end
    y = Header(p, L.SYNC_HEADER, x, y)
    local intro = Text(p, L.SYNC_INTRO, x + 4, y, "GameFontHighlightSmall")
    intro:SetWidth(320)
    y = y - 52
    y = Check(p, L.SYNC_ENABLED, x, y, function() return sy().enabled end, function(v) sy().enabled = v end)
    y = Check(p, L.SYNC_PUBLIC, x + 20, y, function() return sy().public end, function(v)
        sy().public = v
        if v then ns.Sync.JoinChannel() else ns.Sync.LeaveChannel() end
    end)
    y = Check(p, L.SYNC_GUILD, x + 20, y, function() return sy().guild end, function(v) sy().guild = v end)
    y = Check(p, L.SYNC_GROUP, x + 20, y, function() return sy().group end, function(v) sy().group = v end)
    y = Check(p, L.SYNC_ANON, x, y, function() return sy().anonymous end, function(v) sy().anonymous = v end)
    y = y - 6
    y = Button(p, L.SYNC_NOW_BTN, x, y, 220, function() ns.Sync.Now() end)
    -- 1.1: auction house prices
    y = y - 4
    y = Header(p, L.MKT_OPT, x, y)
    local mk = function() return S().market end
    y = Check(p, L.MKT_OPT_SCAN, x, y, function() return mk().autoScan end, function(v) mk().autoScan = v end)
    y = Check(p, L.MKT_OPT_SHARE, x, y, function() return mk().share end, function(v) mk().share = v end)

    -- right: status and players seen
    x, y = COL2, 0
    y = Header(p, L.SYNC_STATUS, x, y)
    local status = Text(p, "", x + 4, y, "GameFontHighlight")
    status:SetWidth(310)
    table.insert(refreshers, function()
        local st = ns.Sync.Status()
        local txt = L.SYNC_STATUS_FMT:format(st.peers, st.channel and "|cff33ff55ON|r" or "|cff999999OFF|r", st.sent, st.received)
        if st.queue > 0 then txt = txt .. "\n" .. L.SYNC_QUEUE:format(st.queue) end
        if st.newer then txt = txt .. "\n|cffffd100" .. L.SYNC_NEWER .. "|r" end
        status:SetText(txt)
    end)
    y = y - 60
    y = Header(p, L.SYNC_PLAYERS, x, y)
    local rows = {}
    for i = 1, 8 do
        local r = CreateFrame("Frame", nil, p)
        r:SetSize(310, 22)
        r:SetPoint("TOPLEFT", x, y - (i - 1) * 24)
        r.name = r:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        r.name:SetPoint("LEFT", 4, 0)
        r.name:SetWidth(200)
        r.name:SetJustifyH("LEFT")
        r.check = CreateFrame("CheckButton", nil, r, "UICheckButtonTemplate")
        r.check:SetSize(20, 20)
        r.check:SetPoint("RIGHT", -60, 0)
        r.lbl = r:CreateFontString(nil, "ARTWORK", "GameFontDisableSmall")
        r.lbl:SetPoint("LEFT", r.check, "RIGHT", 2, 0)
        r.lbl:SetText(L.SYNC_IGNORE)
        rows[i] = r
    end
    local none = Text(p, L.SYNC_NO_PLAYER, x + 4, y - 4, "GameFontDisable")
    none:SetWidth(310)
    table.insert(refreshers, function()
        local list = {}
        for name, peer in pairs(ns.Sync.peers) do table.insert(list, { name = name, peer = peer }) end
        table.sort(list, function(a, b) return a.peer.last > b.peer.last end)
        none:SetShown(#list == 0)
        for i, r in ipairs(rows) do
            local e = list[i]
            if e then
                local shown = e.peer.anon and L.SYNC_ANON_NAME or e.name
                r.name:SetText(("%s |cff9aa4ae(%s)|r"):format(shown, date("%H:%M", e.peer.last)))
                local key = e.peer.key or e.name
                r.check:SetChecked(sy().ignore[key] == true)
                r.check:SetScript("OnClick", function(self)
                    sy().ignore[key] = self:GetChecked() and true or nil
                end)
                r:Show()
            else
                r:Hide()
            end
        end
    end)
end

local PAGES = {
    { key = "OPT_TAB_GENERAL", build = BuildGeneral },
    { key = "OPT_TAB_MAP", build = BuildWorldMap },
    { key = "OPT_TAB_MINIMAP", build = BuildMinimap },
    { key = "OPT_TAB_FISHING", build = BuildFishing },
    { key = "OPT_TAB_DATA", build = BuildData },
    { key = "OPT_TAB_SYNC", build = BuildSync },
}

local function SelectTab(i)
    currentTab = i
    for j, pg in ipairs(pages) do
        pg:SetShown(j == i)
        if j == i then tabs[j]:LockHighlight() else tabs[j]:UnlockHighlight() end
        tabs[j]:SetAlpha(j == i and 1 or 0.75)
    end
end

local built = false
local function Build()
    if built then return end
    built = true

    local logo = panel:CreateTexture(nil, "ARTWORK")
    logo:SetSize(48, 48)
    logo:SetPoint("TOPLEFT", 16, -14)
    logo:SetTexture(ns.MEDIA .. "logo")
    local title = panel:CreateFontString(nil, "ARTWORK", "GameFontNormalHuge")
    title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 10, -4)
    title:SetText(L.ADDON_NAME)
    local sub = panel:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    sub:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -4)
    sub:SetText(L.OPT_SUBTITLE .. "   |cff888888" .. L.OPT_VERSION:format(ns.VERSION) .. "|r")
    sub:SetWidth(400)
    sub:SetJustifyH("LEFT")

    -- fishing journal, visible on every tab
    local jb = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    jb:SetSize(200, 26)
    jb:SetPoint("TOPRIGHT", -16, -20)
    jb:SetText("|T" .. ns.MEDIA .. "book:14:14:0:0:32:32:0:32:0:32:120:200:255|t  " .. L.OPT_OPEN_JOURNAL)
    jb:SetScript("OnClick", function() ns.Journal.Show() end)
    -- background picture of this window (its own setting, discreet)
    local bgb = ns.Look.BgButton(panel)
    bgb:SetPoint("TOPRIGHT", jb, "BOTTOMRIGHT", 0, -6)
    bgb.text:ClearAllPoints()
    bgb.text:SetPoint("RIGHT")

    for i, def in ipairs(PAGES) do
        local tab = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
        tab:SetSize(98, 24)
        tab:SetPoint("TOPLEFT", 16 + (i - 1) * 102, -74)
        tab:SetText(L[def.key])
        tab:SetScript("OnClick", function() SelectTab(i) end)
        tabs[i] = tab
        local page = CreateFrame("Frame", nil, panel)
        page:SetPoint("TOPLEFT", 16, -112)
        page:SetPoint("BOTTOMRIGHT", -16, 16)
        page:Hide()
        def.build(page)
        pages[i] = page
    end
    SelectTab(currentTab)
end

panel:SetScript("OnHide", function()
    -- the spot sheet docked to the options closes with them
    if OndursShoalsSpotSheet and OndursShoalsSpotSheet:IsShown() and ns.SpotSheet.moved then OndursShoalsSpotSheet:Hide() end
end)

panel:SetScript("OnShow", function()
    if optWin and optWin:IsShown() and panel:GetParent() ~= optWin then optWin:Hide() end
    Build()
    if ns.Look.SetBackground then ns.Look.SetBackground(panel, "random", "options") end
    RunRefreshers()
end)

---------------------------------------------------------------------------
-- Registration
---------------------------------------------------------------------------
ns.On("LOGIN", function()
    if Settings and Settings.RegisterCanvasLayoutCategory then
        category = Settings.RegisterCanvasLayoutCategory(panel, panel.name)
        Settings.RegisterAddOnCategory(category)
    elseif InterfaceOptions_AddCategory then
        InterfaceOptions_AddCategory(panel)
    end
end)

---------------------------------------------------------------------------
-- 1.3: our own options window (the same panel): opened by /os, the logo menu, the journal...
-- Unlike the game options (Escape menu), it does not block the game nor the map.
-- The panel stays registered in Escape > Options > AddOns too: it goes where it is opened from.
---------------------------------------------------------------------------
local function BuildWindow()
    optWin = CreateFrame("Frame", "OndursShoalsOptionsWindow", UIParent, "BackdropTemplate")
    optWin:SetSize(700, 640)
    optWin:SetPoint("CENTER", 0, 20)
    optWin:SetFrameStrata("DIALOG")
    ns.Look.Layered(optWin)
    optWin:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    optWin:SetBackdropColor(0.05, 0.06, 0.08, 0.97)
    optWin:SetBackdropBorderColor(0.25, 0.30, 0.36, 1)
    optWin:EnableMouse(true)
    optWin:SetMovable(true)
    optWin:SetClampedToScreen(true)
    optWin:RegisterForDrag("LeftButton")
    optWin:SetScript("OnDragStart", optWin.StartMoving)
    optWin:SetScript("OnDragStop", optWin.StopMovingOrSizing)
    table.insert(UISpecialFrames, "OndursShoalsOptionsWindow") -- Escape closes it (no game menu)
    local title = optWin:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -8)
    title:SetText("|cff59bfffANGLER'S GUILD|r  |cff9aa4ae" .. L.OPT_WINDOW .. "|r")
    local close = CreateFrame("Button", nil, optWin, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 0, 0)
    optWin:SetScript("OnHide", function()
        if panel:GetParent() == optWin then panel:Hide() end
    end)
    optWin:Hide()
end

function ns.OpenOptions(tab)
    if tab then currentTab = tab; if built then SelectTab(tab) end end
    -- the game options would stay above everything: closed first
    if SettingsPanel and SettingsPanel:IsShown() and HideUIPanel then pcall(HideUIPanel, SettingsPanel) end
    if not optWin then BuildWindow() end
    panel:SetParent(optWin)
    panel:ClearAllPoints()
    panel:SetPoint("TOPLEFT", 2, -26)
    panel:SetPoint("BOTTOMRIGHT", -2, 2)
    optWin:Show()
    panel:Show()
end

-- the same panel opened from the game options: our window closes
function ns.OptionsHost()
    if optWin and optWin:IsShown() and panel:GetParent() == optWin then return optWin end
    return SettingsPanel or InterfaceOptionsFrame
end

-- keep the panel in sync when settings change from elsewhere (buttons, menus, /os)
ns.On("REFRESH", function()
    if panel:IsShown() then RunRefreshers() end
end)

-- texts of the popups, again once the chosen language is applied
ns.On("DB_READY", function()
    StaticPopupDialogs["ONDURSSHOALS_RENAME_SOURCE"].text = "Angler's Guild\n\n" .. L.DATA_RENAME
    StaticPopupDialogs["ONDURSSHOALS_RELOAD_LANG"].text = "Angler's Guild\n\n" .. L.OPT_LANGUAGE_RELOAD
    StaticPopupDialogs["ONDURSSHOALS_DELETE_SOURCE"].text = "Angler's Guild\n\n" .. L.DATA_DELETE_CONFIRM
    StaticPopupDialogs["ONDURSSHOALS_ERASE_ALL"].text = "Angler's Guild\n\n" .. L.DATA_ERASE_ALL_CONFIRM
end)
