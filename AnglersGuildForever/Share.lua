-- Angler's Guild - exchange format of spots and loot, shared by the live sharing (Sync.lua)
-- and the text import / export (ImportExport.lua).
--
-- Spot record  : id,mapID,x,y,family,name,vote,fish,debris,other,possible
--   vote: 1 = validated by the sender (seen / fished), 2 = fished by the sender, -1 = "fake / deleted", 0 = known
--   fish / debris / other: number of sightings of each family; possible: letters f d o
-- Loot entries : item.family.bracket.lure.count joined by "+"
--   family f / d / o ; bracket 0 (unknown) or 1-4 (Loot.BRACKETS) ; lure 0 / 1
local ADDON, ns = ...
local Data = ns.Data

local Share = {}
ns.Share = Share
local FAM_CODE = { fish = "f", debris = "d", other = "o" }
local CODE_FAM = { f = "fish", d = "debris", o = "other" }
Share.FAM_CODE, Share.CODE_FAM = FAM_CODE, CODE_FAM

local function Clean(s) return ((s or ""):gsub("[,;|+=\n\r]", " ")) end

-- My vote on a spot (what I tell the others)
function Share.MyVote(spot)
    if spot.mine == "fished" then return 2 end
    if spot.mine == "manual" then return 1 end
    if spot.mine == "deleted" then return -1 end
    return 0
end

function Share.EncodeSpot(spot)
    local t = spot.types or {}
    local poss = ""
    for _, fam in ipairs(ns.FAMILIES) do if spot.possible and spot.possible[fam] then poss = poss .. FAM_CODE[fam] end end
    return table.concat({
        Clean(spot.id), spot.m or 0, ("%.4f"):format(spot.x or 0), ("%.4f"):format(spot.y or 0),
        FAM_CODE[spot.fam or "fish"] or "f", Clean(spot.tname), Share.MyVote(spot),
        t.fish or 0, t.debris or 0, t.other or 0, poss,
    }, ",")
end

function Share.DecodeSpot(text)
    local f = {}
    for part in (text .. ","):gmatch("([^,]*),") do table.insert(f, part) end
    if #f < 10 then return nil end
    local r = {
        id = f[1], m = tonumber(f[2]), x = tonumber(f[3]), y = tonumber(f[4]),
        fam = CODE_FAM[f[5]] or "fish", tname = (f[6] ~= "" and f[6]) or nil, vote = tonumber(f[7]) or 0,
        types = { fish = tonumber(f[8]) or 0, debris = tonumber(f[9]) or 0, other = tonumber(f[10]) or 0 },
    }
    if f[11] and f[11] ~= "" then
        r.possible = {}
        for c in f[11]:gmatch(".") do if CODE_FAM[c] then r.possible[CODE_FAM[c]] = true end end
    end
    if not (r.id and r.id ~= "" and r.m and r.x and r.y) then return nil end
    if r.x < 0 or r.x > 1 or r.y < 0 or r.y > 1 then return nil end
    return r
end

-- Skill bracket index of a skill value (0 = unknown)
function Share.Bracket(sk)
    if not sk then return 0 end
    for i, b in ipairs(ns.Loot.BRACKETS) do
        if sk >= b.min and sk <= b.max then return i end
    end
    return 0
end

-- My own catches on a spot, as aggregated entries { {i, f, b, l, n}, ... }
function Share.MyLoot(spotId)
    local agg, list = {}, {}
    for _, c in ipairs(ns.db.catches or {}) do
        if (c.sp or c.ws) == spotId and not c.src then
            local key = ("%d.%s.%d.%d"):format(c.i, FAM_CODE[c.f or "fish"] or "f", Share.Bracket(c.sk), c.lu and 1 or 0)
            agg[key] = (agg[key] or 0) + (c.n or 1)
        end
    end
    for key, n in pairs(agg) do
        local i, f, b, l = key:match("^(%d+)%.(%a)%.(%d)%.(%d)$")
        table.insert(list, { i = tonumber(i), f = CODE_FAM[f], b = tonumber(b), l = tonumber(l), n = n })
    end
    table.sort(list, function(a, b) return a.n > b.n end)
    return list
end

-- 1.0: my average fishing skill per item on a spot: { [itemID] = skill } (sent as "K" lines, ignored by
-- older versions, so that their "L" lines stay readable)
function Share.MySkills(spotId)
    local sum, n, out = {}, {}, {}
    for _, c in ipairs(ns.db.catches or {}) do
        if (c.sp or c.ws) == spotId and not c.src and c.sk then
            sum[c.i] = (sum[c.i] or 0) + c.sk * (c.n or 1)
            n[c.i] = (n[c.i] or 0) + (c.n or 1)
        end
    end
    for i, s in pairs(sum) do out[i] = math.floor(s / n[i] + 0.5) end
    return out
