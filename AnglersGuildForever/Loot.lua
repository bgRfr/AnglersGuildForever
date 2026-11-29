-- Angler's Guild - loot statistics computed from the catch log (ns.db.catches)
-- A catch: { t, i = itemID, n = quantity, m, x, y, sk = effective skill, lu = lure itemID,
--            pn = pool name, f = family ("fish"|"debris"|"other"), sp = spot id }
local ADDON, ns = ...
local L = ns.L
local F = ns.Fishing

local Loot = {}
ns.Loot = Loot

-- Skill brackets used by the filters of the spot sheet
Loot.BRACKETS = {
    { key = "b1", label = "< 150", min = 0, max = 149 },
    { key = "b2", label = "150-224", min = 150, max = 224 },
    { key = "b3", label = "225-299", min = 225, max = 299 },
    { key = "b4", label = "300+", min = 300, max = 9999 },
}
Loot.LOW_DATA = 10 -- under this number of catches the % are shown greyed

local function Catches() return ns.db.catches or {} end

local function InBrackets(sk, brackets)
    if not brackets then return true end
    if not sk then return true end -- unknown skill: keep it
    for _, b in ipairs(Loot.BRACKETS) do
        if brackets[b.key] and sk >= b.min and sk <= b.max then return true end
    end
    return false
end

-- filter = { scope = "spot"|"type", spot = spot, fam = "fish"|..., brackets = {b1=true..}|nil,
--            lure = nil|"with"|"without" }
local function Match(c, filter)
    local water = filter.spot and filter.spot.water
    if filter.fam and (c.f or (water and "fish")) ~= filter.fam then return false end
    if filter.scope == "spot" then
        if (c.sp or c.ws) ~= filter.spot.id then return false end -- 1.3: or its orange circle
    elseif filter.scope == "type" then
        local spot = filter.spot
        if spot.water then -- every orange circle
            if not c.ws then return false end
        elseif spot.tname then
            if c.pn ~= spot.tname then return false end
        elseif not c.f then
            return false
        end
    end
    if not InBrackets(c.sk, filter.brackets) then return false end
    if filter.lure == "with" and not c.lu then return false end
    if filter.lure == "without" and c.lu then return false end
    -- "My fishing": only the catches made by this player (on any of his characters), not shared ones
    if filter.mine and c.src then return false end
    return true
end

-- Shared loot: which source a key belongs to ("imp:<source>" for imports, else the live sharing)
function Loot.SharedKeyOn(key)
    local src = (key:sub(1, 4) == "imp:") and key:sub(5) or "sync"
    return ns.Data.SourceEnabled(src)
end

function Loot.SpotInScope(sid, filter)
    if filter.scope == "spot" then return sid == filter.spot.id end
    if filter.scope == "type" then
        local s = ns.db.spots[sid]
        if not s then return false end
        if filter.spot.tname then return s.tname == filter.spot.tname end
        return true
    end
    return true
end

function Loot.EntryMatch(e, filter)
    if filter.fam and e.f ~= filter.fam then return false end
    if filter.brackets and e.b and e.b > 0 then
        local b = Loot.BRACKETS[e.b]
        if b and not filter.brackets[b.key] then return false end
    end
    if filter.lure == "with" and e.l ~= 1 then return false end
    if filter.lure == "without" and e.l == 1 then return false end
    return true
end

-- Items obtained with this filter: list sorted by count, total, average skill, % with a lure
function Loot.Items(filter)
    local byItem, total, skSum, skN, withLure = {}, 0, 0, 0, 0
    local per = {} -- per item: lures used, skill min / average
    for _, c in ipairs(Catches()) do
        if Match(c, filter) then
            total = total + 1
            byItem[c.i] = (byItem[c.i] or 0) + 1
            local p = per[c.i] or { lures = {}, skMin = nil, skSum = 0, skN = 0 }
            if c.sk then
                skSum = skSum + c.sk; skN = skN + 1
                p.skMin = math.min(p.skMin or c.sk, c.sk); p.skSum = p.skSum + c.sk; p.skN = p.skN + 1
            end
            if c.lu then
                withLure = withLure + 1
                p.lures[c.lu] = (p.lures[c.lu] or 0) + 1
            end
            per[c.i] = p
        end
    end
    -- loot shared by the other players / imported files (not with "My fishing")
    if not filter.mine and ns.db.shared then
        for key, spots in pairs(ns.db.shared) do
            if Loot.SharedKeyOn(key) then
                for sid, entries in pairs(spots) do
                    if Loot.SpotInScope(sid, filter) then
                        for _, e in ipairs(entries) do
                            if Loot.EntryMatch(e, filter) then
                                total = total + e.n
                                byItem[e.i] = (byItem[e.i] or 0) + e.n
                                local p = per[e.i] or { lures = {}, skMin = nil, skSum = 0, skN = 0 }
                                per[e.i] = p
                                if e.l == 1 then withLure = withLure + e.n end
                                -- 1.0: the average skill of that player for this item (if his version sends it)
                                local sk = entries.sk and entries.sk[e.i]
                                if sk then
                                    skSum = skSum + sk * e.n; skN = skN + e.n
                                    p.skMin = math.min(p.skMin or sk, sk); p.skSum = p.skSum + sk * e.n; p.skN = p.skN + e.n
                                end
                            end
                        end
                    end
                end
            end
        end
    end
    local list = {}
    for id, n in pairs(byItem) do
        local p = per[id]
        local lure, ln = nil, 0
        for l, k in pairs(p.lures) do if k > ln then lure, ln = l, k end end
        table.insert(list, { id = id, count = n, pct = total > 0 and n / total * 100 or 0,
            lure = lure, skMin = p.skMin, skAvg = p.skN > 0 and math.floor(p.skSum / p.skN + 0.5) or nil })
    end
    table.sort(list, function(a, b) return a.count > b.count end)
    return list, total, skN > 0 and math.floor(skSum / skN + 0.5) or nil,
        total > 0 and math.floor(withLure / total * 100 + 0.5) or 0
