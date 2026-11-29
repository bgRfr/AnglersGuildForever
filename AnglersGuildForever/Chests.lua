-- Angler's Guild - what the fished chests contain (1.2)
-- The game does not tell what is inside a chest: the addon learns it each time the player opens one
-- (the chest used from the bags, then its loot window). Each opening is linked to the oldest fished
-- chest of that kind still closed, and feeds the statistics of the chest (shared with the other players).
local ADDON, ns = ...
local L = ns.L

local C = {}
ns.Chests = C

local OPEN_WINDOW = 3     -- seconds between "use the chest" and its loot window
local MAX_OPENINGS = 2000

local pending -- { id, t, money }: a fished item was just used from the bags
local current -- the opening being read: { id, items, money }

local function Openings()
    ns.db.openings = ns.db.openings or {}
    return ns.db.openings
end

-- items that can be chests: anything ever fished (by me or shared), plus the base list
local fishedSet, fishedAt
local function IsFishedItem(id)
    if not fishedSet or GetTime() - (fishedAt or 0) > 30 then
        fishedSet, fishedAt = {}, GetTime()
        for _, i in ipairs(ns.Market.KnownItems()) do fishedSet[i] = true end
    end
    return fishedSet[id]
end

-- true while a chest is being opened (its loot is not a fishing catch)
function C.IsOpening()
    return (pending ~= nil and GetTime() - pending.t < OPEN_WINDOW) or current ~= nil
end

---------------------------------------------------------------------------
-- Recording
---------------------------------------------------------------------------
-- links an opening to the oldest fished chest of that kind still closed
local function LinkToCatch(id, key)
    for _, c in ipairs(ns.db.catches or {}) do
        if c.i == id and not c.src and not c.op then
            c.op = key
            return c
        end
    end
end

local function Record(id, items, money)
    local list = Openings()
    local key = ("%d:%d:%d"):format(time(), id, math.random(1000, 9999))
    list[key] = { c = id, t = time(), it = items, m = money or 0 }
    local linked = LinkToCatch(id, key)
    ns.Debug("chest %d opened (%s): %s", id, linked and "fished" or "not fished",
        (function() local t = {} for i, n in pairs(items) do table.insert(t, i .. "x" .. n) end return table.concat(t, ", ") end)())
    -- not too many (oldest first)
    local n, oldest, oldestKey = 0, nil, nil
    for k, o in pairs(list) do
        n = n + 1
        if not oldest or o.t < oldest then oldest, oldestKey = o.t, k end
    end
    if n > MAX_OPENINGS and oldestKey then list[oldestKey] = nil end
    if ns.Sync and ns.Sync.PushChest then ns.Sync.PushChest(id) end
    ns.Fire("CHESTS_CHANGED")
end

local function ReadLoot()
    local items = {}
    for slot = 1, (GetNumLootItems and GetNumLootItems() or 0) do
        local link = GetLootSlotLink and GetLootSlotLink(slot)
        local id = link and tonumber(link:match("item:(%d+)"))
        if id then
            local _, _, qty = GetLootSlotInfo(slot)
            items[id] = (items[id] or 0) + (qty or 1)
        end
    end
    return items
end

local function UsedFromBags(bag, slot)
    local id = C_Container and C_Container.GetContainerItemID and C_Container.GetContainerItemID(bag, slot)
    if id and IsFishedItem(id) then
        pending = { id = id, t = GetTime(), money = GetMoney and GetMoney() or 0 }
    end
end
C._UsedFromBags = UsedFromBags -- tests

if C_Container and C_Container.UseContainerItem and hooksecurefunc then
    hooksecurefunc(C_Container, "UseContainerItem", UsedFromBags)
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("LOOT_READY")
ev:RegisterEvent("LOOT_OPENED")
ev:RegisterEvent("LOOT_CLOSED")
ev:SetScript("OnEvent", function(_, event)
    if event == "LOOT_READY" or event == "LOOT_OPENED" then
        if current or not pending or GetTime() - pending.t > OPEN_WINDOW then return end
        -- the loot comes from an item (not a creature or the bobber)
        if GetLootSourceInfo then
            local guid = GetLootSourceInfo(1)
            if guid and not guid:find("^Item") then pending = nil return end
        end
        current = { id = pending.id, items = ReadLoot(), money = pending.money }
        pending = nil
    elseif event == "LOOT_CLOSED" and current then
        local done = current
        local function finish()
            local money = math.max(0, (GetMoney and GetMoney() or 0) - (done.money or 0))
            Record(done.id, done.items, money)
            if current == done then current = nil end
        end
        -- the coins arrive just after the window closes
        if C_Timer and C_Timer.After then C_Timer.After(0.6, finish) else finish() end
    end
end)

---------------------------------------------------------------------------
-- Statistics: my openings + the ones shared by the others
--   { n = openings, money = average copper, items = { {id, pct, avg}, ... } } or nil
---------------------------------------------------------------------------
local function MyAggregate(id)
    local agg = { n = 0, m = 0, it = {} }
    for _, o in pairs(Openings()) do
        if o.c == id then
            agg.n = agg.n + 1
            agg.m = agg.m + (o.m or 0)
            for i, q in pairs(o.it or {}) do
                local e = agg.it[i] or { c = 0, p = 0 }
                e.c, e.p = e.c + q, e.p + 1
                agg.it[i] = e
            end
        end
    end
    return agg
end
C.MyAggregate = MyAggregate

