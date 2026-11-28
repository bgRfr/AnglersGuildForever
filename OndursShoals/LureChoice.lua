-- Ondur's Shoals - lure choice window (shown when the pole has no lure left)
-- Each lure is a secure button: one click puts it on the fishing pole.
local ADDON, ns = ...
local L = ns.L
local F = ns.Fishing

local LC = {}
ns.LureChoice = LC
local win
local buttons = {}
local MAX = 8

local function Build()
    win = CreateFrame("Frame", "OndursShoalsLureFrame", UIParent, "BackdropTemplate")
    win:SetSize(300, 80)
    win:SetPoint("CENTER", 0, 120)
    win:SetFrameStrata("DIALOG")
    win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    win:SetBackdropColor(0.05, 0.06, 0.08, 0.95)
    win:SetBackdropBorderColor(0.25, 0.30, 0.36, 1)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    win:Hide()

    local title = win:CreateFontString(nil, "ARTWORK", "GameFontNormal")
    title:SetPoint("TOPLEFT", 12, -10)
    title:SetText(L.LURE_TITLE)
    title:SetTextColor(0.35, 0.75, 1)
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)

    for i = 1, MAX do
        local b = CreateFrame("Button", "OndursShoalsLureButton" .. i, win, "SecureActionButtonTemplate")
        b:SetSize(276, 30)
        b:SetPoint("TOPLEFT", 12, -32 - (i - 1) * 32)
        b:RegisterForClicks("AnyUp", "AnyDown") -- works whatever the "act on key down" setting
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(0.35, 0.75, 1, 0.15)
        b.icon = b:CreateTexture(nil, "ARTWORK")
        b.icon:SetSize(26, 26)
        b.icon:SetPoint("LEFT", 2, 0)
        b.count = b:CreateFontString(nil, "OVERLAY", "NumberFontNormalSmall")
        b.count:SetPoint("BOTTOMRIGHT", b.icon, "BOTTOMRIGHT", 0, 0)
        b.name = b:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
        b.name:SetPoint("LEFT", b.icon, "RIGHT", 8, 0)
        b.name:SetWidth(170)
        b.name:SetJustifyH("LEFT")
        b.info = b:CreateFontString(nil, "ARTWORK", "GameFontGreen")
        b.info:SetPoint("RIGHT", -6, 0)
        b:SetScript("OnEnter", function(self)
            if not self.itemID then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetItemByID(self.itemID)
            GameTooltip:Show()
        end)
        b:SetScript("OnLeave", function() GameTooltip:Hide() end)
        b:SetScript("PostClick", function(self, _, down)
            if F.ActingEdge and not F.ActingEdge(down) then return end
            ns.db.settings.fishing.lastLure = self.itemID
            F.skipLure = false
            if not InCombatLockdown() then win:Hide() end
        end)
        buttons[i] = b
    end

    -- "Remember my choice": next time, the last lure is put again without asking
    win.remember = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
    win.remember:SetSize(22, 22)
    win.remember.text = win:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    win.remember.text:SetPoint("LEFT", win.remember, "RIGHT", 2, 0)
    win.remember.text:SetText(L.LURE_REMEMBER)
    win.remember.text:SetWidth(240)
    win.remember.text:SetJustifyH("LEFT")
    win.remember:SetScript("OnClick", function(self)
        ns.db.settings.fishing.rememberLure = self:GetChecked() and true or false
        ns.Refresh()
    end)

    win.none = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    win.none:SetSize(276, 22)
    win.none:SetText(L.LURE_NONE)
    win.none:SetScript("OnClick", function()
        F.skipLure = true
        win:Hide()
    end)
end

function LC.Show()
    if InCombatLockdown() then return end
    if not win then Build() end
    local lures = F.LuresInBags()
    if #lures == 0 then return end
    local n = math.min(#lures, MAX)
    for i = 1, MAX do
        local b, lure = buttons[i], lures[i]
        if lure and i <= n then
            b.itemID = lure.id
            b.icon:SetTexture(F.ItemIcon(lure.id))
            b.count:SetText(lure.count > 1 and lure.count or "")
            b.name:SetText(F.ItemName(lure.id))
            b.info:SetText(L.LURE_INFO:format(lure.bonus, lure.min))
            b:SetAttribute("type", "macro")
            b:SetAttribute("macrotext", "/use item:" .. lure.id .. "\n/use 16")
            b:Show()
        else
            b.itemID = nil
            b:Hide()
        end
    end
    win.remember:ClearAllPoints()
    win.remember:SetPoint("TOPLEFT", 10, -32 - n * 32 - 2)
    win.remember:SetChecked(ns.db.settings.fishing.rememberLure)
    win.none:ClearAllPoints()
    win.none:SetPoint("TOPLEFT", 12, -32 - n * 32 - 28)
    win:SetHeight(32 + n * 32 + 62)
    win.first = lures[1] and lures[1].id
    win:Show()
end

function LC.IsShown() return win ~= nil and win:IsShown() end
function LC.FirstLure() return win and win.first end

function LC.Hide()
    if win and not InCombatLockdown() then win:Hide() end
end