end

-- Families in which each item was ever caught: { [itemID] = { fish = true, ... } }
function Loot.ItemFamilies()
    local t = {}
    for _, c in ipairs(Catches()) do
        if c.f then
            t[c.i] = t[c.i] or {}
            t[c.i][c.f] = true
        end
    end
    return t
end

-- Number of families that have catches at all ("exclusive" only means something with 2+)
function Loot.FamiliesWithData()
    local seen, n = {}, 0
    for _, c in ipairs(Catches()) do
        if c.f and not seen[c.f] then seen[c.f] = true; n = n + 1 end
    end
    return n
end

-- An item obtained only in this family
function Loot.IsExclusive(itemID, fam, families)
    local f = (families or Loot.ItemFamilies())[itemID]
    if not f or not f[fam] then return false end
    for other in pairs(f) do if other ~= fam then return false end end
    return true
end

-- % of appearance of each family on a spot (from the sightings counted on the spot)
function Loot.FamilyShare(spot)
    local t, total = spot.types or {}, 0
    for _, n in pairs(t) do total = total + n end
    local share = {}
    for _, fam in ipairs(ns.FAMILIES) do
        share[fam] = total > 0 and math.floor((t[fam] or 0) / total * 100 + 0.5) or 0
    end
    return share
end

-- Item quality (0 grey ... 4 epic), or nil if not known yet
function Loot.Quality(id)
    if C_Item and C_Item.GetItemQualityByID then return C_Item.GetItemQualityByID(id) end
    if GetItemInfo then return select(3, GetItemInfo(id)) end
end

function Loot.ColoredName(id)
    local name = F.ItemName(id)
    local q = Loot.Quality(id)
    local c = q and ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
    if c and c.hex then return c.hex .. name .. "|r" end
    return name
end

function Loot.Link(id)
    if C_Item and C_Item.GetItemInfo then
        local _, link = C_Item.GetItemInfo(id)
        if link then return link end
    end
    if GetItemInfo then return select(2, GetItemInfo(id)) end
end

-- Rarest item ever fished on a spot (highest quality, then the least common)
function Loot.RarestOnSpot(spot)
    local counts = {}
    for _, c in ipairs(Catches()) do
        if (c.sp or c.ws) == spot.id then counts[c.i] = (counts[c.i] or 0) + 1 end
    end
    local best, bq, bn
    for id, n in pairs(counts) do
        local q = Loot.Quality(id) or 1
        if not best or q > bq or (q == bq and n < bn) then best, bq, bn = id, q, n end
    end
    return best
end

-- Best lure (highest bonus) used to fish the rarest item of a spot
function Loot.BestLureOnSpot(spot)
    local rare = Loot.RarestOnSpot(spot)
    if not rare then return nil end
    local best, bb = nil, -1
    for _, c in ipairs(Catches()) do
        if (c.sp or c.ws) == spot.id and c.i == rare and c.lu then
            local b = ns.LURES[c.lu] and ns.LURES[c.lu].bonus or 0
            if b > bb then best, bb = c.lu, b end
        end
    end
    return best
end

