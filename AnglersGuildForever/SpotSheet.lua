-- Angler's Guild - spot sheet: loot obtained on a spot, by category, with filters
-- Opened with a left-click on a circle, or the circle menu "See the loot of this spot".
local ADDON, ns = ...
local L = ns.L
local Loot, Data = ns.Loot, ns.Data

local Sheet = {}
ns.SpotSheet = Sheet

local ACCENT = { 0.35, 0.75, 1.0 }
local WIDTH, ROWS = 470, 10
local win, rows = nil, {}
local state = {
    spot = nil, fam = "fish", scope = "spot", simple = false,
    brackets = { b1 = true, b2 = true, b3 = true, b4 = true }, lureWith = true, lureWithout = true,
}

local function Label(parent, text, template)
    local fs = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    fs:SetText(text or "")
    fs:SetJustifyH("LEFT")
    return fs
end

local function SmallCheck(parent, text, onClick)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(20, 20)
    cb.label = Label(parent, text, "GameFontHighlightSmall")
    cb.label:SetPoint("LEFT", cb, "RIGHT", 1, 0)
    cb:SetScript("OnClick", onClick)
    return cb
end

local Refresh

local function Filter()
    local all = true
    for _, b in ipairs(Loot.BRACKETS) do if not state.brackets[b.key] then all = false end end
    local lure
    if state.lureWith and not state.lureWithout then lure = "with" end
    if state.lureWithout and not state.lureWith then lure = "without" end
    return { scope = state.scope, spot = state.spot, fam = state.fam,
             brackets = (not all) and state.brackets or nil, lure = lure, mine = state.mine }
end

local function CreateRow(i)
    local r = CreateFrame("Button", nil, win)
    r:SetSize(WIDTH - 32, 22)
    r:SetPoint("TOPLEFT", 16, -216 - (i - 1) * 23)
    local bg = r:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.04 or 0)
    local hl = r:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.12)
    r.icon = r:CreateTexture(nil, "ARTWORK")
    r.icon:SetSize(20, 20)
    r.icon:SetPoint("LEFT", 2, 0)
    r.name = Label(r, "")
    r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
    r.name:SetWidth(180)
    r.name:SetWordWrap(false)
    -- lure most used for this item (tooltip: lure, skill)
    -- skill of the fisher (with pole and lure) when it was caught
    r.lvl = Label(r, "", "GameFontHighlightSmall")
    r.lvl:SetPoint("RIGHT", -198, 0)
    r.lvl:SetJustifyH("RIGHT")
    r.lure = r:CreateTexture(nil, "ARTWORK")
    r.lure:SetSize(16, 16)
    r.lure:SetPoint("RIGHT", -176, 0)
    r.lureHover = CreateFrame("Frame", nil, r)
    r.lureHover:SetAllPoints(r.lure)
    r.lureHover:SetScript("OnEnter", function(self)
        local row = self:GetParent()
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        if row.lureID then
            GameTooltip:AddLine(L.SHEET_LURE_TT:format(ns.Fishing.ItemName(row.lureID)), 1, 1, 1)
        else
            GameTooltip:AddLine(L.SHEET_NO_LURE_TT, 1, 1, 1)
        end
        if row.skMin then GameTooltip:AddLine(L.SHEET_SKILL_TT:format(row.skMin, row.skAvg or row.skMin), 0.8, 0.8, 0.8) end
        GameTooltip:Show()
    end)
    r.lureHover:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r.barBg = r:CreateTexture(nil, "ARTWORK")
    r.barBg:SetColorTexture(1, 1, 1, 0.08)
    r.barBg:SetSize(110, 8)
    r.barBg:SetPoint("RIGHT", -56, 0)
    r.bar = r:CreateTexture(nil, "OVERLAY")
    r.bar:SetPoint("LEFT", r.barBg, "LEFT")
    r.bar:SetHeight(8)
    r.pct = Label(r, "", "GameFontHighlightSmall")
    r.pct:SetPoint("RIGHT", -6, 0)
    r:SetScript("OnEnter", function(self)
        if not self.itemID then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:SetItemByID(self.itemID)
        GameTooltip:Show()
    end)
    r:SetScript("OnLeave", function() GameTooltip:Hide() end)
    r:SetScript("OnClick", function(self)
        if self.itemID and IsShiftKeyDown() then
            local link = Loot.Link(self.itemID)
            if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
        end
    end)
    rows[i] = r
    return r
