-- Angler's Guild - quick window to choose the one-key fishing key (from the logo menu),
-- so players do not have to look for it in the options.
local ADDON, ns = ...
local L = ns.L

local K = {}
ns.KeyPicker = K

local ACCENT = { 0.35, 0.75, 1.0 }
local win

local function S() return ns.db.settings.fishing end

function K.KeyText()
    local key = S().key
    if not key then return "|cff888888" .. L.KEY_NONE_SHORT .. "|r" end
    return "|cffffd100" .. (GetBindingText and GetBindingText(key) or key) .. "|r"
end

local function Paint()
    win.current:SetText(L.KEYPICK_CURRENT:format(K.KeyText()))
    win.clear:SetEnabled(S().key ~= nil)
end

local function Build()
    win = CreateFrame("Frame", "OndursShoalsKeyPicker", UIParent, "BackdropTemplate")
    win:SetSize(360, 170)
    win:SetPoint("CENTER", 0, 120)
    win:SetFrameStrata("DIALOG")
    win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    win:SetBackdropColor(0.05, 0.06, 0.08, 0.97)
    win:SetBackdropBorderColor(ACCENT[1], ACCENT[2], ACCENT[3], 0.8)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)

    local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 14, -12)
    title:SetText(L.KEYPICK_TITLE)
    title:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)

    local help = win:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    help:SetPoint("TOPLEFT", 16, -40)
    help:SetWidth(328)
    help:SetJustifyH("LEFT")
    help:SetText(L.KEYPICK_HELP)

    local press = win:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    press:SetPoint("TOP", 0, -88)
    press:SetText(L.KEY_PRESS)
    -- gently pulsing "press a key"
    local ag = press.CreateAnimationGroup and press:CreateAnimationGroup()
    local a = ag and ag:CreateAnimation("Alpha")
    if a then
        a:SetFromAlpha(1); a:SetToAlpha(0.35); a:SetDuration(0.7)
        ag:SetLooping("BOUNCE")
        win.pulse = ag
    end

    win.current = win:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    win.current:SetPoint("BOTTOMLEFT", 16, 16)

    win.clear = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    win.clear:SetSize(120, 22)
    win.clear:SetPoint("BOTTOMRIGHT", -12, 10)
    win.clear:SetText(L.KEYPICK_CLEAR)
    win.clear:SetScript("OnClick", function()
        if InCombatLockdown() then return end
        ns.Fishing.SetKey(nil)
        Paint()
    end)

    win:EnableKeyboard(true)
    if win.SetPropagateKeyboardInput then win:SetPropagateKeyboardInput(false) end
    win:SetScript("OnKeyDown", function(self, key)
        if key == "ESCAPE" then self:Hide() return end
        if key:find("SHIFT") or key:find("CTRL") or key:find("ALT") or key == "UNKNOWN" then return end
        if InCombatLockdown() then return end
        local combo = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "")
            .. (IsShiftKeyDown() and "SHIFT-" or "") .. key
        ns.Fishing.SetKey(combo)
        S().keyActive = true
        ns.Fishing.ApplyBinding()
        ns.Print(L.KEYPICK_DONE:format(K.KeyText()))
        self:Hide()
    end)
    win:SetScript("OnShow", function() if win.pulse then win.pulse:Play() end; Paint() end)
    win:SetScript("OnHide", function() if win.pulse then win.pulse:Stop() end end)
end

function K.Open()
    if InCombatLockdown() then ns.Print(L.KEYPICK_COMBAT) return end
    if not win then Build() end
    win:Show()
end
