-- Angler's Guild - live sharing between players who have the addon (v0.6)
--
-- Addons can only talk between players connected at the same time, through the guild,
-- the group, a whisper or a chat channel. Here: guild + group + a hidden public channel
-- (option). Messages are small and sent slowly (a queue), never inside an instance.
--   H|ver|anon|count       hello: "I am here" (at login, then every 15 min)
--   S|rec;rec;rec          spots (Share.EncodeSpot)
--   L|spotId|entries       loot of a spot (Share.EncodeLoot), split if long
--   K|spotId|item.skill+.. average fishing skill per item on that spot (1.0, ignored before)
--   P|faction|id.price.time+..  auction house prices (1.1), same realm and faction only
--   C|chestId|n|coins|id.count.present+..  what my openings of a fished chest gave (1.2)
--   W|id,mapID,x,y          an orange circle (open water, 1.3); its loot in "L" / "K" lines
-- A newcomer receives (by whisper) every spot I can share; then only the changes are sent.
local ADDON, ns = ...
local L = ns.L
local Share, Data = ns.Share, ns.Data

local Sync = {}
ns.Sync = Sync

local PREFIX = "OndursShoals"
local CHANNEL = "OndursShoalsCom"
local VERSION = 1
local MAX_LEN = 240
local SEND_EVERY = 0.25   -- seconds between two messages
local HELLO_EVERY = 15 * 60
local FLUSH_EVERY = 30    -- changed spots are sent every 30 s
local QUEUE_MAX = 3000

local queue = {}
local dirty = {}          -- spots changed since the last flush
Sync.peers = {}           -- [key] = { name, anon, last, spots, version }
Sync.stats = { sent = 0, received = 0 }

local function S() return ns.db.settings.sync end

local function MyKey()
    if S().anonymous then
        -- a stable anonymous id: the same player keeps one voice
        local name = ns.PlayerName()
        local h = 0
        for i = 1, #name do h = (h * 31 + name:byte(i)) % 1000000 end
        return ("#%06d"):format(h)
    end
    return ns.PlayerName()
end

local function CanSend()
    if not (ns.IsEnabled() and S().enabled) then return false end
    if not (C_ChatInfo and C_ChatInfo.SendAddonMessage) then return false end
    if IsInInstance and IsInInstance() then return false end -- the game forbids it in instances
    return true
end

---------------------------------------------------------------------------
-- Sending (queue)
---------------------------------------------------------------------------
local function ChannelId()
    if not S().public then return nil end
    local id = GetChannelName and GetChannelName(CHANNEL)
    if id and id > 0 then return id end
    return nil
end

-- distribution: "WORLD" = every channel allowed (guild, group, public), or "WHISPER", target
local function Push(msg, dist, target)
    if #queue >= QUEUE_MAX then return end
    table.insert(queue, { msg = msg, dist = dist or "WORLD", target = target })
end

local function SendNow(item)
    local send = C_ChatInfo.SendAddonMessage
    if item.dist == "WHISPER" then
        pcall(send, PREFIX, item.msg, "WHISPER", item.target)
    else
        if S().guild and IsInGuild and IsInGuild() then pcall(send, PREFIX, item.msg, "GUILD") end
        if S().group and IsInGroup and IsInGroup() then
            pcall(send, PREFIX, item.msg, (IsInRaid and IsInRaid()) and "RAID" or "PARTY")
        end
        local cid = ChannelId()
        if cid then pcall(send, PREFIX, item.msg, "CHANNEL", cid) end
    end
    Sync.stats.sent = Sync.stats.sent + 1
end

-- several spot records in one message (as many as fit)
local function PushSpots(spots, dist, target)
    local buf = {}
    local len = 2
    for _, spot in ipairs(spots) do
        local rec = Share.EncodeSpot(spot)
        if len + #rec + 1 > MAX_LEN and #buf > 0 then
            Push("S|" .. table.concat(buf, ";"), dist, target)
            buf, len = {}, 2
        end
        table.insert(buf, rec)
        len = len + #rec + 1
    end
    if #buf > 0 then Push("S|" .. table.concat(buf, ";"), dist, target) end
