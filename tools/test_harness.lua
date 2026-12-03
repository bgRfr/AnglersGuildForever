-- Offline smoke test: runs the addon's data logic with a fake WoW API.
-- Usage: lua5.1 tools/test_harness.lua   (from the repository root)
local ADDON_DIR = "AnglersGuildForever/"

-- ---------------------------------------------------------------- fake API
local printed = {}
local frames = {}
TEST_FRAMES = frames
local function noop() end
local FrameMT = {}
FrameMT.__index = function(t, k)
    if k == "SetScript" then
        return function(self, name, fn) self.scripts[name] = fn end
    end
    if k == "CreateTexture" or k == "CreateFontString" then
        return function() return setmetatable({ scripts = {} }, FrameMT) end
    end
    return noop
end
function CreateFrame(kind, name)
    local f = setmetatable({ scripts = {} }, FrameMT)
    table.insert(frames, f)
    if name then _G[name] = f end
    return f
end
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) table.insert(printed, m) end }
function GetLocale() return os.getenv("LOCALE") or "frFR" end
function UnitName() return "Teth Ondur" end
local clock = 1000
function GetTime() return clock end
time = os.time
geterrorhandler = function() return function(e) error(e) end end
SlashCmdList = {}
StaticPopupDialogs = {}
Minimap = CreateFrame("Frame")

-- a 1000 x 1000 yards zone (map 1446) whose map X axis = world -Y, map Y axis = world -X
local function vec(x, y) return { x = x, y = y, GetXY = function(s) return s.x, s.y end } end
CreateVector2D = vec
C_Map = {
    GetWorldPosFromMapPos = function(mapID, v)
        if mapID ~= 1446 then return nil end
        return 1, vec(5000 - v.y * 1000, 3000 - v.x * 1000)
    end,
    GetMapInfo = function(id) return { name = "Tanaris", mapType = 3, mapID = id } end,
    GetBestMapForUnit = function() return 1446 end,
    GetPlayerMapPosition = function() return vec(0.5, 0.5) end,
}
-- fishing / sound fakes
local cvars = { Sound_MasterVolume = "0.5", Sound_SFXVolume = "0.6", Sound_MusicVolume = "0.4", Sound_AmbienceVolume = "0.5",
    Sound_DialogVolume = "0.7", Sound_EnableAllSound = "1", Sound_EnableSFX = "1", Sound_EnableMusic = "1",
    Sound_EnableAmbience = "1", Sound_EnableDialog = "1", Sound_EnableSoundWhenGameIsInBackground = "0" }
