-- Angler's Guild - fishing journal: this session, all time, zones, best spots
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
            GameTooltip:AddLine(L.J_ITEM_TT, 0.4, 0.8, 1, true)
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r:SetScript("OnClick", function(self)
            if not self.itemID then return end
            if IsShiftKeyDown() then
                local link = Loot.Link(self.itemID)
                if link and ChatEdit_InsertLink then ChatEdit_InsertLink(link) end
            else
                J.ShowItemSpots(self.itemID) -- where was it fished?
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
    local t = { rows = {}, headers = {} }
    for _, c in ipairs(cols) do
        local h = Label(parent, c[1], "GameFontNormalSmall")
        h:SetPoint("TOPLEFT", c[2], y)
        h:SetTextColor(0.6, 0.63, 0.67)
        table.insert(t.headers, h)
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
-- "Where was it fished?": small window over the journal, one line per spot
-- click = the spot sheet + a pin on the map; click again = pin removed, sheet closed
---------------------------------------------------------------------------
local itemPop
local GLYPH_POP = { fish = "glyph_fish", debris = "glyph_debris", other = "glyph_other" }

local function BuildItemPop()
    itemPop = CreateFrame("Frame", nil, win, "BackdropTemplate")
    itemPop:SetSize(400, 60)
    itemPop:SetPoint("TOPRIGHT", win, "TOPRIGHT", -14, -50)
    itemPop:SetFrameLevel((win:GetFrameLevel() or 0) + 30)
    itemPop:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    itemPop:SetBackdropColor(0.04, 0.05, 0.07, 0.97)
    itemPop:SetBackdropBorderColor(1, 0.82, 0.2, 0.7)
    itemPop:EnableMouse(true)
    itemPop.title = Label(itemPop, "", "GameFontNormal")
    itemPop.title:SetPoint("TOPLEFT", 10, -10)
    itemPop.title:SetWidth(350)
    itemPop.title:SetWordWrap(false)
    local close = CreateFrame("Button", nil, itemPop, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", 2, 2)
    itemPop.rows = {}
    for i = 1, 12 do
        local r = CreateFrame("Button", nil, itemPop)
        r:SetSize(380, 20)
        r:SetPoint("TOPLEFT", 10, -32 - (i - 1) * 21)
        local hl = r:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(0.35, 0.75, 1, 0.12)
        r.mark = r:CreateTexture(nil, "BACKGROUND")
        r.mark:SetAllPoints()
        r.mark:SetColorTexture(1, 0.82, 0.2, 0.12)
        r.text = Label(r, "", "GameFontHighlightSmall")
        r.text:SetPoint("LEFT", 2, 0)
        r.text:SetWidth(280)
        r.text:SetWordWrap(false)
        r.count = Label(r, "", "GameFontHighlightSmall")
        r.count:SetPoint("RIGHT", -4, 0)
        r:SetScript("OnClick", function(self)
            local spot = self.entry and self.entry.spot
            if not spot then return end
            if ns.Travel.IsTracking(spot) and ns.SpotSheet.IsShownFor(spot) then
                ns.Travel.Stop()
                ns.SpotSheet.Hide()
            else
                ns.SpotSheet.Open(spot, win, true)
                ns.Travel.GoTo(spot)
            end
            J.RefreshItemPop()
        end)
        r:SetScript("OnEnter", function(self)
            local e = self.entry
            if not e then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if e.spot then
                ns.Look.TooltipLines(GameTooltip, e.spot, false)
                GameTooltip:AddLine(ns.Travel.IsTracking(e.spot) and L.J_POP_CLICK_OFF or L.J_POP_CLICK_ON, 0.4, 0.8, 1, true)
            else
                GameTooltip:AddLine(L.J_POP_WATER_TT, 1, 1, 1, true)
            end
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        itemPop.rows[i] = r
    end
end

function J.RefreshItemPop()
    if not (itemPop and itemPop:IsShown() and itemPop.itemID) then return end
    local list = Loot.ItemSpots(itemPop.itemID)
    local nSpots = 0
    for _, e in ipairs(list) do if e.spot then nSpots = nSpots + 1 end end
    itemPop.title:SetText(("|T%s:14:14:0:0|t %s  |cff9aa4ae%s|r"):format(F.ItemIcon(itemPop.itemID),
        Loot.ColoredName(itemPop.itemID), L.J_POP_TITLE:format(ns.Plural(nSpots, "N_SPOT", "N_SPOTS"))))
    local shown = 0
    for i, r in ipairs(itemPop.rows) do
        local e = list[i]
        r.entry = e
        if e then
            shown = i
            if e.spot then
                local icon = ("|T%s%s:12:12:0:0:32:32:0:32:0:32:120:200:255|t"):format(ns.MEDIA, GLYPH_POP[e.spot.fam] or GLYPH_POP.other)
                r.text:SetText(("%s %s |cff9aa4ae%.1f, %.1f|r  %s"):format(icon, Data.ZoneName(e.spot.m), e.spot.x * 100, e.spot.y * 100,
                    e.spot.tname or L["FAM_" .. (e.spot.fam or "fish") .. "_LONG"]))
                local pct = e.total and e.total > 0 and math.floor(e.n / e.total * 100 + 0.5) or nil
                r.count:SetText(ns.Plural(e.n, "N_CATCH", "N_CATCHES") .. (pct and (" · " .. pct .. " %") or ""))
                r.mark:SetShown(ns.Travel.IsTracking(e.spot))
            else
                r.text:SetText(("|cff9aa4ae~ %s — %s|r"):format(e.m and Data.ZoneName(e.m) or "?", L.J_OPEN_WATER))
                r.count:SetText(ns.Plural(e.n, "N_CATCH", "N_CATCHES"))
                r.mark:Hide()
            end
            r:Show()
        else
            r:Hide()
        end
    end
    itemPop:SetHeight(40 + math.max(1, shown) * 21)
end

function J.ShowItemSpots(itemID)
    if not win then return end
    if not itemPop then BuildItemPop() end
    if itemPop:IsShown() and itemPop.itemID == itemID then itemPop:Hide() return end -- same item: close
    itemPop.itemID = itemID
    itemPop:Show()
    J.RefreshItemPop()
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

-- Sessions: the current one at the top, then the archived ones; the detail of a session
-- groups its catches by zone, then by spot (or open water), with the loot of each spot.
local function CurrentAsSession()
    local s = F.session
    if not s.first then return nil end
    return { first = s.first, last = s.last or s.first, casts = s.casts or 0, catches = s.catches or 0,
        gain = F.SessionGain and F.SessionGain() or 0, zone = s.zone,
        zoneName = s.zone and Data.ZoneName(s.zone) or nil, current = true }
end

local function AllSessions()
    local list = {}
    local cur = CurrentAsSession()
    if cur then table.insert(list, cur) end
    for _, sess in ipairs(ns.db.sessions or {}) do table.insert(list, sess) end
    return list
end

local GLYPH = { fish = "glyph_fish", debris = "glyph_debris", other = "glyph_other" }

-- Lines of the detail: { kind = "zone"|"spot"|"item", text, spot, id, n }
local function DetailLines(catches)
    local zones, order = {}, {}
    for _, c in ipairs(catches) do
        local zkey = c.m or 0
        local z = zones[zkey]
        if not z then
            z = { name = c.m and Data.ZoneName(c.m) or "?", n = 0, spots = {}, sorder = {} }
            zones[zkey] = z
            table.insert(order, zkey)
        end
        z.n = z.n + 1
        local skey = c.sp or "water"
        local sp = z.spots[skey]
        if not sp then
            sp = { id = c.sp, n = 0, items = {}, t = c.t }
            z.spots[skey] = sp
            table.insert(z.sorder, skey)
        end
        sp.n = sp.n + 1
        if c.t and (not sp.t or c.t < sp.t) then sp.t = c.t end
        sp.items[c.i] = (sp.items[c.i] or 0) + (c.n or 1)
    end
    local lines = {}
    for _, zkey in ipairs(order) do
        local z = zones[zkey]
        table.insert(lines, { kind = "zone", text = ("|cffffd100%s|r  |cff9aa4ae%s|r"):format(z.name, ns.Plural(z.n, "N_CATCH", "N_CATCHES")) })
        -- in the order they were fished, with the time of the first catch ("15:20")
        table.sort(z.sorder, function(a, b) return (z.spots[a].t or 0) < (z.spots[b].t or 0) end)
        for _, skey in ipairs(z.sorder) do
            local sp = z.spots[skey]
            local spot = sp.id and ns.db.spots[sp.id]
            local label
            if spot then
                local icon = ("|T%s%s:16:16:0:0:32:32:0:32:0:32:120:200:255|t"):format(ns.MEDIA, GLYPH[spot.fam] or GLYPH.other)
                label = ("%s %s |cff9aa4ae(%.1f, %.1f)|r"):format(icon, spot.tname or L["FAM_" .. (spot.fam or "fish") .. "_LONG"], spot.x * 100, spot.y * 100)
            else
                label = "|cff9aa4ae~|r " .. L.J_OPEN_WATER
            end
            local hour = sp.t and ("|cffd9c88c%s|r  "):format(date("%H:%M", sp.t)) or ""
            table.insert(lines, { kind = "spot", spot = spot, text = ("   %s%s  |cff9aa4ae— %s|r"):format(hour, label, ns.Plural(sp.n, "N_CATCH", "N_CATCHES")) })
            local items = {}
            for id, n in pairs(sp.items) do table.insert(items, { id = id, n = n }) end
            table.sort(items, function(a, b) return a.n > b.n end)
            -- 1.2: big icon, name and number, two loots per line (easier to read)
            for k = 1, #items, 2 do
                table.insert(lines, { kind = "item", a = items[k], b = items[k + 1] })
            end
        end
    end
    return lines
end

local function SessionCatches(sess)
    local list = {}
    for _, c in ipairs(ns.db.catches or {}) do
        if c.t >= sess.first and c.t <= (sess.last or sess.first) + 5 then table.insert(list, c) end
    end
    return list
end

J.AllSessions = function() return AllSessions() end
J.SessionCatches = function(sess) return SessionCatches(sess) end

local function BuildPast(p)
    p.listView = CreateFrame("Frame", nil, p)
    p.listView:SetAllPoints()
    p.table = TableRows(p.listView, 0, {
        { L.J_COL_DATE, 4, 78 }, { L.J_COL_ZONE, 84, 100 }, { L.J_COL_TIME, 186, 52 },
        { L.J_CASTS, 240, 44 }, { L.J_CATCHES, 286, 44 }, { L.J_RATE, 332, 40 },
        { L.J_COL_VALUE, 374, 68 }, { L.J_COL_GOLDH, 444, 68 }, { L.J_COL_RARE, 514, 90 },
    }, 18, function(sess) p.detail = sess; p.offset = 0; J.Refresh() end)
    p.empty = Label(p.listView, L.J_NO_PAST, "GameFontDisable")
    p.empty:SetPoint("TOPLEFT", 4, -26)
    p.empty:SetWidth(W - 220)

    -- detail: 4 boxes, then the lines zone / spot / loot
    p.detailView = CreateFrame("Frame", nil, p)
    p.detailView:SetAllPoints()
    local d = p.detailView
    d.boxes = {
        casts = StatBox(d, 0, L.J_CASTS), catches = StatBox(d, 134, L.J_CATCHES),
        rate = StatBox(d, 268, L.J_RATE), hour = StatBox(d, 402, L.J_PER_HOUR),
    }
    d.rows = {}
    local NLINES = 13
    for i = 1, NLINES do
        local r = CreateFrame("Button", nil, d)
        r:SetSize(W - 200, 24)
        r:SetPoint("TOPLEFT", 0, -62 - (i - 1) * 24)
        local hl = r:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(0.35, 0.75, 1, 0.10)
        r.text = Label(r, "", "GameFontHighlight")
        r.text:SetPoint("LEFT", 4, 0)
        r.text:SetWidth(W - 210)
        r.text:SetWordWrap(false)
        -- two loots per line: icon, name, number; each one with its own tooltip
        r.cells = {}
        for k, x in ipairs({ 40, 320 }) do
            local c = CreateFrame("Frame", nil, r)
            c:SetSize(270, 24)
            c:SetPoint("LEFT", x, 0)
            c.icon = c:CreateTexture(nil, "ARTWORK")
            c.icon:SetSize(20, 20)
            c.icon:SetPoint("LEFT", 0, 0)
            c.name = Label(c, "", "GameFontHighlight")
            c.name:SetPoint("LEFT", 26, 0)
            c.name:SetWidth(200)
            c.name:SetWordWrap(false)
            c.count = Label(c, "", "GameFontNormal")
            c.count:SetPoint("LEFT", 230, 0)
            c:EnableMouse(true)
            c:SetScript("OnEnter", function(self)
                if not self.id then return end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:SetItemByID(self.id)
                GameTooltip:Show()
            end)
            c:SetScript("OnLeave", function() GameTooltip:Hide() end)
            r.cells[k] = c
        end
        r:SetScript("OnClick", function(self)
            -- the spot sheet, docked to the right of the journal, both centred
            if self.line and self.line.spot then ns.SpotSheet.Toggle(self.line.spot, win, true) end
        end)
        r:SetScript("OnEnter", function(self)
            local line = self.line
            if not line then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            if line.kind == "spot" and line.spot then
                ns.Look.TooltipLines(GameTooltip, line.spot, false)
                GameTooltip:AddLine(L.J_SPOT_CLICK, 0.4, 0.8, 1)
            elseif line.kind == "item" then
                GameTooltip:Hide()
                return
            else
                GameTooltip:AddLine(line.text)
            end
            GameTooltip:Show()
        end)
        r:SetScript("OnLeave", function() GameTooltip:Hide() end)
        d.rows[i] = r
    end
    d:EnableMouseWheel(true)
    d:SetScript("OnMouseWheel", function(_, delta)
        p.offset = math.max(0, math.min(math.max(0, (p.nlines or 0) - NLINES), (p.offset or 0) - delta * 3))
        J.Refresh()
    end)
    local back = CreateFrame("Button", nil, d, "UIPanelButtonTemplate")
    back:SetSize(120, 22)
    back:SetPoint("BOTTOMLEFT", 0, 0)
    back:SetText(L.J_BACK)
    back:SetScript("OnClick", function() p.detail = nil; J.Refresh() end)
    d.foot = Label(d, "", "GameFontHighlightSmall")
    d.foot:SetPoint("LEFT", back, "RIGHT", 12, 0)
end

local function RefreshPast(p)
    local sessions = AllSessions()
    local detail = type(p.detail) == "table" and p.detail or nil
    p.listView:SetShown(detail == nil)
    p.detailView:SetShown(detail ~= nil)
    if detail then
        local sess = detail
        if sess.current then sess = CurrentAsSession() or sess end -- the current one keeps growing
        local d = p.detailView
        local catches = SessionCatches(sess)
        local seconds = (sess.last or sess.first) - sess.first
        d.boxes.casts.value:SetText(sess.casts > 0 and sess.casts or "—")
        d.boxes.catches.value:SetText(#catches)
        d.boxes.rate.value:SetText(sess.casts > 0 and (math.floor(#catches / sess.casts * 100 + 0.5) .. " %") or "—")
        local perHour = seconds >= 60 and math.floor(#catches / (seconds / 3600) + 0.5) or nil
        d.boxes.hour.value:SetText((perHour or "-") .. "  |cff9aa4ae" .. Clock(seconds) .. "|r")
        local lines = DetailLines(catches)
        p.nlines = #lines
        local off = p.offset or 0
        for i, r in ipairs(d.rows) do
            local line = lines[off + i]
            r.line = line
            if line then
                r.text:ClearAllPoints()
                if line.kind == "item" then
                    r.text:SetText("")
                    for k, it in ipairs({ line.a, line.b or false }) do
                        local c = r.cells[k]
                        if it then
                            c.id = it.id
                            c.icon:SetTexture(F.ItemIcon(it.id))
                            c.name:SetText(Loot.ColoredName(it.id))
                            c.count:SetText("x" .. it.n)
                            c:Show()
                        else
                            c.id = nil
                            c:Hide()
                        end
                    end
                else
                    for _, c in ipairs(r.cells) do c.id = nil; c:Hide() end
                    r.text:SetFontObject(line.kind == "zone" and "GameFontNormalLarge" or "GameFontHighlight")
                    r.text:SetPoint("LEFT", 4, 0)
                    r.text:SetWidth(W - 210)
                    r.text:SetText(line.text)
                end
                r:Show()
            else
                r:Hide()
            end
        end
        local txt = sess.current and L.J_CURRENT_OF:format(date("%H:%M", sess.first))
            or L.J_SESSION_OF:format(date("%d/%m %H:%M", sess.first), sess.zoneName or "?")
        if (sess.gain or 0) > 0 then txt = txt .. "  |cff33ff55" .. L.PANEL_LVL:format(sess.gain) .. "|r" end
        if #lines > #d.rows then txt = txt .. "  |cff9aa4ae" .. L.J_WHEEL .. "|r" end
        d.foot:SetText(txt)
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
            r.cells[1]:SetText(sess.current and ("|cff33ff55" .. L.J_CURRENT .. "|r") or date("%d/%m  %H:%M", sess.first))
            r.cells[2]:SetText(sess.zoneName or "?")
            r.cells[3]:SetText(Clock((sess.last or sess.first) - sess.first))
            r.cells[4]:SetText(sess.casts)
            r.cells[5]:SetText(#catches)
            r.cells[6]:SetText(sess.casts > 0 and (math.floor(#catches / sess.casts * 100 + 0.5) .. " %") or "—")
            -- 1.3: what the session brought (best price of each catch) and per hour
            local value = 0
            for _, c in ipairs(catches) do value = value + ns.Market.CatchValue(c) end
            local secs = (sess.last or sess.first) - sess.first
            r.cells[7]:SetText(value > 0 and ns.Market.MoneyShort(value) or "—")
            r.cells[8]:SetText((value > 0 and secs >= 60) and ns.Market.MoneyShort(value * 3600 / secs) or "—")
            r.cells[9]:SetText(rare and Loot.ColoredName(rare) or "—")
            r.full = sess.current and L.J_CURRENT_OF:format(date("%H:%M", sess.first))
                or L.J_SESSION_OF:format(date("%d/%m %H:%M", sess.first), sess.zoneName or "?")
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
        { L.J_COL_ZONE, 4, 150 }, { L.J_CASTS, 158, 55 }, { L.J_CATCHES, 216, 55 },
        { L.J_RATE, 274, 50 }, { L.J_COL_PERCATCH, 328, 80 }, { L.J_MOST, 412, 190 },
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
            r.cells[5]:SetText((z.perCatch or 0) > 0 and ns.Market.MoneyShort(z.perCatch) or "—")
            r.cells[6]:SetText(z.top and (Loot.ColoredName(z.top) .. "  x" .. z.topCount) or "—")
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
    p.mode = "rare"
    local intro = Label(p, L.J_BEST_INTRO, "GameFontHighlightSmall")
    intro:SetPoint("TOPLEFT", 0, 0)
    intro:SetWidth(W - 420)
    p.intro = intro
    -- 1.3: [ By rarity | By gold ]
    p.sw = {}
    for k, def in ipairs({ { "rare", L.J_BY_RARE, 100 }, { "gold", L.J_BY_GOLD, 90 } }) do
        local b = CreateFrame("Button", nil, p)
        b:SetSize(def[3], 20)
        b:SetPoint("TOPRIGHT", k == 1 and -92 or -2, 2)
        b.bg = b:CreateTexture(nil, "BACKGROUND")
        b.bg:SetAllPoints()
        local hl = b:CreateTexture(nil, "HIGHLIGHT")
        hl:SetAllPoints()
        hl:SetColorTexture(1, 1, 1, 0.12)
        b.text = Label(b, def[2], "GameFontHighlightSmall")
        b.text:SetPoint("CENTER")
        b:SetScript("OnClick", function() p.mode = def[1]; J.Refresh() end)
        p.sw[def[1]] = b
    end
    p.table = TableRows(p, -30, {
        { L.J_COL_SPOT, 4, 180 }, { L.J_COL_ZONE, 188, 120 }, { L.J_CATCHES, 312, 50 },
        { L.J_COL_SKILL, 366, 55 }, { L.J_COL_RARE, 425, 175 },
    }, 16, function(s) ShowSpotOnMap(s.spot) end)
    p.goldTable = TableRows(p, -30, {
        { L.J_COL_SPOT, 4, 180 }, { L.J_COL_ZONE, 188, 110 }, { L.J_CATCHES, 302, 46 },
        { L.J_COL_PERCATCH, 352, 80 }, { L.J_COL_GOLDH, 436, 80 }, { L.J_COL_SKILL, 520, 60 },
    }, 16, function(s) if not s.spot.water then ShowSpotOnMap(s.spot) end end)
    p.empty = Label(p, L.J_EMPTY_SPOTS, "GameFontDisable")
    p.empty:SetPoint("TOPLEFT", 4, -56)
end

local function RefreshBest(p)
    for mode, b in pairs(p.sw) do
        local on = p.mode == mode
        if on then b.bg:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.35) else b.bg:SetColorTexture(1, 1, 1, 0.05) end
        b.text:SetTextColor(on and 1 or 0.6, on and 1 or 0.63, on and 1 or 0.67)
    end
    local gold = p.mode == "gold"
    p.intro:SetText(gold and L.J_BEST_GOLD_INTRO or L.J_BEST_INTRO)
    -- two tables, one shown
    for _, r in ipairs(p.goldTable.rows) do r:Hide() end
    for _, r in ipairs(p.table.rows) do r:Hide() end
    for _, h in ipairs(p.table.headers) do h:SetShown(not gold) end
    for _, h in ipairs(p.goldTable.headers) do h:SetShown(gold) end
    local list = Loot.BestSpots(gold and "gold" or nil)
    if gold then
        for i, r in ipairs(p.goldTable.rows) do
            local s = list[i]
            if s then
                local name = s.spot.water and ("|cffff8c1f" .. L.WATER_TITLE .. "|r") or (s.spot.tname or L["FAM_" .. (s.spot.fam or "fish") .. "_LONG"])
                r.data, r.itemID = s, s.rare
                r.cells[1]:SetText(name)
                r.cells[2]:SetText(Data.ZoneName(s.spot.m))
                r.cells[3]:SetText(s.catches)
                r.cells[4]:SetText(s.perCatch > 0 and ns.Market.MoneyShort(s.perCatch) or "—")
                r.cells[5]:SetText(s.perHour and s.perHour > 0 and ns.Market.MoneyShort(s.perHour) or "—")
                r.cells[6]:SetText(s.skill or "—")
                r.full = name .. " - " .. Data.ZoneName(s.spot.m)
                r:Show()
            else
                r.data, r.itemID = nil, nil
            end
        end
        p.empty:SetShown(#list == 0)
        return
    end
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
    -- 1.1: under "Sessions" (it works on one or several sessions)
    { key = "market", label = "J_TAB_MARKET", sub = true,
        build = function(p) ns.MarketPage.Build(p) end, refresh = function(p) ns.MarketPage.Refresh(p) end },
    { key = "all", label = "J_TAB_ALL", build = function(p) BuildStatsPage(p, false) end, refresh = RefreshAll },
    { key = "zones", label = "J_TAB_ZONES", build = BuildZones, refresh = RefreshZones },
    { key = "best", label = "J_TAB_BEST", build = BuildBest, refresh = RefreshBest },
}

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
local function Build()
    win = CreateFrame("Frame", "OndursShoalsJournal", UIParent, "BackdropTemplate")
    win:SetSize(W, H)
    win:SetPoint("CENTER")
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
    table.insert(UISpecialFrames, "OndursShoalsJournal")

    -- background picture, darkened (common setting: colour / black and white / none)
    ns.Look.SetBackground(win, "random", "journal")

    local title = Label(win, "ANGLER'S GUILD  |cff9aa4ae" .. L.PANEL_JOURNAL .. "  v" .. ns.VERSION .. "|r", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -14)
    title:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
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
        b.text = Label(b, L[def.label], def.sub and "GameFontHighlightSmall" or "GameFontHighlight")
        b.text:SetPoint("LEFT", def.sub and 34 or 14, 0)
        if def.sub then -- small elbow: it belongs to the line above
            local v = b:CreateTexture(nil, "ARTWORK")
            v:SetColorTexture(0.6, 0.63, 0.67, 0.6)
            v:SetSize(1, 10); v:SetPoint("LEFT", 22, 4)
            local h = b:CreateTexture(nil, "ARTWORK")
            h:SetColorTexture(0.6, 0.63, 0.67, 0.6)
            h:SetSize(7, 1); h:SetPoint("LEFT", 22, -1)
        end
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
ns.On("TRAVEL_CHANGED", function() J.RefreshItemPop() end)
ns.On("REFRESH", J.Refresh)
