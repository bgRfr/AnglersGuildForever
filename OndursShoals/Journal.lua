-- Ondur's Shoals - fishing journal: this session, all time, zones, best spots
local ADDON, ns = ...
local L = ns.L
local F, Loot, Data = ns.Fishing, ns.Loot, ns.Data

local J = {}
ns.Journal = J

local ACCENT = { 0.35, 0.75, 1.0 }
local W, H = 800, 490

local win, current = nil, "session"
local pages = {}

local function Label(parent, text, template)
    local fs = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    fs:SetText(text or "")
    fs:SetJustifyH("LEFT")
    return fs
end

local function Clock(seconds)
    seconds = math.max(0, math.floor(seconds or 0))
    return ("%d:%02d:%02d"):format(seconds / 3600, (seconds % 3600) / 60, seconds % 60)
end

-- Opens the world map on a spot and highlights it
local function ShowSpotOnMap(spot)
    if not spot then return end
    ns.Search.Apply(Data.ZoneName(spot.m), { [spot.id] = true })
    if not WorldMapFrame:IsShown() then
        if ToggleWorldMap then pcall(ToggleWorldMap) else pcall(ShowUIPanel, WorldMapFrame) end
    end
    pcall(WorldMapFrame.SetMapID, WorldMapFrame, spot.m)
end

local function ShowZoneOnMap(mapID)
    if not WorldMapFrame:IsShown() then
        if ToggleWorldMap then pcall(ToggleWorldMap) else pcall(ShowUIPanel, WorldMapFrame) end
    end
    pcall(WorldMapFrame.SetMapID, WorldMapFrame, mapID)
end

---------------------------------------------------------------------------
-- Reusable pieces
---------------------------------------------------------------------------
local function StatBox(parent, x, title)
    local b = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    b:SetSize(126, 50)
    b:SetPoint("TOPLEFT", x, 0)
    b:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    b:SetBackdropColor(1, 1, 1, 0.03)
    b:SetBackdropBorderColor(0.25, 0.30, 0.36, 1)
    local t = Label(b, title, "GameFontNormalSmall")
    t:SetPoint("TOPLEFT", 8, -6)
    t:SetTextColor(0.6, 0.63, 0.67)
    b.value = Label(b, "", "GameFontHighlightLarge")
    b.value:SetPoint("BOTTOMLEFT", 8, 7)
    return b
end

-- List of item rows (icon, name, count, %) with item tooltips
local function ItemList(parent, x, y, width, n, nameWidth)
    local list = { rows = {} }
    for i = 1, n do
        local r = CreateFrame("Button", nil, parent)
        r:SetSize(width, 20)
        r:SetPoint("TOPLEFT", x, y - (i - 1) * 21)
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.035 or 0)
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(18, 18)
        r.icon:SetPoint("LEFT", 2, 0)
        r.name = Label(r, "")
        r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
        r.name:SetWidth(nameWidth or (width - 120))
        r.name:SetWordWrap(false)
        r.count = Label(r, "", "GameFontHighlightSmall")
        r.count:SetPoint("RIGHT", -52, 0)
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
        list.rows[i] = r
    end
    function list:Set(items)
        for i, r in ipairs(self.rows) do
            local it = items[i]
            if it then
                r.itemID = it.id
                r.icon:SetTexture(F.ItemIcon(it.id))
                r.name:SetText(Loot.ColoredName(it.id))
                r.count:SetText(it.count or "")
                r.pct:SetText(it.pct and ("%d %%"):format(math.floor(it.pct + 0.5)) or (it.text or ""))
                r:Show()
            else
                r.itemID = nil
                r:Hide()
            end
        end
    end
    return list
end

