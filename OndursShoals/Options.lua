-- Ondur's Shoals - options panel (Game Menu > Options > AddOns > Ondur's Shoals, or /os)
local ADDON, ns = ...
local L = ns.L

local panel = CreateFrame("Frame", "OndursShoalsOptionsPanel")
panel.name = "Ondur's Shoals"
panel:Hide()
local refreshers = {}
local category

local function S() return ns.db.settings end

---------------------------------------------------------------------------
-- Small widget helpers (built by hand to work on every client version)
---------------------------------------------------------------------------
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

local function Check(parent, text, x, y, get, set)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(24, 24)
    cb:SetPoint("TOPLEFT", x, y)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    fs:SetPoint("LEFT", cb, "RIGHT", 4, 0)
    fs:SetText(text)
    fs:SetWidth(280)
    fs:SetJustifyH("LEFT")
    cb:SetScript("OnClick", function(self)
        set(self:GetChecked() and true or false)
        ns.Refresh()
    end)
    table.insert(refreshers, function() cb:SetChecked(get()) end)
    return y - 28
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
        self:SetValue(self:GetValue() + delta * step)
    end)
    local busy = false
    sl:SetScript("OnValueChanged", function(self, v)
        v = math.floor(v / step + 0.5) * step
        label:SetText(text .. " : |cffffffff" .. fmt:format(v) .. "|r")
        if busy then return end
        set(v)
        ns.Refresh()
    end)
    table.insert(refreshers, function()
        busy = true
        sl:SetValue(get())
        label:SetText(text .. " : |cffffffff" .. fmt:format(get()) .. "|r")
        busy = false
    end)
    return y - 48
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
        ColorPickerFrame:SetupColorPickerAndShow({
            r = c.r, g = c.g, b = c.b,
            swatchFunc = apply,
            cancelFunc = cancel,
        })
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

local CORNERS = { "TOPRIGHT", "TOPLEFT", "BOTTOMLEFT", "BOTTOMRIGHT" }

local function CornerButton(parent, x, y)
    local fs = parent:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    fs:SetPoint("TOPLEFT", x + 4, y - 4)
    fs:SetText(L.OPT_BUTTON_CORNER .. " :")
    local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
    b:SetSize(120, 22)
    b:SetPoint("LEFT", fs, "RIGHT", 8, 0)
    local function paint() b:SetText(L["CORNER_" .. (S().worldmap.buttonCorner or "TOPRIGHT")]) end
    b:SetScript("OnClick", function()
        local cur = S().worldmap.buttonCorner
        local idx = 1
        for i, c in ipairs(CORNERS) do if c == cur then idx = i end end
        S().worldmap.buttonCorner = CORNERS[idx % #CORNERS + 1]
        paint()
        ns.Refresh()
    end)
    table.insert(refreshers, paint)
    return y - 32
end

---------------------------------------------------------------------------
-- Layout
---------------------------------------------------------------------------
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

    -- left column
    local x, y = 16, -80
    y = Header(panel, L.OPT_GENERAL, x, y)
    y = Check(panel, L.OPT_ENABLED, x, y,
        function() return S().enabled end,
        function(v) S().enabled = v; ns.Print(v and L.MSG_ON or L.MSG_OFF) end)
    y = Check(panel, L.OPT_SHOW_DELETED, x, y,
        function() return S().showDeleted end, function(v) S().showDeleted = v end)
    y = y - 10
    y = Header(panel, L.OPT_WORLDMAP, x, y)
    local w = function() return S().worldmap end
    y = Check(panel, L.OPT_MAP_SHOW, x, y, function() return w().show end, function(v) w().show = v end)
    y = Check(panel, L.OPT_MAP_ICON, x, y, function() return w().showIcon end, function(v) w().showIcon = v end)
    y = Check(panel, L.OPT_MAP_CONTINENT, x, y,
        function() return w().continentDots end, function(v) w().continentDots = v end)
    y = y - 4
    y = Slider(panel, L.OPT_MAP_SIZE, x, y, 10, 48, 1, "%d px",
        function() return w().size end, function(v) w().size = v end)
    y = Slider(panel, L.OPT_MAP_FILL, x, y, 0, 0.8, 0.02, "%.2f",
        function() return w().fillAlpha end, function(v) w().fillAlpha = v end)
    y = CornerButton(panel, x, y)

    -- right column
    x, y = 360, -80
    y = Header(panel, L.OPT_MINIMAP, x, y)
    y = Check(panel, L.OPT_MINI_SHOW, x, y,
        function() return S().minimap.show end, function(v) S().minimap.show = v end)
    y = y - 4
    y = Slider(panel, L.OPT_MINI_SIZE, x, y, 8, 32, 1, "%d px",
        function() return S().minimap.size end, function(v) S().minimap.size = v end)
    y = y - 10
    y = Header(panel, L.OPT_COLORS, x, y)
    for _, key in ipairs({ "fished", "manual", "unverified", "low", "deleted" }) do
        y = ColorSwatch(panel, key, x, y)
    end
    local reset = CreateFrame("Button", nil, panel, "UIPanelButtonTemplate")
    reset:SetSize(160, 22)
    reset:SetPoint("TOPLEFT", x + 2, y - 4)
    reset:SetText(L.OPT_RESET_COLORS)
    reset:SetScript("OnClick", function()
        S().colors = ns.CopyDefaults(ns.DEFAULT_COLORS, {})
        for _, fn in ipairs(refreshers) do fn() end
        ns.Refresh()
    end)
end

panel:SetScript("OnShow", function()
    Build()
    for _, fn in ipairs(refreshers) do fn() end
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

function ns.OpenOptions()
    if Settings and Settings.OpenToCategory and category then
        Settings.OpenToCategory(category.GetID and category:GetID() or category.ID)
    elseif InterfaceOptionsFrame_OpenToCategory then
        InterfaceOptionsFrame_OpenToCategory(panel)
        InterfaceOptionsFrame_OpenToCategory(panel)
    end
end

-- keep the panel in sync when settings change from elsewhere (button, menus, /os)
ns.On("REFRESH", function()
    if panel:IsShown() then
        for _, fn in ipairs(refreshers) do fn() end
    end
end)
