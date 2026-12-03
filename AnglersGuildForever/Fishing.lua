-- Angler's Guild - one-key fishing, lures, fishing session statistics
--
-- One key press = one action, always triggered by the player (Blizzard rules):
--   * fishing pole not equipped  -> equip it from the bags
--   * no lure on the pole        -> put the last lure used (or show the lure choice)
--   * no line in the water       -> cast Fishing
--   * line in the water          -> "interact" = reel in the bobber
-- Nothing is ever done automatically, and nothing can change during combat.
local ADDON, ns = ...
local L = ns.L

local F = {}
ns.Fishing = F

local owner = CreateFrame("Frame")
local button -- secure button clicked by the fishing key

---------------------------------------------------------------------------
-- Helpers
---------------------------------------------------------------------------
local function S() return ns.db.settings.fishing end

function F.FishingName()
    if F.name then return F.name end
    local name
    if C_Spell and C_Spell.GetSpellName then name = C_Spell.GetSpellName(ns.FISHING_SPELL) end
    if not name and GetSpellInfo then name = GetSpellInfo(ns.FISHING_SPELL) end
    F.name = name
    return name or "Fishing"
end

local function SpellNameOf(spellID)
    if not spellID then return nil end
    if C_Spell and C_Spell.GetSpellName then return C_Spell.GetSpellName(spellID) end
    if GetSpellInfo then return (GetSpellInfo(spellID)) end
end

local function IsFishingSpell(spellID)
    return spellID == ns.FISHING_SPELL or SpellNameOf(spellID) == F.FishingName()
end

function F.IsChanneling()
    local name = UnitChannelInfo("player")
    return name ~= nil and name == F.FishingName()
end

local function ItemInfoInstant(id)
    if C_Item and C_Item.GetItemInfoInstant then return C_Item.GetItemInfoInstant(id) end
    if GetItemInfoInstant then return GetItemInfoInstant(id) end
end

local function ItemCount(id)
    if C_Item and C_Item.GetItemCount then return C_Item.GetItemCount(id) or 0 end
    if GetItemCount then return GetItemCount(id) or 0 end
    return 0
end

function F.ItemName(id)
    if C_Item and C_Item.GetItemNameByID then
        local n = C_Item.GetItemNameByID(id)
        if n then return n end
    end
    if GetItemInfo then
        local n = GetItemInfo(id)
        if n then return n end
    end
    -- 1.4.2: not loaded yet (often loot shared by another player): the game is asked for it, and the open
    -- windows are refreshed when it arrives
    if C_Item and C_Item.RequestLoadItemDataByID then pcall(C_Item.RequestLoadItemDataByID, id) end
    F.waitingNames = true
    return "item:" .. id
end

do
    local pending = false
    local ev = CreateFrame("Frame")
    ev:RegisterEvent("GET_ITEM_INFO_RECEIVED")
    ev:SetScript("OnEvent", function()
        if not F.waitingNames or pending then return end
        pending = true
        local function go()
            pending, F.waitingNames = false, false
            ns.Fire("FISHING_UPDATE") -- spot sheet, journal, panel
            ns.Refresh()               -- search, options, map
        end
        if C_Timer and C_Timer.After then C_Timer.After(0.5, go) else go() end
    end)
end

function F.ItemIcon(id)
    local _, _, _, _, icon = ItemInfoInstant(id)
    return icon or 134400
end

local function IsPole(itemID)
    if not itemID then return false end
    local _, _, _, _, _, classID, subclassID = ItemInfoInstant(itemID)
    return classID == 2 and subclassID == 20 -- weapon / fishing pole
end

function F.PoleEquipped()
    return IsPole(GetInventoryItemID("player", 16))
end

-- Iterates every item in the bags: returns a list of item IDs
local function BagItems()
    local list = {}
    local numSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
    local itemID = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
    if not (numSlots and itemID) then return list end
    for bag = 0, 4 do
        for slot = 1, numSlots(bag) or 0 do
            local id = itemID(bag, slot)
            if id then table.insert(list, id) end
        end
    end
    return list