-- Generic table rows (text columns), clickable
local function TableRows(parent, y, cols, n, onClick)
    local t = { rows = {} }
    for _, c in ipairs(cols) do
        local h = Label(parent, c[1], "GameFontNormalSmall")
        h:SetPoint("TOPLEFT", c[2], y)
        h:SetTextColor(0.6, 0.63, 0.67)
    end
    for i = 1, n do
        local r = CreateFrame("Button", nil, parent)
        r:SetSize(W - 200, 20)
        r:RegisterForClicks("LeftButtonUp", "RightButtonUp")
        r:SetPoint("TOPLEFT", 0, y - 18 - (i - 1) * 21)
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.035 or 0)
        local hl = r:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.12)
        r.cells = {}
        for k, c in ipairs(cols) do
            local fs = Label(r, "", "GameFontHighlightSmall")
            fs:SetPoint("LEFT", c[2], 0)
            fs:SetWidth(c[3] or 120)
            fs:SetWordWrap(false)
            r.cells[k] = fs
        end
        r:SetScript("OnClick", function(self) if self.data and onClick then onClick(self.data) end end)
        r:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            -- full texts of the line (they can be cut), then the item
            if self.full then GameTooltip:AddLine(self.full, 1, 1, 1, true) end
            if self.itemID then
                local name = Loot.ColoredName(self.itemID)
                GameTooltip:AddLine(name)
            end
            GameTooltip:AddLine(L.J_CLICK_MAP, 0.4, 0.8, 1)
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        t.rows[i] = r
    end
    return t
end

---------------------------------------------------------------------------
-- Pages
---------------------------------------------------------------------------
local function BuildStatsPage(p, withSessionButton)
    p.boxes = {
        casts = StatBox(p, 0, L.J_CASTS), catches = StatBox(p, 134, L.J_CATCHES),
        rate = StatBox(p, 268, L.J_RATE), hour = StatBox(p, 402, L.J_PER_HOUR),
    }
    local h1 = Label(p, L.J_CAUGHT, "GameFontNormalSmall")
    h1:SetPoint("TOPLEFT", 0, -66)
    p.items = ItemList(p, 0, -84, 330, 14)
    local h2 = Label(p, L.J_RECENT, "GameFontNormalSmall")
    h2:SetPoint("TOPLEFT", 350, -66)
    p.recent = ItemList(p, 350, -84, 250, 14, 190)
    p.empty = Label(p, L.J_EMPTY, "GameFontDisable")
    p.empty:SetPoint("TOPLEFT", 4, -90)
    p.foot = Label(p, "", "GameFontHighlightSmall")
    p.foot:SetPoint("BOTTOMLEFT", 0, 4)
    if withSessionButton then
        local b = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
        b:SetSize(140, 22)
        b:SetPoint("BOTTOMLEFT", 0, 0)
        b:SetText(L.J_NEW_SESSION)
        b:SetScript("OnClick", function() F.NewSession(); J.Refresh() end)
        p.foot:ClearAllPoints()
        p.foot:SetPoint("LEFT", b, "RIGHT", 12, 0)
    end
end

