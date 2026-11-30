-- Angler's Guild - journal, "Market" page under "Sessions" (1.1): what selling the loot of one or several
-- sessions would bring. 1) tick sessions and, in each, its pools / open water; 2) one line per item:
-- tick it, quantity to sell (arrows), auction house or vendor, unit price, total.
local ADDON, ns = ...
local L = ns.L
local M, F, Data, Loot = ns.Market, ns.Fishing, ns.Data, ns.Loot

local MP = {}
ns.MarketPage = MP

local ACCENT = { 0.35, 0.75, 1.0 }
local GRAY = { 0.6, 0.63, 0.67 }
local SEL_ROWS, ITEM_ROWS = 6, 8

-- what the player chose (kept while the game runs)
local state = {
    sessions = {}, -- [sessionKey] = true
    groups = {},   -- [sessionKey .. "|" .. groupKey] = false when unticked (ticked by default)
    open = {},     -- [sessionKey .. "|" .. groupKey] = true when its loot is unfolded
    loot = {},     -- [sessionKey .. "|" .. groupKey .. "|" .. itemID] = false when that loot of that pool is unticked
    off = {},      -- [itemID] = true when the item is unticked
    qty = {},      -- [itemID] = quantity chosen with the arrows
    mode = {},     -- [itemID] = "ah" | "vendor" (else the best price)
    useBag = {},   -- [itemID] = true: sell from the whole bag stock (not only what these sessions caught)
    selOffset = 0, itemOffset = 0, initialised = false,
}
MP.state = state

local function Label(parent, text, template)
    local fs = parent:CreateFontString(nil, "ARTWORK", template or "GameFontHighlightSmall")
    fs:SetText(text or "")
    fs:SetJustifyH("LEFT")
    fs:SetWordWrap(false)
    return fs
end

local function SessKey(sess) return tostring(sess.first) end

local function BagCount(id)
    if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id) or 0 end
    if GetItemCount then return GetItemCount(id) or 0 end
    return 0
end

---------------------------------------------------------------------------
-- Data
---------------------------------------------------------------------------
-- the pools (or open water of a zone) of a session: { key, label, n, t }
local function Groups(catches)
    local byKey, list = {}, {}
    for _, c in ipairs(catches) do
        if not c.src then
            local key = c.sp or ("w" .. (c.m or 0))
            local g = byKey[key]
            if not g then
                local spot = c.sp and ns.db.spots[c.sp]
                local label
                if spot then
                    label = spot.tname or L["FAM_" .. (spot.fam or "fish") .. "_LONG"]
                else
                    label = "~ " .. L.J_OPEN_WATER .. " · " .. (c.m and Data.ZoneName(c.m) or "?")
                end
                g = { key = key, label = label, n = 0, t = c.t }
                byKey[key] = g
                table.insert(list, g)
            end
            g.n = g.n + 1
            g.items = g.items or {}
            g.items[c.i] = (g.items[c.i] or 0) + (c.n or 1)
            if c.t and c.t < (g.t or c.t + 1) then g.t = c.t end
        end
    end
    table.sort(list, function(a, b) return (a.t or 0) < (b.t or 0) end)
    return list
end

-- Sessions of the same day in the same zone, one after the other (no other zone between them),
-- make one block. Its key is the one of its oldest session (it stays when a new session joins it).
local blockCache, blockCacheKey
function MP.Blocks()
    local all = ns.Journal.AllSessions() -- newest first
    local ck = #(ns.db.catches or {}) .. ":" .. #all .. ":" .. (all[1] and (all[1].last or all[1].first) or 0)
        .. ":" .. tostring(ns.Journal.AllSessions)
    if blockCache and ck == blockCacheKey then return blockCache end
    local blocks = {}
    local cur
    for i = #all, 1, -1 do
        local sess = all[i]
        local day = date("%Y%m%d", sess.first)
        if cur and cur.day == day and cur.zoneName == sess.zoneName then
            table.insert(cur.sessions, sess)
            cur.last = math.max(cur.last, sess.last or sess.first)
            cur.catches = cur.catches + (sess.catches or 0)
            cur.current = cur.current or sess.current
        else
            cur = { key = SessKey(sess), day = day, zoneName = sess.zoneName, sessions = { sess },
                first = sess.first, last = sess.last or sess.first, catches = sess.catches or 0, current = sess.current }
            table.insert(blocks, 1, cur)
        end
    end
    -- catches made before the sessions were kept (or out of every kept session): grouped the same way
    local ranges = {}
    for _, sess in ipairs(all) do table.insert(ranges, { sess.first, (sess.last or sess.first) + 5 }) end
    local loose = {}
    for _, c in ipairs(ns.db.catches or {}) do
        if not c.src and c.t then
            local inside = false
            for _, r in ipairs(ranges) do
                if c.t >= r[1] and c.t <= r[2] then inside = true break end
            end
            if not inside then table.insert(loose, c) end
        end
    end
    table.sort(loose, function(a, b) return a.t < b.t end)
    local old
    for _, c in ipairs(loose) do
        local day, zone = date("%Y%m%d", c.t), c.m and Data.ZoneName(c.m) or "?"
        if old and old.day == day and old.zoneName == zone then
            table.insert(old.list, c)
            old.last = c.t
            old.catches = old.catches + 1
        else
            old = { key = "old" .. c.t, day = day, zoneName = zone, sessions = {}, list = { c }, old = true,
                first = c.t, last = c.t, catches = 1 }
            table.insert(blocks, old)
        end
    end
    table.sort(blocks, function(a, b) return a.first > b.first end)
    blockCache, blockCacheKey = blocks, ck
    return blocks
