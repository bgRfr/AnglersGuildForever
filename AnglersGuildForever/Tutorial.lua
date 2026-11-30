-- Angler's Guild - tutorial: 4 short pages shown when the game starts, until "do not show again" is ticked.
-- "Do not show again" is final: the tutorial never comes back by itself (Options > General to see it again).
local ADDON, ns = ...
local L = ns.L

local T = {}
ns.Tutorial = T

T.VERSION = 1
local ACCENT = { 0.35, 0.75, 1.0 }
local W, H = 580, 650
local IMG_W, IMG_H = 512, 256

-- picture and texts of each page (texts are locale keys)
-- big: the key points (large, centred, gold: understood at a glance); then the details, small
local PAGES = {
    -- welcome: the name, what the addon is, the language
    { img = "tuto_0", title = "TUTO_T0", welcome = true, big = { "TUTO_NAME" }, tagline = "TUTO_TAGLINE" },
    { img = "tuto_1", title = "TUTO_T1", big = { "TUTO_B1A", "TUTO_B1B", "TUTO_B1C" }, icons = {
        { "book", "TUTO_1A" }, { "glyph_fish", "TUTO_1B" }, { "swap", "TUTO_1C" }, { "reset", "TUTO_1D" } } },
    { img = "tuto_2", title = "TUTO_T2", big = { "TUTO_B2A", "TUTO_B2B" }, inset = "tuto_sheet", lines = { "TUTO_2A", "TUTO_2B", "TUTO_2C", "TUTO_2D" } },
    { img = "tuto_3", title = "TUTO_T3", big = { "TUTO_B3A", "TUTO_B3B" }, lines = { "TUTO_3A", "TUTO_3B", "TUTO_3C" } },
    { img = "tuto_4", title = "TUTO_T4", big = { "TUTO_B4A", "TUTO_B4B" }, lines = { "TUTO_4A", "TUTO_4B", "TUTO_4C", "TUTO_4D" } },
}

local win, page = nil, 1

local function Label(parent, text, template)
    local fs = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    fs:SetText(text or "")
    fs:SetJustifyH("LEFT")
    return fs
end

local function Hidden()
    return (ns.db.settings.tutoHidden or 0) > 0 -- whatever version of the tutorial it was
end