end

local function Build()
    win = CreateFrame("Frame", "OndursShoalsSpotSheet", UIParent, "BackdropTemplate")
    win:SetSize(WIDTH, 484)
    win:SetPoint("CENTER", 200, 20)
    win:SetFrameStrata("DIALOG")
    ns.Look.Layered(win)
    win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    win:SetBackdropColor(0.05, 0.06, 0.08, 0.96)
    win:SetBackdropBorderColor(0.25, 0.30, 0.36, 1)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    table.insert(UISpecialFrames, "OndursShoalsSpotSheet")
    -- the options window moved for the sheet goes back to its place
    win:SetScript("OnHide", function() Sheet.RestoreHost() end)

    -- background: debris picture on the Debris tab, else the picture chosen (cart by default)
    local bgBtn = ns.Look.BgButton(win)
    bgBtn:SetPoint("BOTTOMRIGHT", -16, 30)
    local pic = CreateFrame("Button", nil, win)
    pic:SetSize(110, 18)
    pic:SetPoint("RIGHT", bgBtn, "LEFT", -6, 0)
    pic.text = pic:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    pic.text:SetPoint("RIGHT")
    pic.text:SetTextColor(0.6, 0.63, 0.67)
    pic:SetScript("OnClick", function()
        -- each tab (fish / debris / other) keeps its own picture
        local list, imgs = ns.Look.SHEET_IMAGES, ns.db.settings.sheetImages
        local cur = imgs[state.fam] or ns.Look.SHEET_DEFAULT[state.fam]
        local i = 1
        for k, v in ipairs(list) do if v == cur then i = k end end
        imgs[state.fam] = list[i % #list + 1]
        Refresh()
    end)
    pic:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L.SHEET_PIC_TT, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    pic:SetScript("OnLeave", function() GameTooltip:Hide() end)
    win.pic = pic

    win.title = Label(win, "", "GameFontNormalLarge")
    win.title:SetPoint("TOPLEFT", 14, -12)
    win.title:SetWidth(WIDTH - 220)
    win.title:SetWordWrap(false)
    win.title:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    win.sub = Label(win, "", "GameFontHighlightSmall")
    win.sub:SetPoint("TOPLEFT", 14, -48)
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)

    -- category tabs with their % of appearance on the spot
    win.tabs = {}
    for i, fam in ipairs(ns.FAMILIES) do
        local t = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
        t:SetSize(140, 24)
        t:SetPoint("TOPLEFT", 16 + (i - 1) * 148, -70)
        t:SetText(L["SHEET_TAB_" .. fam])
        t:SetScript("OnClick", function() state.fam = fam; Refresh() end)
        t.pct = Label(win, "", "GameFontHighlightSmall")
        t.pct:SetPoint("TOP", t, "BOTTOM", 0, -2)
        win.tabs[fam] = t
    end

    -- filters
    local fl = Label(win, L.SHEET_SKILL, "GameFontNormalSmall")
    fl:SetPoint("TOPLEFT", 16, -118)
    local prev
    for _, b in ipairs(Loot.BRACKETS) do
        local cb = SmallCheck(win, b.label, function(self) state.brackets[b.key] = self:GetChecked() and true or false; Refresh() end)
        if prev then cb:SetPoint("LEFT", prev.label, "RIGHT", 8, 0) else cb:SetPoint("LEFT", fl, "RIGHT", 6, 0) end
        cb.key = b.key
        prev = cb
        win["br_" .. b.key] = cb
    end
    local ll = Label(win, L.SHEET_LURE, "GameFontNormalSmall")
    ll:SetPoint("TOPLEFT", 16, -142)
    win.lureWith = SmallCheck(win, L.SHEET_WITH, function(self) state.lureWith = self:GetChecked() and true or false; Refresh() end)
    win.lureWith:SetPoint("LEFT", ll, "RIGHT", 6, 0)
    win.lureWithout = SmallCheck(win, L.SHEET_WITHOUT, function(self) state.lureWithout = self:GetChecked() and true or false; Refresh() end)
    win.lureWithout:SetPoint("LEFT", win.lureWith.label, "RIGHT", 8, 0)
    local none = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    none:SetSize(110, 20)
    none:SetPoint("LEFT", win.lureWithout.label, "RIGHT", 14, 0)
    none:SetText(L.SHEET_NO_FILTER)
    none:SetScript("OnClick", function()
        for k in pairs(state.brackets) do state.brackets[k] = true end
        state.lureWith, state.lureWithout = true, true
        Refresh()
    end)

    -- scope + simple view
    win.scopeSpot = SmallCheck(win, L.SHEET_THIS_SPOT, function() state.scope = "spot"; Refresh() end)
    win.scopeSpot:SetPoint("TOPLEFT", 14, -164)
    win.scopeType = SmallCheck(win, L.SHEET_ALL_TYPE, function() state.scope = "type"; Refresh() end)
    win.scopeType:SetPoint("LEFT", win.scopeSpot.label, "RIGHT", 12, 0)
    win.simple = SmallCheck(win, L.SHEET_SIMPLE, function(self) state.simple = self:GetChecked() and true or false; Refresh() end)
    win.simple:SetPoint("LEFT", win.scopeType.label, "RIGHT", 16, 0)
    -- "My fishing": only my own catches (others' catches will come with the sharing)
    win.mine = SmallCheck(win, L.SHEET_MINE, function(self) state.mine = self:GetChecked() and true or false; Refresh() end)
    win.mine:SetPoint("LEFT", win.simple.label, "RIGHT", 16, 0)
    win.mine:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L.SHEET_MINE, 1, 1, 1)
        GameTooltip:AddLine(L.SHEET_MINE_TT, 0.8, 0.8, 0.8, true)
        GameTooltip:Show()
    end)
    win.mine:SetScript("OnLeave", function() GameTooltip:Hide() end)

    local line = win:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.35)
    line:SetSize(WIDTH - 32, 1)
    line:SetPoint("TOPLEFT", 16, -192)
    win.header = Label(win, L.SHEET_LOOT, "GameFontNormalSmall")
    win.header:SetPoint("TOPLEFT", 18, -198)
    local lh = Label(win, L.SHEET_LURE_COL, "GameFontNormalSmall")
    lh:SetPoint("TOPLEFT", WIDTH - 16 - 176 - 22, -198)
    local vh = Label(win, L.SHEET_LVL_COL, "GameFontNormalSmall")
    vh:SetPoint("TOPLEFT", WIDTH - 16 - 198 - 40, -198)

    -- "Go there"
    local go = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    go:SetSize(150, 22)
    go:SetPoint("TOPRIGHT", -34, -10)
    go:SetScript("OnClick", function() if state.spot then ns.Travel.Toggle(state.spot) end end)
    win.go = go
    go:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(L.GO_THERE, 1, 0.82, 0.2)
        GameTooltip:AddLine(L.GO_THERE_TT, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    go:SetScript("OnLeave", function() GameTooltip:Hide() end)

    win.empty = Label(win, "", "GameFontDisable")
    win.empty:SetPoint("TOPLEFT", 24, -228)
    win.empty:SetWidth(WIDTH - 48)
    win.empty:SetWordWrap(true)
    win.footer = Label(win, "", "GameFontHighlightSmall")
    win.footer:SetPoint("BOTTOMLEFT", 16, 14)
    win.footer:SetWidth(WIDTH - 32)
end

Refresh = function()
    if not (win and state.spot) then return end
    local spot = state.spot
    local title = spot.water and L.WATER_TITLE or spot.tname or L["FAM_" .. (spot.fam or "fish") .. "_LONG"]
    win.title:SetText(title)
    win.sub:SetText(("%s  %.1f, %.1f  ·  |cffffd100%s|r  ·  %s"):format(Data.ZoneName(spot.m), spot.x * 100, spot.y * 100,
        L.REGION_LVL:format(Data.ZoneLevelText(spot.m)), L["STATUS_" .. Data.Status(spot)]))

    -- "Go there" or "Stop tracking"
    if ns.Travel.IsTracking(spot) then
        win.go:SetText("|T" .. ns.MEDIA .. "cross:12:12:0:0:64:64:0:64:0:64:255:90:70|t " .. L.STOP_TRACKING)
    else
        win.go:SetText("|T" .. ns.MEDIA .. "swap:12:12:0:0:32:32:0:32:0:32:255:210:80|t " .. L.GO_THERE)
    end

    -- background picture
    local key = ns.db.settings.sheetImages[state.fam] or ns.Look.SHEET_DEFAULT[state.fam]
    ns.Look.SetBackground(win, key, "sheet")
    win.pic.text:SetText(L.SHEET_PIC:format(L["PIC_" .. key]))
    local bw = ns.db.settings.bgWin and ns.db.settings.bgWin.sheet
    win.pic:SetShown((bw and bw.mode or "random") ~= "none")

    local share = Loot.FamilyShare(spot)
    for fam, t in pairs(win.tabs) do
        -- selected tab: highlighted, golden text; the others greyed
        if fam == state.fam then
            t:LockHighlight(); t:SetAlpha(1)
            t:SetText("|cffffd100" .. L["SHEET_TAB_" .. fam] .. "|r")
        else
            t:UnlockHighlight(); t:SetAlpha(share[fam] > 0 and 0.7 or 0.45)
            t:SetText("|cffb0b0b0" .. L["SHEET_TAB_" .. fam] .. "|r")
        end
        t.pct:SetText(L.SHEET_SEEN_PCT:format(share[fam]))
    end
    for _, b in ipairs(Loot.BRACKETS) do win["br_" .. b.key]:SetChecked(state.brackets[b.key]) end
    win.lureWith:SetChecked(state.lureWith)
    win.lureWithout:SetChecked(state.lureWithout)
    win.scopeSpot:SetChecked(state.scope == "spot")
    win.scopeType:SetChecked(state.scope == "type")
    win.simple:SetChecked(state.simple)
    win.mine:SetChecked(state.mine)

    local items, total, avgSkill, lurePct = Loot.Items(Filter())
    local families = Loot.ItemFamilies()
    local showExclusive = Loot.FamiliesWithData() >= 2
    local low = total < Loot.LOW_DATA
    for i = 1, ROWS do
        local r = rows[i] or CreateRow(i)
        local it = items[i]
        if it then
            r.itemID = it.id
            r.icon:SetTexture(ns.Fishing.ItemIcon(it.id))
            local name = Loot.ColoredName(it.id)
            if showExclusive and Loot.IsExclusive(it.id, state.fam, families) then
                name = name .. "  |cffffd100* " .. L.SHEET_EXCLUSIVE .. "|r"
            end
            r.name:SetText(name)
            r.lureID, r.skMin, r.skAvg = it.lure, it.skMin, it.skAvg
            r.lvl:SetText(it.skAvg and ("|cffffffff%d|r"):format(it.skAvg) or "|cff888888—|r")
            if it.lure then
                r.lure:SetTexture(ns.Fishing.ItemIcon(it.lure)); r.lure:SetVertexColor(1, 1, 1); r.lure:SetAlpha(1)
            else
                r.lure:SetTexture(ns.MEDIA .. "cross"); r.lure:SetVertexColor(0.5, 0.5, 0.5); r.lure:SetAlpha(0.6)
            end
            if state.simple then
                r.bar:Hide(); r.barBg:Hide(); r.pct:SetText("")
            else
                r.barBg:Show(); r.bar:Show()
                r.bar:SetWidth(math.max(1, 110 * it.pct / 100))
                if low then r.bar:SetColorTexture(0.5, 0.5, 0.5, 0.8) else r.bar:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.9) end
                r.pct:SetText((low and "|cff888888" or "|cffffffff") .. ("%d %%"):format(math.floor(it.pct + 0.5)) .. "|r")
            end
            r:Show()
        else
            r.itemID = nil
            r:Hide()
        end
    end
    if total == 0 then
        win.empty:SetText(L.SHEET_EMPTY)
        win.empty:Show()
    else
        win.empty:Hide()
    end
    local foot = L.SHEET_FOOTER:format(ns.Plural(total, "N_CATCH", "N_CATCHES"), avgSkill or "—", lurePct)
    if low and total > 0 then foot = foot .. "  |cff888888" .. L.SHEET_LOW .. "|r" end
    if #items > ROWS then foot = foot .. "  " .. L.SHEET_MORE:format(#items - ROWS) end
    win.footer:SetText(foot)