local function FillStats(p, catches, casts, seconds)
    local grouped, total = Loot.Group(catches)
    p.boxes.casts.value:SetText(casts and casts > 0 and casts or "—")
    p.boxes.catches.value:SetText(#catches)
    p.boxes.rate.value:SetText((casts and casts > 0) and (math.floor(#catches / casts * 100 + 0.5) .. " %") or "—")
    local perHour = (seconds and seconds >= 60) and math.floor(#catches / (seconds / 3600) + 0.5) or nil
    p.boxes.hour.value:SetText((perHour and perHour or "-") .. "  |cff9aa4ae" .. Clock(seconds) .. "|r")
    p.items:Set(grouped)
    local recent = {}
    for i = #catches, math.max(1, #catches - 13), -1 do
        local c = catches[i]
        table.insert(recent, { id = c.i, text = date("%H:%M", c.t) })
    end
    p.recent:Set(recent)
    p.empty:SetShown(#catches == 0)
end

local function RefreshSession(p)
    local s = F.session
    local seconds = s.first and ((s.last or time()) - s.first) or 0
    FillStats(p, Loot.SessionCatches(), s.casts, seconds)
    p.foot:SetText(s.first and L.J_SESSION_SINCE:format(date("%H:%M", s.first)) or "")
end

local function RefreshAll(p)
    local catches = ns.db.catches or {}
    local st = ns.db.stats or {}
    FillStats(p, catches, st.casts, nil)
    p.boxes.hour.value:SetText("—")
    p.foot:SetText(#catches > 0 and L.J_LOGGING_SINCE:format(date("%d/%m/%Y", catches[1].t)) or "")
end

-- Previous sessions: a list, then the detail of the session clicked
local function SessionCatches(sess)
    local list = {}
    for _, c in ipairs(ns.db.catches or {}) do
        if c.t >= sess.first and c.t <= (sess.last or sess.first) + 5 then table.insert(list, c) end
    end
    return list
end

local function BuildPast(p)
    p.listView = CreateFrame("Frame", nil, p)
    p.listView:SetAllPoints()
    p.table = TableRows(p.listView, 0, {
        { L.J_COL_DATE, 4, 110 }, { L.J_COL_ZONE, 118, 140 }, { L.J_COL_TIME, 262, 60 },
        { L.J_CASTS, 326, 55 }, { L.J_CATCHES, 384, 55 }, { L.J_RATE, 442, 50 }, { L.J_COL_RARE, 496, 110 },
    }, 18, function(sess) p.detail = sess; J.Refresh() end)
    p.empty = Label(p.listView, L.J_NO_PAST, "GameFontDisable")
    p.empty:SetPoint("TOPLEFT", 4, -26)
    p.empty:SetWidth(W - 220)

    p.detailView = CreateFrame("Frame", nil, p)
    p.detailView:SetAllPoints()
    BuildStatsPage(p.detailView, false)
    local back = CreateFrame("Button", nil, p.detailView, "UIPanelButtonTemplate")
    back:SetSize(120, 22)
    back:SetPoint("BOTTOMLEFT", 0, 0)
    back:SetText(L.J_BACK)
    back:SetScript("OnClick", function() p.detail = nil; J.Refresh() end)
    p.detailView.foot:ClearAllPoints()
    p.detailView.foot:SetPoint("LEFT", back, "RIGHT", 12, 0)
end

local function RefreshPast(p)
    local sessions = ns.db.sessions or {}
    p.listView:SetShown(p.detail == nil)
    p.detailView:SetShown(p.detail ~= nil)
    if p.detail then
        local sess = p.detail
        FillStats(p.detailView, SessionCatches(sess), sess.casts, (sess.last or sess.first) - sess.first)
        local txt = L.J_SESSION_OF:format(date("%d/%m %H:%M", sess.first), sess.zoneName or "?")
        if (sess.gain or 0) > 0 then txt = txt .. "  |cff33ff55" .. L.PANEL_LVL:format(sess.gain) .. "|r" end
        p.detailView.foot:SetText(txt)
        return
    end
    for i, r in ipairs(p.table.rows) do
        local sess = sessions[i]
        if sess then
            local catches = SessionCatches(sess)
            local rare, rq
            for _, c in ipairs(catches) do
                local q = Loot.Quality(c.i) or 1
                if not rare or q > rq then rare, rq = c.i, q end
            end
            r.data, r.itemID = sess, rare
            r.cells[1]:SetText(date("%d/%m  %H:%M", sess.first))
            r.cells[2]:SetText(sess.zoneName or "?")
            r.cells[3]:SetText(Clock((sess.last or sess.first) - sess.first))
            r.cells[4]:SetText(sess.casts)
            r.cells[5]:SetText(sess.catches)
            r.cells[6]:SetText(sess.casts > 0 and (math.floor(sess.catches / sess.casts * 100 + 0.5) .. " %") or "—")
            r.cells[7]:SetText(rare and Loot.ColoredName(rare) or "—")
            r.full = L.J_SESSION_OF:format(date("%d/%m %H:%M", sess.first), sess.zoneName or "?")
            r:Show()
        else
            r.data, r.itemID = nil, nil
            r:Hide()
        end
    end
    p.empty:SetShown(#sessions == 0)
end

local function BuildZones(p)
    p.table = TableRows(p, 0, {
        { L.J_COL_ZONE, 4, 170 }, { L.J_CASTS, 178, 60 }, { L.J_CATCHES, 242, 60 },
        { L.J_RATE, 306, 55 }, { L.J_MOST, 365, 230 },
    }, 18, function(z) ShowZoneOnMap(z.mapID) end)
    p.empty = Label(p, L.J_EMPTY, "GameFontDisable")
    p.empty:SetPoint("TOPLEFT", 4, -26)
end

local function RefreshZones(p)
    local zones = Loot.Zones()
    for i, r in ipairs(p.table.rows) do
        local z = zones[i]
        if z then
            r.data = z
            r.itemID = z.top
            r.cells[1]:SetText(z.name)
            r.cells[2]:SetText(z.casts or "—")
            r.cells[3]:SetText(z.catches)
            r.cells[4]:SetText(z.casts and z.casts > 0 and (math.floor(z.catches / z.casts * 100 + 0.5) .. " %") or "—")
            r.cells[5]:SetText(z.top and (Loot.ColoredName(z.top) .. "  x" .. z.topCount) or "—")
            r.full = z.name
            r:Show()
        else
            r.data, r.itemID = nil, nil
            r:Hide()
        end
    end
    p.empty:SetShown(#zones == 0)
end

local function BuildBest(p)
    local intro = Label(p, L.J_BEST_INTRO, "GameFontHighlightSmall")
    intro:SetPoint("TOPLEFT", 0, 0)
    intro:SetWidth(W - 200)
    p.table = TableRows(p, -30, {
        { L.J_COL_SPOT, 4, 180 }, { L.J_COL_ZONE, 188, 120 }, { L.J_CATCHES, 312, 50 },
        { L.J_COL_SKILL, 366, 55 }, { L.J_COL_RARE, 425, 175 },
    }, 16, function(s) ShowSpotOnMap(s.spot) end)
    p.empty = Label(p, L.J_EMPTY_SPOTS, "GameFontDisable")
    p.empty:SetPoint("TOPLEFT", 4, -56)
end

local function RefreshBest(p)
    local list = Loot.BestSpots()
    for i, r in ipairs(p.table.rows) do
        local s = list[i]
        if s then
            r.data = s
            r.itemID = s.rare
            r.cells[1]:SetText(s.spot.tname or L["FAM_" .. (s.spot.fam or "fish") .. "_LONG"])
            r.cells[2]:SetText(Data.ZoneName(s.spot.m))
            r.cells[3]:SetText(s.catches)
            r.cells[4]:SetText(s.skill or "—")
            r.cells[5]:SetText(s.rare and Loot.ColoredName(s.rare) or "—")
            r.full = (s.spot.tname or L["FAM_" .. (s.spot.fam or "fish") .. "_LONG"]) .. " - " .. Data.ZoneName(s.spot.m)
            r:Show()
        else
            r.data, r.itemID = nil, nil
            r:Hide()
        end
    end
    p.empty:SetShown(#list == 0)
end

local PAGES = {
    { key = "session", label = "J_TAB_SESSION", build = function(p) BuildStatsPage(p, true) end, refresh = RefreshSession },
    { key = "past", label = "J_TAB_PAST", build = BuildPast, refresh = RefreshPast },
    { key = "all", label = "J_TAB_ALL", build = function(p) BuildStatsPage(p, false) end, refresh = RefreshAll },
    { key = "zones", label = "J_TAB_ZONES", build = BuildZones, refresh = RefreshZones },
    { key = "best", label = "J_TAB_BEST", build = BuildBest, refresh = RefreshBest },
}

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
local function UpdateModeButton()
    if not win then return end
    local on = ns.db.settings.fishing.keyActive
    win.mode:SetText(on and L.J_MODE_ON or L.J_MODE_OFF)
end

local function Build()
    win = CreateFrame("Frame", "OndursShoalsJournal", UIParent, "BackdropTemplate")
    win:SetSize(W, H)
    win:SetPoint("CENTER")
    win:SetFrameStrata("DIALOG")
    win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    win:SetBackdropColor(0.05, 0.06, 0.08, 0.96)
    win:SetBackdropBorderColor(0.25, 0.30, 0.36, 1)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    table.insert(UISpecialFrames, "OndursShoalsJournal")

    -- background picture, darkened (common setting: colour / black and white / none)
    ns.Look.SetBackground(win, "fisher")

    local title = Label(win, "ONDUR'S SHOALS  |cff9aa4ae" .. L.PANEL_JOURNAL .. "  v" .. ns.VERSION .. "|r", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    win.mode = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    win.mode:SetSize(180, 24)
    win.mode:SetPoint("RIGHT", close, "LEFT", -8, 0)
    win.mode:SetScript("OnClick", function()
        local f = ns.db.settings.fishing
        f.keyActive = not f.keyActive
        ns.Refresh()
        UpdateModeButton()
    end)

    -- left menu
    local nav = win:CreateTexture(nil, "BACKGROUND", nil, 2)
    nav:SetColorTexture(0, 0, 0, 0.45)
    nav:SetPoint("TOPLEFT", 1, -46)
    nav:SetPoint("BOTTOMLEFT", 1, 1)
    nav:SetWidth(160)
    win.navButtons = {}
    for i, def in ipairs(PAGES) do
        local b = CreateFrame("Button", nil, win)
        b:SetSize(158, 26)
        b:SetPoint("TOPLEFT", 2, -54 - (i - 1) * 28)
        b.text = Label(b, L[def.label], "GameFontHighlight")
        b.text:SetPoint("LEFT", 14, 0)
        b.bar = b:CreateTexture(nil, "ARTWORK")
        b.bar:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 1)
        b.bar:SetSize(3, 22)
        b.bar:SetPoint("LEFT", 0, 0)
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.06)
        b:SetScript("OnClick", function() J.Show(def.key) end)
        win.navButtons[def.key] = b
        local page = CreateFrame("Frame", nil, win)
        page:SetPoint("TOPLEFT", 180, -56)
        page:SetPoint("BOTTOMRIGHT", -16, 14)
        page:Hide()
        def.build(page)
        pages[def.key] = page
    end
    -- background choice
    local bgBtn = ns.Look.BgButton(win)
    bgBtn:SetPoint("BOTTOMLEFT", 16, 38)

    local settings = CreateFrame("Button", nil, win)
    settings:SetSize(158, 26)
    settings:SetPoint("BOTTOMLEFT", 2, 8)
    local st = Label(settings, L.J_SETTINGS, "GameFontHighlight")
    st:SetPoint("LEFT", 14, 0)
    settings:SetScript("OnClick", function() ns.OpenOptions(4) end)
end

function J.Refresh()
    if not (win and win:IsShown()) then return end
    for _, def in ipairs(PAGES) do
        local active = def.key == current
        pages[def.key]:SetShown(active)
        win.navButtons[def.key].bar:SetShown(active)
        win.navButtons[def.key].text:SetTextColor(active and 1 or 0.7, active and 1 or 0.72, active and 1 or 0.76)
        if active then def.refresh(pages[def.key]) end
    end
    UpdateModeButton()
end

function J.Show(key)
    if not win then Build() end
    current = key or current
    win:Show()
    ns.Look.SetBackground(win)
    J.Refresh()
end

function J.Toggle()
    if win and win:IsShown() then win:Hide() else J.Show() end
end

ns.On("FISHING_UPDATE", J.Refresh)
ns.On("REFRESH", J.Refresh)