end

local function PushLoot(spot, dist, target)
    local list = Share.MyLoot(spot.id)
    if #list == 0 then return end
    local head = "L|" .. spot.id .. "|"
    local chunk = {}
    local len = #head
    for _, e in ipairs(list) do
        local part = Share.EncodeLoot({ e })
        if len + #part + 1 > MAX_LEN and #chunk > 0 then
            Push(head .. table.concat(chunk, "+"), dist, target)
            chunk, len = {}, #head
        end
        table.insert(chunk, part)
        len = len + #part + 1
    end
    if #chunk > 0 then Push(head .. table.concat(chunk, "+"), dist, target) end
    local sk = Share.EncodeSkills(Share.MySkills(spot.id))
    if sk ~= "" then Push("K|" .. spot.id .. "|" .. sk:sub(1, MAX_LEN - #spot.id - 3), dist, target) end
end

-- Spots I can share: those I have an opinion on (validated, fished, deleted / fake)
function Sync.Shareable()
    local list = {}
    for _, spot in Data.All() do
        if spot.mine then table.insert(list, spot) end
    end
    return list
end

-- Auction house prices (copper per unit + when they were read)
local function PushPricesTo(ids, dist, target)
    if not (ns.Market and ns.db.settings.market.share) then return end
    local head = "P|" .. ns.Market.MyFaction() .. "|"
    local chunk, len = {}, #head
    for _, part in ipairs(ns.Market.EncodePrices(ids)) do
        if len + #part + 1 > MAX_LEN and #chunk > 0 then
            Push(head .. table.concat(chunk, "+"), dist, target)
            chunk, len = {}, #head
        end
        table.insert(chunk, part)
        len = len + #part + 1
    end
    if #chunk > 0 then Push(head .. table.concat(chunk, "+"), dist, target) end
end

function Sync.PushPrices(ids)
    if CanSend() and ids and #ids > 0 then PushPricesTo(ids, "WORLD") end
end

-- 1.2: statistics of my openings of one kind of chest
local function PushChestTo(id, dist, target)
    if not ns.Chests then return end
    local msg = ns.Chests.Encode(id)
    if msg and #msg + 2 <= MAX_LEN then Push("C|" .. msg, dist, target) end
end

function Sync.PushChest(id)
    if CanSend() then PushChestTo(id, "WORLD") end
end

-- 1.3: an orange circle and its loot (defined before PushEverything, which uses it)
local function PushWater(w, dist, target)
    Push("W|" .. ns.Water.Encode(w), dist, target)
    PushLoot(w, dist, target)
end

local function PushEverything(dist, target)
    if ns.Market then PushPricesTo(ns.Market.FreshIds(), dist, target) end
    if ns.Chests then
        for _, id in ipairs(ns.Chests.MyChestIds()) do PushChestTo(id, dist, target) end
    end
    if ns.Water then
        for _, w in ipairs(ns.Water.Mine()) do PushWater(w, dist, target) end
    end
    local spots = Sync.Shareable()
    PushSpots(spots, dist, target)
    for _, spot in ipairs(spots) do
        if spot.mine ~= "deleted" then PushLoot(spot, dist, target) end
    end
end

function Sync.Hello()
    if not CanSend() then return end
    Push(("H|%d|%d|%d"):format(VERSION, S().anonymous and 1 or 0, #Sync.Shareable()))
end

-- "Synchronise now": hello + everything I have to every channel
function Sync.Now()
    if not CanSend() then ns.Print(L.SYNC_OFF) return end
    Sync.JoinChannel()
    Sync.Hello()
    PushEverything("WORLD")
    ns.Print(L.SYNC_NOW:format(#queue))
end

---------------------------------------------------------------------------
-- Receiving
---------------------------------------------------------------------------
local function Ensure()
    ns.db.sources.sync = ns.db.sources.sync or { id = "sync", name = L.SYNC_SOURCE, author = "—", date = time(), enabled = true }
end

local function CountSync()
    local n = 0
    for _, s in pairs(ns.db.spots) do if s.src == "sync" then n = n + 1 end end
    ns.db.sources.sync.count = n
end

local function OnMessage(msg, sender)
    if not (ns.IsEnabled() and S().enabled) then return end
    sender = (Ambiguate and Ambiguate(sender, "none")) or sender
    if sender == ns.PlayerName() then return end
    local kind, rest = msg:match("^(%a)|(.*)$")
    if not kind then return end
    Sync.stats.received = Sync.stats.received + 1

    if kind == "H" then
        local ver, anon, count = rest:match("^(%d+)|(%d)|(%d+)")
        local key = sender
        if anon == "1" then
            local h = 0
            for i = 1, #sender do h = (h * 31 + sender:byte(i)) % 1000000 end
            key = ("#%06d"):format(h)
        end
        local peer = Sync.peers[sender]
        local isNew = not peer or (time() - peer.last > 30 * 60)
        Sync.peers[sender] = { key = key, anon = anon == "1", last = time(), spots = tonumber(count) or 0,
            version = tonumber(ver), name = sender }
        if tonumber(ver) and tonumber(ver) > VERSION then Sync.newer = true end
        -- a newcomer gets everything I can share, by whisper
        if isNew and CanSend() and #Sync.Shareable() > 0 then
            Push(("H|%d|%d|%d"):format(VERSION, S().anonymous and 1 or 0, #Sync.Shareable()), "WHISPER", sender)
            PushEverything("WHISPER", sender)
        end
        return
    end

    local peer = Sync.peers[sender] or { key = sender, last = time(), name = sender, spots = 0 }
    Sync.peers[sender] = peer
    peer.last = time()
    if S().ignore[peer.key] or S().ignore[sender] then return end
    Ensure()

    if kind == "S" then
        for rec in rest:gmatch("[^;]+") do
            local r = Share.DecodeSpot(rec)
            if r then Share.Receive(r, peer.key, "sync") end
        end
        CountSync()
        ns.Refresh()
    elseif kind == "L" then
        local sid, entries = rest:match("^([^|]+)|(.*)$")
        if sid then
            ns.db.aliases = ns.db.aliases or {}
            local localId = ns.db.aliases[peer.key .. ":" .. sid] or (ns.db.spots[sid] and sid)
            if localId then
                -- several messages for one spot: they add up until the next full send
                ns.db.shared = ns.db.shared or {}
                ns.db.shared[peer.key] = ns.db.shared[peer.key] or {}
                local cur = ns.db.shared[peer.key][localId]
                local list = Share.DecodeLoot(entries)
                if cur and peer.lootBatch == localId and time() - (peer.lootAt or 0) < 10 then
                    for _, e in ipairs(list) do table.insert(cur, e) end
                else
                    Share.ReceiveLoot(localId, peer.key, list)
                end
                peer.lootBatch, peer.lootAt = localId, time()
            end
        end
    elseif kind == "W" then -- 1.3: an orange circle (open water); its loot follows in "L" lines
        local rec = ns.Water and ns.Water.Decode(rest)
        if rec then ns.Water.Receive(rec, peer.key); ns.Refresh() end
    elseif kind == "C" then -- 1.2: chest statistics
        if ns.Chests then ns.Chests.Receive(rest, peer.key) end
    elseif kind == "P" then -- 1.1: auction house prices
        if ns.Market and ns.db.settings.market.share then ns.Market.ReceivePrices(rest, sender) end
    elseif kind == "K" then -- 1.0: average skill per item (after the "L" lines of the spot)
        local sid, text = rest:match("^([^|]+)|(.*)$")
        if sid then
            ns.db.aliases = ns.db.aliases or {}
            local localId = ns.db.aliases[peer.key .. ":" .. sid] or (ns.db.spots[sid] and sid)
            if localId then Share.ReceiveSkills(localId, peer.key, Share.DecodeSkills(text)) end
        end
    end
end

---------------------------------------------------------------------------
-- Changes of my spots are sent (every 30 s)
---------------------------------------------------------------------------
function Sync.MarkDirty(spot)
    if spot and spot.id then dirty[spot.id] = true end
end

-- 1.3: orange circles (open water) changed by a catch
local dirtyWater = {}
function Sync.MarkWaterDirty(w)
    if w and w.id then dirtyWater[w.id] = true end
end

local function Flush()
    if next(dirtyWater) and CanSend() and ns.Water then
        for id in pairs(dirtyWater) do
            local w = ns.Water.Get(id)
            if w and (w.n or 0) > 0 then PushWater(w, "WORLD") end
        end
        dirtyWater = {}
    end
    if not next(dirty) or not CanSend() then return end
    local spots = {}
    for id in pairs(dirty) do
        local s = ns.db.spots[id]
        if s and s.mine then table.insert(spots, s) end
    end
    dirty = {}
    PushSpots(spots, "WORLD")
    for _, s in ipairs(spots) do if s.mine ~= "deleted" then PushLoot(s, "WORLD") end end
end

-- my opinion changes when a spot is validated / fished / deleted / restored / moved
for _, name in ipairs({ "Validate", "Unvalidate", "Delete", "Restore", "MoveTo", "SetSeenType" }) do
    local orig = Data[name]
    Data[name] = function(spot, ...)
        local r1, r2 = orig(spot, ...)
        Sync.MarkDirty(spot)
        return r1, r2
    end
end

---------------------------------------------------------------------------
-- The hidden public channel
---------------------------------------------------------------------------
function Sync.JoinChannel()
    if not (S().enabled and S().public and JoinTemporaryChannel) then return end
    if ChannelId() then return end
    pcall(JoinTemporaryChannel, CHANNEL)
    -- hidden: removed from every chat window
    if C_Timer then
        C_Timer.After(2, function()
            for i = 1, (NUM_CHAT_WINDOWS or 10) do
                local cf = _G["ChatFrame" .. i]
                if cf and ChatFrame_RemoveChannel then pcall(ChatFrame_RemoveChannel, cf, CHANNEL) end
            end
        end)
    end
end

function Sync.LeaveChannel()
    if LeaveChannelByName and ChannelId() then pcall(LeaveChannelByName, CHANNEL) end
end

function Sync.Status()
    local n, now = 0, time()
    for _, p in pairs(Sync.peers) do if now - p.last < 30 * 60 then n = n + 1 end end
    return {
        peers = n, sent = Sync.stats.sent, received = Sync.stats.received, queue = #queue,
        channel = ChannelId() ~= nil, newer = Sync.newer,
    }
end

---------------------------------------------------------------------------
-- Timers and events
---------------------------------------------------------------------------
local driver = CreateFrame("Frame")
local tSend, tFlush, tHello = 0, 0, 0
driver:SetScript("OnUpdate", function(_, dt)
    tSend, tFlush, tHello = tSend + dt, tFlush + dt, tHello + dt
    if tSend >= SEND_EVERY then
        tSend = 0
        local item = table.remove(queue, 1)
        if item and CanSend() then SendNow(item) end
    end
    if tFlush >= FLUSH_EVERY then tFlush = 0; Flush() end
    if tHello >= HELLO_EVERY then tHello = 0; Sync.Hello() end
end)

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("CHAT_MSG_ADDON")
ev:RegisterEvent("GUILD_ROSTER_UPDATE")
ev:SetScript("OnEvent", function(_, event, a1, a2, a3, a4)
    if event == "PLAYER_LOGIN" then
        if C_ChatInfo and C_ChatInfo.RegisterAddonMessagePrefix then pcall(C_ChatInfo.RegisterAddonMessagePrefix, PREFIX) end
        Ensure()
        Share.ReadGuild()
        if C_Timer then
            C_Timer.After(10, function() Sync.JoinChannel() end)
            C_Timer.After(15, function() Sync.Hello() end)
        end
    elseif event == "CHAT_MSG_ADDON" and a1 == PREFIX then
        local ok, err = pcall(OnMessage, a2, a4)
        if not ok then ns.Debug("sync: %s", tostring(err)) end
    elseif event == "GUILD_ROSTER_UPDATE" then
        Share.ReadGuild()
    end
end)

Sync._OnMessage = OnMessage -- for the tests
Sync._queue = queue
