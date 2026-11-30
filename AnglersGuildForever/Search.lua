-- Angler's Guild - search window and search highlighting on the maps
local ADDON, ns = ...
local L = ns.L
local Data = ns.Data

local Search = {}
ns.Search = Search
Search.active = nil -- { label, ids = { [spotId] = true }, count }

---------------------------------------------------------------------------
-- Logic
---------------------------------------------------------------------------
-- Lower case without accents, so that "arc en ciel", "Arc-en-ciel" or "peche" all match
local ACCENTS = {
    ["à"] = "a", ["â"] = "a", ["ä"] = "a", ["é"] = "e", ["è"] = "e", ["ê"] = "e", ["ë"] = "e",
    ["î"] = "i", ["ï"] = "i", ["ô"] = "o", ["ö"] = "o", ["ù"] = "u", ["û"] = "u", ["ü"] = "u",
    ["ç"] = "c", ["œ"] = "oe", ["À"] = "a", ["É"] = "e", ["È"] = "e", ["Ê"] = "e", ["Ô"] = "o", ["Ç"] = "c",
}
function Search.Normalize(s)
    s = (s or ""):lower()
    for from, to in pairs(ACCENTS) do s = s:gsub(from, to) end
    return (s:gsub("[%-%'_]", " "))
end

-- every word typed must be found (in any order)
local function Words(q)
    local w = {}
    for word in Search.Normalize(q):gmatch("%S+") do table.insert(w, word) end
    return w
end
local function HasAll(text, words)
    for _, w in ipairs(words) do
        if not text:find(w, 1, true) then return false end
    end
    return true
end
Search.Words, Search.HasAll = Words, HasAll

-- crit = { query, fams = { fish = true, ... }, zone = mapID|nil, mineOnly, reliableOnly, maxSkill }
-- returns matched, % chance (search by loot), matching item
function Search.Match(spot, crit)
    if not Data.IsVisible(spot) or spot.mine == "deleted" then return false end
    if not crit.fams[spot.fam or "other"] then return false end
    if crit.zone and spot.m ~= crit.zone then return false end
    if crit.mineOnly and not (spot.mine == "manual" or spot.mine == "fished") then return false end
    if crit.reliableOnly and Data.IsDoubtful(spot) and not (spot.mine == "manual" or spot.mine == "fished") then return false end
    local words = Words(crit.query)
    if #words == 0 then return true end
    local fam = spot.fam or "other"
    local hay = Search.Normalize(table.concat({
        spot.tname or "", L["FAM_" .. fam], L["FAM_" .. fam .. "_LONG"], Data.ZoneName(spot.m),
        table.concat(spot.pnames or {}, " "),
    }, " "))
    if HasAll(hay, words) then return true end
    -- search by loot: an item with these words was fished on the spot
    if ns.Loot then
        local pct, item = ns.Loot.ItemShareOnSpot(spot, function(name) return HasAll(Search.Normalize(name), words) end, crit.maxSkill)
        if pct then return true, pct, item end
    end
    return false
end

