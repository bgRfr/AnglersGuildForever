-- Angler's Guild - prices of the fishing loot (1.1)
--   vendor price: given by the game (GetItemInfo)
--   auction house price: read in the background when the player opens the auction house (modern AH API
--   of Forever), lowest price per unit + date; shared with the other players of the same realm and faction.
-- Nothing is ever bought or sold: the addon only looks.
local ADDON, ns = ...
local L = ns.L

local M = {}
ns.Market = M

local AH_CUT = 0.05          -- the auction house keeps 5 %
local RESCAN_AFTER = 60 * 60 -- a price read less than 1 h ago is not read again
local FRESH = 24 * 60 * 60   -- under 1 day: green
local OLD = 4 * 24 * 60 * 60 -- over 4 days: orange (under: yellow)
M.AH_CUT = AH_CUT

-- Fishing loot of the original game, always read at the auction house (plus everything fished since)
M.BASE_ITEMS = {
    6291, 6289, 6303, 6308, 6317, 6358, 6359, 6361, 6362, 8365, 4603, 6522, 7973, 13422,
    13754, 13755, 13756, 13757, 13758, 13759, 13760, 13888, 13889, 13893, 21071, 21153,
    7070, 7079, 7080, 13926,
}

---------------------------------------------------------------------------
-- Money text
---------------------------------------------------------------------------
-- with the game's gold / silver / copper coin icons: "1 [or] 23 [argent] 45 [cuivre]"
local COIN = "|TInterface\\MoneyFrame\\UI-%sIcon:0:0:2:0|t"
function M.Money(copper)
    copper = math.floor((copper or 0) + 0.5)
    local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
    local t = {}
    if g > 0 then table.insert(t, ("|cffffffff%d|r" .. COIN):format(g, "Gold")) end
    if s > 0 or g > 0 then table.insert(t, ("|cffffffff%d|r" .. COIN):format(s, "Silver")) end
    if c > 0 or copper == 0 or g == 0 then table.insert(t, ("|cffffffff%d|r" .. COIN):format(c, "Copper")) end
    return table.concat(t, " ")
end

---------------------------------------------------------------------------
-- Prices
---------------------------------------------------------------------------
local function Faction() return (UnitFactionGroup and UnitFactionGroup("player")) or "?" end
local function RealmKey() return ((GetRealmName and GetRealmName()) or "?") .. "-" .. Faction() end

local function Table()
    ns.db.prices = ns.db.prices or {}
    local k = RealmKey()
    ns.db.prices[k] = ns.db.prices[k] or {}
    return ns.db.prices[k]
end

-- Vendor price of one item (nil while the game has not loaded the item yet)
function M.VendorPrice(id)
    if not GetItemInfo then return nil end
    local sell = select(11, GetItemInfo(id))
    if sell == nil and C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
    return sell
end

-- Auction house price: { p = copper per unit (0 = nothing on sale), t = time, by = who read it } or nil
function M.AHPrice(id)
    return Table()[id]
end

-- "fresh" | "recent" | "old" | "none" (on sale nowhere) | "unknown"
function M.AHAge(id)
    local e = M.AHPrice(id)
    if not e then return "unknown" end
    if (e.p or 0) == 0 then return "none" end
    local age = time() - (e.t or 0)
    if age < FRESH then return "fresh" end
    if age < OLD then return "recent" end
    return "old"
end

M.AGE_COLOR = { fresh = "33ff55", recent = "ffd633", old = "ff9933", none = "999999", unknown = "999999" }

-- "3 h", "2 d"
function M.AgeText(t)
    local age = math.max(0, time() - (t or 0))
    if age < 3600 then return L.AGE_MIN:format(math.max(1, math.floor(age / 60))) end
    if age < 86400 then return L.AGE_HOUR:format(math.floor(age / 3600)) end
    return L.AGE_DAY:format(math.floor(age / 86400))
end

-- Tooltip lines about the price of an item
function M.AddPriceLines(tt, id)
    local v = M.VendorPrice(id)
    tt:AddDoubleLine(L.MKT_VENDOR, v and v > 0 and M.Money(v) or "|cff999999—|r", 0.8, 0.8, 0.8, 1, 1, 1)
    local e, age = M.AHPrice(id), M.AHAge(id)
    if age == "unknown" then
        tt:AddLine(L.MKT_AH_UNKNOWN, 0.6, 0.6, 0.6, true)
    elseif age == "none" then
        tt:AddLine(L.MKT_AH_NONE:format(M.AgeText(e.t)), 0.6, 0.6, 0.6, true)
    else
        tt:AddDoubleLine(L.MKT_AH, M.Money(e.p), 0.8, 0.8, 0.8, 1, 1, 1)
        local who = (e.by and e.by ~= ns.PlayerName()) and L.MKT_AH_BY:format(e.by) or L.MKT_AH_BY_ME
        tt:AddLine(("|cff%s%s|r · %s"):format(M.AGE_COLOR[age], L.MKT_AH_AGE:format(M.AgeText(e.t)), who), 0.7, 0.7, 0.7, true)
        if age == "old" then tt:AddLine(L.MKT_AH_OLD, 1, 0.6, 0.2, true) end
    end