end

-- every catch of a block
local function BlockCatches(block)
    if block.list then return block.list end
    local list = {}
    for _, sess in ipairs(block.sessions) do
        for _, c in ipairs(ns.Journal.SessionCatches(sess)) do
            if not c.src then table.insert(list, c) end
        end
    end
    return list
end

-- rows of step 1: blocks of sessions, and the pools of the ticked ones
local function SelectionRows()
    local rows = {}
    for _, b in ipairs(MP.Blocks()) do
        table.insert(rows, { kind = "session", block = b, key = b.key })
        if state.sessions[b.key] then
            for _, g in ipairs(Groups(BlockCatches(b))) do
                local gk = b.key .. "|" .. g.key
                table.insert(rows, { kind = "group", key = gk, group = g })
                if state.open[gk] then
                    local ids = {}
                    for id in pairs(g.items or {}) do table.insert(ids, id) end
                    table.sort(ids, function(x, y) return g.items[x] > g.items[y] end)
                    for _, id in ipairs(ids) do
                        table.insert(rows, { kind = "loot", key = gk .. "|" .. id, id = id, groupKey = gk })
                    end
                end
            end
        end
    end
    return rows
end

-- caught items in the selection: { [itemID] = count }
local function Caught()
    local counts, opened = {}, {}
    for _, b in ipairs(MP.Blocks()) do
        if state.sessions[b.key] then
            for _, c in ipairs(BlockCatches(b)) do
                local gk = b.key .. "|" .. (c.sp or ("w" .. (c.m or 0)))
                if state.groups[gk] ~= false and state.loot[gk .. "|" .. c.i] ~= false then
                    counts[c.i] = (counts[c.i] or 0) + (c.n or 1)
                    if c.op then -- 1.2: this fished chest was opened
                        opened[c.i] = opened[c.i] or {}
                        table.insert(opened[c.i], c.op)
                    end
                end
            end
        end
    end
    return counts, opened
end

-- best way to sell one item: "ah" if its auction price (after the 5 %) beats the vendor
local function BestMode(id)
    local v = M.VendorPrice(id) or 0
    local e = M.AHPrice(id)
    local ah = (e and (e.p or 0) > 0) and e.p * (1 - M.AH_CUT) or 0
    if ah > v then return "ah" end
    return "vendor"
end

-- net unit price for a mode (auction house: after the 5 % cut); nil = unknown
local function UnitNet(id, mode)
    if mode == "ah" then
        local e = M.AHPrice(id)
        if not e or (e.p or 0) == 0 then return nil end
        return e.p * (1 - M.AH_CUT)
    end
    return M.VendorPrice(id)
end

