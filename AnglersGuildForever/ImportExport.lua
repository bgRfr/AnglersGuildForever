-- Angler's Guild - text import / export of spots with all their information
-- (position, type, validations, families seen, possible types, loot with family / skill / lure).
-- Addons cannot read or write files: the text is copied (Ctrl+C) and pasted (Ctrl+V),
-- e.g. through Discord. An import becomes a source of the Data tab (tick / untick / delete).
local ADDON, ns = ...
local L = ns.L
local Share, Data = ns.Share, ns.Data

local IE = {}
ns.ImportExport = IE

local HEADER = "OndursShoals export 1"
local ACCENT = { 0.35, 0.75, 1.0 }
local win
local scope = "mine" -- export: "mine" (spots I checked) or "all" (everything shown)

---------------------------------------------------------------------------
-- Text
---------------------------------------------------------------------------
function IE.BuildText(which)
    local spots = {}
    for _, s in Data.All() do
        local mineOk = s.mine == "manual" or s.mine == "fished" or s.mine == "deleted"
        local allOk = Data.IsVisible(s) and s.mine ~= "deleted"
        if (which == "mine" and mineOk) or (which == "all" and (allOk or mineOk)) then table.insert(spots, s) end
    end
    table.sort(spots, function(a, b) return a.id < b.id end)
    local author = ns.db.settings.sync.anonymous and "?" or ns.PlayerName()
    local lines = { ("%s|%s|%d|%d"):format(HEADER, author:gsub("|", " "), time(), #spots) }
    for _, s in ipairs(spots) do table.insert(lines, "S|" .. Share.EncodeSpot(s)) end
    for _, s in ipairs(spots) do
        local loot = Share.MyLoot(s.id)
        if #loot > 0 then
            table.insert(lines, "L|" .. s.id .. "|" .. Share.EncodeLoot(loot))
            local sk = Share.EncodeSkills(Share.MySkills(s.id))
            if sk ~= "" then table.insert(lines, "K|" .. s.id .. "|" .. sk) end
        end
    end
    return table.concat(lines, "\n"), #spots
end

-- Reads a pasted text: header + spots + loot, or nil + reason
function IE.Parse(text)
    text = (text or ""):gsub("\r", "")
    local first = text:match("^[^\n]*") or ""
    local author, date, count = first:match("^" .. HEADER:gsub("%s", "%%s") .. "|([^|]*)|(%d+)|(%d+)")
    if not author then return nil, L.IE_BAD end
    local res = { author = author ~= "" and author or "?", date = tonumber(date), spots = {}, loot = {} }
    for line in text:gmatch("[^\n]+") do
        local kind, rest = line:match("^(%a)|(.*)$")
        if kind == "S" then
            local r = Share.DecodeSpot(rest)
            if r then table.insert(res.spots, r) end
        elseif kind == "L" then
            local sid, entries = rest:match("^([^|]+)|(.*)$")
            if sid then res.loot[sid] = Share.DecodeLoot(entries) end
        elseif kind == "K" then
            local sid, text = rest:match("^([^|]+)|(.*)$")
            if sid then res.skills = res.skills or {}; res.skills[sid] = Share.DecodeSkills(text) end
        end
    end
    if #res.spots == 0 then return nil, L.IE_EMPTY end
    return res
end

-- Adds a parsed text as a new source. Returns the source.
function IE.Import(res, name)
    local id = ("imp%x%02x"):format(time(), math.random(0, 255))
    local key = "imp:" .. id
    ns.db.sources[id] = { id = id, name = (name and name ~= "") and name or L.IE_DEFAULT_NAME:format(res.author),
        author = res.author, date = res.date or time(), enabled = true }
    local map = {}
    for _, r in ipairs(res.spots) do
        local spot = Share.Receive(r, key, id)
        map[r.id] = spot.id
    end
    local nLoot = 0
    for sid, list in pairs(res.loot) do
        if map[sid] then
            if res.skills and res.skills[sid] then list.sk = res.skills[sid] end
            Share.ReceiveLoot(map[sid], key, list); nLoot = nLoot + 1
        end
    end
    local count = 0
    for _, s in pairs(ns.db.spots) do if s.src == id then count = count + 1 end end
    ns.db.sources[id].count = count
    ns.Print(L.IE_DONE:format(#res.spots, count, nLoot))
    ns.Refresh()
    return ns.db.sources[id]
end

---------------------------------------------------------------------------
-- Window
---------------------------------------------------------------------------
local function Label(parent, text, template)
    local fs = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlight")
    fs:SetText(text or "")
    fs:SetJustifyH("LEFT")
    return fs
end

local function Build()
    win = CreateFrame("Frame", "OndursShoalsImportExport", UIParent, "BackdropTemplate")
    win:SetSize(560, 460)
    win:SetPoint("CENTER")
    win:SetFrameStrata("DIALOG")
    ns.Look.Layered(win)
    win:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    win:SetBackdropColor(0.05, 0.06, 0.08, 0.97)
    win:SetBackdropBorderColor(0.25, 0.30, 0.36, 1)
    win:EnableMouse(true)
    win:SetMovable(true)
    win:SetClampedToScreen(true)
    win:RegisterForDrag("LeftButton")
    win:SetScript("OnDragStart", win.StartMoving)
    win:SetScript("OnDragStop", win.StopMovingOrSizing)
    table.insert(UISpecialFrames, "OndursShoalsImportExport")

    win.title = Label(win, "", "GameFontNormalLarge")
    win.title:SetPoint("TOPLEFT", 14, -12)
    win.title:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    local close = CreateFrame("Button", nil, win, "UIPanelCloseButton")
    close:SetPoint("TOPRIGHT", -2, -2)
    win.help = Label(win, "", "GameFontHighlightSmall")
    win.help:SetPoint("TOPLEFT", 14, -36)
    win.help:SetWidth(530)

    -- export choice
    win.mineBtn = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
    win.mineBtn:SetSize(22, 22)
    win.mineBtn:SetPoint("TOPLEFT", 12, -60)
    win.mineLbl = Label(win, L.IE_MINE)
    win.mineLbl:SetPoint("LEFT", win.mineBtn, "RIGHT", 2, 0)
    win.allBtn = CreateFrame("CheckButton", nil, win, "UICheckButtonTemplate")
    win.allBtn:SetSize(22, 22)
    win.allBtn:SetPoint("LEFT", win.mineLbl, "RIGHT", 20, 0)
    win.allLbl = Label(win, L.IE_ALL)
    win.allLbl:SetPoint("LEFT", win.allBtn, "RIGHT", 2, 0)
    win.mineBtn:SetScript("OnClick", function() scope = "mine"; IE.Open("export") end)
    win.allBtn:SetScript("OnClick", function() scope = "all"; IE.Open("export") end)

    -- import: name of the source
    win.nameLbl = Label(win, L.IE_NAME)
    win.nameLbl:SetPoint("TOPLEFT", 16, -64)
    win.name = CreateFrame("EditBox", nil, win, "InputBoxTemplate")
    win.name:SetSize(300, 22)
    win.name:SetPoint("LEFT", win.nameLbl, "RIGHT", 10, 0)
    win.name:SetAutoFocus(false)

    -- the text
    local scroll = CreateFrame("ScrollFrame", nil, win, "UIPanelScrollFrameTemplate")
    scroll:SetPoint("TOPLEFT", 14, -92)
    scroll:SetPoint("BOTTOMRIGHT", -34, 50)
    local bg = win:CreateTexture(nil, "BACKGROUND", nil, 2)
    bg:SetPoint("TOPLEFT", scroll, -4, 4)
    bg:SetPoint("BOTTOMRIGHT", scroll, 24, -4)
    bg:SetColorTexture(0, 0, 0, 0.45)
    local edit = CreateFrame("EditBox", nil, scroll)
    edit:SetMultiLine(true)
    edit:SetFontObject("ChatFontSmall")
    edit:SetWidth(500)
    edit:SetAutoFocus(false)
    if edit.SetMaxLetters then edit:SetMaxLetters(0) end
    edit:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
    edit:SetScript("OnTextChanged", function(self, user)
        if user and win.mode == "import" then IE.Preview() end
    end)
    scroll:SetScrollChild(edit)
    win.edit = edit

    win.status = Label(win, "", "GameFontHighlightSmall")
    win.status:SetPoint("BOTTOMLEFT", 16, 18)
    win.status:SetWidth(360)
    win.action = CreateFrame("Button", nil, win, "UIPanelButtonTemplate")
    win.action:SetSize(160, 24)
    win.action:SetPoint("BOTTOMRIGHT", -14, 12)
end

function IE.Preview()
    local res, why = IE.Parse(win.edit:GetText())
    win.parsed = res
    if res then
        local nLoot = 0
        for _ in pairs(res.loot) do nLoot = nLoot + 1 end
        win.status:SetText(L.IE_PREVIEW:format(#res.spots, nLoot, res.author, res.date and date("%d/%m/%y", res.date) or "?"))
        if win.name:GetText() == "" then win.name:SetText(L.IE_DEFAULT_NAME:format(res.author)) end
        win.action:Enable()
    else
        win.status:SetText("|cffff7766" .. (why or "") .. "|r")
        win.action:Disable()
    end
end

function IE.Open(mode)
    if not win then Build() end
    win.mode = mode
    local export = mode == "export"
    win.mineBtn:SetShown(export); win.mineLbl:SetShown(export)
    win.allBtn:SetShown(export); win.allLbl:SetShown(export)
    win.nameLbl:SetShown(not export); win.name:SetShown(not export)
    if export then
        win.title:SetText("ANGLER'S GUILD  |cff9aa4ae" .. L.IE_EXPORT_TITLE .. "|r")
        win.help:SetText(L.IE_EXPORT_HELP)
        win.mineBtn:SetChecked(scope == "mine")
        win.allBtn:SetChecked(scope == "all")
        local text, n = IE.BuildText(scope)
        win.edit:SetText(text)
        win.status:SetText(L.IE_EXPORT_STATUS:format(ns.Plural(n, "N_SPOT", "N_SPOTS"), #text))
        win.action:SetText(L.IE_SELECT)
        win.action:Enable()
        win.action:SetScript("OnClick", function() win.edit:SetFocus(); win.edit:HighlightText() end)
        win:Show()
        win.edit:SetFocus()
        win.edit:HighlightText()
    else
        win.title:SetText("ANGLER'S GUILD  |cff9aa4ae" .. L.IE_IMPORT_TITLE .. "|r")
        win.help:SetText(L.IE_IMPORT_HELP)
        win.edit:SetText("")
        win.name:SetText("")
        win.status:SetText(L.IE_PASTE)
        win.action:SetText(L.IE_DO_IMPORT)
        win.action:Disable()
        win.action:SetScript("OnClick", function()
            if win.parsed then
                IE.Import(win.parsed, win.name:GetText())
                win:Hide()
            end
        end)
        win:Show()
        win.edit:SetFocus()
    end
end