end

function F.PoleInBags()
    for _, id in ipairs(BagItems()) do
        if IsPole(id) then return id end
    end
end

-- Lures in the bags: { {id, count, bonus, min}, ... } sorted by bonus
function F.LuresInBags()
    local seen, list = {}, {}
    for _, id in ipairs(BagItems()) do
        local info = ns.LURES[id]
        if info and not seen[id] then
            seen[id] = true
            table.insert(list, { id = id, count = ItemCount(id), bonus = info.bonus, min = info.min })
        end
    end
    table.sort(list, function(a, b) return a.bonus > b.bonus end)
    return list
end

-- Lure currently on the pole: hasLure, seconds left
function F.LureState()
    local has, expiration = GetWeaponEnchantInfo()
    if has and expiration then return true, math.floor(expiration / 1000) end
    return false, 0
end

-- Fishing skill: rank, max rank, bonus (pole + lure)
function F.Skill()
    local name = F.FishingName()
    if GetNumSkillLines and GetSkillLineInfo then
        for i = 1, GetNumSkillLines() do
            local skillName, isHeader, _, rank, _, modifier, maxRank = GetSkillLineInfo(i)
            if not isHeader and skillName == name then
                return rank or 0, maxRank or 0, modifier or 0
            end
        end
    end
    if GetProfessions and GetProfessionInfo then
        local _, _, _, fishing = GetProfessions()
        if fishing then
            local _, _, rank, maxRank, _, _, _, modifier = GetProfessionInfo(fishing)
            return rank or 0, maxRank or 0, modifier or 0
        end
    end
    return nil
end

---------------------------------------------------------------------------
-- Session statistics
---------------------------------------------------------------------------
-- The session is saved (it survives a /reload or a short disconnection)
F.session = { casts = 0, catches = 0, first = nil, last = nil }
F.skipLure = false -- "fish without a lure" chosen in the lure window
local SESSION_IDLE = 5 * 60 -- 5 min without fishing: the next cast starts a new session

-- Zone of the player (the "zone" level of the map, not a sub-zone or a city district)
function F.CurrentZone()
    local mapID = C_Map.GetBestMapForUnit("player")
    local T = Enum and Enum.UIMapType
    while mapID and T do
        local info = C_Map.GetMapInfo(mapID)
        if not info then return nil end
        if info.mapType == T.Zone or (info.mapType or 0) <= T.Continent then return mapID end
        mapID = info.parentMapID
    end
    return mapID
end

-- The session that ends is kept in the journal ("Previous sessions", 300 max)
local function Archive(s)
    if not (s and s.first and ((s.catches or 0) > 0 or (s.casts or 0) > 0)) then return end
    ns.db.sessions = ns.db.sessions or {}
    local rank = F.Skill()
    table.insert(ns.db.sessions, 1, {
        first = s.first, last = s.last or s.first, casts = s.casts or 0, catches = s.catches or 0,
        gain = (rank and s.startRank) and (rank - s.startRank) or 0,
        zone = s.zone, zoneName = s.zone and ns.Data.ZoneName(s.zone) or nil,
    })
    while #ns.db.sessions > 300 do table.remove(ns.db.sessions) end -- 1.1: 300 (was 50)
end

function F.NewSession(silent)
    Archive(F.session)
    F.session = { casts = 0, catches = 0, first = nil, last = nil }
    F.session.startRank = F.Skill()
    -- the pool counter ("Quota") starts again too
    if ns.Detection then ns.Detection.current = nil end
    if ns.db and ns.db.state then ns.db.state.session = F.session end
    if not silent then ns.Print(L.MSG_NEW_SESSION) end
    ns.Fire("FISHING_UPDATE")
end

local function LoadSession()
    local saved = ns.db.state.session
    if saved and saved.last and time() - saved.last < SESSION_IDLE then
        F.session = saved
    else
        F.NewSession(true)
    end
end

-- Fishing skill points gained since the start of the session
function F.SessionGain()
    local rank = F.Skill()
    if not rank then return 0 end
    if not F.session.startRank then F.session.startRank = rank end
    return rank - F.session.startRank