end

function Sheet.RestoreHost()
    local m = Sheet.moved
    if not m or InCombatLockdown() then return end
    Sheet.moved = nil
    pcall(function()
        m.frame:ClearAllPoints()
        for _, p in ipairs(m.points) do m.frame:SetPoint(unpack(p)) end
    end)
end

-- Same spot clicked again: the sheet closes; otherwise it opens (lists, map circles)
function Sheet.IsShownFor(spot)
    return win ~= nil and win:IsShown() and state.spot ~= nil and spot ~= nil and state.spot.id == spot.id
end

function Sheet.Toggle(spot, dockTo, recenter)
    if Sheet.IsShownFor(spot) then
        win:Hide()
        return false
    end
    Sheet.Open(spot, dockTo, recenter)
    return true
end

function Sheet.Hide()
    if win then win:Hide() end
end

-- dockTo: a window to stick to (its right side), e.g. the search window
-- dockTo: a window to stick to (its right side), e.g. the search window or the options.
-- recenter: dockTo is one of our windows -> move it so that both windows are centred together.
function Sheet.Open(spot, dockTo, recenter)
    if not spot then return end
    if not win then Build() end
    Sheet.dockHost = dockTo -- 1.3.4: the window it sticks to (to arrange the windows with the map)
    Sheet.frame = win
    if dockTo then
        if recenter and not InCombatLockdown() and ns.db.settings.autoArrange ~= false then
            local dw, ww = dockTo:GetWidth() or 0, win:GetWidth() or 0
            local total = dw + 4 + ww
            -- remember where a Blizzard window was, to put it back when the sheet closes
            if recenter == "restore" and not Sheet.moved then
                local points = {}
                for i = 1, dockTo:GetNumPoints() do points[i] = { dockTo:GetPoint(i) } end
                Sheet.moved = { frame = dockTo, points = points }
            end
            pcall(function()
                dockTo:ClearAllPoints()
                dockTo:SetPoint("CENTER", UIParent, "CENTER", (dw - total) / 2, 0)
            end)
        end
        win:ClearAllPoints()
        win:SetPoint("TOPLEFT", dockTo, "TOPRIGHT", 4, 0)
    end
    state.spot = spot
    -- open on the category last seen on this spot (a pool that is mostly debris opens on Debris)
    state.fam = spot.fam or "fish"
    local t = spot.types or {}
    if (t.debris or 0) > (t.fish or 0) and (t.debris or 0) >= (t.other or 0) then state.fam = "debris" end
    win:Show()
    Refresh()
end

ns.On("FISHING_UPDATE", function() if win and win:IsShown() then Refresh() end end)
ns.On("BG_CHANGED", function() if win and win:IsShown() then Refresh() end end)
ns.On("TRAVEL_CHANGED", function() if win and win:IsShown() then Refresh() end end)
ns.On("REFRESH", function()
    if win and win:IsShown() then
        if state.spot and not ns.db.spots[state.spot.id] and not (ns.Water and ns.Water.Get(state.spot.id)) then win:Hide() else Refresh() end
    end
end)