function C.Stats(id)
    local n, m, it = 0, 0, {}
    local function add(a)
        n, m = n + a.n, m + a.m
        for i, e in pairs(a.it) do
            local t = it[i] or { c = 0, p = 0 }
            t.c, t.p = t.c + e.c, t.p + e.p
            it[i] = t
        end
    end
    add(MyAggregate(id))
    for _, chests in pairs(ns.db.chestShared or {}) do
        if chests[id] then add(chests[id]) end
    end
    if n == 0 then return nil end
    local list = {}
    for i, e in pairs(it) do table.insert(list, { id = i, pct = e.p / n * 100, avg = e.c / n }) end
    table.sort(list, function(a, b) return a.pct > b.pct end)
    return { n = n, money = m / n, items = list }
end

-- an item that opens with a right-click ("<Right Click to Open>" in its tooltip), even never opened yet
local openable = {}
function C.IsOpenable(id)
    if openable[id] ~= nil then return openable[id] end
    local text = _G.ITEM_OPENABLE
    if not (text and C_TooltipInfo and C_TooltipInfo.GetItemByID) then return false end
    local data = C_TooltipInfo.GetItemByID(id)
    if not (data and data.lines) then return false end -- not loaded yet: asked again later
    local yes = false
    for _, line in ipairs(data.lines) do
        if line.leftText and line.leftText:find(text, 1, true) then yes = true break end
    end
    openable[id] = yes
    return yes
end

function C.IsChest(id) return C.Stats(id) ~= nil or C.IsOpenable(id) end

-- average value of one opening (best of vendor / auction house for each item, plus the coins)
function C.ExpectedValue(id)
    local st = C.Stats(id)
    if not st then return nil end
    local v = st.money
    for _, e in ipairs(st.items) do
        local vendor = ns.Market.VendorPrice(e.id) or 0
        local ah = ns.Market.AHPrice(e.id)
        local net = (ah and (ah.p or 0) > 0) and ah.p * (1 - ns.Market.AH_CUT) or 0
        v = v + e.avg * math.max(vendor, net)
    end
    return v, st.n
end

-- what the openings linked to these catch keys gave: items { [id] = n }, coins
function C.Contents(keys)
    local items, money = {}, 0
    local list, seen = Openings(), {}
    for _, key in ipairs(keys) do
        local o = not seen[key] and list[key]
        seen[key] = true
        if o then
            money = money + (o.m or 0)
            for i, q in pairs(o.it or {}) do items[i] = (items[i] or 0) + q end
        end
    end
    return items, money
end

-- tooltip lines: "Contents seen (12 openings): Golden Pearl 8 %, ..."
function C.AddTooltipLines(tt, id, max)
    local st = C.Stats(id)
    if not st then return false end
    tt:AddLine(" ")
    tt:AddLine(L.CHEST_STATS:format(st.n), 0.35, 0.75, 1)
    for k, e in ipairs(st.items) do
        if k > (max or 8) then break end
        local name = ns.Loot.ColoredName(e.id)
        local avg = e.avg / math.max(e.pct / 100, 0.0001)
        tt:AddDoubleLine(("|T%s:12:12:0:0|t %s%s"):format(ns.Fishing.ItemIcon(e.id), name,
            avg > 1.05 and (" x%.0f"):format(avg) or ""), ("%d %%"):format(math.floor(e.pct + 0.5)), 1, 1, 1, 0.8, 0.8, 0.8)
    end
    if st.money > 0 then tt:AddDoubleLine(L.CHEST_COINS, ns.Market.Money(st.money), 1, 1, 1, 1, 1, 1) end
    local v = C.ExpectedValue(id)
    if v and v > 0 then tt:AddDoubleLine(L.CHEST_VALUE, ns.Market.Money(v), 0.4, 1, 0.5, 0.4, 1, 0.5) end
    return true
end

-- the statistics in the tooltip of the chest everywhere (bags, loot lists...)
if TooltipDataProcessor and TooltipDataProcessor.AddTooltipPostCall and Enum and Enum.TooltipDataType then
    TooltipDataProcessor.AddTooltipPostCall(Enum.TooltipDataType.Item, function(tt)
        if tt ~= GameTooltip or not (ns.db and ns.IsEnabled()) then return end
        local _, link = tt:GetItem()
        local id = link and tonumber(link:match("item:(%d+)"))
        if id and C.AddTooltipLines(tt, id, 6) then tt:Show() end
    end)
end

---------------------------------------------------------------------------
-- Sharing: "C|chestId|n|coins|id.count.present+..." (my own openings of one kind of chest)
---------------------------------------------------------------------------
function C.Encode(id)
    local a = MyAggregate(id)
    if a.n == 0 then return nil end
    local parts = {}
    for i, e in pairs(a.it) do table.insert(parts, ("%d.%d.%d"):format(i, e.c, e.p)) end
    table.sort(parts)
    return ("%d|%d|%d|%s"):format(id, a.n, a.m, table.concat(parts, "+"))
end

function C.MyChestIds()
    local set, list = {}, {}
    for _, o in pairs(Openings()) do
        if o.c and not set[o.c] then set[o.c] = true; table.insert(list, o.c) end
    end
    table.sort(list)
    return list
end

function C.Receive(text, key)
    local id, n, m, rest = text:match("^(%d+)|(%d+)|(%d+)|(.*)$")
    if not id then return false end
    local agg = { n = tonumber(n), m = tonumber(m), it = {} }
    for i, c, p in rest:gmatch("(%d+)%.(%d+)%.(%d+)") do
        agg.it[tonumber(i)] = { c = tonumber(c), p = tonumber(p) }
    end
    ns.db.chestShared = ns.db.chestShared or {}
    ns.db.chestShared[key] = ns.db.chestShared[key] or {}
    ns.db.chestShared[key][tonumber(id)] = agg
    ns.Fire("CHESTS_CHANGED")
    return true
end