end

local function Touch()
    local now = time()
    -- 5 min without fishing: the old session is archived, a new one starts
    if F.session.last and now - F.session.last > SESSION_IDLE then
        F.NewSession(true)
        ns.Print(L.MSG_SESSION_IDLE)
    end
    F.session.zone = F.session.zone or F.CurrentZone()
    if ns.db.state.session ~= F.session then ns.db.state.session = F.session end
    F.session.first = F.session.first or now
    F.session.last = now
end

---------------------------------------------------------------------------
-- What should the next key press do? (computed out of combat, before the click)
---------------------------------------------------------------------------
function F.NextAction()
    local s = S()
    if F.IsChanneling() then return "reel" end
    if not F.PoleEquipped() then
        local pole = s.equipPole and F.PoleInBags()
        if pole then return "equip", pole end
        return "cast"
    end
    -- the lure window is open: the key puts the lure at the top of the list
    if ns.LureChoice and ns.LureChoice.IsShown() then
        local first = ns.LureChoice.FirstLure()
        if first then return "lure", first end
    end
    local hasLure = F.LureState()
    if not hasLure and not F.skipLure then
        if s.rememberLure and s.lastLure and ItemCount(s.lastLure) > 0 then return "lure", s.lastLure end
        if #F.LuresInBags() > 0 then return "choose" end
    end
    return "cast"
end

local function SetAction(action, itemID)
    button:SetAttribute("type", nil)
    button:SetAttribute("spell", nil)
    button:SetAttribute("macrotext", nil)
    if action == "cast" then
        button:SetAttribute("type", "spell")
        button:SetAttribute("spell", F.FishingName())
    elseif action == "equip" then
        button:SetAttribute("type", "macro")
        button:SetAttribute("macrotext", "/equip item:" .. itemID)
    elseif action == "lure" then
        button:SetAttribute("type", "macro")
        button:SetAttribute("macrotext", "/use item:" .. itemID .. "\n/use 16")
    end
    -- "choose" and "reel" do nothing here: the window opens / the key interacts
end

---------------------------------------------------------------------------
-- Key binding: the key clicks our button, or "interacts" while the line is in the water
---------------------------------------------------------------------------
local INTERACT_CVARS = { SoftTargetInteract = "3", SoftTargetInteractArc = "2", SoftTargetInteractRange = "30" }

local function CVarExists(name)
    return C_CVar and C_CVar.GetCVar and C_CVar.GetCVar(name) ~= nil
end

local function ApplyInteractCVars()
    if not S().softInteract then return end
    ns.db.state.savedInteract = ns.db.state.savedInteract or {}
    for name, value in pairs(INTERACT_CVARS) do
        if CVarExists(name) then
            if ns.db.state.savedInteract[name] == nil then
                ns.db.state.savedInteract[name] = C_CVar.GetCVar(name)
            end
            C_CVar.SetCVar(name, value)
        end
    end
end

function F.RestoreInteractCVars()
    local saved = ns.db.state.savedInteract
    if not saved then return end
    for name, value in pairs(saved) do
        if CVarExists(name) then C_CVar.SetCVar(name, value) end
    end
    ns.db.state.savedInteract = nil
end

local pendingBinding = false
function F.ApplyBinding()
    if InCombatLockdown() then pendingBinding = true return end
    pendingBinding = false
    ClearOverrideBindings(owner)
    local s = S()
    if not (ns.IsEnabled() and s.keyActive and s.key and button) then return end
    if F.IsChanneling() and s.softInteract then
        SetOverrideBinding(owner, true, s.key, "INTERACTTARGET")
    else
        SetOverrideBindingClick(owner, true, s.key, button:GetName(), "LeftButton")
    end
end

function F.SetKey(key)
    S().key = key
    F.ApplyBinding()
    ns.Refresh()
end

