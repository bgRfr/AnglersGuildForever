-- Ondur's Shoals - "Go there": a waypoint towards a spot
-- 1. the game's map pin (if this client allows it), tracked on screen
-- 2. otherwise TomTom if installed
-- 3. otherwise the map opens on the spot, highlighted
local ADDON, ns = ...
local L = ns.L

local T = {}
ns.Travel = T

local function Title(spot)
    return spot.tname or L["FAM_" .. (spot.fam or "fish") .. "_LONG"]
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
        local ok = pcall(TomTom.AddWaypoint, TomTom, spot.m, spot.x, spot.y, { title = Title(spot), persistent = false })
        done = ok
    end
    -- always: the spot highlighted on the map
    ns.Search.Apply(ns.Data.ZoneName(spot.m), { [spot.id] = true })
    if not done then
        if not WorldMapFrame:IsShown() then
            if ToggleWorldMap then pcall(ToggleWorldMap) else pcall(ShowUIPanel, WorldMapFrame) end
        end
        pcall(WorldMapFrame.SetMapID, WorldMapFrame, spot.m)
    end
    ns.Print(L.TRAVEL_MSG:format(Title(spot), ns.Data.ZoneName(spot.m), spot.x * 100, spot.y * 100,
        done and L.TRAVEL_PIN or L.TRAVEL_MAP))
end