end

-- 1.3: what one item brings at best: auction house (after the 5 %), vendor, or for a chest the average
-- value of an opening when known
function M.BestUnit(id)
    local v = M.VendorPrice(id) or 0
    local e = M.AHPrice(id)
    local ah = (e and (e.p or 0) > 0) and e.p * (1 - AH_CUT) or 0
    local best = math.max(v, ah)
    if ns.Chests then
        local ev = ns.Chests.ExpectedValue(id)
        if ev and ev > best then best = ev end
    end
    return best
end

function M.CatchValue(c) return M.BestUnit(c.i) * (c.n or 1) end

-- the two biggest coins only ("2g 60s", "45s 12c"): for narrow columns
function M.MoneyShort(copper)
    copper = math.floor((copper or 0) + 0.5)
    if copper >= 10000 then copper = copper - copper % 100 end
    return M.Money(copper)
end

-- average fishing time of one catch (seconds), from the sessions; nil when unknown
function M.SecondsPerCatch()
    local secs, n = 0, 0
    for _, s in ipairs(ns.db.sessions or {}) do
        if (s.catches or 0) > 0 and (s.last or s.first) > s.first then
            secs = secs + (s.last - s.first)
            n = n + s.catches
        end
    end
    if n < 5 then return nil end
    return secs / n
end

-- Every fishing item worth a price: the base list, my catches, the loot shared by the others
function M.KnownItems()
    local set, list = {}, {}
    for _, id in ipairs(M.BASE_ITEMS) do set[id] = true end
    for _, c in ipairs(ns.db.catches or {}) do if c.i then set[c.i] = true end end
    for _, spots in pairs(ns.db.shared or {}) do
        for _, entries in pairs(spots) do
            for _, e in ipairs(entries) do if e.i then set[e.i] = true end end
        end
    end
    for id in pairs(set) do table.insert(list, id) end
    table.sort(list)
    return list
end

local function Save(id, price, by, t)
    local tab = Table()
    local cur = tab[id]
    t = t or time()
    if cur and (cur.t or 0) > t then return false end -- keep the most recent
    tab[id] = { p = price or 0, t = t, by = by }
    return true
end

---------------------------------------------------------------------------
-- Reading the auction house (modern API: one search per item, slowly)
---------------------------------------------------------------------------
local AH = C_AuctionHouse
local scan = { queue = {}, waiting = nil, open = false, found = 0, asked = 0, pauseUntil = 0, ours = false, fresh = {} }
M.scan = scan

local function SortsByPrice()
    if Enum and Enum.AuctionHouseSortOrder then
        return { { sortOrder = Enum.AuctionHouseSortOrder.Price, reverseSort = false } }
    end
    return {}
end

local Step
local function Finish()
    if scan.asked == 0 then return end
    ns.Debug("auction house: %d prices read (%d asked)", scan.found, scan.asked)
    if scan.found > 0 then
        ns.Print(L.MKT_SCAN_DONE:format(scan.found))
        if ns.Sync and ns.Sync.PushPrices then ns.Sync.PushPrices(scan.fresh) end
    elseif scan.asked >= 3 then
        ns.Print(L.MKT_SCAN_NONE)
    end
    scan.asked, scan.found, scan.fresh = 0, 0, {}
    ns.Fire("PRICES_CHANGED")
end

local function Next(delay)
    if C_Timer and C_Timer.After then C_Timer.After(delay or 0.4, Step) else Step() end
end

local function Got(id, unitPrice)
    if not (scan.waiting and scan.waiting.id == id) then return end
    scan.waiting = nil
    Save(id, unitPrice or 0, ns.PlayerName())
    table.insert(scan.fresh, id)
    if unitPrice and unitPrice > 0 then scan.found = scan.found + 1 end
    Next(0.3)
end

Step = function()
    if not scan.open then return end
    if scan.waiting then return end
    if #scan.queue == 0 then Finish() return end
    if GetTime() < scan.pauseUntil then Next(1) return end
    if AH.IsThrottledMessageSystemReady and not AH.IsThrottledMessageSystemReady() then Next(0.5) return end
    local id = table.remove(scan.queue, 1)
    local key = AH.MakeItemKey and AH.MakeItemKey(id)
    if not key then Next(0.1) return end
    scan.waiting = { id = id, key = key }
    scan.asked = scan.asked + 1
    scan.ours = true
    local ok = pcall(AH.SendSearchQuery, key, SortsByPrice(), false)
    scan.ours = false
    if not ok then scan.waiting = nil; Next(0.5) return end
    -- no answer (nothing known about it): next one
    if C_Timer and C_Timer.After then
        C_Timer.After(3, function()
            if scan.waiting and scan.waiting.id == id then scan.waiting = nil; Step() end
        end)
    end