---------------------------------------------------------------------------
-- Secure button
---------------------------------------------------------------------------
local function CreateButton()
    button = CreateFrame("Button", "OndursShoalsFishButton", UIParent, "SecureActionButtonTemplate")
    button:SetSize(1, 1)
    button:SetPoint("TOPLEFT", UIParent, "TOPLEFT", -50, 50)
    button:RegisterForClicks("AnyUp", "AnyDown")
    -- The key sends a "down" and an "up" click; the game acts on only one of them
    -- (option "act on key down"). Everything here happens on that one only:
    -- before, the "up" of the key closed the lure window that the "down" had opened.
    local function ActingEdge(down) -- also used by the lure window (F.ActingEdge)
        if down == nil then return true end
        local useDown = GetCVarBool and GetCVarBool("ActionButtonUseKeyDown")
        if useDown == nil then useDown = true end
        return (down and useDown) or (not down and not useDown)
    end
    F.ActingEdge = ActingEdge
    button:SetScript("PreClick", function(self, _, down)
        if InCombatLockdown() then return end
        if not ActingEdge(down) then self.lureItem = nil return end
        local action, itemID = F.NextAction()
        SetAction(action, itemID)
        self.lureItem = (action == "lure") and itemID or nil
        if ns.Panel then ns.Panel.ShowFromKey() end
        if action == "choose" and ns.LureChoice then ns.LureChoice.Show() end
    end)
    button:SetScript("PostClick", function(self, _, down)
        if not ActingEdge(down) then return end
        if self.lureItem and not InCombatLockdown() then
            S().lastLure = self.lureItem
            F.skipLure = false
            if ns.LureChoice then ns.LureChoice.Hide() end
        end
    end)
end

---------------------------------------------------------------------------
-- Events
---------------------------------------------------------------------------
-- Is this loot window a catch? The game API can be too slow with auto-loot,
-- so any loot that arrives during the line or up to 3 s after it ends counts as a catch.
local lastFishEnd, lastLootAt = 0, 0
local function IsCatch()
    if ns.Chests and ns.Chests.IsOpening() then return false end -- 1.2: a chest opened from the bags
    if IsFishingLoot and IsFishingLoot() then return true end
    return F.IsChanneling() or (GetTime() - lastFishEnd) < 3
end

local function LogCatch()
    if GetTime() - lastLootAt < 1 then return end -- LOOT_READY then LOOT_OPENED: count once
    if not IsCatch() then return end
    lastLootAt = GetTime()
    Touch() -- first: may start a new session after 5 min without fishing
    F.session.catches = F.session.catches + 1
    -- which pool did this catch come from? (automatic detection, v0.2b)
    local pool = ns.Detection and ns.Detection.OnFishingLoot()
    if pool and pool.spotId and ns.Sync then ns.Sync.MarkDirty(ns.db.spots[pool.spotId]) end -- its loot changed
    -- catch log, used by the loot statistics of v0.3
    local mapID, x, y = ns.Geo.PlayerPos()
    -- 1.3: where the bobber fell (the open water side, for the orange circles)
    local bm, bx, by
    if ns.Detection and ns.Detection.BobberPos then bm, bx, by = ns.Detection.BobberPos() end
    if bm ~= mapID then bx, by = nil, nil end
    local rank, _, mod = F.Skill()
    local _, lureLeft = F.LureState()
    ns.db.catches = ns.db.catches or {}
    local first = true
    for slot = 1, (GetNumLootItems and GetNumLootItems() or 0) do
        local link = GetLootSlotLink and GetLootSlotLink(slot)
        local id = link and tonumber(link:match("item:(%d+)"))
        if id then
            if first then F.session.lastItem = id; first = false end -- "Catch" line of the panel
            local _, _, qty = GetLootSlotInfo(slot)
            table.insert(ns.db.catches, {
                t = time(), i = id, n = qty or 1, m = mapID, x = x, y = y,
                sk = rank and (rank + (mod or 0)) or nil, lu = (lureLeft > 0) and S().lastLure or nil,
                pn = pool and pool.name or nil, f = pool and pool.fam or nil, sp = pool and pool.spotId or nil,
                ly = ns.Layer and ns.Layer.current or nil,
                bx = bx, by = by,
                who = ns.PlayerName(), -- my catches: no "src" (catches shared by other players will have one)
            })
        end
    end
    -- 1.3: a catch outside the pools joins its orange circle (open water sector)
    if not (pool and pool.spotId) and ns.Water then
        local w
        for k = #ns.db.catches, 1, -1 do
            local c = ns.db.catches[k]
            if c.t ~= time() or c.sp then break end
            w = ns.Water.Assign(c) or w
        end
        if w and ns.Sync and ns.Sync.MarkWaterDirty then ns.Sync.MarkWaterDirty(w) end
    end
    while #ns.db.catches > 20000 do table.remove(ns.db.catches, 1) end -- 1.3: 20 000 (was 5 000)
    ns.Fire("FISHING_UPDATE")