-- item lines: { id, caught, bag, qty, mode, unit, total, on }
-- one line to sell: key (state), id (item), kind ("item" | "chest" | "content" | "money" | "hint")
local function SellLine(key, id, count, bag, kind, parent)
    local fromBag = (kind ~= "content") and state.useBag[key] and true or false
    local maxQ = fromBag and bag or count
    local q = state.qty[key]
    if q == nil then
        if kind == "content" then q = count else q = fromBag and bag or math.min(count, bag) end
    end
    q = math.max(0, math.min(q, maxQ))
    local mode = state.mode[key] or BestMode(id)
    local unit = UnitNet(id, mode)
    local on = not state.off[key] and not (parent and state.off[parent])
    local notSold = false
    if kind == "chest" and not unit then
        -- a chest with no vendor price and none at the auction house: 0 ("cannot be sold")
        local v = M.VendorPrice(id)
        if v == 0 and BestMode(id) == "vendor" then unit, notSold = 0, true end
    elseif kind == "chest" and unit == 0 then
        notSold = true
    end
    return { key = key, id = id, kind = kind, caught = count, bag = bag, qty = q, mode = mode, unit = unit,
        total = (on and unit) and unit * q or 0, on = on, max = maxQ, fromBag = fromBag, notSold = notSold, parent = parent }
end

function MP.Lines()
    local top = {}
    local counts, opened = Caught()
    for id, n in pairs(counts) do
        local bag = BagCount(id)
        local keys = opened[id] or {}
        local isChest = #keys > 0 or (ns.Chests and ns.Chests.IsChest(id))
        if not isChest then
            table.insert(top, { SellLine(id, id, n, bag, "item") })
        else
            -- the chest line counts the closed ones (sold as they are), then what the opened ones gave
            local closed = n - #keys
            local head = SellLine(id, id, closed, bag, "chest")
            head.caught, head.opened, head.closed = n, #keys, closed
            local group = { head }
            if #keys > 0 then
                local items, money = ns.Chests.Contents(keys)
                local ids = {}
                for i in pairs(items) do table.insert(ids, i) end
                table.sort(ids)
                for _, i in ipairs(ids) do
                    table.insert(group, SellLine("c" .. id .. ":" .. i, i, items[i], BagCount(i), "content", id))
                end
                if money > 0 then
                    local mk = "m" .. id
                    local on = not state.off[mk] and not state.off[id]
                    table.insert(group, { key = mk, id = id, kind = "money", caught = money, qty = 1, unit = money,
                        total = on and money or 0, on = on, max = 1, mode = "vendor", parent = id })
                end
            end
            if closed > 0 then
                local v, nOpen = ns.Chests.ExpectedValue(id)
                if v and v > 0 then
                    table.insert(group, { key = "h" .. id, id = id, kind = "hint", text = L.MKT_IF_OPENED:format(M.Money(v), nOpen),
                        qty = 0, total = 0, on = false, caught = 0, max = 0 })
                end
            end
            table.insert(top, group)
        end
    end
    -- a fixed order (most fished first): choosing auction / vendor or a quantity never moves the lines
    table.sort(top, function(a, b)
        if a[1].caught ~= b[1].caught then return a[1].caught > b[1].caught end
        return a[1].id < b[1].id
    end)
    local list = {}
    for _, g in ipairs(top) do
        for _, l in ipairs(g) do table.insert(list, l) end
    end
    return list
end

function MP.Totals(lines)
    local vendor, ah, missing, coins = 0, 0, 0, 0
    for _, l in ipairs(lines) do
        if l.kind == "money" then
            if l.on then coins = coins + l.unit end -- coins: counted as they are
        elseif l.kind ~= "hint" and l.on and l.qty > 0 then
            if l.unit then
                if l.mode == "ah" then ah = ah + l.unit * l.qty else vendor = vendor + l.unit * l.qty end
            else
                missing = missing + 1
            end
        end
    end
    return vendor, ah, missing, coins
end

---------------------------------------------------------------------------
-- Page
---------------------------------------------------------------------------
local function SmallCheck(parent)
    local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
    c:SetSize(18, 18)
    return c
end

local function Arrow(parent, dir)
    local b = CreateFrame("Button", nil, parent)
    b:SetSize(16, 16)
    local base = "Interface\\Buttons\\UI-ScrollBar-Scroll" .. dir .. "Button-"
    b:SetNormalTexture(base .. "Up")
    b:SetPushedTexture(base .. "Down")
    b:SetDisabledTexture(base .. "Disabled")
    b:SetHighlightTexture(base .. "Highlight", "ADD")
    return b
end