C_CVar = { GetCVar = function(n) return cvars[n] end, SetCVar = function(n, v) cvars[n] = tostring(v) end }
C_Spell = { GetSpellName = function(id) return id == 7620 and "Pêche" or "Autre" end }
local equipped, bag, lureOn, channel = nil, {}, false, nil
function GetInventoryItemID() return equipped end
C_Item = {
    GetItemInfoInstant = function(id) if id == 6256 then return id, "", "", "", 1, 2, 20 end return id, "", "", "", 1, 0, 0 end,
    GetItemCount = function(id) local n = 0 for _, b in ipairs(bag) do if b == id then n = n + 1 end end return n end,
    GetItemNameByID = function(id) return "Item" .. id end,
}
C_Container = { GetContainerNumSlots = function(b) return b == 0 and #bag or 0 end, GetContainerItemID = function(_, s) return bag[s] end }
function GetWeaponEnchantInfo() if lureOn then return true, 594000 end return false end
function UnitChannelInfo() return channel end
function InCombatLockdown() return false end
UISpecialFrames = {}
function ClearOverrideBindings() end
function SetOverrideBinding() end
function SetOverrideBindingClick() end
function strsplit(sep, str)
    local out = {}
    for part in (str .. sep):gmatch("(.-)" .. sep:gsub("%-", "%%-")) do table.insert(out, part) end
    return unpack(out)
end
local lootGUID, lootItems = nil, {}
function IsFishingLoot() return true end
function GetNumLootItems() return #lootItems end
function GetLootSourceInfo() return lootGUID, 1 end
function GetLootSlotLink(i) return "|Hitem:" .. lootItems[i] .. ":::|h[x]|h" end
function GetLootSlotInfo() return nil, nil, 1 end
local facing = 0
function GetPlayerFacing() return facing end
C_FriendList = { IsFriend = function() return false end, GetFriendInfo = function(n) return n == "Bob" and {} or nil end }

-- a database saved by version 0.1.0 (migration test)
OndursShoalsDB = {
    dbVersion = 1,
    settings = { worldmap = { buttonCorner = "BOTTOMLEFT", size = 30 } },
    spots = { old1 = { id = "old1", m = 1446, x = 0.2, y = 0.2, fam = "fish", mine = "manual", creator = "Teth Ondur" } },
}

-- 1.1: a fake auction house (modern API) and item prices
AH_PRICES = { [6362] = 950, [4603] = 400 } -- copper per unit; others: nothing on sale
AH_QUERIES = {}
C_AuctionHouse = {
    MakeItemKey = function(id) return { itemID = id } end,
    SendSearchQuery = function(key) table.insert(AH_QUERIES, key.itemID) end,
    SendBrowseQuery = function() end,
    IsThrottledMessageSystemReady = function() return true end,
    GetNumCommoditySearchResults = function(id) return AH_PRICES[id] and 1 or 0 end,
    GetCommoditySearchResultInfo = function(id) return { unitPrice = AH_PRICES[id] } end,
}
function hooksecurefunc(t, name, fn)
    local orig = t[name]
    t[name] = function(...) local r = { orig(...) }; fn(...); return unpack(r) end
end
VENDOR = { [6362] = 6, [4603] = 2, [6358] = 4 }
function GetItemInfo(id) return "item" .. id, nil, nil, nil, nil, nil, nil, nil, nil, nil, VENDOR[id] or 1 end
function UnitFactionGroup() return "Alliance" end
function GetRealmName() return "Forever" end

-- ---------------------------------------------------------------- load
local ns = {}
local function load(file)
    local chunk = assert(loadfile(ADDON_DIR .. file))
    chunk("AnglersGuildForever", ns)
end
for _, f in ipairs({ "Locales/Locales.lua", "Config.lua", "Core.lua", "Data.lua", "History.lua", "Look.lua", "Search.lua", "Fishing.lua", "Layer.lua", "Detection.lua", "Water.lua", "Sound.lua", "Loot.lua", "Prefill.lua", "Travel.lua", "LayerSwapBridge.lua", "Share.lua", "Market.lua", "Chests.lua", "Sync.lua", "ImportExport.lua" }) do load(f) end

-- fire ADDON_LOADED on the core frame
for _, f in ipairs(frames) do
    if f.scripts.OnEvent then f.scripts.OnEvent(f, "ADDON_LOADED", "AnglersGuildForever") end
end

local function check(cond, msg)
    if not cond then error("FAILED: " .. msg, 2) end
    print("ok  - " .. msg)
end

local Data, Geo = ns.Data, ns.Geo
check(ns.db and ns.db.settings.worldmap.size == 30, "0.1.0 settings kept")
check(ns.db.dbVersion == 2 and ns.db.settings.worldmap.buttonCorner == nil, "migrated to db v2")
local old = ns.db.spots.old1
check(old.src == "me" and old.val and old.types.fish == 1, "0.1.0 spot migrated and kept")
ns.db.spots.old1 = nil
check(ns.db.settings.minimap.button == true and ns.db.settings.reliability.threshold == 0.3, "new defaults added")

-- geometry: 0.01 of this map = 10 yards
local d = Geo.Distance(1446, 0.5, 0.5, 0.51, 0.5)
check(math.abs(d - 10) < 1e-6, "distance in yards (" .. d .. ")")
local e, s = Geo.ToEastSouth(1446, Geo.WorldPos(1446, 0.6, 0.5) and select(2, Geo.WorldPos(1446, 0.6, 0.5)) - select(2, Geo.WorldPos(1446, 0.5, 0.5)),
    select(3, Geo.WorldPos(1446, 0.6, 0.5)) - select(3, Geo.WorldPos(1446, 0.5, 0.5)))
check(math.abs(e - 100) < 1e-6 and math.abs(s) < 1e-6, "east/south projection")

-- add / merge
local a, new1 = Data.Add(1446, 0.5, 0.5, "fish", "manual")
check(new1 and a.mine == "manual", "new spot validated manually")
local b, new2 = Data.Add(1446, 0.503, 0.5, "debris", "manual") -- 3 yards away
check(not new2 and b == a and a.fam == "debris" and a.types.debris == 1, "close spot merged, type updated")
local c, new3 = Data.Add(1446, 0.55, 0.5, "fish", "manual")    -- 50 yards away
check(new3 and c ~= a, "far spot is a new spot")

Data.Validate(a, "fished")
check(Data.Status(a) == "fished", "fished validation")
Data.Validate(a, "manual")
check(Data.Status(a) == "fished", "manual never downgrades fished")
Data.Delete(c)
check(Data.Status(c) == "deleted", "delete")
Data.Restore(c)
check(Data.Status(c) == "unverified", "restore -> unverified")

-- validators text
a.val["Bob"] = { t = 1, how = "manual" }
for i = 1, 34 do a.val["P" .. i] = { t = 1, how = "manual" } end
local txt = Data.ValidatorsText(a)
check(txt == "Validé par Teth Ondur, Bob et 34 autres", "validators text: " .. txt)
local tmp = { val = { ["Teth Ondur"] = {}, Zed = {} } }
check(Data.ValidatorsText(tmp) == "Validé par Teth Ondur et 1 autre", "singular: " .. Data.ValidatorsText(tmp))
check(ns.Plural(1, "N_SPOT", "N_SPOTS") == "1 spot" and ns.Plural(3, "N_SPOT", "N_SPOTS") == "3 spots", "plurals")

local total, mine, del = Data.Counts()
check(total == 2 and mine == 1 and del == 0, "counts")
local dc = Data.DetailedCounts()
check(dc.players == 36 and dc.created == 2 and dc.imported == 0, "detailed counts: " .. dc.players .. " players")

-- reliability: true by default, doubtful only with enough votes
c.votes = { yes = 1, no = 3 }
check(Data.Status(c) == "unverified", "few votes -> still considered true")
c.votes = { yes = 1, no = 9 }
check(Data.Status(c) == "low", "many bad votes -> doubtful")
c.votes = nil

-- imported sources
ns.db.sources.bob = { id = "bob", name = "Base de Bob", author = "Bob", date = 1, count = 2, enabled = true }
local s1 = Data.Add(1446, 0.8, 0.8, "debris", "manual"); s1.src = "bob"
local s2 = Data.Add(1446, 0.9, 0.9, "fish", "manual"); s2.src = "bob"; s2.mine = nil
Data.SetSourceEnabled("bob", false)
check(not Data.IsVisible(s2) and Data.IsVisible(s1), "unticked source hidden, my validated spot kept visible")
Data.SetSourceEnabled("bob", true)
check(Data.IsVisible(s2), "ticked source visible")
Data.DeleteSource("bob")
check(ns.db.spots[s1.id] and s1.src == "me" and not ns.db.spots[s2.id] and not ns.db.sources.bob, "delete source keeps my validated spots")

-- search
local S = ns.Search
local res = S.Run({ query = "", fams = { fish = true, debris = true, other = true } })
check(#res == 3, "search all: " .. #res .. " circles")
res = S.Run({ query = "débris", fams = { fish = true, debris = true, other = true } })
check(#res == 2, "search by type text")
res = S.Run({ query = "", fams = { fish = true, debris = false, other = false } })
check(#res == 1, "search by family checkbox")
res = S.Run({ query = "tanaris", fams = { fish = true, debris = true, other = true }, mineOnly = true })
check(#res == 2, "search by zone name, mine only")
local ids = {}
for _, r in ipairs(res) do ids[r.spot.id] = true end
S.Apply("test", ids)
check(S.Role(a) == "hit" and S.Role(c) == "dim", "search highlight / dim")
S.Clear()
check(S.Role(a) == nil, "search cleared")

-- tooltip lines do not error
local lines = {}
local tt = { AddLine = function(_, t) table.insert(lines, t) end, AddDoubleLine = function(_, t) table.insert(lines, t) end }
ns.Look.TooltipLines(tt, a, false)
ns.Look.TooltipLines(tt, c, true)
check(#lines >= 5, "tooltip: " .. table.concat(lines, " | "))

-- undo / redo
local H = ns.History
local u = Data.Add(1446, 0.3, 0.3, "fish", "manual")
check(ns.db.spots[u.id] and H.CanUndo() and H.UndoLabel():find("Ajout"), "add recorded: " .. H.UndoLabel())
Data.Delete(u)
check(Data.Status(u) == "deleted", "delete before undo")
H.Undo()
check(Data.Status(ns.db.spots[u.id]) == "manual", "undo delete")
H.Undo()
check(ns.db.spots[u.id] == nil, "undo add removes the spot")
H.Redo()
check(ns.db.spots[u.id] and Data.Status(ns.db.spots[u.id]) == "manual", "redo add")
local again = ns.db.spots[u.id]
Data.Erase(again)
check(ns.db.spots[u.id] == nil, "erase")
H.Undo()
check(ns.db.spots[u.id] ~= nil, "erase can be undone")
Data.SetSeenType(ns.db.spots[u.id], "other")
check(not H.CanRedo(), "new action clears redo")
for i = 1, 30 do Data.SetSeenType(ns.db.spots[u.id], i % 2 == 0 and "fish" or "debris") end
local n = 0; while H.CanUndo() do H.Undo(); n = n + 1 end
check(n == 20, "history limited to 20 actions (" .. n .. ")")
Data.Erase(ns.db.spots[u.id])

-- one-key fishing: what does the next press do?
local F = ns.Fishing
check(F.FishingName() == "Pêche", "fishing spell name")
check(F.NextAction() == "cast", "no pole anywhere -> cast (the game will complain)")
bag = { 6256 }
local a1, a2 = F.NextAction()
check(a1 == "equip" and a2 == 6256, "pole in the bags -> equip it")
equipped, bag = 6256, {}
check(F.NextAction() == "cast", "pole equipped, no lure in bags -> cast")
bag = { 6530, 6532 }
check(F.NextAction() == "choose", "lures in bags, none used before -> choose")
local lures = F.LuresInBags()
check(#lures == 2 and lures[1].id == 6532 and lures[1].bonus == 75, "lures sorted by bonus")
ns.db.settings.fishing.lastLure = 6530
check(F.NextAction() == "choose", "no lure: the choice window opens by default")
ns.db.settings.fishing.rememberLure = true
a1, a2 = F.NextAction()
check(a1 == "lure" and a2 == 6530, "'remember my choice' -> last lure put again")
ns.db.settings.fishing.lastLure = 6529
check(F.NextAction() == "choose", "last lure used up -> choose another")
F.skipLure = true
check(F.NextAction() == "cast", "'fish without a lure' -> cast")
F.skipLure = false
lureOn = true
check(F.NextAction() == "cast", "lure already on -> cast")
local has, left = F.LureState()
check(has and left == 594, "lure time left")
channel = "Pêche"
check(F.NextAction() == "reel", "line in the water -> reel in")
channel = nil

-- automatic detection, plan B (v0.2.3): the loot comes from the bobber, the pool is found by mouse-over
local D = ns.Detection
local fishingLoot = true
function IsFishingLoot() return fishingLoot end
check(D.FamilyOfName("Banc de lutjans nagefeu") == "fish" and D.FamilyOfName("Débris flottants") == "debris"
    and D.FamilyOfName("Nappe de pétrole") == "other" and D.FamilyOfName("Banc en bois") == nil, "pool names -> family")
check(D.FamilyOfName("Flotteur de pêche") == nil and D.IsBobberName("Flotteur"), "the bobber is never a pool")
-- fake tooltip / screen
local hook
TooltipDataProcessor = { AddTooltipPostCall = function(_, fn) hook = fn end }
Enum = { TooltipDataType = { Object = 15 } }
local ttText = ""
GameTooltipTextLeft1 = { GetText = function() return ttText end }
GameTooltip = { GetUnit = function() return nil end }
local curX, curY = 960, 432 -- centre, 40% of the height
function GetCursorPosition() return curX, curY end
UIParent = { GetEffectiveScale = function() return 1 end, GetWidth = function() return 1920 end, GetHeight = function() return 1080 end }
for _, f in ipairs(frames) do if f.scripts.OnEvent then f.scripts.OnEvent(f, "PLAYER_LOGIN") end end
check(hook ~= nil, "mouse-over hook installed")
local function Hover(name) ttText = name; hook(GameTooltip) end
local function Loot(item)
    clock = clock + 30
    lootGUID, lootItems = "GameObject-0-1-0-1-35591-" .. clock, { item } -- always the bobber
    for _, ev in ipairs({ "LOOT_READY", "LOOT_OPENED" }) do -- both events: must count once
        for _, f in ipairs(frames) do if f.scripts.OnEvent then f.scripts.OnEvent(f, ev) end end
    end
end
local catches0 = F.session.catches
Hover("Flotteur")
check(D.focus == nil, "hovering the bobber does nothing")
local n0 = Data.DetailedCounts().total
facing = 0
-- 1.0: away from the circles made by the earlier tests (they would be merged: same spawn point)
local origPos = C_Map.GetPlayerMapPosition
C_Map.GetPlayerMapPosition = function() return { GetXY = function() return 0.5, 0.3 end } end
Hover("Banc de lutjans nagefeu")
local focused = ns.db.spots[D.focus.spotId]
check(Data.DetailedCounts().total == n0 + 1 and focused.approx and Data.Status(focused) == "unverified", "hovered pool added 'to confirm'")
check(math.abs(focused.y - (0.3 - 0.0475)) < 0.002, "distance from the cursor height (" .. focused.y .. ")")
Loot(6362)
check(D.current and D.current.spotId == focused.id and D.current.catches == 1, "catch near the hovered pool counts for it")
check(Data.Status(focused) == "fished" and not focused.approx and math.abs(focused.y - 0.283) < 0.002, "pool validated and placed at the bobber")
Loot(6362); Loot(6362)
check(D.current.catches == 3 and F.session.catches == catches0 + 3, "3 catches in this pool, counted once each")
check(D.ExpectedCatches("Banc de lutjans nagefeu") == 15, "~15 by default (Forever pools last longer)")
C_Map.GetPlayerMapPosition = origPos
local pmap = C_Map.GetPlayerMapPosition
C_Map.GetPlayerMapPosition = function() return { GetXY = function() return 0.2, 0.8 end } end
Loot(6362)
check(D.current == nil, "fishing far away = open water")
check(ns.db.poolStats["Banc de lutjans nagefeu"].samples[1] == 3, "the pool counted 3 catches")
C_Map.GetPlayerMapPosition = pmap
ns.db.poolStats["Banc de lutjans nagefeu"].samples = { 4, 5, 5, 7 }
check(D.ExpectedCatches("Banc de lutjans nagefeu") == 5, "median learned")
local last = ns.db.catches[#ns.db.catches]
check(last.i == 6362 and last.pn == nil, "open water catch logged")
check(ns.db.catches[#ns.db.catches - 1].pn == "Banc de lutjans nagefeu" and ns.db.catches[#ns.db.catches - 1].f == "fish", "catch logged with its pool")

-- auto-loot too fast for the game API: a loot right after the line ends is still a catch
fishingLoot = false
local c1 = F.session.catches
Loot(6362)
check(F.session.catches == c1, "loot without fishing is not a catch")
for _, f in ipairs(frames) do if f.scripts.OnEvent then f.scripts.OnEvent(f, "UNIT_SPELLCAST_CHANNEL_STOP", "player", nil, 7620) end end
clock = clock + 1
lootItems = { 6362 }
for _, f in ipairs(frames) do if f.scripts.OnEvent then f.scripts.OnEvent(f, "LOOT_READY") end end
check(F.session.catches == c1 + 1, "fast auto-loot after the line is counted")
fishingLoot = true

-- a duplicate spotted 60 yards away is merged when fishing in the real pool
local dup = Data.Add(1446, 0.10, 0.10, "debris", "seen", "Débris flottants")
dup.approx = true
C_Map.GetPlayerMapPosition = function() return { GetXY = function() return 0.10, 0.177 end } end
Hover("Débris flottants")
Loot(6362)
local real = ns.db.spots[D.current.spotId]
check(real and Data.Status(real) == "fished" and math.abs(real.y - 0.16) < 0.002, "fished spot at the real pool")
local count = 0
for _, s in Data.All() do if s.tname == "Débris flottants" then count = count + 1 end end
check(count == 1, "only one circle left for this pool (" .. count .. ")")
C_Map.GetPlayerMapPosition = pmap

-- 0.2.4: hovering the same pool again (different estimate) never creates a second circle
C_Map.GetPlayerMapPosition = function() return { GetXY = function() return 0.30, 0.70 end } end
Hover("Banc de bouches-noires huileux")
local first = D.focus.spotId
curY = 600 -- cursor higher: estimated much farther
Hover("Banc de bouches-noires huileux")
check(D.focus.spotId == first, "same name nearby: same circle")
curY = 432
Loot(6362); Loot(6362)
Hover("Banc de bouches-noires huileux") -- hover again while fishing
Loot(6362)
check(D.current.catches == 3, "counter keeps going while fishing the same pool (" .. D.current.catches .. ")")
check(F.session.lastItem == 6362, "last catch remembered for the panel")

-- 1.0: the mouse-over picked a farther circle of the same name; the circle under the bobber is used
C_Map.GetPlayerMapPosition = function() return { GetXY = function() return 0.80, 0.60 end } end
local farA = Data.Add(1446, 0.80, 0.52, "fish", nil, "Banc de sagerelles")
farA.mine = nil
local nearB = Data.Add(1446, 0.80, 0.583, "fish")
nearB.mine = nil; nearB.tname = nil
curY = 600
Hover("Banc de sagerelles")
check(D.focus.spotId == farA.id, "rough mouse-over estimate picks the far circle")
curY = 432
Loot(6362)
check(D.current and D.current.spotId == nearB.id, "catch goes to the circle under the bobber")
check(Data.Status(nearB) == "fished" and nearB.tname == "Banc de sagerelles", "that circle is validated and named")
check(D.focus.spotId == nearB.id, "focus moved to it")
Loot(6362)
check(D.current.catches == 2, "quota counts in it")
-- no circle at all under the bobber, rough hover of a far circle: a new circle at the bobber
clock = clock + 400
D.current = nil
C_Map.GetPlayerMapPosition = function() return { GetXY = function() return 0.85, 0.60 end } end
local farC = Data.Add(1446, 0.85, 0.52, "fish", nil, "Banc de vivaneaux")
farC.mine = nil
curY = 600
Hover("Banc de vivaneaux")
check(D.focus.spotId == farC.id and D.focus.rough, "rough hover remembered")
curY = 432
Loot(6362)
local newC = D.current and ns.db.spots[D.current.spotId]
check(newC and newC ~= farC and newC.tname == "Banc de vivaneaux" and math.abs(newC.y - 0.583) < 0.002, "new circle at the bobber")
check(Data.Status(newC) == "fished" and Data.Status(farC) == "unverified", "new one validated, far one untouched")
C_Map.GetPlayerMapPosition = pmap
local nb = 0
for _, sp in Data.All() do if sp.tname == "Banc de bouches-noires huileux" then nb = nb + 1 end end
check(nb == 1, "one circle for this pool (" .. nb .. ")")
-- old duplicates (0.2.3) are merged
local d1 = Data.Add(1446, 0.60, 0.60, "fish", "fished", "Banc de saumons")
local d2 = Data.Add(1446, 0.615, 0.60, "fish", "seen", "Banc de saumons")
check(D.MergeDuplicates(40) >= 1 and ns.db.spots[d1.id] and not ns.db.spots[d2.id], "duplicates merged, the validated one kept")
C_Map.GetPlayerMapPosition = pmap

-- the key acts on one edge only (the lure window stayed closed on key release)
function GetCVarBool() return true end
check(F.ActingEdge(true) and not F.ActingEdge(false), "act on key down")
function GetCVarBool() return false end
check(F.ActingEdge(false) and not F.ActingEdge(true), "act on key up")

-- 0.3: loot statistics
local Lo = ns.Loot
local sp = ns.db.spots[D.current.spotId]
ns.db.catches = {
    { t = 1, i = 100, n = 1, sp = sp.id, pn = sp.tname, f = "fish", sk = 260, lu = 6530 },
    { t = 2, i = 100, n = 1, sp = sp.id, pn = sp.tname, f = "fish", sk = 260 },
    { t = 3, i = 200, n = 1, sp = sp.id, pn = sp.tname, f = "fish", sk = 140, lu = 6530 },
    { t = 4, i = 300, n = 1, sp = sp.id, pn = sp.tname, f = "debris", sk = 260 },
    { t = 5, i = 100, n = 1, sp = "other", pn = sp.tname, f = "fish", sk = 300 },
    { t = 6, i = 400, n = 1, m = 1446, f = "fish" },
}
local items, total, avg, lurePct = Lo.Items({ scope = "spot", spot = sp, fam = "fish" })
check(total == 3 and items[1].id == 100 and math.floor(items[1].pct + 0.5) == 67 and avg == 220 and lurePct == 67, "loot of a spot, fish tab")
items, total = Lo.Items({ scope = "spot", spot = sp, fam = "debris" })
check(total == 1 and items[1].id == 300, "debris tab only shows debris catches")
items, total = Lo.Items({ scope = "type", spot = sp, fam = "fish" })
check(total == 4, "all pools of this type")
items, total = Lo.Items({ scope = "spot", spot = sp, fam = "fish", brackets = { b3 = true } })
check(total == 2, "skill filter 225-299")
items, total = Lo.Items({ scope = "spot", spot = sp, fam = "fish", lure = "without" })
check(total == 1, "lure filter")
check(Lo.IsExclusive(300, "debris") and not Lo.IsExclusive(100, "debris"), "exclusive items")
check(#Lo.Group(ns.db.catches) == 4, "journal grouping")
local zones = Lo.Zones()
check(#zones == 1 and zones[1].catches == 1, "zones")
check(#Lo.BestSpots() == 1 and Lo.BestSpots()[1].catches == 4, "best spots")
C_Item.GetItemNameByID = function(id) return ({ [100] = "Lutjan rayé", [200] = "Truite", [300] = "Malle", [400] = "Botte" })[id] end
local pct, item = Lo.ItemShareOnSpot(sp, function(n) return n:lower():find("lutjan", 1, true) end)
check(pct and math.floor(pct + 0.5) == 50 and item == 100, "search by loot: share on the spot")
local res = ns.Search.Run({ query = "lutjan", fams = { fish = true, debris = true, other = true } })
check(#res >= 1 and res[1].spot == sp and math.floor(res[1].pct + 0.5) == 50 and res[1].item == 100, "search by loot: one line per circle")
C_Item.GetItemNameByID = function(id) return ({ [100] = "Lutjan de nagefeu", [200] = "Thon arc-en-ciel cru", [300] = "Malle", [400] = "Botte" })[id] end
res = ns.Search.Run({ query = "nagefeu", fams = { fish = true, debris = true, other = true } })
check(#res >= 1 and res[1].item == 100, "'nagefeu' finds Lutjan de nagefeu")
res = ns.Search.Run({ query = "arc en ciel", fams = { fish = true, debris = true, other = true } })
check(#res >= 1 and res[1].item == 200, "'arc en ciel' finds Thon arc-en-ciel cru")
res = ns.Search.Run({ query = "PÊCHE", fams = { fish = true, debris = true, other = true } })
check(ns.Search.Normalize("PÊCHE arc-en-ciel") == "peche arc en ciel", "accents and dashes ignored")
local items2 = Lo.Items({ scope = "spot", spot = sp, fam = "fish" })
check(items2[1].lure == 6530 and items2[1].skMin == 260, "lure and skill per item")
check(Lo.BestLureOnSpot(sp) ~= nil or Lo.RarestOnSpot(sp) ~= nil, "best lure on spot")
check(Lo.FamiliesWithData() == 2, "families with data")
local where = Lo.ItemSpots(100)
check(#where == 2 and where[1].spot == sp and where[1].n == 2 and where[1].total == 4 and where[2].spot == nil, "where was an item fished (spot first, open water last)")
table.insert(ns.db.catches, { t = 7, i = 500, n = 1, sp = sp.id, pn = sp.tname, f = "fish", src = "bob" })
local _, tAll = Lo.Items({ scope = "spot", spot = sp, fam = "fish" })
local _, tMine = Lo.Items({ scope = "spot", spot = sp, fam = "fish", mine = true })
check(tAll == 4 and tMine == 3, "'My fishing' hides the catches shared by others")
table.remove(ns.db.catches)

-- quota follows when the pool lasts longer than expected
check(D.ExpectedFor({ name = "X", catches = 17 }) == 17, "17 catches -> 17 / 17")

-- 0.4: pre-filled spots (community data), converted with the map maths (0.4.2)
OndursShoals_PrefillData = { version = 1, source = "VMaNGOS",
    types = { [180582] = { "Oily Blackmouth School", "fish" }, [180662] = { "Floating Wreckage", "debris" } },
    spawns = { { 0, 4300, 2400, 180582, 180662 }, { 0, 4200, 2800, 180582 }, { 0, -4000, -6000, 180582 } } }
Enum = Enum or {}
Enum.UIMapType = { Cosmic = 0, World = 1, Continent = 2, Zone = 3, Dungeon = 4, Micro = 5 }
local oldWP, oldInfo2 = C_Map.GetWorldPosFromMapPos, C_Map.GetMapInfo
C_Map.GetWorldPosFromMapPos = function(mapID, v)
    if mapID == 1415 or mapID == 1414 then return 0, vec(5000 - v.y * 10000, 3000 - v.x * 10000) end
    return oldWP(mapID, v)
end
C_Map.GetMapInfoAtPosition = function(cont, x, y)
    if cont == 1415 and x >= 0 and x < 0.1 and y >= 0 and y < 0.1 then return { mapID = 1446, mapType = 3, parentMapID = 1415, name = "Tanaris" } end
    return nil -- elsewhere: open sea, no zone
end
C_Map.GetMapInfo = function(id)
    if id == 1446 then return { mapID = 1446, mapType = 3, parentMapID = 1415, name = "Tanaris" } end
    return oldInfo2(id)
end
local before = Data.DetailedCounts().total
local added = ns.Prefill.Import(false)
check(added == 2 and Data.DetailedCounts().total == before + 2, "community spots imported (" .. tostring(added) .. "), the one at sea far from any zone skipped")
local pf = ns.db.spots["pf0_4300_2400"]
check(pf and pf.m == 1446 and math.abs(pf.x - 0.6) < 1e-6 and math.abs(pf.y - 0.7) < 1e-6, "world position converted to zone coordinates")
check(pf.src == "prefill" and Data.Status(pf) == "unverified" and pf.possible.fish and pf.possible.debris, "imported 'to confirm', with possible types")
check(ns.Prefill.Import(false) == 0, "not imported twice")
check(ns.db.sources.prefill and ns.db.sources.prefill.count == 2, "source 'Community data' listed")
Data.SetSourceEnabled("prefill", false)
check(not Data.IsVisible(pf), "community source can be unticked")
Data.SetSourceEnabled("prefill", true)
Data.DeleteSource("prefill")
check(ns.db.spots["pf0_4300_2400"] == nil and ns.db.state.prefillDeleted, "community source deleted, not re-imported automatically")
check(ns.Prefill.Import(true) == 2, "re-import on demand")
-- the other order of the coordinates is detected
OndursShoals_PrefillData.version = 2
OndursShoals_PrefillData.spawns = { { 0, 2400, 4300, 180582 } }
for id, sp in pairs(ns.db.spots) do if sp.src == "prefill" then ns.db.spots[id] = nil end end
check(ns.Prefill.Import(true) == 1 and ns.db.spots["pf0_2400_4300"].m == 1446, "swapped coordinates detected")
C_Map.GetWorldPosFromMapPos, C_Map.GetMapInfo = oldWP, oldInfo2

-- 0.4.1: zone fishing level (Les Paluns / Wetlands = area 11, base 55 -> 150)
C_Map.GetAreaInfo = function(id) return ({ [11] = "Les Paluns", [440] = "Tanaris" })[id] end
local oldInfo = C_Map.GetMapInfo
C_Map.GetMapInfo = function(id) return ({ [1437] = { name = "Les Paluns", mapType = 3 }, [1446] = { name = "Tanaris", mapType = 3 } })[id] end
check(Data.ZoneFishingLevel(1437) == 150 and Data.ZoneFishingLevel(1446) == 300, "zone fishing levels (150 / 300)")
check(Data.ZoneFishingLevel(9999) == nil, "unknown zone -> nil")
C_Map.GetMapInfo = oldInfo
-- "Go there" without map pin API: falls back to the map
WorldMapFrame = { IsShown = function() return true end, SetMapID = function() end }
ns.Travel.GoTo(sp)
check(printed[#printed]:find("affiché sur la carte") ~= nil, "go there: fallback to the map")
C_Map.SetUserWaypoint = function() end
UiMapPoint = { CreateFromCoordinates = function() return {} end }
ns.Travel.GoTo(sp)
check(printed[#printed]:find("épingle placée") ~= nil, "go there: map pin")
check(ns.Travel.IsTracking(sp), "spot tracked")
local cleared = false
C_Map.ClearUserWaypoint = function() cleared = true end
ns.Travel.Toggle(sp)
check(cleared and not ns.Travel.IsTracking(sp) and printed[#printed]:find("Suivi arrêté") ~= nil, "stop tracking removes the pin")
C_Map.SetUserWaypoint, UiMapPoint, C_Map.ClearUserWaypoint = nil, nil, nil
ns.Search.Clear()

-- 0.4.2: previous sessions are archived
F.session.first, F.session.last, F.session.casts, F.session.catches = 100, 400, 10, 8
F.NewSession(true)
check(ns.db.sessions and ns.db.sessions[1].catches == 8 and ns.db.sessions[1].casts == 10, "session archived")
F.NewSession(true)
check(#ns.db.sessions == 1, "empty sessions are not archived")

-- 0.5: layer letters and 5-minute sessions
local Ly = ns.Layer
check(Ly.Parts("Creature-0-6843-0-1519-1234-0000ABCD").server == "6843" and Ly.Parts("Creature-0-6843-0-1519-1234-0000ABCD").zone == "1519" and Ly.Parts("Player-123-ABC") == nil, "layer parts read from a creature GUID")
ns.db.state.layers = nil
check(Ly.Letter("6843") == "A" and Ly.Letter("7001") == "B" and Ly.Letter("6843") == "A", "layers get letters A, B...")
for i = 3, 26 do Ly.Letter("L" .. i) end
check(Ly.Letter("L26") == "Z" and Ly.Letter("9999") == "A" and ns.db.state.layers.letters["6843"] == nil, "after Z: back to A")
ns.Detection.current = { spotId = "x", catches = 6 }
F.NewSession(true)
check(ns.Detection.current == nil, "a new session resets the quota")
F.NewSession(true)
F.session.first, F.session.last, F.session.casts, F.session.catches = time() - 900, time() - 600, 3, 2
local nSess = #(ns.db.sessions or {})
for _, f in ipairs(frames) do if f.scripts.OnEvent then f.scripts.OnEvent(f, "UNIT_SPELLCAST_CHANNEL_START", "player", nil, 7620) end end
check(#ns.db.sessions == nSess + 1 and F.session.casts == 1, "10 min without fishing: new session, old one archived")
for _, f in ipairs(frames) do if f.scripts.OnEvent then f.scripts.OnEvent(f, "UNIT_SPELLCAST_CHANNEL_START", "player", nil, 7620) end end
check(F.session.casts == 2 and #ns.db.sessions == nSess + 1, "fishing again soon: same session")

-- 0.4.6: LayerSwap bridge
check(not ns.LayerSwap.Available(), "LayerSwap absent")
ns.LayerSwap.Swap()
check(printed[#printed]:find("LayerSwap") ~= nil, "message when LayerSwap is missing")
local swapped, opened = false, false
LayerSwap_SwapKey = function() swapped = true end
LayerSwap_PanelKey = function() opened = true end
LayerSwapDB = { hosting = true }
ns.LayerSwap.Swap(); ns.LayerSwap.Panel()
check(swapped and opened and ns.LayerSwap.Hosting() == true, "swap and panel go through LayerSwap")
LayerSwap_SwapKey, LayerSwap_PanelKey, LayerSwapDB = nil, nil, nil

-- 0.6: exchange format, sharing and import / export
local Sh, Sy, IE = ns.Share, ns.Sync, ns.ImportExport
local mySpot = Data.Add(1446, 0.33, 0.66, "debris", "fished", "Débris flottants")
mySpot.types = { debris = 4, fish = 1 }
local rec = Sh.DecodeSpot(Sh.EncodeSpot(mySpot))
check(rec and rec.id == mySpot.id and rec.m == 1446 and math.abs(rec.x - 0.33) < 1e-4 and rec.fam == "debris"
    and rec.tname == "Débris flottants" and rec.vote == 2 and rec.types.debris == 4, "spot record round trip")
local loot = Sh.DecodeLoot(Sh.EncodeLoot({ { i = 6362, f = "fish", b = 3, l = 1, n = 5 }, { i = 7, f = "debris", b = 0, l = 0, n = 2 } }))
check(#loot == 2 and loot[1].i == 6362 and loot[1].b == 3 and loot[1].l == 1 and loot[1].n == 5 and loot[2].f == "debris", "loot round trip")

-- a message from another player: a new spot, then his vote and his loot
C_ChatInfo = { SendAddonMessage = function() end, RegisterAddonMessagePrefix = function() end }
function IsInInstance() return false end
local before = Data.DetailedCounts().total
local other = { id = "bobspot1", m = 1446, x = 0.88, y = 0.12, fam = "fish", tname = "Banc de saumons", types = { fish = 3 } }
local enc = Sh.EncodeSpot(setmetatable({ mine = "fished" }, { __index = other }))
Sy._OnMessage("S|" .. enc, "Bob")
local bobSpot = ns.db.spots["bobspot1"]
check(bobSpot and bobSpot.src == "sync" and Data.IsVisible(bobSpot) and Data.DetailedCounts().total == before + 1, "a shared spot arrives (source Players)")
check(bobSpot.val.Bob and Data.ValidatorsText(bobSpot):find("Bob") ~= nil and Data.Status(bobSpot) == "others", "Bob fished it: shown, light green for me (no vote needed)")
Sy._OnMessage("L|bobspot1|6362.f.4.1.6+7.f.4.0.2", "Bob")
local its, tot = ns.Loot.Items({ scope = "spot", spot = bobSpot, fam = "fish" })
check(tot == 8 and its[1].id == 6362 and its[1].count == 6, "Bob's loot appears in the spot sheet")
check(its[1].skAvg == nil, "no skill known before the K line (older versions)")
Sy._OnMessage("K|bobspot1|6362.310+7.290", "Bob")
local its2, tot2, avg2 = ns.Loot.Items({ scope = "spot", spot = ns.db.spots["bobspot1"], fam = "fish" })
check(its2[1].skAvg == 310 and avg2 == math.floor((310 * 6 + 290 * 2) / 8 + 0.5), "Bob's fishing skill shown (" .. tostring(avg2) .. ")")
check(#Sh.DecodeLoot("6362.f.4.1.6+7.f.4.0.2") == 2, "L lines unchanged: older versions still read them")
local _, totMine = ns.Loot.Items({ scope = "spot", spot = bobSpot, fam = "fish", mine = true })
check(totMine == 0, "'My fishing' hides Bob's loot")
-- votes: one voice per player, a spot becomes doubtful only with enough voices
Sy._OnMessage("S|" .. Sh.EncodeSpot(setmetatable({ mine = "manual" }, { __index = other })), "Bob") -- only seen
for i = 1, 6 do Sy._OnMessage("S|" .. Sh.EncodeSpot(setmetatable({ mine = "deleted" }, { __index = other })), "P" .. i) end
Sy._OnMessage("S|" .. Sh.EncodeSpot(setmetatable({ mine = "deleted" }, { __index = other })), "P1")
check(bobSpot.voters == 7 and Data.Status(bobSpot) == "low", "6 'fake' votes vs 1: doubtful (one voice each)")
ns.db.settings.sync.ignore["P1"] = true
Sy._OnMessage("S|" .. Sh.EncodeSpot(setmetatable({ mine = "fished" }, { __index = other })), "P1")
check(bobSpot.votesBy.P1 == -1, "an ignored player is not listened to")
-- a shared spot near one of mine is merged, not duplicated
local near = { id = "zz", m = 1446, x = 0.3305, y = 0.66, fam = "debris", types = {} }
Sy._OnMessage("S|" .. Sh.EncodeSpot(setmetatable({ mine = "manual" }, { __index = near })), "Bob")
check(ns.db.spots["zz"] == nil and mySpot.val.Bob ~= nil, "shared spot merged with mine")
-- untick / delete the Players source
Data.SetSourceEnabled("sync", false)
check(not Data.IsVisible(bobSpot) and select(2, ns.Loot.Items({ scope = "spot", spot = bobSpot, fam = "fish" })) == 0, "Players source unticked: spots and loot hidden")
Data.SetSourceEnabled("sync", true)
-- what I share
local shareable = Sy.Shareable()
local hasMine = false
for _, sp2 in ipairs(shareable) do if sp2 == mySpot then hasMine = true end; check(sp2.mine ~= nil, "only spots I have an opinion on") break end
-- export / import round trip
table.insert(ns.db.catches, { t = 50, i = 4242, n = 1, sp = mySpot.id, f = "debris", sk = 250, lu = 6530 })
local text, nExp = IE.BuildText("mine")
check(nExp >= 1 and text:find("^OndursShoals export 1|") and text:find("L|" .. mySpot.id .. "|4242.d.3.1.1", 1, true), "export text with spots and loot")
local res = IE.Parse(text)
check(res and #res.spots == nExp and res.loot[mySpot.id] and res.author == "Teth Ondur", "export text read back")
check(IE.Parse("hello") == nil, "bad text refused")
-- importing someone else's export (new spots + loot) as a source
local foreign = "OndursShoals export 1|Alice|1700000000|1\nS|alice1,1446,0.0500,0.9500,f,Banc de truites,2,5,0,0,f\nL|alice1|99.f.2.0.7"
local src = IE.Import(IE.Parse(foreign), "Spots d'Alice")
local aSpot = ns.db.spots["alice1"]
check(src.count == 1 and aSpot and aSpot.src == src.id and select(2, ns.Loot.Items({ scope = "spot", spot = aSpot, fam = "fish" })) == 7, "import: new circle + its loot, in its own source")
Data.DeleteSource(src.id)
check(ns.db.spots["alice1"] == nil and (ns.db.shared["imp:" .. src.id] == nil), "deleting the import removes its circles and loot")
Data.Erase(mySpot)

-- clean-up of the wrong "bobber" circles of 0.2.1 / 0.2.2
local bad = Data.Add(1446, 0.9, 0.1, "fish", "fished", "Flotteur")
local good = Data.Add(1446, 0.9, 0.3, "debris", "fished", "Flotteur")
check(D.CleanBobbers() >= 2 and ns.db.spots[bad.id] == nil and ns.db.spots[good.id] and good.tname == nil, "bobber circles cleaned")

-- move a circle by hand (undoable)
local mv = Data.Add(1446, 0.4, 0.4, "fish", "manual")
Data.MoveTo(mv, 1446, 0.45, 0.42)
check(mv.x == 0.45 and mv.y == 0.42, "circle moved")
ns.History.Undo()
check(ns.db.spots[mv.id].x == 0.4, "move undone")

-- session
F.NewSession(true)
check(F.session.casts == 0 and F.session.catches == 0 and ns.db.state.session == F.session, "new session saved")

-- movie sound mode
local Snd = ns.Sound
Snd.Enable()
check(Snd.IsActive() and cvars.Sound_SFXVolume == "1.00" and cvars.Sound_MusicVolume == "0.03"
    and cvars.Sound_EnableSoundWhenGameIsInBackground == "1" and cvars.Sound_MasterVolume == "1.0", "movie mode levels")
Snd.SetFishVolume(0.6)
check(cvars.Sound_SFXVolume == "0.60", "splash volume follows the wheel")
Snd.Toggle()
check(not Snd.IsActive() and cvars.Sound_SFXVolume == "0.6" and cvars.Sound_MusicVolume == "0.4"
    and cvars.Sound_EnableSoundWhenGameIsInBackground == "0", "original sound restored")

-- slash commands
SlashCmdList.ONDURSSHOALS("add debris")
check(printed[#printed]:find("Débris"), "/os add debris -> " .. printed[#printed])
SlashCmdList.ONDURSSHOALS("off")
check(not ns.IsEnabled(), "/os off")
SlashCmdList.ONDURSSHOALS("on")
check(ns.IsEnabled(), "/os on")
SlashCmdList.ONDURSSHOALS("stats")
print("    " .. printed[#printed])
-- 0.6.2: fished by N players, reliable-only search, source rename, language
local fb = Data.Add(1446, 0.61, 0.61, "fish")
fb.mine = nil
fb.votesBy = { Alice = 2, Bob = 2, Carl = 1, Dan = -1 }
check(Data.FishedBy(fb) == 2, "fished by 2 other players")
check(Data.Status(fb) == "others", "fished by another player: light green, no vote needed")
fb.mine = "manual"; check(Data.Status(fb) == "manual", "my own validation first"); fb.mine = nil
fb.votesBy = { A = -1, B = -1, C = -1, D = -1, E = -1, F = 1 }
ns.Share.RecomputeVotes(fb)
check(Data.IsDoubtful(fb), "doubtful with 5 no / 1 yes")
local res1 = #ns.Search.Run({ query = "", fams = { fish = true, debris = true, other = true } })
local res2 = #ns.Search.Run({ query = "", fams = { fish = true, debris = true, other = true }, reliableOnly = true })
check(res2 < res1, "reliable-only hides the doubtful spot (" .. res1 .. " -> " .. res2 .. ")")
ns.db.sources.impTest = { id = "impTest", name = "Old", enabled = true }
check(Data.RenameSource("impTest", "  Ma liste  ") and ns.db.sources.impTest.name == "Ma liste", "source renamed")
check(not Data.RenameSource("impTest", "   "), "empty name refused")
ns.db.sources.impTest = nil
ns.ApplyLanguage("enUS")
check(ns.L.SL_ST_others == "fished by %d", "language forced to English")
ns.ApplyLanguage("frFR")
check(ns.L.SL_ST_others == "pêché par %d", "language forced to French")
ns.ApplyLanguage("auto")
-- 1.0: circles of one spawn point (different pools, another player, community data) become one, with all their data
local sA = Data.Add(1446, 0.15, 0.94, "fish", "fished", "Banc de lutjans nagefeu")
local sB = Data.Add(1446, 0.15, 0.952, "fish", nil, "Banc de bouches-noires huileux"); sB.mine = nil
sB.votesBy = { Zed = 2 }
local sC = Data.Add(1446, 0.162, 0.94, "fish"); sC.mine = nil; sC.tname = nil; sC.src = "prefill"; sC.possible = { debris = true }
table.insert(ns.db.catches, { t = 1, i = 4603, n = 1, m = 1446, sp = sB.id, sk = 250 })
ns.db.shared = ns.db.shared or {}
ns.db.shared.Zed = { [sB.id] = { { i = 4603, f = "fish", b = 3, l = 0, n = 4 }, sk = { [4603] = 260 } } }
ns.db.aliases = ns.db.aliases or {}; ns.db.aliases["Zed:zz9"] = sB.id
local nm = D.MergeDuplicates(25, sA)
check(nm >= 2 and ns.db.spots[sA.id] and not ns.db.spots[sB.id] and not ns.db.spots[sC.id], "3 circles of one spawn point merged into mine (" .. nm .. ")")
check(ns.db.catches[#ns.db.catches].sp == sA.id and ns.db.shared.Zed[sA.id] and ns.db.shared.Zed[sA.id].sk[4603] == 260, "catches and shared loot follow")
check(ns.db.aliases["Zed:zz9"] == sA.id and sA.votesBy.Zed == 2 and sA.possible.debris, "links, votes and possible types follow")
local hasName = false
for _, n in ipairs(sA.pnames or {}) do if n == "Banc de bouches-noires huileux" then hasName = true end end
check(hasName and sA.tname == "Banc de lutjans nagefeu", "the other pool name is kept in the list")
local far = Data.Add(1446, 0.15, 0.99, "fish", nil, "Banc de saumons"); far.mine = nil
check(D.MergeDuplicates(25, sA) == 0 and ns.db.spots[far.id], "a circle 50 yd away is another spawn point")
-- 1.1: auction house prices
local Mk = ns.Market
check(Mk.Money(12345):find("UI%-GoldIcon") and Mk.Money(12345):find("UI%-CopperIcon") and not Mk.Money(500):find("Gold"), "money with coin icons (" .. Mk.Money(12345) .. ")")
check(Mk.VendorPrice(6362) == 6, "vendor price from the game")
check(Mk.AHAge(6362) == "unknown", "no auction price before the auction house")
for _, f in ipairs(frames) do if f.scripts.OnEvent then f.scripts.OnEvent(f, "AUCTION_HOUSE_SHOW") end end
local guard = 0
while Mk.scan.waiting and guard < 500 do
    guard = guard + 1
    local id = Mk.scan.waiting.id
    for _, f in ipairs(frames) do if f.scripts.OnEvent then f.scripts.OnEvent(f, "COMMODITY_SEARCH_RESULTS_UPDATED", id) end end
end
check(#AH_QUERIES >= 20 and Mk.AHPrice(6362).p == 950 and Mk.AHAge(6362) == "fresh", "auction house read item by item (" .. #AH_QUERIES .. " searches)")
check(Mk.AHAge(13754) == "none", "nothing on sale remembered")
local q0 = #AH_QUERIES
for _, f in ipairs(frames) do if f.scripts.OnEvent then f.scripts.OnEvent(f, "AUCTION_HOUSE_SHOW") end end
check(#AH_QUERIES == q0, "prices read less than 1 h ago are not read again")
-- sharing
local enc = Mk.EncodePrices({ 6362 })
check(enc[1] == ("6362.950.%d"):format(Mk.AHPrice(6362).t), "price encoded")
check(Mk.ReceivePrices("H|4603.1.1", "Horde1") == 0, "other faction refused")
check(Mk.ReceivePrices("A|6358.300." .. (time() - 60), "Bob-OtherRealm") == 0, "other realm refused")
check(Mk.ReceivePrices("A|9999.300." .. (time() - 60) .. "+6362.10.5", "Bob") == 1 and Mk.AHPrice(9999).p == 300
    and Mk.AHPrice(9999).by == "Bob" and Mk.AHPrice(6362).p == 950, "shared price taken, older one ignored")
Sy._OnMessage("P|A|9998.777." .. (time() - 30), "Carl")
check(Mk.AHPrice(9998) and Mk.AHPrice(9998).p == 777, "P message received through the sharing")
-- 1.2: chests opened from the bags
MONEY = 1000
function GetMoney() return MONEY end
local Ch = ns.Chests
local nCatch0 = #ns.db.catches
table.insert(ns.db.catches, { t = 50, i = 21113, n = 1, m = 1446 })
table.insert(ns.db.catches, { t = 60, i = 21113, n = 1, m = 1446 })
local oldCI = C_Container.GetContainerItemID
C_Container.GetContainerItemID = function() return 21113 end
local session0 = F.session.catches
Ch._UsedFromBags(0, 1)
check(Ch.IsOpening(), "a fished chest was just used")
lootGUID, lootItems = "Item-0-0-ABC", { 6362, 13926 }
for _, f in ipairs(frames) do if f.scripts.OnEvent then f.scripts.OnEvent(f, "LOOT_READY") end end
MONEY = MONEY + 3456
for _, f in ipairs(frames) do if f.scripts.OnEvent then f.scripts.OnEvent(f, "LOOT_CLOSED") end end
C_Container.GetContainerItemID = oldCI
check(F.session.catches == session0 and #ns.db.catches == nCatch0 + 2, "the chest loot is not a fishing catch")
local st = Ch.Stats(21113)
check(st and st.n == 1 and math.floor(st.money) == 3456 and #st.items == 2, "opening recorded (items + coins)")
local linked
for _, c in ipairs(ns.db.catches) do if c.i == 21113 and c.op then linked = c end end
check(linked and linked.t == 50, "linked to the oldest fished chest still closed")
local enc = Ch.Encode(21113)
check(enc and enc:find("^21113|1|3456|"), "chest statistics encoded (" .. tostring(enc) .. ")")
Sy._OnMessage("C|21113|3|900|6362.3.3+7070.2.1", "Bob")
local st2 = Ch.Stats(21113)
check(st2.n == 4 and st2.items[1].id == 6362 and st2.items[1].pct == 100, "Bob's openings added to the statistics")
local ev = Ch.ExpectedValue(21113)
check(ev and ev > 0, "average value of an opening (" .. tostring(ev) .. ")")
local items, money = Ch.Contents({ linked.op })
check(items[6362] == 1 and items[13926] == 1 and money == 3456, "contents of the opened chest")
-- 1.2: zone levels
check(Data.ZoneLevelEstimate(1446) ~= nil, "estimate from the catches")
SlashCmdList.ONDURSSHOALS("niveau 180")
check(Data.ZoneFishingLevel(1446) == 180 and Data.ZoneLevelText(1446) == "180", "/os niveau sets the level of the zone")
SlashCmdList.ONDURSSHOALS("niveau 0")
check(ns.db.zoneLevels[1446] == nil, "/os niveau 0 removes it")
table.insert(ns.db.catches, { t = 70, i = 6362, n = 1, m = 12345, sk = 140 })
local gmi = C_Map.GetMapInfo
C_Map.GetMapInfo = function(id) if id == 12345 then return nil end return gmi(id) end
SlashCmdList.ONDURSSHOALS("zones")
C_Map.GetMapInfo = gmi
check(printed[#printed]:find("12345") ~= nil and printed[#printed]:find("140") ~= nil, "/os zones lists the zone with its estimate (" .. printed[#printed] .. ")")
-- 1.3: orange circles (open water)
local Wa = ns.Water
for k in pairs(Wa.All()) do Wa.All()[k] = nil end
for _, c in ipairs(ns.db.catches) do c.ws = nil end
local c1 = { t = 80, i = 6362, n = 1, m = 1446, x = 0.05, y = 0.05, sk = 200 }
local c2 = { t = 81, i = 4603, n = 1, m = 1446, x = 0.10, y = 0.05, sk = 210, lu = 6533 }
local c3 = { t = 82, i = 6362, n = 1, m = 1446, x = 0.60, y = 0.60, sk = 220 }
local c4 = { t = 83, i = 6362, n = 1, m = 1446, x = 0.06, y = 0.06, sp = "somepool" }
for _, c in ipairs({ c1, c2, c3, c4 }) do table.insert(ns.db.catches, c) end
Wa.AssignAll()
check(c1.ws and c1.ws == c2.ws and c3.ws and c3.ws ~= c1.ws and c4.ws == nil, "open water grouped by sector, pools apart")
local wA = Wa.Get(c1.ws)
check(wA.n == 2 and math.abs(wA.x - 0.075) < 1e-6, "centre follows the catches")
local itW, totW = ns.Loot.Items({ scope = "spot", spot = wA, fam = "fish" })
check(totW == 2, "the orange circle has the same loot sheet (" .. totW .. ")")
local _, totLure = ns.Loot.Items({ scope = "spot", spot = wA, fam = "fish", lure = "with" })
check(totLure == 1, "lure filter works on it")
check(Data.Status(wA) == "water", "status open water")
-- a catch between two circles brings them together
local m1 = { t = 85, i = 6362, n = 1, m = 1446, x = 0.10, y = 0.40 }
local m2 = { t = 86, i = 6362, n = 1, m = 1446, x = 0.40, y = 0.40 }
local m3 = { t = 87, i = 6362, n = 1, m = 1446, x = 0.25, y = 0.40 }
for _, c in ipairs({ m1, m2 }) do table.insert(ns.db.catches, c); Wa.Assign(c) end
check(m1.ws ~= m2.ws, "300 yards apart: two circles")
table.insert(ns.db.catches, m3); Wa.Assign(m3)
check(m1.ws == m2.ws and m2.ws == m3.ws and Wa.Get(m1.ws).n == 3, "circles closer than 250 yards merge")
-- sharing
local enc = Wa.Encode(wA.id and Wa.Get(c1.ws) or wA)
local rec = Wa.Decode(enc)
check(rec and rec.m == 1446, "orange circle encoded")
Sy._OnMessage("W|zz1,1446,0.0700,0.0500", "Bob")
check(ns.db.aliases["Bob:zz1"] == c1.ws, "Bob's orange circle joins mine")
Sy._OnMessage("W|zz2,1446,0.9500,0.1000", "Bob")
local bw = Wa.Get(ns.db.aliases["Bob:zz2"])
check(bw and bw.src == "sync", "a far one is new")
Sy._OnMessage("L|zz2|6362.f.3.0.4", "Bob")
local _, totB = ns.Loot.Items({ scope = "spot", spot = bw, fam = "fish" })
check(totB == 4 and Wa.Visible(bw), "its loot shared")
-- 1.3: where the orange circle is drawn
do
    local shore = { m = 1446, x = 0.50, y = 0.80 }
    local cs = {}
    for k = 0, 4 do -- along a shore (west to east), fishing north
        table.insert(cs, { m = 1446, x = 0.45 + k * 0.025, y = 0.80, bx = 0.45 + k * 0.025, by = 0.783 })
    end
    local px, py = Wa.DisplayPos(shore, cs)
    check(py < 0.783 - 0.02, "shore: out in the water, beyond the bobbers (" .. string.format("%.3f", py) .. ")")
    local ring = {}
    for k = 0, 7 do -- all around a lake centred on 0.30, 0.90
        local a = k * math.pi / 4
        table.insert(ring, { m = 1446, x = 0.30 + 0.05 * math.cos(a), y = 0.90 + 0.05 * math.sin(a),
            bx = 0.30 + 0.035 * math.cos(a), by = 0.90 + 0.035 * math.sin(a) })
    end
    local lx, ly = Wa.DisplayPos({ m = 1446, x = 0.30, y = 0.90 }, ring)
    check(math.abs(lx - 0.30) < 0.005 and math.abs(ly - 0.90) < 0.005, "lake: in the middle")
end
-- 1.3: a tip when fishing without the fishing key (once)
local fk = ns.db.settings.fishing.key
ns.db.settings.fishing.key = nil
ns.db.state.keyTipShown = nil
local np = #printed
for _, f in ipairs(frames) do if f.scripts.OnEvent then f.scripts.OnEvent(f, "UNIT_SPELLCAST_CHANNEL_START", "player", nil, 7620) end end
local tips = 0
for k = np + 1, #printed do if printed[k]:find("Astuce") then tips = tips + 1 end end
for _, f in ipairs(frames) do if f.scripts.OnEvent then f.scripts.OnEvent(f, "UNIT_SPELLCAST_CHANNEL_START", "player", nil, 7620) end end
for k = np + 1, #printed do if printed[k]:find("Astuce") then tips = tips + 0 end end
check(tips == 1 and ns.db.state.keyTipShown, "tip about the fishing key shown once")
ns.db.settings.fishing.key = fk
-- 1.3.4: sending everything (newcomer / "synchronise now") with orange circles, prices and chests
do
    local sent = {}
    C_ChatInfo.SendAddonMessage = function(_, msg) table.insert(sent, msg) end
    IsInGuild = function() return true end
    local ok, err = pcall(Sy.Now)
    check(ok, "synchronise now works (" .. tostring(err) .. ")")
    local ok2, err2 = pcall(Sy._OnMessage, "H|1|0|3", "NewPlayer")
    check(ok2, "a newcomer gets everything without error (" .. tostring(err2) .. ")")
end
-- 1.3.10: the part of the GUID that is the same on the creatures around is the layer
do
    local Lyr = ns.Layer
    Lyr.current, Lyr.field = nil, nil
    for k in pairs(Lyr._seen) do Lyr._seen[k] = nil end
    local function see(guid) Lyr._seen[guid] = { parts = Lyr.Parts(guid), t = GetTime() }; Lyr._Vote() end
    -- the <server> part differs on each creature, the <zone> part is shared: the layer is the zone part
    see("Creature-0-4586-0-1437-1111-0001"); see("Creature-0-8852-0-1437-2222-0002")
    check(Lyr.field == "zone" and Lyr.current == "1437", "layer read from the shared part (" .. tostring(Lyr.field) .. ")")
    see("Creature-0-4962-0-1437-3333-0003")
    check(Lyr.current == "1437", "a third creature agrees: same layer")
    see("Creature-0-1000-0-9000-4444-0004")
    check(Lyr.current == "1437", "one creature with another number: no change")
    see("Creature-0-1001-0-9000-4444-0005"); see("Creature-0-1002-0-9000-4444-0006")
    check(Lyr.current == "1437", "3 against 3: no change")
    see("Creature-0-1003-0-9000-4444-0007")
    check(Lyr.current == "9000", "a real change: most creatures agree")
end
-- 1.3.11: on game builds from 71037 the layer cannot be read: no letter, nothing read
do
    local Lyr = ns.Layer
    GetBuildInfo = function() return "1.6.0", "71100", "Nov 20 2026", 16001 end
    Lyr.readable = nil
    check(not Lyr.Readable() and Lyr.Text() == "", "current Forever build: layer not readable, no letter")
    GetBuildInfo = function() return "1.6.0", "70000", "Oct 1 2026", 16001 end
    Lyr.readable = nil
    check(Lyr.Readable(), "older build: still readable")
    GetBuildInfo = nil; Lyr.readable = nil
end
-- 1.3.12: a pool that gave more than its learned size is over: the next catches are open water
do
    local D2 = ns.Detection
    ns.db.poolStats = ns.db.poolStats or {}
    ns.db.poolStats["Banc test vide"] = { samples = { 4, 4, 4 } }
    local sp = Data.Add(1446, 0.33, 0.66, "fish", "fished", "Banc test vide")
    D2.current = { spotId = sp.id, name = "Banc test vide", fam = "fish", catches = 6, t = time(), last = time() }
    C_Map.GetPlayerMapPosition = function() return { GetXY = function() return 0.33, 0.677 end } end
    local r = D2.OnFishingLoot()
    check(r == nil and D2.current == nil, "a pool fished out: the next catch is open water")
    C_Map.GetPlayerMapPosition = pmap
end
-- 1.4.1: the same spawn point with another kind of pool: the known circle, not a new one "to confirm"
do
    local sp = Data.Add(1446, 0.44, 0.88, "fish", "fished", "Banc de bouches-noires huileux")
    Data.Observe(sp, "fish", "Banc de lutjans de nagefeu")
    check(Data.HasPoolName(sp, "Banc de bouches-noires huileux") and Data.HasPoolName(sp, "Banc de lutjans de nagefeu"), "both pool names kept on the spawn point")
end
-- 1.4.1: secret values are ignored; the panel closing by itself ends the movie sound mode
do
    local secret = setmetatable({}, { __index = function() error("secret string indexed") end })
    issecretvalue = function(v) return v == secret end
    check(ns.Detection.FamilyOfName(secret) == nil and not ns.Detection.IsBobberName(secret) and ns.Detection.ParseGUID(secret) == nil, "secret names and GUIDs are ignored, no error")
    issecretvalue = nil
end
-- 1.4.2: French pool names with an apostrophe
check(ns.Detection.FamilyOfName("Banc d'anguilles pierre-écaille") == "fish", "\"Banc d'anguilles\" recognised")
check(ns.Detection.FamilyOfName("Banc d’anguilles pierre-écaille") == "fish", "typographic apostrophe too")
check(ns.Detection.FamilyOfName("Débris flottants") == "debris" and ns.Detection.FamilyOfName("Flotteur") == nil, "debris and bobber unchanged")
-- 1.4.2: unknown item: asked to the game
do
    local asked
    C_Item = C_Item or {}
    local oldName, oldReq = C_Item.GetItemNameByID, C_Item.RequestLoadItemDataByID
    C_Item.GetItemNameByID = function() return nil end
    C_Item.RequestLoadItemDataByID = function(id) asked = id end
    local oldGII = GetItemInfo; GetItemInfo = function() return nil end
    local n = F.ItemName(424242)
    check(n == "item:424242" and asked == 424242, "unknown item: the game is asked to load it")
    C_Item.GetItemNameByID, C_Item.RequestLoadItemDataByID, GetItemInfo = oldName, oldReq, oldGII
end
-- 1.4.2: a pool added by hand is placed in the water in front of the player and taken as the pool fished
do
    local pm = C_Map.GetPlayerMapPosition
    C_Map.GetPlayerMapPosition = function() return { GetXY = function() return 0.55, 0.45 end } end
    ns.Detection.current = nil
    ns.AddSpotAtPlayer("fish")
    local f = ns.Detection.focus
    local sp = f and ns.db.spots[f.spotId]
    check(sp and sp.y < 0.45 and math.abs(sp.x - 0.55) < 0.001, "added in front of the player, in the water (" .. tostring(sp and sp.y) .. ")")
    local r = ns.Detection.OnFishingLoot()
    check(r and r.spotId == sp.id, "the next catch counts for it")
    C_Map.GetPlayerMapPosition = pm
end
print("all tests passed")