-- One result per circle: { spot, pct, item }, best chance first, then by zone
function Search.Run(crit)
    local list = {}
    for _, spot in Data.All() do
        local ok, pct, item = Search.Match(spot, crit)
        if ok then table.insert(list, { spot = spot, pct = pct, item = item, zone = Data.ZoneName(spot.m) }) end
    end
    table.sort(list, function(a, b)
        if (a.pct or 0) ~= (b.pct or 0) then return (a.pct or 0) > (b.pct or 0) end
        if a.zone ~= b.zone then return a.zone < b.zone end
        return a.spot.id < b.spot.id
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
local GLYPH = { fish = "glyph_fish", debris = "glyph_debris", other = "glyph_other" }

local function SetRowState()
    for i, row in ipairs(rows) do
        local r = results[i]
        if r then row.check:SetChecked(checked[r.spot.id] ~= false) end
    end
end

local function SelectedIds()
    local ids, zones, n = {}, {}, 0
    local lastZone
    for _, r in ipairs(results) do
        if checked[r.spot.id] ~= false then
            ids[r.spot.id] = true
            if not zones[r.spot.m] then zones[r.spot.m] = true; n = n + 1 end
            lastZone = r.spot.m
        end
    end
    return ids, n, lastZone
end

local function OpenMapOn(mapID)
    if not WorldMapFrame:IsShown() then
        if ToggleWorldMap then pcall(ToggleWorldMap) else pcall(ShowUIPanel, WorldMapFrame) end
    end
    pcall(WorldMapFrame.SetMapID, WorldMapFrame, mapID)
end

local function ShowOnMap()
    local ids, zones, lastZone = SelectedIds()
    local label = crit.query ~= "" and crit.query or L.SEARCH_ALL
    Search.Apply(label, ids)
    if zones == 1 and lastZone then OpenMapOn(lastZone) end
end

local function CreateRow(i)
    local row = CreateFrame("Button", nil, win.list)
    row:SetSize(570, 22)
    row:SetPoint("TOPLEFT", 0, -(i - 1) * 22)
    row:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    local bg = row:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.04 or 0)
    local hl = row:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.12)
    row.check = CreateFrame("CheckButton", nil, row, "UICheckButtonTemplate")
    row.check:SetSize(20, 20)
    row.check:SetPoint("LEFT", 2, 0)
    row.icon = row:CreateTexture(nil, "ARTWORK")
    row.icon:SetSize(16, 16)
    row.icon:SetPoint("LEFT", row.check, "RIGHT", 2, 0)
    row.name = row:CreateFontString(nil, "ARTWORK", "GameFontHighlight")
    row.name:SetPoint("LEFT", row.icon, "RIGHT", 6, 0)
    row.name:SetWidth(410)
    row.name:SetJustifyH("LEFT")
    row.name:SetWordWrap(false)
    row.count = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    row.count:SetPoint("RIGHT", -8, 0)
    row.check:SetScript("OnClick", function()
        local r = results[row.index]
        if not r then return end
        checked[r.spot.id] = (checked[r.spot.id] == false)
        SetRowState()
    end)
    -- click on the line: this circle on the map; right-click: its loot
    row:SetScript("OnClick", function(_, btn)
        local r = results[row.index]
        if not r then return end
        if btn == "RightButton" then
            ns.SpotSheet.Toggle(r.spot, win, true)
        else
            Search.Apply(r.zone, { [r.spot.id] = true })
            OpenMapOn(r.spot.m)
            ns.SpotSheet.Toggle(r.spot, win, true) -- its loot, docked to the right, both centred
        end
    end)
    row:SetScript("OnEnter", function(self)
        local r = results[self.index]
        if not r then return end
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine((r.spot.tname or L["FAM_" .. (r.spot.fam or "fish") .. "_LONG"]) .. " - " .. r.zone, 1, 1, 1)
        if r.item then GameTooltip:AddLine(ns.Loot.ColoredName(r.item)) end
        GameTooltip:AddLine(L.SEARCH_ROW_TT, 0.4, 0.8, 1, true)
        GameTooltip:Show()
    end)
    row:SetScript("OnLeave", function() GameTooltip:Hide() end)
    rows[i] = row
    return row
end