end

function M.StartScan(all)
    if not (AH and AH.SendSearchQuery) then return end
    if not (ns.IsEnabled() and ns.db.settings.market.autoScan) and not all then return end
    scan.queue = {}
    for _, id in ipairs(M.KnownItems()) do
        local e = M.AHPrice(id)
        if all or not e or time() - (e.t or 0) > RESCAN_AFTER then table.insert(scan.queue, id) end
    end
    ns.Debug("auction house: %d items to read", #scan.queue)
    Next(1.5) -- let the auction house window settle first
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("AUCTION_HOUSE_SHOW")
ev:RegisterEvent("AUCTION_HOUSE_CLOSED")
ev:RegisterEvent("COMMODITY_SEARCH_RESULTS_UPDATED")
ev:RegisterEvent("ITEM_SEARCH_RESULTS_UPDATED")
ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
ev:RegisterEvent("BAG_UPDATE_DELAYED")
ev:SetScript("OnEvent", function(_, event, arg1)
    if event == "AUCTION_HOUSE_SHOW" then
        scan.open = true
        M.StartScan(false)
    elseif event == "AUCTION_HOUSE_CLOSED" then
        scan.open = false
        scan.waiting = nil
        Finish()
    elseif event == "COMMODITY_SEARCH_RESULTS_UPDATED" then
        local id = arg1
        if scan.waiting and scan.waiting.id == id then
            local n = AH.GetNumCommoditySearchResults and AH.GetNumCommoditySearchResults(id) or 0
            local r = n > 0 and AH.GetCommoditySearchResultInfo(id, 1)
            Got(id, r and r.unitPrice or 0)
        end
    elseif event == "ITEM_SEARCH_RESULTS_UPDATED" then
        local key = arg1
        local id = type(key) == "table" and key.itemID
        if id and scan.waiting and scan.waiting.id == id then
            local n = AH.GetNumItemSearchResults and AH.GetNumItemSearchResults(key) or 0
            local best
            for i = 1, math.min(n, 20) do
                local r = AH.GetItemSearchResultInfo(key, i)
                if r and r.buyoutAmount and (r.quantity or 1) > 0 then
                    local unit = r.buyoutAmount / (r.quantity or 1)
                    if not best or unit < best then best = unit end
                end
            end
            Got(id, best and math.floor(best + 0.5) or 0)
        end
    elseif event == "GET_ITEM_INFO_RECEIVED" or event == "BAG_UPDATE_DELAYED" then
        ns.Fire("PRICES_CHANGED")
    end
end)

-- The player searches himself: the reading waits a few seconds (it never gets in the way)
if AH and hooksecurefunc then
    for _, fn in ipairs({ "SendBrowseQuery", "SendSearchQuery", "SearchForFavorites" }) do
        if AH[fn] then
            hooksecurefunc(AH, fn, function()
                if not scan.ours then scan.pauseUntil = GetTime() + 8 end
            end)
        end
    end
end

---------------------------------------------------------------------------
-- Sharing (P lines): "id.price.time+..." for one faction
---------------------------------------------------------------------------
function M.EncodePrices(ids)
    local parts = {}
    for _, id in ipairs(ids) do
        local e = M.AHPrice(id)
        if e then table.insert(parts, ("%d.%d.%d"):format(id, e.p or 0, e.t or 0)) end
    end
    return parts
end

function M.MyFaction() return Faction():sub(1, 1) end

-- text: what follows "P|" ; sender: who sent it
function M.ReceivePrices(text, sender)
    local fac, list = text:match("^(%a)|(.*)$")
    if not fac or fac ~= M.MyFaction() then return 0 end
    if sender and sender:find("-", 1, true) then return 0 end -- another realm: another auction house
    local n = 0
    for id, p, t in list:gmatch("(%d+)%.(%d+)%.(%d+)") do
        t = tonumber(t)
        if t <= time() + 300 and Save(tonumber(id), tonumber(p), sender, t) then n = n + 1 end
    end
    if n > 0 then ns.Fire("PRICES_CHANGED") end
    return n
end

-- Prices worth sending to the others (read less than 3 days ago)
function M.FreshIds()
    local list = {}
    for id, e in pairs(Table()) do
        if time() - (e.t or 0) < 3 * 86400 then table.insert(list, id) end
    end
    table.sort(list)
    return list
end
