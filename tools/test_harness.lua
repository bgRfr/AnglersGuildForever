-- Offline smoke test: runs the addon's data logic with a fake WoW API.
-- Usage: lua5.1 tools/test_harness.lua   (from the repository root)
local ADDON_DIR = "OndursShoals/"

-- ---------------------------------------------------------------- fake API
local printed = {}
local frames = {}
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
function GetTime() return os.clock() end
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
C_FriendList = { IsFriend = function() return false end, GetFriendInfo = function(n) return n == "Bob" and {} or nil end }

-- ---------------------------------------------------------------- load
local ns = {}
local function load(file)
    local chunk = assert(loadfile(ADDON_DIR .. file))
    chunk("OndursShoals", ns)
end
for _, f in ipairs({ "Locales/Locales.lua", "Config.lua", "Core.lua", "Data.lua", "Look.lua" }) do load(f) end

-- fire ADDON_LOADED on the core frame
for _, f in ipairs(frames) do
    if f.scripts.OnEvent then f.scripts.OnEvent(f, "ADDON_LOADED", "OndursShoals") end
end

local function check(cond, msg)
    if not cond then error("FAILED: " .. msg, 2) end
    print("ok  - " .. msg)
end

local Data, Geo = ns.Data, ns.Geo
check(ns.db and ns.db.settings.worldmap.size == 22, "defaults loaded")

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

local total, mine, del = Data.Counts()
check(total == 2 and mine == 1 and del == 0, "counts")

-- tooltip lines do not error
local lines = {}
local tt = { AddLine = function(_, t) table.insert(lines, t) end, AddDoubleLine = function(_, t) table.insert(lines, t) end }
ns.Look.TooltipLines(tt, a, false)
ns.Look.TooltipLines(tt, c, true)
check(#lines >= 5, "tooltip: " .. table.concat(lines, " | "))

-- slash commands
SlashCmdList.ONDURSSHOALS("add debris")
check(printed[#printed]:find("Débris"), "/os add debris -> " .. printed[#printed])
SlashCmdList.ONDURSSHOALS("off")
check(not ns.IsEnabled(), "/os off")
SlashCmdList.ONDURSSHOALS("on")
check(ns.IsEnabled(), "/os on")
SlashCmdList.ONDURSSHOALS("stats")
print("    " .. printed[#printed])
print("all tests passed")