RefreshResults = function()
    if not win then return end
    results = Search.Run(crit)
    local zones, nz = {}, 0
    for i, r in ipairs(results) do
        local row = rows[i] or CreateRow(i)
        row.index = i
        local spot = r.spot
        if r.item then
            row.icon:SetTexture(ns.Fishing.ItemIcon(r.item))
            row.icon:SetVertexColor(1, 1, 1)
        else
            row.icon:SetTexture(ns.MEDIA .. (GLYPH[spot.fam] or GLYPH.other))
            row.icon:SetVertexColor(ns.Look.Color(Data.Status(spot)))
        end
        local typeName = spot.tname or L["FAM_" .. (spot.fam or "fish") .. "_LONG"]
        row.name:SetText(("%s |cff9aa4ae%.0f, %.0f|r  %s"):format(r.zone, spot.x * 100, spot.y * 100, typeName))
        row.count:SetText(r.pct and ("|cff33ff55" .. L.SEARCH_CHANCE:format(math.floor(r.pct + 0.5)) .. "|r") or "")
        row:Show()
        if not zones[spot.m] then zones[spot.m] = true; nz = nz + 1 end
    end
    for i = #results + 1, #rows do rows[i]:Hide() end
    win.list:SetHeight(math.max(1, #results * 22))
    win.scroll:SetVerticalScroll(0)
    win.empty:SetShown(#results == 0)
    win.status:SetText(L[#results == 1 and "SEARCH_FOUND_1" or "SEARCH_FOUND_N"]:format(
        ns.Plural(#results, "N_SPOT", "N_SPOTS"), ns.Plural(nz, "N_ZONE", "N_ZONES")))
    SetRowState()
    local zoneName = crit.zone and Data.ZoneName(crit.zone) or L.SEARCH_ALL_ZONES
    win.zoneBtn:SetText(zoneName)
end

local function BuildWindow()
    win = CreateFrame("Frame", "OndursShoalsSearchFrame", UIParent, "BackdropTemplate")
    win:SetSize(620, 490)
    win:SetPoint("CENTER", 0, 40)
    win:SetFrameStrata("DIALOG")
    ns.Look.Layered(win)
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
    ns.Look.SetBackground(win, "random", "search")
    local bgBtn = ns.Look.BgButton(win)
    bgBtn:SetPoint("BOTTOMRIGHT", -18, 46)

    local logo = win:CreateTexture(nil, "ARTWORK")
    logo:SetSize(22, 22)
    logo:SetPoint("TOPLEFT", 12, -10)
    logo:SetTexture("Interface\\Icons\\Trade_Fishing")
    logo:SetTexCoord(0.08, 0.92, 0.08, 0.92)
    local title = Label(win, "ANGLER'S GUILD  |cff9aa4ae" .. L.SEARCH_TITLE .. "|r", "GameFontNormalLarge")
    title:SetPoint("LEFT", logo, "RIGHT", 8, 0)
    title:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)

    -- query
    local box = CreateFrame("EditBox", nil, win, "InputBoxTemplate")
    box:SetSize(360, 22)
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
    -- small square with a red cross: clear the text
    local clearBox = CreateFrame("Button", nil, win, "BackdropTemplate")
    clearBox:SetSize(20, 20)
    clearBox:SetPoint("LEFT", box, "RIGHT", 6, 0)
    clearBox:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    clearBox:SetBackdropColor(0.12, 0.05, 0.05, 0.9)
    clearBox:SetBackdropBorderColor(0.6, 0.2, 0.15, 1)
    local cx = clearBox:CreateTexture(nil, "ARTWORK")
    cx:SetSize(14, 14)
    cx:SetPoint("CENTER")
    cx:SetTexture(ns.MEDIA .. "cross")
    cx:SetVertexColor(1, 0.25, 0.2)
    clearBox:SetScript("OnClick", function() box:SetText(""); box:ClearFocus() end)
    clearBox:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L.SEARCH_CLEAR_TEXT, 1, 1, 1)
        GameTooltip:Show()
    end)
    clearBox:SetScript("OnLeave", function() GameTooltip:Hide() end)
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
        -- every zone of the game, by continent (a library to fill), with the number of circles
        local counts = {}
        for _, z in ipairs(Data.Zones()) do counts[z.mapID] = z.count end
        local listed = {}
        MenuUtil.CreateContextMenu(self, function(_, root)
            root:CreateRadio(L.SEARCH_ALL_ZONES, function() return crit.zone == nil end,
                function() crit.zone = nil; RefreshResults() end)
            local T = Enum and Enum.UIMapType
            for _, cont in ipairs({ 1414, 1415 }) do
                local info = C_Map.GetMapInfo(cont)
                local zones = (T and C_Map.GetMapChildrenInfo) and C_Map.GetMapChildrenInfo(cont, T.Zone, false) or {}
                if info and #zones > 0 then
                    table.sort(zones, function(a, b) return a.name < b.name end)
                    local total = 0
                    for _, z in ipairs(zones) do total = total + (counts[z.mapID] or 0) end
                    local sub = root:CreateButton(("%s (%d)"):format(info.name, total))
                    if sub.SetScrollMode then pcall(sub.SetScrollMode, sub, 22 * 16) end
                    for _, z in ipairs(zones) do
                        listed[z.mapID] = true
                        local n = counts[z.mapID] or 0
                        local text = n > 0 and ("%s (%d)"):format(z.name, n) or ("|cff888888%s (0)|r"):format(z.name)
                        sub:CreateRadio(text, function() return crit.zone == z.mapID end,
                            function() crit.zone = z.mapID; RefreshResults() end)
                    end
                end
            end
            -- zones with circles that are not in these continents (new zones...)
            for _, z in ipairs(Data.Zones()) do
                if not listed[z.mapID] then
                    root:CreateRadio(("%s (%d)"):format(z.name, z.count),
                        function() return crit.zone == z.mapID end,
                        function() crit.zone = z.mapID; RefreshResults() end)
                end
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
    local reliable = SmallCheck(win, L.SEARCH_RELIABLE, function(self)
        crit.reliableOnly = self:GetChecked() and true or false
        RefreshResults()
    end)
    reliable:SetPoint("LEFT", mine.label, "RIGHT", 18, 0)
    reliable:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
        GameTooltip:AddLine(L.SEARCH_RELIABLE_TT, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    reliable:SetScript("OnLeave", function() GameTooltip:Hide() end)

    -- results header
    local line = win:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.35)
    line:SetSize(578, 1)
    line:SetPoint("TOPLEFT", 16, -184)
    local hz = Label(win, L.SEARCH_COL_ZONE, "GameFontNormalSmall")
    hz:SetPoint("TOPLEFT", 42, -190)
    local hc = Label(win, L.SEARCH_COL_SPOTS, "GameFontNormalSmall")
    hc:SetPoint("TOPRIGHT", -24, -190)

    local scroll = CreateFrame("ScrollFrame", nil, win)
    scroll:SetPoint("TOPLEFT", 16, -208)
    scroll:SetSize(578, 210)
    scroll:EnableMouseWheel(true)
    scroll:SetScript("OnMouseWheel", function(self, delta)
        local maxV = math.max(0, win.list:GetHeight() - self:GetHeight())
        self:SetVerticalScroll(math.min(maxV, math.max(0, self:GetVerticalScroll() - delta * 44)))
    end)
    local list = CreateFrame("Frame", nil, scroll)
    list:SetSize(578, 1)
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
    win:SetScript("OnHide", function()
        if ns.db.settings.search.clearOnClose and Search.active then Search.Clear() end
    end)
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