function MP.Build(p)
    local W = 604
    p.mp = {}
    local t1 = Label(p, L.MKT_STEP1, "GameFontNormal")
    t1:SetPoint("TOPLEFT", 0, 0)
    t1:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])

    -- step 1: sessions and pools
    local selFrame = CreateFrame("Frame", nil, p)
    selFrame:SetPoint("TOPLEFT", 0, -18)
    selFrame:SetSize(W, SEL_ROWS * 19)
    selFrame:EnableMouseWheel(true)
    selFrame:SetScript("OnMouseWheel", function(_, d)
        state.selOffset = math.max(0, state.selOffset - d)
        MP.Refresh(p)
    end)
    p.mp.selRows = {}
    for i = 1, SEL_ROWS do
        local r = CreateFrame("Frame", nil, selFrame)
        r:SetSize(W, 19)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * 19)
        r.check = SmallCheck(r)
        r.text = Label(r, "", "GameFontHighlightSmall")
        r.text:SetWidth(W - 90)
        -- [+] / [-]: unfold the loot of a pool
        r.fold = CreateFrame("Button", nil, r)
        r.fold:SetSize(14, 14)
        r.fold:SetHighlightTexture("Interface\\Buttons\\UI-PlusButton-Hilight", "ADD")
        r.icon = r:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(14, 14)
        r.itemHover = CreateFrame("Frame", nil, r)
        r.itemHover:SetAllPoints(r.text)
        r.itemHover:SetScript("OnEnter", function(self)
            local row = self:GetParent()
            if not row.itemID then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetItemByID(row.itemID)
            GameTooltip:Show()
        end)
        r.itemHover:SetScript("OnLeave", function() GameTooltip:Hide() end)
        p.mp.selRows[i] = r
    end
    p.mp.selEmpty = Label(selFrame, L.MKT_NO_SESSION, "GameFontDisable")
    p.mp.selEmpty:SetPoint("TOPLEFT", 6, -4)

    -- step 2: items
    local y2 = -18 - SEL_ROWS * 19 - 10
    local line = p:CreateTexture(nil, "ARTWORK")
    line:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.3)
    line:SetSize(W, 1)
    line:SetPoint("TOPLEFT", 0, y2 + 4)
    local t2 = Label(p, L.MKT_STEP2, "GameFontNormal")
    t2:SetPoint("TOPLEFT", 0, y2)
    t2:SetTextColor(ACCENT[1], ACCENT[2], ACCENT[3])
    local COLS = { { L.MKT_COL_ITEM, 22 }, { L.MKT_COL_HAVE, 210 }, { L.MKT_COL_SELL, 300 },
        { L.MKT_COL_WHERE, 368 }, { L.MKT_COL_UNIT, 460 }, { L.MKT_COL_TOTAL, 532 } }
    for _, c in ipairs(COLS) do
        local h = Label(p, c[1], "GameFontNormalSmall")
        h:SetPoint("TOPLEFT", c[2], y2 - 18)
        h:SetTextColor(GRAY[1], GRAY[2], GRAY[3])
    end
    local itemFrame = CreateFrame("Frame", nil, p)
    itemFrame:SetPoint("TOPLEFT", 0, y2 - 34)
    itemFrame:SetSize(W, ITEM_ROWS * 21)
    itemFrame:EnableMouseWheel(true)
    itemFrame:SetScript("OnMouseWheel", function(_, d)
        state.itemOffset = math.max(0, state.itemOffset - d)
        MP.Refresh(p)
    end)
    p.mp.itemRows = {}
    for i = 1, ITEM_ROWS do
        local r = CreateFrame("Frame", nil, itemFrame)
        r:SetSize(W, 21)
        r:SetPoint("TOPLEFT", 0, -(i - 1) * 21)
        local bg = r:CreateTexture(nil, "BACKGROUND")
        bg:SetAllPoints()
        bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.035 or 0)
        r.check = SmallCheck(r)
        r.check:SetPoint("LEFT", 0, 0)
        -- item: icon + name, hover = game tooltip + prices
        r.itemBtn = CreateFrame("Button", nil, r)
        r.itemBtn:SetSize(184, 20)
        r.itemBtn:SetPoint("LEFT", 22, 0)
        r.icon = r.itemBtn:CreateTexture(nil, "ARTWORK")
        r.icon:SetSize(16, 16)
        r.icon:SetPoint("LEFT", 0, 0)
        r.name = Label(r.itemBtn, "", "GameFontHighlightSmall")
        r.name:SetPoint("LEFT", 20, 0)
        r.name:SetWidth(164)
        r.itemBtn:SetScript("OnEnter", function(self)
            local row = self:GetParent()
            if not row.id then return end
            GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
            GameTooltip:SetItemByID(row.id)
            GameTooltip:AddLine(" ")
            M.AddPriceLines(GameTooltip, row.id)
            if row.kind == "chest" and row.closedN and row.closedN > 0 then GameTooltip:AddLine(L.MKT_CLOSED_TT, 0.7, 0.7, 0.7, true) end
            -- "3 x 4c = 12c": the price of a stack in the bag tooltip is for the whole stack
            if row.qtyN and row.qtyN > 0 and row.unitV then
                GameTooltip:AddLine(" ")
                GameTooltip:AddLine(L.MKT_CALC:format(row.qtyN, M.Money(row.unitV), M.Money(row.qtyN * row.unitV)), 1, 0.82, 0)
            end
            if ns.Chests and row.kind == "chest" then ns.Chests.AddTooltipLines(GameTooltip, row.id) end
            GameTooltip:Show()
        end)
        r.itemBtn:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r.have = Label(r, "", "GameFontHighlightSmall")
        r.have:SetPoint("LEFT", 210, 0)
        r.have:SetWidth(66)
        -- tick = sell from the whole bag stock
        r.bagCheck = SmallCheck(r)
        r.bagCheck:SetSize(16, 16)
        r.bagCheck:SetPoint("LEFT", 276, 0)
        r.bagCheck:SetScript("OnEnter", function(self)
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(L.MKT_BAG_TT, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        r.bagCheck:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r.down = Arrow(r, "Down")
        r.down:SetPoint("LEFT", 298, 0)
        r.qty = Label(r, "", "GameFontHighlight")
        r.qty:SetPoint("LEFT", 316, 0)
        r.qty:SetWidth(26)
        r.qty:SetJustifyH("CENTER")
        r.up = Arrow(r, "Up")
        r.up:SetPoint("LEFT", 342, 0)
        -- two-sided switch [ HV | Vendor ]: the chosen side is lit, a small tick marks the most profitable
        r.sw = {}
        local function Half(mode, x, w, text)
            local h = CreateFrame("Button", nil, r)
            h:SetSize(w, 18)
            h:SetPoint("LEFT", x, 0)
            h:RegisterForClicks("LeftButtonUp", "RightButtonUp")
            h.bg = h:CreateTexture(nil, "BACKGROUND")
            h.bg:SetAllPoints()
            local hl = h:CreateTexture(nil, "HIGHLIGHT")
            hl:SetAllPoints()
            hl:SetColorTexture(1, 1, 1, 0.12)
            h.text = Label(h, text, "GameFontHighlightSmall")
            h.text:SetPoint("CENTER", -2, 0)
            h.best = h:CreateTexture(nil, "OVERLAY")
            h.best:SetSize(9, 9)
            h.best:SetPoint("TOPRIGHT", 1, 2)
            h.best:SetTexture("Interface\\RaidFrame\\ReadyCheck-Ready")
            h.mode = mode
            h:SetScript("OnEnter", function(self)
                local row = self:GetParent()
                if not row.id then return end
                GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
                GameTooltip:AddLine(mode == "ah" and L.MKT_SW_AH or L.MKT_SW_VENDOR, 1, 1, 1)
                M.AddPriceLines(GameTooltip, row.id)
                GameTooltip:AddLine(L.MKT_WHERE_TT, 0.4, 0.8, 1, true)
                GameTooltip:Show()
            end)
            h:SetScript("OnLeave", function() GameTooltip:Hide() end)
            r.sw[mode] = h
            return h
        end
        Half("ah", 366, 30, L.MKT_AH_SHORT)
        Half("vendor", 397, 55, L.MKT_VENDOR_SHORT)
        local sep = r:CreateTexture(nil, "ARTWORK")
        r.sep = sep
        sep:SetColorTexture(0.6, 0.63, 0.67, 0.5)
        sep:SetSize(1, 14)
        sep:SetPoint("LEFT", 396, 0)
        r.unit = Label(r, "", "GameFontHighlightSmall")
        r.unit:SetPoint("LEFT", 460, 0)
        r.unit:SetWidth(70)
        r.unitHover = CreateFrame("Frame", nil, r)
        r.unitHover:SetAllPoints(r.unit)
        r.unitHover:SetScript("OnEnter", function(self)
            local row = self:GetParent()
            if not row.unitTip then return end
            GameTooltip:SetOwner(self, "ANCHOR_TOP")
            GameTooltip:AddLine(row.unitTip, 1, 1, 1, true)
            GameTooltip:Show()
        end)
        r.unitHover:SetScript("OnLeave", function() GameTooltip:Hide() end)
        r.total = Label(r, "", "GameFontHighlightSmall")
        r.total:SetPoint("LEFT", 532, 0)
        r.total:SetWidth(72)
        p.mp.itemRows[i] = r
    end
    p.mp.itemEmpty = Label(itemFrame, L.MKT_NO_ITEM, "GameFontDisable")
    p.mp.itemEmpty:SetPoint("TOPLEFT", 6, -4)

    -- totals
    local yb = y2 - 34 - ITEM_ROWS * 21 - 6
    local line2 = p:CreateTexture(nil, "ARTWORK")
    line2:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.3)
    line2:SetSize(W, 1)
    line2:SetPoint("TOPLEFT", 0, yb)
    p.mp.totals = Label(p, "", "GameFontHighlight")
    p.mp.totals:SetPoint("TOPLEFT", 0, yb - 8)
    p.mp.grand = Label(p, "", "GameFontNormalLarge")
    p.mp.grand:SetPoint("TOPLEFT", 0, yb - 28)
    local best = CreateFrame("Button", nil, p, "UIPanelButtonTemplate")
    best:SetSize(170, 22)
    best:SetPoint("TOPRIGHT", 0, yb - 8)
    best:SetText(L.MKT_BEST)
    best:SetScript("OnClick", function() state.mode = {}; MP.Refresh(p) end)
    best:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_TOP")
        GameTooltip:AddLine(L.MKT_BEST_TT, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    best:SetScript("OnLeave", function() GameTooltip:Hide() end)
    p.mp.status = Label(p, "", "GameFontDisableSmall")
    p.mp.status:SetPoint("TOPLEFT", 0, yb - 50)
    p.mp.status:SetWidth(W)
end

local function HaveText(l)
    local bagCol = l.bag >= l.caught and "cccccc" or "ff9933"
    return L.MKT_HAVE:format(l.caught, bagCol, l.bag)
end

function MP.Refresh(p)
    if not p.mp then return end
    -- the current session is ticked the first time
    if not state.initialised then
        state.initialised = true
        local first = MP.Blocks()[1]
        if first then state.sessions[first.key] = true end
    end

    -- step 1
    local rows = SelectionRows()
    state.selOffset = math.min(state.selOffset, math.max(0, #rows - SEL_ROWS))
    p.mp.selEmpty:SetShown(#rows == 0)
    for i, r in ipairs(p.mp.selRows) do
        local row = rows[state.selOffset + i]
        if row then
            local indent = (row.kind == "group" and 38) or (row.kind == "loot" and 76) or 0
            r.check:ClearAllPoints()
            r.check:SetPoint("LEFT", indent, 0)
            r.text:ClearAllPoints()
            r.fold:Hide(); r.icon:Hide(); r.itemID = nil
            r.itemHover:SetShown(row.kind == "loot")
            r.check:SetEnabled(true)
            if row.kind == "loot" then
                r.icon:SetTexture(F.ItemIcon(row.id))
                r.icon:ClearAllPoints()
                r.icon:SetPoint("LEFT", indent + 22, 0)
                r.icon:Show()
                r.text:SetPoint("LEFT", indent + 40, 0)
            else
                r.text:SetPoint("LEFT", indent + 22, 0)
            end
            if row.kind == "group" then
                local open = state.open[row.key]
                local tex = "Interface\\Buttons\\UI-" .. (open and "Minus" or "Plus") .. "Button-"
                r.fold:SetNormalTexture(tex .. "Up")
                r.fold:SetPushedTexture(tex .. "Down")
                r.fold:ClearAllPoints()
                r.fold:SetPoint("LEFT", 20, 0)
                r.fold:SetScript("OnClick", function()
                    state.open[row.key] = (not open) or nil
                    MP.Refresh(p)
                end)
                r.fold:Show()
            end
            if row.kind == "loot" then
                r.itemID = row.id
                local groupOff = state.groups[row.groupKey] == false
                r.text:SetText(groupOff and ("|cff777777" .. (F.ItemName(row.id) or "?") .. "|r") or Loot.ColoredName(row.id))
                r.check:SetChecked(state.loot[row.key] ~= false)
                r.check:SetEnabled(not groupOff)
                r.check:SetScript("OnClick", function(self)
                    if self:GetChecked() then state.loot[row.key] = nil else state.loot[row.key] = false end
                    MP.Refresh(p)
                end)
            elseif row.kind == "session" then
                local b = row.block
                local when = date("%d/%m %H:%M", b.first)
                if #b.sessions > 1 or b.last - b.first > 60 then when = when .. date("-%H:%M", b.last) end
                if b.current then when = when .. " |cff33ff55(" .. L.J_CURRENT .. ")|r" end
                local extra = #b.sessions > 1 and ("  |cff777777" .. L.MKT_N_SESSIONS:format(#b.sessions) .. "|r") or ""
                if b.old then extra = "  |cff777777" .. L.MKT_OLD .. "|r" end
                r.text:SetText(("%s  |cffffd100%s|r  |cff9aa4ae%s|r%s"):format(when, b.zoneName or "?",
                    ns.Plural(b.catches, "N_CATCH", "N_CATCHES"), extra))
                r.check:SetChecked(state.sessions[row.key] and true or false)
                r.check:SetScript("OnClick", function(self)
                    state.sessions[row.key] = self:GetChecked() and true or nil
                    MP.Refresh(p)
                end)
            else
                r.check:SetEnabled(true)
                local g = row.group
                r.text:SetText(("|cffd9c88c%s|r  %s  |cff9aa4ae%s|r"):format(g.t and date("%H:%M", g.t) or "",
                    g.label, ns.Plural(g.n, "N_CATCH", "N_CATCHES")))
                r.check:SetChecked(state.groups[row.key] ~= false)
                r.check:SetScript("OnClick", function(self)
                    if self:GetChecked() then state.groups[row.key] = nil else state.groups[row.key] = false end
                    MP.Refresh(p)
                end)
            end
            r:Show()
        else
            r:Hide()
        end
    end

    -- step 2
    local lines = MP.Lines()
    state.itemOffset = math.min(state.itemOffset, math.max(0, #lines - ITEM_ROWS))
    p.mp.itemEmpty:SetShown(#lines == 0)
    for i, r in ipairs(p.mp.itemRows) do
        local l = lines[state.itemOffset + i]
        if l then
            r.id, r.kind, r.closedN = l.id, l.kind, l.closed
            r.qtyN, r.unitV = l.qty, l.unit
            r.unitTip = l.notSold and L.MKT_NOT_SOLD_TT or nil
            local key = l.key
            local indent = (l.kind == "content" or l.kind == "money" or l.kind == "hint") and 20 or 0
            r.check:ClearAllPoints(); r.check:SetPoint("LEFT", indent, 0)
            r.itemBtn:ClearAllPoints(); r.itemBtn:SetPoint("LEFT", 22 + indent, 0)
            r.name:SetWidth(164 - indent)
            local plain = l.kind == "money" or l.kind == "hint"
            r.check:SetShown(l.kind ~= "hint")
            r.have:SetShown(not plain)
            r.bagCheck:SetShown(l.kind == "item" or l.kind == "chest")
            r.down:SetShown(not plain); r.up:SetShown(not plain); r.qty:SetShown(not plain)
            for _, h in pairs(r.sw) do h:SetShown(not plain) end
            r.sep:SetShown(not plain)
            r.icon:SetShown(l.kind ~= "hint")
            if l.kind == "hint" then
                r.icon:SetTexture(nil)
                r.name:SetWidth(560)
                r.name:SetText("|cff8fd18f" .. l.text .. "|r")
                r.unit:SetText(""); r.total:SetText("")
                r:SetAlpha(1)
                r:Show()
            elseif l.kind == "money" then
                r.icon:SetTexture("Interface\\MoneyFrame\\UI-GoldIcon")
                r.name:SetText(L.MKT_COINS)
                r.check:SetChecked(l.on)
                r.check:SetScript("OnClick", function(self)
                    if self:GetChecked() then state.off[key] = nil else state.off[key] = true end
                    MP.Refresh(p)
                end)
                r.unit:SetText("")
                r.total:SetText(l.on and M.Money(l.total) or "|cff777777—|r")
            else
            r.icon:SetTexture(F.ItemIcon(l.id))
            local nm = Loot.ColoredName(l.id)
            if l.kind == "chest" then
                local parts = {}
                if (l.closed or 0) > 0 then table.insert(parts, L.MKT_CLOSED_N:format(l.closed)) end
                if (l.opened or 0) > 0 then table.insert(parts, L.MKT_OPENED:format(l.opened)) end
                if #parts > 0 then nm = nm .. " |cff777777(" .. table.concat(parts, ", ") .. ")|r" end
            end
            r.name:SetText(nm)
            r.check:SetChecked(l.on and true or false)
            r.check:SetScript("OnClick", function(self)
                if self:GetChecked() then state.off[key] = nil else state.off[key] = true end
                MP.Refresh(p)
            end)
            r.have:SetText(l.kind == "content" and ("x" .. l.caught) or HaveText(l))
            r.bagCheck:SetChecked(l.fromBag)
            r.bagCheck:SetEnabled(l.on)
            r.bagCheck:SetScript("OnClick", function(self)
                state.useBag[key] = self:GetChecked() or nil
                state.qty[key] = nil -- proposed again: all the bag, or the catches
                MP.Refresh(p)
            end)
            r.qty:SetText(l.on and l.qty or ("|cff777777" .. l.qty .. "|r"))
            r.down:SetEnabled(l.on and l.qty > 0)
            r.up:SetEnabled(l.on and l.qty < l.max)
            r.down:SetScript("OnClick", function()
                state.qty[key] = math.max(0, l.qty - (IsShiftKeyDown() and 5 or 1)); MP.Refresh(p)
            end)
            r.up:SetScript("OnClick", function()
                state.qty[key] = math.min(l.max, l.qty + (IsShiftKeyDown() and 5 or 1)); MP.Refresh(p)
            end)
            local age = M.AHAge(l.id)
            local best = BestMode(l.id)
            for mode, h in pairs(r.sw) do
                local on = l.mode == mode
                if on then
                    h.bg:SetColorTexture(ACCENT[1], ACCENT[2], ACCENT[3], 0.35)
                else
                    h.bg:SetColorTexture(1, 1, 1, 0.04)
                end
                local color
                if mode == "ah" then
                    local known = age ~= "unknown" and age ~= "none"
                    color = on and (known and M.AGE_COLOR[age] or "999999") or (known and "8a8f96" or "555555")
                    h.text:SetText(("|cff%s%s%s|r"):format(color, L.MKT_AH_SHORT, known and "" or "?"))
                else
                    h.text:SetText(("|cff%s%s|r"):format(on and "ffffff" or "8a8f96", L.MKT_VENDOR_SHORT))
                end
                h.best:SetShown(best == mode and (mode == "vendor" or (age ~= "unknown" and age ~= "none")))
                h:SetScript("OnClick", function(_, btn)
                    if btn == "RightButton" then state.mode[key] = nil else state.mode[key] = mode end
                    MP.Refresh(p)
                end)
            end
            if l.notSold then
                r.unit:SetText("|cff999999" .. M.Money(0) .. "|r")
            else
                r.unit:SetText(l.unit and M.Money(l.unit) or "|cff999999?|r")
            end
            r.total:SetText((l.on and l.unit and l.qty > 0) and M.Money(l.total) or "|cff777777—|r")
            end
            r:SetAlpha((l.on or l.kind == "hint") and 1 or 0.55)
            r:Show()
        else
            r.id = nil
            r:Hide()
        end
    end

    -- totals
    local vendor, ah, missing, coins = MP.Totals(lines)
    local tot = L.MKT_TOTALS:format(M.Money(vendor), M.Money(ah))
    if coins > 0 then tot = tot .. "    " .. L.MKT_COINS_TOTAL:format(M.Money(coins)) end
    p.mp.totals:SetText(tot)
    -- 1.3: per hour of fishing in the ticked sessions
    local secs = 0
    for _, b in ipairs(MP.Blocks()) do
        if state.sessions[b.key] then
            if #b.sessions > 0 then
                for _, sess in ipairs(b.sessions) do secs = secs + ((sess.last or sess.first) - sess.first) end
            else
                secs = secs + (b.last - b.first)
            end
        end
    end
    local grand = vendor + ah + coins
    local txt = L.MKT_GRAND:format(M.Money(grand))
    if grand > 0 and secs >= 60 then txt = txt .. "   |cff9aa4ae" .. L.MKT_PER_HOUR:format(M.MoneyShort(grand * 3600 / secs)) .. "|r" end
    p.mp.grand:SetText(txt)
    local known, newest = 0, nil
    for _, id in ipairs(M.KnownItems()) do
        local e = M.AHPrice(id)
        if e then
            known = known + 1
            if not newest or (e.t or 0) > newest then newest = e.t end
        end
    end
    local status = known > 0 and L.MKT_STATUS:format(known, M.AgeText(newest)) or L.MKT_STATUS_NONE
    if missing > 0 then status = status .. "  ·  |cffff9933" .. L.MKT_MISSING:format(missing) .. "|r" end
    p.mp.status:SetText(status)
end

ns.On("PRICES_CHANGED", function() if ns.Journal and ns.Journal.Refresh then ns.Journal.Refresh() end end)