-- Where was an item fished? { { spot = spot|nil, m = mapID, n = count, total = catches on that spot }, ... }
function Loot.ItemSpots(itemID)
    local by, order = {}, {}
    local totals = {}
    for _, c in ipairs(Catches()) do
        if c.sp then totals[c.sp] = (totals[c.sp] or 0) + 1 end
        if c.i == itemID then
            local key = c.sp or ("water:" .. tostring(c.m))
            local e = by[key]
            if not e then
                e = { spot = c.sp and ns.db.spots[c.sp] or nil, m = c.m, n = 0 }
                by[key] = e
                table.insert(order, e)
            end
            e.n = e.n + (c.n or 1)
        end
    end
    for _, e in ipairs(order) do e.total = e.spot and totals[e.spot.id] or nil end
    table.sort(order, function(a, b)
        if (a.spot ~= nil) ~= (b.spot ~= nil) then return a.spot ~= nil end -- spots first, open water last
        return a.n > b.n
    end)
    return order
end

-- Catches of the current session (since its start)
function Loot.SessionCatches()
    local first = F.session.first
    local list = {}
    if not first then return list end
    for _, c in ipairs(Catches()) do
        if c.t >= first then table.insert(list, c) end
    end
    return list
end

-- Groups a list of catches by item: sorted list of { id, count, pct }
function Loot.Group(list)
    local by, total = {}, 0
    for _, c in ipairs(list) do
        by[c.i] = (by[c.i] or 0) + (c.n or 1)
        total = total + (c.n or 1)
    end
    local out = {}
    for id, n in pairs(by) do table.insert(out, { id = id, count = n, pct = total > 0 and n / total * 100 or 0 }) end
    table.sort(out, function(a, b) return a.count > b.count end)
    return out, total
end

-- Per zone: { mapID, name, catches, casts, top = itemID, topCount }
function Loot.Zones()
    local by = {}
    for _, c in ipairs(Catches()) do
        if c.m then
            local z = by[c.m] or { mapID = c.m, catches = 0, items = {}, value = 0 }
            z.catches = z.catches + 1
            if ns.Market then z.value = z.value + ns.Market.CatchValue(c) end
            z.items[c.i] = (z.items[c.i] or 0) + 1
            by[c.m] = z
        end
    end
    local casts = (ns.db.stats and ns.db.stats.zoneCasts) or {}
    local out = {}
    for m, z in pairs(by) do
        local top, topN = nil, 0
        for id, n in pairs(z.items) do if n > topN then top, topN = id, n end end
        table.insert(out, { mapID = m, name = ns.Data.ZoneName(m), catches = z.catches,
            casts = casts[m], top = top, topCount = topN, perCatch = z.catches > 0 and z.value / z.catches or 0 })
    end
    table.sort(out, function(a, b) return a.catches > b.catches end)
    return out
end

-- Best spots: spots with catches, average skill and rarest item, best first
-- mode "gold" (1.3): orange circles too, best value per catch first
function Loot.BestSpots(mode)
    local gold = mode == "gold"
    local by = {}
    for _, c in ipairs(Catches()) do
        local id = c.sp or (gold and c.ws) or nil
        local spot = id and (ns.db.spots[id] or (ns.Water and ns.Water.Get(id)))
        if spot then
            local s = by[id] or { spot = spot, catches = 0, skSum = 0, skN = 0, value = 0 }
            s.catches = s.catches + 1
            if c.sk then s.skSum = s.skSum + c.sk; s.skN = s.skN + 1 end
            if gold and ns.Market then s.value = s.value + ns.Market.CatchValue(c) end
            by[id] = s
        end
    end
    local spc = gold and ns.Market and ns.Market.SecondsPerCatch()
    local out = {}
    for _, s in pairs(by) do
        s.skill = s.skN > 0 and math.floor(s.skSum / s.skN + 0.5) or nil
        s.rare = Loot.RarestOnSpot(s.spot)
        s.perCatch = s.catches > 0 and s.value / s.catches or 0
        s.perHour = spc and spc > 0 and s.perCatch * 3600 / spc or nil
        table.insert(out, s)
    end
    if gold then
        table.sort(out, function(a, b) return a.perCatch > b.perCatch end)
    else
        table.sort(out, function(a, b) return a.catches > b.catches end)
    end
    return out
end

-- For the search by loot: share of the items whose name matches on a spot, or nil.
-- match: function(itemName) -> boolean. Returns %, the best matching item, hits, total
function Loot.ItemShareOnSpot(spot, match, maxSkill)
    local total, hit, byItem = 0, 0, {}
    for _, c in ipairs(Catches()) do
        if (c.sp or c.ws) == spot.id and (not maxSkill or not c.sk or c.sk <= maxSkill) then
            total = total + 1
            if match(F.ItemName(c.i)) then
                hit = hit + 1
                byItem[c.i] = (byItem[c.i] or 0) + 1
            end
        end
    end
    if hit == 0 then return nil end
    local best, bn = nil, 0
    for id, n in pairs(byItem) do if n > bn then best, bn = id, n end end
    return hit / total * 100, best, hit, total
end
