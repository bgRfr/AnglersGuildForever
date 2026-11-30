-- Angler's Guild - "Go there" / "Stop tracking": a waypoint towards a spot
-- 1. the game's map pin (if this client allows it), tracked on screen
-- 2. otherwise TomTom if installed
-- 3. otherwise the map opens on the spot, highlighted
-- Later (1.0): a smart itinerary on the map and the minimap.
local ADDON, ns = ...
local L = ns.L

local T = {}
ns.Travel = T
T.spotId = nil -- spot currently tracked
local tomtomUid

local function Title(spot)
    return spot.tname or L["FAM_" .. (spot.fam or "fish") .. "_LONG"]
end

function T.IsTracking(spot)
    return spot ~= nil and T.spotId == spot.id
end

function T.Stop(silent)
    if C_Map and C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end
    if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
        pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, false)
    end
    if tomtomUid and TomTom and TomTom.RemoveWaypoint then pcall(TomTom.RemoveWaypoint, TomTom, tomtomUid) end
    tomtomUid = nil
    local was = T.spotId
    T.spotId = nil
    if was and not silent then ns.Print(L.TRAVEL_STOP) end
    ns.Fire("TRAVEL_CHANGED")
end

function T.GoTo(spot)
    if not spot then return end
    local done = false
    if C_Map and C_Map.SetUserWaypoint and UiMapPoint and UiMapPoint.CreateFromCoordinates then
        local can = not C_Map.CanSetUserWaypointOnMap or C_Map.CanSetUserWaypointOnMap(spot.m)
        if can then
            local ok = pcall(C_Map.SetUserWaypoint, UiMapPoint.CreateFromCoordinates(spot.m, spot.x, spot.y))
            if ok then
                if C_SuperTrack and C_SuperTrack.SetSuperTrackedUserWaypoint then
                    pcall(C_SuperTrack.SetSuperTrackedUserWaypoint, true)
                end
                done = true
            end
        end
    end
    if not done and TomTom and TomTom.AddWaypoint then
        local ok, uid = pcall(TomTom.AddWaypoint, TomTom, spot.m, spot.x, spot.y, { title = Title(spot), persistent = false })
        if ok then tomtomUid, done = uid, true end
    end
    -- always: the spot highlighted, and the map opened on its zone, centred and zoomed on it
    ns.Search.Apply(ns.Data.ZoneName(spot.m), { [spot.id] = true })
    T.ShowOnMap(spot)
    T.spotId = done and spot.id or nil
    ns.Print(L.TRAVEL_MSG:format(Title(spot), ns.Data.ZoneName(spot.m), spot.x * 100, spot.y * 100,
        done and L.TRAVEL_PIN or L.TRAVEL_MAP))
    ns.Fire("TRAVEL_CHANGED")
end

-- Opens the world map (or uses it if already open) on the zone of the spot, centred and zoomed on it
function T.ShowOnMap(spot, again)
    local map = WorldMapFrame
    if not map then return end
    -- the game options (and the Escape menu) stay above everything: the map would open behind them.
    -- They are closed first, then the map opens a moment later.
    local blocking = false
    for _, f in ipairs({ _G.SettingsPanel, _G.InterfaceOptionsFrame, _G.GameMenuFrame }) do
        if f and f.IsShown and f:IsShown() then
            blocking = true
            if HideUIPanel then pcall(HideUIPanel, f) end
            if f:IsShown() then pcall(f.Hide, f) end
        end
    end
    if blocking and not again and C_Timer and C_Timer.After then
        C_Timer.After(0.1, function() T.ShowOnMap(spot, true) end)
        return
    end
    if not map:IsShown() then
        if ToggleWorldMap then pcall(ToggleWorldMap) else pcall(ShowUIPanel, map) end
    end
    if map.GetMapID and map:GetMapID() ~= spot.m then pcall(map.SetMapID, map, spot.m) end
    local function frame()
        if map.PanAndZoomTo then
            pcall(map.PanAndZoomTo, map, spot.x, spot.y)
        elseif map.ScrollContainer then
            local sc = map.ScrollContainer
            if sc.SetZoomTarget and sc.GetScaleForMaxZoom then pcall(sc.SetZoomTarget, sc, sc:GetScaleForMaxZoom()) end
            if sc.SetPanTarget then pcall(sc.SetPanTarget, sc, spot.x, spot.y) end
        end
    end
    T.Arrange()
    -- once the map has drawn its new zone
    if C_Timer and C_Timer.After then C_Timer.After(0.05, frame) else frame() end
end

-- 1.3.4: "Go there" from one of our windows (options, journal, search) with the spot sheet stuck to it:
-- that window goes to the top left of the screen, the sheet on its right, the map below the sheet,
-- so that all three can be seen. Never in combat; not when the map is maximised.
function T.Arrange()
    local sheet = ns.SpotSheet and ns.SpotSheet.frame
    local host = ns.SpotSheet and ns.SpotSheet.dockHost
    local map = WorldMapFrame
    if not (sheet and host and map) or not sheet:IsShown() or InCombatLockdown() then return end
    if ns.db.settings.autoArrange == false then return end -- the player places the windows himself
    local ours = host == _G.OndursShoalsOptionsWindow or host == _G.OndursShoalsJournal or host == _G.OndursShoalsSearchFrame
    if not ours then return end
    pcall(function()
        host:ClearAllPoints()
        host:SetPoint("TOPLEFT", UIParent, "TOPLEFT", 12, -12)
    end)
    if map.IsMaximized and map:IsMaximized() then return end
    pcall(function()
        map:ClearAllPoints()
        map:SetPoint("TOPLEFT", sheet, "BOTTOMLEFT", -60, -4)
        if map.SetClampedToScreen then map:SetClampedToScreen(true) end
    end)
end

function T.Toggle(spot)
    if T.IsTracking(spot) then T.Stop() else T.GoTo(spot) end
end

-- The pin removed from the map by the player: no longer tracking
local ev = CreateFrame("Frame")
ev:RegisterEvent("USER_WAYPOINT_UPDATED")
ev:SetScript("OnEvent", function()
    if T.spotId and C_Map and C_Map.HasUserWaypoint and not C_Map.HasUserWaypoint() and not tomtomUid then
        T.spotId = nil
        ns.Fire("TRAVEL_CHANGED")
    end
end)