end

local ev = CreateFrame("Frame")
ev:RegisterEvent("PLAYER_LOGIN")
ev:RegisterEvent("PLAYER_ENTERING_WORLD")
ev:RegisterEvent("PLAYER_LOGOUT")
ev:RegisterEvent("PLAYER_REGEN_ENABLED")
ev:RegisterEvent("UNIT_SPELLCAST_CHANNEL_START")
ev:RegisterEvent("UNIT_SPELLCAST_CHANNEL_STOP")
ev:RegisterEvent("UNIT_SPELLCAST_FAILED")
ev:RegisterEvent("LOOT_OPENED")
ev:RegisterEvent("LOOT_READY")
ev:RegisterEvent("UNIT_INVENTORY_CHANGED")
ev:SetScript("OnEvent", function(_, event, unit, _, spellID)
    if event == "PLAYER_LOGIN" then
        ns.db.state = ns.db.state or {}
        F.RestoreInteractCVars() -- in case the game closed while fishing
        CreateButton()
        LoadSession()
        F.ApplyBinding()
    elseif event == "PLAYER_ENTERING_WORLD" then
        -- unit = isInitialLogin: a new connection starts a new session (a /reload keeps it)
        if unit == true then F.NewSession(true) end
    elseif event == "PLAYER_LOGOUT" then
        F.RestoreInteractCVars()
    elseif event == "PLAYER_REGEN_ENABLED" then
        if pendingBinding then F.ApplyBinding() end
    elseif event == "UNIT_SPELLCAST_CHANNEL_START" and unit == "player" and IsFishingSpell(spellID) then
        -- 1.3: fishing without the one-key fishing: tell once how to choose the key
        if not S().key and not ns.db.state.keyTipShown and ns.IsEnabled() then
            ns.db.state.keyTipShown = true
            ns.Print(L.TIP_FISH_KEY)
        end
        Touch() -- first: may start a new session after 5 min without fishing
        F.session.casts = F.session.casts + 1
        local st = ns.db.stats
        st.casts = (st.casts or 0) + 1
        local zone = ns.Geo.PlayerPos()
        if zone then
            st.zoneCasts = st.zoneCasts or {}
            st.zoneCasts[zone] = (st.zoneCasts[zone] or 0) + 1
        end
        Touch()
        ApplyInteractCVars()
        F.ApplyBinding()
        if ns.Panel then ns.Panel.Show() end
        ns.Fire("FISHING_UPDATE")
    elseif event == "UNIT_SPELLCAST_CHANNEL_STOP" and unit == "player" then
        if IsFishingSpell(spellID) or spellID == nil then lastFishEnd = GetTime() end
        F.ApplyBinding()
        ns.Fire("FISHING_UPDATE")
    elseif event == "UNIT_SPELLCAST_FAILED" and unit == "player" and IsFishingSpell(spellID) then
        if ns.Panel then ns.Panel.OnCastFailed() end
    elseif event == "LOOT_OPENED" or event == "LOOT_READY" then
        LogCatch()
    elseif event == "UNIT_INVENTORY_CHANGED" and unit == "player" then
        ns.Fire("FISHING_UPDATE")
    end
end)

ns.On("REFRESH", function() if button then F.ApplyBinding() end end)