end

function Share.EncodeSkills(t)
    local parts = {}
    for i, s in pairs(t) do table.insert(parts, ("%d.%d"):format(i, s)) end
    table.sort(parts)
    return table.concat(parts, "+")
end

function Share.DecodeSkills(text)
    local t = {}
    for i, s in (text or ""):gmatch("(%d+)%.(%d+)") do t[tonumber(i)] = tonumber(s) end
    return t
end

-- Skills said by `key` for a spot: kept with its loot list (field sk)
function Share.ReceiveSkills(spotId, key, t)
    local list = ns.db.shared and ns.db.shared[key] and ns.db.shared[key][spotId]
    if list then list.sk = t end
end

function Share.EncodeLoot(list)
    local parts = {}
    for _, e in ipairs(list) do
        table.insert(parts, ("%d.%s.%d.%d.%d"):format(e.i, FAM_CODE[e.f] or "f", e.b or 0, e.l or 0, e.n))
    end
    return table.concat(parts, "+")
end

function Share.DecodeLoot(text)
    local list = {}
    for part in (text or ""):gmatch("[^+]+") do
        local i, f, b, l, n = part:match("^(%d+)%.(%a)%.(%d)%.(%d)%.(%d+)$")
        if i then table.insert(list, { i = tonumber(i), f = CODE_FAM[f] or "fish", b = tonumber(b), l = tonumber(l), n = tonumber(n) }) end
    end
    return list
end

---------------------------------------------------------------------------
-- Receiving a spot from someone (a player, or an imported file)
--   key: who says it ("Name", "#anonymous id", "imp:...") ; src: source of new spots
-- Returns the local spot.
---------------------------------------------------------------------------
local function Weight(key)
    if not key or key:sub(1, 1) == "#" then return 1 end
    if C_FriendList and C_FriendList.GetFriendInfo and C_FriendList.GetFriendInfo(key) then return 2 end
    if ns.Share.guild and ns.Share.guild[key] then return 2 end
    return 1
end

function Share.RecomputeVotes(spot)
    local yes, no, n = 0, 0, 0
    for key, v in pairs(spot.votesBy or {}) do
        local w = Weight(key)
        if v > 0 then yes = yes + w elseif v < 0 then no = no + w end
        if v ~= 0 then n = n + 1 end
    end
    spot.votes = (yes + no > 0) and { yes = yes, no = no } or nil
    spot.voters = n
end

function Share.Receive(rec, key, src)
    ns.db.aliases = ns.db.aliases or {}
    local aliasKey = key .. ":" .. rec.id
    local spot = (ns.db.aliases[aliasKey] and ns.db.spots[ns.db.aliases[aliasKey]]) or ns.db.spots[rec.id]
    if not spot then spot = Data.FindNear(rec.m, rec.x, rec.y, 20) end -- 1.0: same spawn point (was 15)
    if not spot then
        spot = {
            id = rec.id, m = rec.m, x = rec.x, y = rec.y, fam = rec.fam, tname = rec.tname,
            types = {}, val = {}, src = src, created = time(),
        }
        while ns.db.spots[spot.id] do spot.id = spot.id .. "x" end
        ns.db.spots[spot.id] = spot
    end
    ns.db.aliases[aliasKey] = spot.id
    -- what the others saw: types, possible families, name
    spot.types = spot.types or {}
    for fam, n in pairs(rec.types or {}) do
        if n > (spot.types[fam] or 0) then spot.types[fam] = n end
    end
    if rec.possible then
        spot.possible = spot.possible or {}
        for fam in pairs(rec.possible) do spot.possible[fam] = true end
    end
    if not spot.tname and rec.tname then spot.tname = rec.tname end
    -- one voice per player
    spot.votesBy = spot.votesBy or {}
    spot.votesBy[key] = rec.vote
    spot.val = spot.val or {}
    if rec.vote > 0 then
        spot.val[key] = spot.val[key] or { t = time(), how = rec.vote == 2 and "fished" or "manual" }
    else
        spot.val[key] = nil
    end
    Share.RecomputeVotes(spot)
    return spot
end

-- Loot of a spot said by `key` (replaces what it said before)
function Share.ReceiveLoot(spotId, key, list)
    ns.db.shared = ns.db.shared or {}
    ns.db.shared[key] = ns.db.shared[key] or {}
    ns.db.shared[key][spotId] = list
end

-- Known guild members (their votes weigh twice)
function Share.ReadGuild()
    Share.guild = {}
    if not (IsInGuild and IsInGuild() and GetNumGuildMembers and GetGuildRosterInfo) then return end
    for i = 1, GetNumGuildMembers() do
        local name = GetGuildRosterInfo(i)
        if name then Share.guild[(Ambiguate and Ambiguate(name, "none")) or name] = true end
    end
end
