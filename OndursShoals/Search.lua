-- Ondur's Shoals - search window and search highlighting on the maps
local ADDON, ns = ...
local L = ns.L
local Data = ns.Data

local Search = {}
ns.Search = Search
Search.active = nil -- { label, ids = { [spotId] = true }, count }

---------------------------------------------------------------------------
-- Logic
---------------------------------------------------------------------------
local function lower(s) return (s or ""):lower() end

-- crit = { query, fams = { fish = true, ... }, zone = mapID|nil, mineOnly }
function Search.Match(spot, crit)
    if not Data.IsVisible(spot) or spot.mine == "deleted" then return false end
    if not crit.fams[spot.fam or "other"] then return false end
    if crit.zone and spot.m ~= crit.zone then return false end
    if crit.mineOnly and not (spot.mine == "manual" or spot.mine == "fished") then return false end
    local q = lower(crit.query):gsub("^%s+", ""):gsub("%s+$", "")
    if q == "" then return true end
    local fam = spot.fam or "other"
    local hay = table.concat({
        lower(spot.tname), lower(L["FAM_" .. fam]), lower(L["FAM_" .. fam .. "_LONG"]), lower(Data.ZoneName(spot.m)),
    }, " ")
    if hay:find(q, 1, true) then return true end
    -- search by loot: an item with this name was fished on the spot
    local pct = ns.Loot and ns.Loot.ItemShareOnSpot(spot, q, crit.maxSkill)
    if pct then return true, pct end
    return false
end

-- Results grouped by zone: { { mapID, name, count, ids = {} }, ... }
function Search.Run(crit)
    local byMap = {}
    for id, spot in Data.All() do
        local ok, pct = Search.Match(spot, crit)
        if ok then
            local g = byMap[spot.m]
            if not g then
                g = { mapID = spot.m, name = Data.ZoneName(spot.m), count = 0, ids = {} }
                byMap[spot.m] = g
            end
            g.count = g.count + 1
            g.ids[id] = true
            if pct and (not g.best or pct > g.best) then g.best = pct end
        end
    end
    local list = {}
    for _, g in pairs(byMap) do table.insert(list, g) end
    table.sort(list, function(a, b)
        if (a.best or 0) ~= (b.best or 0) then return (a.best or 0) > (b.best or 0) end -- loot: best chance first
        if a.count ~= b.count then return a.count > b.count end
        return a.name < b.name
    end)
    return list
end

function Search.Apply(label, ids)
    local n = 0
    for _ in pairs(ids) do n = n + 1 end
    Search.active = { label = label, ids = ids, count = n }
    ns.Refresh()
end

function Search.Clear()
    Search.active = nil
    ns.Refresh()
end

-- nil = no search, "hit" = matches the search, "dim" = does not match
function Search.Role(spot)
    local a = Search.active
    if not a then return nil end
    return a.ids[spot.id] and "hit" or "dim"
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
local win
local crit = { query = "", fams = { fish = true, debris = true, other = true }, zone = nil, mineOnly = false }
local results, rows, checked = {}, {}, {}

local ACCENT = { 0.35, 0.75, 1.0 }

local function SoonTooltip(frame)
    frame:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L.SOON, 1, 0.82, 0)
        if self.soonText then GameTooltip:AddLine(self.soonText, 1, 1, 1, true) end
        GameTooltip:Show()
    end)
    frame:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

local function Label(parent, text, template)
    local fs = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    fs:SetText(text)
    return fs
end

local function SmallCheck(parent, text, onClick)
    local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    cb:SetSize(22, 22)
    cb.label = Label(parent, text)
    cb.label:SetPoint("LEFT", cb, "RIGHT", 2, 0)
    if onClick then cb:SetScript("OnClick", onClick) end
    return cb
end

local RefreshResults

local function SetRowState()
    for i, row in ipairs(rows) do
        local g = results[i]
        if g then
            row.check:SetChecked(checked[g.mapID] ~= false)
        end
    end
end

local function SelectedIds()
    local ids, zones = {}, 0
    local lastZone
    for _, g in ipairs(results) do
        if checked[g.mapID] ~= false then
            zones = zones + 1
            lastZone = g.mapID
            for id in pairs(g.ids) do ids[id] = true end
        end
    end
    return ids, zones, lastZone
end

local function ShowOnMap()
    local ids, zones, lastZone = SelectedIds()
    local label = crit.query ~= "" and crit.query or L.SEARCH_ALL
    Search.Apply(label, ids)
    if zones == 1 and lastZone then
        if not WorldMapFrame:IsShown() then
            if ToggleWorldMap then pcall(ToggleWorldMap) else pcall(ShowUIPanel, WorldMapFrame) end
        end
        pcall(WorldMapFrame.SetMapID, WorldMapFrame, lastZone)
    end