local function Build()
    win = CreateFrame("Frame", "OndursShoalsTutorial", UIParent, "BackdropTemplate")
    win:SetSize(W, H)
    win:SetPoint("CENTER", 0, 40)
    win:SetFrameStrata("DIALOG")
    win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    win:SetBackdropColor(0.05, 0.06, 0.08, 0.97)
    win:SetBackdropBorderColor(0.25, 0.30, 0.36, 1)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    table.insert(UISpecialFrames, "OndursShoalsTutorial") -- Escape closes it

    local title = Label(win, "ANGLER'S GUILD  |cff9aa4ae" .. L.TUTO_WINDOW .. "|r", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)

    win.pageTitle = Label(win, "", "GameFontNormalLarge")
    win.pageTitle:SetPoint("TOPLEFT", 24, -46)

    -- 1.3: language choice, well visible on the first page (French / English flags)
    win.langs = {}
    local prev
    for _, def in ipairs({ { "enUS", "flag_gb", "English" }, { "frFR", "flag_fr", "Français" } }) do
        local b = CreateFrame("Button", nil, win, "BackdropTemplate")
        b:SetSize(130, 28)
        b:SetPoint("TOP", 0, -400) -- placed on the welcome page (T.Show)
        b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
        local flag = b:CreateTexture(nil, "ARTWORK")
        flag:SetSize(36, 18)
        flag:SetPoint("LEFT", 6, 0)
        flag:SetTexture(ns.MEDIA .. def[2])
        local t = Label(b, def[3], "GameFontHighlight")
        t:SetPoint("LEFT", flag, "RIGHT", 6, 0)
        b.lang = def[1]
        b:SetScript("OnClick", function()
            ns.db.settings.language = def[1]
            T.Show(page)
            if ns.LANG ~= def[1] then StaticPopup_Show("ONDURSSHOALS_RELOAD_LANG") end
        end)
        b:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
            GameTooltip:AddLine(L.TUTO_LANG_TT, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        win.langs[def[1]] = b
        prev = b
    end

    -- picture
    local frame = CreateFrame("Frame", nil, win, "BackdropTemplate")
    frame:SetSize(IMG_W + 2, IMG_H + 2)
    frame:SetPoint("TOP", 0, -72)
    frame:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    frame:SetBackdropBorderColor(0.25, 0.30, 0.36, 1)
    win.img = frame:CreateTexture(nil, "ARTWORK")
    win.img:SetPoint("TOPLEFT", 1, -1)
    win.img:SetSize(IMG_W, IMG_H)
    -- small picture over the big one (page 2: the spot sheet)
    local insetFrame = CreateFrame("Frame", nil, frame, "BackdropTemplate")
    insetFrame:SetSize(152, 152)
    insetFrame:SetPoint("BOTTOMRIGHT", -8, 8)
    insetFrame:SetBackdrop({ edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 2 })
    insetFrame:SetBackdropBorderColor(ACCENT[1], ACCENT[2], ACCENT[3], 0.9)
    win.inset = insetFrame:CreateTexture(nil, "OVERLAY")
    win.inset:SetPoint("TOPLEFT", 2, -2)
    win.inset:SetPoint("BOTTOMRIGHT", -2, 2)
    win.insetFrame = insetFrame

    -- key points: big, centred, gold
    win.big = {}
    for i = 1, 3 do
        local fs = Label(win, "", "GameFontNormalHuge")
        fs:SetJustifyH("CENTER")
        fs:SetWidth(W - 40)
        fs:SetWordWrap(true)
        fs:SetTextColor(1, 0.82, 0)
        win.big[i] = fs
    end
    -- welcome page: what the addon is
    win.tagline = Label(win, "", "GameFontHighlightLarge")
    win.tagline:SetJustifyH("CENTER")
    win.tagline:SetWidth(W - 90)
    win.tagline:SetWordWrap(true)
    win.tagline:SetSpacing(3)
    -- last page: a word to finish
    win.glhf = Label(win, "", "GameFontNormalHuge")
    win.glhf:SetJustifyH("CENTER")
    win.glhf:SetTextColor(0.35, 0.75, 1)
    -- details, small (with an icon on the first page)
    win.lines, win.icons = {}, {}
    for i = 1, 4 do
        local ic = win:CreateTexture(nil, "ARTWORK")
        ic:SetSize(16, 16)
        win.icons[i] = ic
        local fs = Label(win, "", "GameFontHighlightSmall")
        fs:SetWidth(W - 80)
        fs:SetWordWrap(true)
        fs:SetSpacing(1)
        fs:SetTextColor(0.78, 0.8, 0.84)
        win.lines[i] = fs
    end

    -- bottom: do not show again · 1 / 4 · previous / next
    local bar = win:CreateTexture(nil, "BACKGROUND", nil, 2)
    bar:SetColorTexture(0, 0, 0, 0.35)
    bar:SetPoint("BOTTOMLEFT", 1, 1)
    bar:SetPoint("BOTTOMRIGHT", -1, 1)
    bar:SetHeight(44)
    local check = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
    check:SetSize(24, 24)
    check:SetPoint("BOTTOMLEFT", 12, 10)
    local cl = Label(win, L.TUTO_DONT_SHOW, "GameFontHighlightSmall")
    cl:SetPoint("LEFT", check, "RIGHT", 2, 0)
    check:SetScript("OnClick", function(self)
        ns.db.settings.tutoHidden = self:GetChecked() and T.VERSION or 0
    end)
    win.check = check

    win.counter = Label(win, "", "GameFontNormal")
    win.counter:SetPoint("BOTTOM", 20, 18)

    local nextB = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    nextB:SetSize(110, 24)
    nextB:SetPoint("BOTTOMRIGHT", -12, 10)
    nextB:SetScript("OnClick", function()
        if page < #PAGES then T.Show(page + 1) else win:Hide() end
    end)
    win.nextB = nextB
    local prevB = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    prevB:SetSize(90, 24)
    prevB:SetPoint("RIGHT", nextB, "LEFT", -6, 0)
    prevB:SetText(L.TUTO_PREV)
    prevB:SetScript("OnClick", function() T.Show(page - 1) end)
    win.prevB = prevB
end

function T.Show(n)
    if not win then Build() end
    page = math.max(1, math.min(#PAGES, n or 1))
    local def = PAGES[page]
    win.pageTitle:SetText(L[def.title])
    -- language buttons: first page only; the chosen (or current) language is lit
    local chosen = ns.db.settings.language
    if chosen ~= "frFR" and chosen ~= "enUS" then chosen = ns.LANG end
    for lang, b in pairs(win.langs) do
        b:SetShown(def.welcome == true)
        local on = lang == chosen
        b:SetBackdropColor(ACCENT[1], ACCENT[2], ACCENT[3], on and 0.35 or 0.06)
        b:SetBackdropBorderColor(ACCENT[1], ACCENT[2], ACCENT[3], on and 0.9 or 0.3)
    end
    win.img:SetTexture(ns.MEDIA .. def.img)
    if def.inset then
        win.inset:SetTexture(ns.MEDIA .. def.inset)
        win.insetFrame:Show()
    else
        win.insetFrame:Hide()
    end
    local y = -72 - IMG_H - 14
    for i, fs in ipairs(win.big) do
        local key = def.big and def.big[i]
        fs:ClearAllPoints()
        if key then
            fs:SetPoint("TOP", 0, y)
            fs:SetText(L[key])
            fs:Show()
            y = y - math.max(26, (fs:GetStringHeight() or 20) + 6)
        else
            fs:Hide()
        end
    end
    if def.tagline then
        win.tagline:ClearAllPoints()
        win.tagline:SetPoint("TOP", 0, y - 4)
        win.tagline:SetText(L[def.tagline])
        win.tagline:Show()
        y = y - 4 - (win.tagline:GetStringHeight() or 40) - 18
        -- the language, well visible: English · Français
        win.langs.enUS:ClearAllPoints(); win.langs.enUS:SetPoint("TOPRIGHT", win, "TOP", -6, y)
        win.langs.frFR:ClearAllPoints(); win.langs.frFR:SetPoint("TOPLEFT", win, "TOP", 6, y)
        y = y - 30
    else
        win.tagline:Hide()
    end
    y = y - 8
    for i = 1, 4 do
        local fs, ic = win.lines[i], win.icons[i]
        local key, icon
        if def.icons and def.icons[i] then
            icon, key = def.icons[i][1], def.icons[i][2]
        elseif def.lines then
            key = def.lines[i]
        end
        if key then
            fs:ClearAllPoints()
            if icon then
                ic:SetTexture(ns.MEDIA .. icon)
                ic:SetVertexColor(ACCENT[1], ACCENT[2], ACCENT[3])
                ic:ClearAllPoints()
                ic:SetPoint("TOPLEFT", 30, y + 1)
                ic:Show()
                fs:SetPoint("TOPLEFT", 54, y)
                fs:SetWidth(W - 80)
                fs:SetText(L[key])
            else
                ic:Hide()
                fs:SetPoint("TOPLEFT", 28, y)
                fs:SetWidth(W - 56)
                fs:SetText("|cff59bfff•|r  " .. L[key])
            end
            fs:Show()
            y = y - math.max(16, (fs:GetStringHeight() or 12) + 6)
        else
            fs:Hide(); ic:Hide()
        end
    end
    -- last page: "GL HF" in the middle of the space left
    if page == #PAGES then
        local bottom = -H + 46
        win.glhf:ClearAllPoints()
        win.glhf:SetPoint("CENTER", win, "TOP", 0, (y + bottom) / 2)
        win.glhf:SetText(L.TUTO_GLHF)
        win.glhf:Show()
    else
        win.glhf:Hide()
    end
    win.counter:SetText(("%d / %d"):format(page, #PAGES))
    win.prevB:SetEnabled(page > 1)
    win.nextB:SetText(page < #PAGES and L.TUTO_NEXT or L.TUTO_GO)
    win.check:SetChecked(Hidden())
    win:Show()
end

function T.Toggle()
    if win and win:IsShown() then win:Hide() else T.Show(1) end
end

-- shown when the game starts (not after a /reload), until "do not show again" is ticked
local f = CreateFrame("Frame")
f:RegisterEvent("PLAYER_ENTERING_WORLD")
f:SetScript("OnEvent", function(_, _, isLogin)
    if not isLogin or not ns.db or not ns.IsEnabled() or Hidden() then return end
    C_Timer.After(3, function()
        if not InCombatLockdown() then T.Show(1) end
    end)
end)