end

local function CreateRow(i)
    local row = CreateFrame("Button", nil, win.list)
    row:SetSize(400, 22)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * 22)
    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.04 or 0)
    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.12)
    row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    row.check:SetSize(20, 20)
    row.check:SetPoint("LEFT", 2, 0)
    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    row.name:SetPoint("LEFT", row.check, "RIGHT", 4, 0)
    row.name:SetWidth(280)
    row.name:SetJustifyH("LEFT")
    row.count = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    row.count:SetPoint("RIGHT", -8, 0)
    local function toggle()
        local g = results[row.index]
        if not g then return end
        checked[g.mapID] = (checked[g.mapID] == false)
        SetRowState()
    end
    row.check:SetScript("OnClick", toggle)
    row:SetScript("OnClick", toggle)
    rows[i] = row
    return row
end

RefreshResults = function()
    if not win then return end
    results = Search.Run(crit)
    local total = 0
    for i, g in ipairs(results) do
        local row = rows[i] or CreateRow(i)
        row.index = i
        row.name:SetText(g.name)
        local txt = ns.Plural(g.count, "N_SPOT", "N_SPOTS")
        if g.best then txt = txt .. "  |cff33ff55" .. L.SEARCH_CHANCE:format(math.floor(g.best + 0.5)) .. "|r" end
        row.count:SetText(txt)
        row:Show()
        total = total + g.count
    end
    for i = #results + 1, #rows do rows[i]:Hide() end
    win.list:SetHeight(math.max(1, #results * 22))
    win.scroll:SetVerticalScroll(0)
    win.empty:SetShown(#results == 0)
    win.status:SetText(L[total == 1 and "SEARCH_FOUND_1" or "SEARCH_FOUND_N"]:format(
        ns.Plural(total, "N_SPOT", "N_SPOTS"), ns.Plural(#results, "N_ZONE", "N_ZONES")))
    SetRowState()
    local zoneName = crit.zone and Data.ZoneName(crit.zone) or L.SEARCH_ALL_ZONES
    win.zoneBtn:SetText(zoneName)
end

local function BuildWindow()
    win = CreateFrame("Frame", "OndursShoalsSearchFrame", UIParent, "BackdropTemplate")
    win:SetSize(500, 470)
    win:SetPoint("CENTER", 0, 40)
    win:SetFrameStrata("DIALOG")
    win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    win:SetBackdropColor(0.05, 0.06, 0.08, 0.95)
    win:SetBackdropBorderColor(0.25, 0.30, 0.36, 1)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    table.insert(UISpecialFrames, "OndursShoalsSearchFrame")

    local logo = win:CreateTexture(nil, "ARTWORK")
    logo:SetSize(22, 22)
    logo:SetPoint("TOPLEFT", 12, -10)
    logo:SetTexture("Interface\\Icons\\Trade_Fishing")
    logo:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local title = Label(win, "ONDUR'S SHOALS  |cff9aa4ae" .. L.SEARCH_TITLE .. "|r", "GameFontNormalLarge")
    title:SetPoint("LEFT", logo, "RIGHT", 8, 0)
    title:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)

    -- query
    local box = CreateFrame("EditBox", nil, win, "InputBoxTemplate")
    box:SetSize(300, 22)
    box:SetPoint("TOPLEFT", 20, -48)
    box:SetAutoFocus(false)
    local hint = Label(box, L.SEARCH_PLACEHOLDER, "GameFontDisable")
    hint:SetPoint("LEFT", 4, 0)
    box:SetScript("OnTextChanged", function(self)
        crit.query = self:GetText() or ""
        hint:SetShown(crit.query == "")
        RefreshResults()
    end)
    box:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    box:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
    win.box = box
    local loot = Label(win, L.SEARCH_LOOT_HINT, "GameFontDisableSmall")
    loot:SetPoint("TOPLEFT", box, "BOTTOMLEFT", -4, -4)

    -- types
    local tl = Label(win, L.SEARCH_TYPE)
    tl:SetPoint("TOPLEFT", 16, -96)
    local prev
    for _, fam in ipairs(ns.FAMILIES) do
        local cb = SmallCheck(win, L["FAM_" .. fam], function(self)
            crit.fams[fam] = self:GetChecked() and true or false
            RefreshResults()
        end)
        cb:SetChecked(true)
        if prev then cb:SetPoint("LEFT", prev.label, "RIGHT", 14, 0) else cb:SetPoint("LEFT", tl, "RIGHT", 8, 0) end
        prev = cb
    end

    -- zone + skill
    local zl = Label(win, L.SEARCH_ZONE)
    zl:SetPoint("TOPLEFT", 16, -126)
    local zoneBtn = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    zoneBtn:SetSize(170, 22)
    zoneBtn:SetPoint("LEFT", zl, "RIGHT", 8, 0)
    zoneBtn:SetScript("OnClick", function(self)
        if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
        MenuUtil.CreateContextMenu(self, function(_, root)
            root:CreateRadio(L.SEARCH_ALL_ZONES, function() return crit.zone == nil end,
                function() crit.zone = nil; RefreshResults() end)
            for _, z in ipairs(Data.Zones()) do
                root:CreateRadio(("%s (%d)"):format(z.name, z.count),
                    function() return crit.zone == z.mapID end,
                    function() crit.zone = z.mapID; RefreshResults() end)
            end
        end)
    end)
    win.zoneBtn = zoneBtn
    local skill = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    skill:SetSize(130, 22)
    skill:SetPoint("LEFT", zoneBtn, "RIGHT", 10, 0)
    local function SkillText()
        return crit.maxSkill and L.SEARCH_SKILL_MAX:format(crit.maxSkill) or L.SEARCH_SKILL
    end
    skill:SetText(SkillText())
    skill:SetScript("OnClick", function(self)
        if not (MenuUtil and MenuUtil.CreateContextMenu) then return end
        MenuUtil.CreateContextMenu(self, function(_, root)
            root:CreateRadio(L.SEARCH_SKILL_ANY, function() return crit.maxSkill == nil end,
                function() crit.maxSkill = nil; skill:SetText(SkillText()); RefreshResults() end)
            for _, v in ipairs({ 75, 150, 225, 300, 375 }) do
                root:CreateRadio(L.SEARCH_SKILL_MAX:format(v), function() return crit.maxSkill == v end,
                    function() crit.maxSkill = v; skill:SetText(SkillText()); RefreshResults() end)
            end
        end)
    end)

    -- options
    local mine = SmallCheck(win, L.SEARCH_MINE, function(self)
        crit.mineOnly = self:GetChecked() and true or false
        RefreshResults()
    end)
    mine:SetPoint("TOPLEFT", 14, -152)
    local reliable = SmallCheck(win, L.SEARCH_RELIABLE)
    reliable:SetPoint("LEFT", mine.label, "RIGHT", 18, 0)
    reliable:Disable()
    reliable.label:SetFontObject("GameFontDisable")
    reliable:SetMotionScriptsWhileDisabled(true)
    reliable.soonText = L.SOON_RELIABLE
    SoonTooltip(reliable)

    -- results header
    local line = win:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.35)
    line:SetSize(408, 1)
    line:SetPoint("TOPLEFT", 16, -184)
    local hz = Label(win, L.SEARCH_COL_ZONE, "GameFontNormalSmall")
    hz:SetPoint("TOPLEFT", 42, -190)
    local hc = Label(win, L.SEARCH_COL_SPOTS, "GameFontNormalSmall")
    hc:SetPoint("TOPRIGHT", -24, -190)

    local scroll = CreateFrame("ScrollFrame", nil, win)
    scroll:SetPoint("TOPLEFT", 16, -208)
    scroll:SetSize(408, 190)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local maxV = math.max(0, win.list:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.min(maxV, math.max(0, self:GetVerticalScroll() - delta * 44)))
    end)
    local list = CreateFrame("Frame", nil, scroll)
    list:SetSize(408, 1)
    scroll:SetScrollChild(list)
    win.scroll, win.list = scroll, list
    win.empty = Label(win, L.SEARCH_EMPTY, "GameFontDisable")
    win.empty:SetPoint("TOP", scroll, "TOP", 0, -30)

    -- bottom
    win.status = Label(win, "", "GameFontHighlightSmall")
    win.status:SetPoint("BOTTOMLEFT", 18, 48)
    local show = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    show:SetSize(190, 24)
    show:SetPoint("BOTTOMLEFT", 14, 14)
    show:SetText(L.SEARCH_SHOW)
    show:SetScript("OnClick", ShowOnMap)
    local clear = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    clear:SetSize(190, 24)
    clear:SetPoint("BOTTOMRIGHT", -14, 14)
    clear:SetText(L.SEARCH_CLEAR)
    clear:SetScript("OnClick", function() Search.Clear() end)

    win:SetScript("OnShow", RefreshResults)
end

function Search.Toggle()
    if not win then BuildWindow() end
    win:SetShown(not win:IsShown())
end

function Search.Open()
    if not win then BuildWindow() end
    win:Show()
    RefreshResults()
end

ns.On("REFRESH", function()
    if win and win:IsShown() then RefreshResults() end
end)
