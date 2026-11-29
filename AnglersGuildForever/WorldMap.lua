-- Angler's Guild - circles on the Blizzard world map (data provider + pins)
local ADDON, ns = ...
local L = ns.L
local Data, Geo, Look = ns.Data, ns.Geo, ns.Look

local TEMPLATE = "OndursShoalsMapPinTemplate"
local WM = {}
ns.WorldMap = WM

---------------------------------------------------------------------------
-- Projection of a spot (stored on its zone map) onto the map being viewed
---------------------------------------------------------------------------
local rectCache = {}

local function GetRect(child, parent)
    local key = child .. ":" .. parent
    local r = rectCache[key]
    if r == nil then
        r = false
        if C_Map.GetMapRectOnMap then
            local ok, minX, maxX, minY, maxY = pcall(C_Map.GetMapRectOnMap, child, parent)
            if ok and minX and maxX and maxX > minX and maxY > minY then
                r = { minX, maxX, minY, maxY }
            end
        end
        rectCache[key] = r
    end
    return r or nil
end

-- World-coordinates fallback: inverse of the map basis.
local function FromWorld(mapID, inst, wx, wy)
    local b = Geo.GetBasis(mapID)
    if not b or b.inst ~= inst then return nil end
    local dx, dy = wx - b.ox, wy - b.oy
    local det = b.ux * b.vy - b.vx * b.uy
    if det == 0 then return nil end
    local x = (dx * b.vy - dy * b.vx) / det
    local y = (b.ux * dy - b.uy * dx) / det
    return x, y
end

function WM.Project(fromMap, x, y, toMap)
    if fromMap == toMap then return x, y end
    local r = GetRect(fromMap, toMap) -- spot map inside the viewed map
    if r then
        return r[1] + x * (r[2] - r[1]), r[3] + y * (r[4] - r[3])
    end
    r = GetRect(toMap, fromMap) -- viewed map is a part of the spot map
    if r then
        return (x - r[1]) / (r[2] - r[1]), (y - r[3]) / (r[4] - r[3])
    end
    local inst, wx, wy = Geo.WorldPos(fromMap, x, y)
    if inst then return FromWorld(toMap, inst, wx, wy) end
    return nil
end

---------------------------------------------------------------------------
-- Pin
---------------------------------------------------------------------------
OndursShoalsMapPinMixin = CreateFromMixins(MapCanvasPinMixin)
local Pin = OndursShoalsMapPinMixin

function Pin:OnLoad()
    if self.UseFrameLevelType then
        pcall(self.UseFrameLevelType, self, "PIN_FRAME_LEVEL_AREA_POI")
    end
    Look.Build(self)
end

-- The map lets right-clicks go "through" pins so they zoom out the map.
-- Our circles keep their clicks for themselves (menu on Shift + left / right-click).
function Pin:CheckMouseButtonPassthrough() end

local function KeepClicks(pin)
    if pin.SetPassThroughButtons and not InCombatLockdown() then
        pcall(pin.SetPassThroughButtons, pin)
    end
    if pin.SetMouseClickEnabled then pcall(pin.SetMouseClickEnabled, pin, true) end
    if pin.SetPropagateMouseClicks then pcall(pin.SetPropagateMouseClicks, pin, false) end
end

function Pin:OnAcquired(spot, x, y, mode)
    self.spot = spot
    self.mode = mode
    KeepClicks(self)
    local w = ns.db.settings.worldmap
    if self.SetScalingLimits then
        if mode == "dot" then
            self:SetScalingLimits(1, 1, 1)
        else
            self:SetScalingLimits(1, w.zoomMin, w.zoomMax)
        end
    end
    Look.Apply(self, spot, mode, w)
    self:SetPosition(x, y)
    if self.ApplyCurrentScale then self:ApplyCurrentScale() end
end

function Pin:OnReleased()
    self.spot = nil
end

-- All our pins currently under the mouse (several circles can overlap).
local function PinsUnderMouse(map)
    local list = {}
    for pin in map:EnumeratePinsByTemplate(TEMPLATE) do
        if pin:IsShown() and pin:IsMouseOver() and pin.spot then
            table.insert(list, pin)
        end
    end
    return list
end

function Pin:OnMouseEnter()
    local pins = PinsUnderMouse(self:GetMap())
    if #pins == 0 then pins = { self } end
    GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
    if #pins == 1 then
        Look.TooltipLines(GameTooltip, pins[1].spot, false)
    else
        GameTooltip:AddLine(L.SEVERAL_SPOTS:format(#pins), 1, 0.82, 0)
        for _, p in ipairs(pins) do Look.TooltipLines(GameTooltip, p.spot, true) end
    end
    GameTooltip:AddLine(" ")
    if self.mode == "dot" then
        GameTooltip:AddLine(L.HINT_LEFT_DOT, 0.4, 0.8, 1)
    end
    if self.mode ~= "dot" then GameTooltip:AddLine(L.HINT_SHEET, 0.4, 0.8, 1) end
    GameTooltip:AddLine(L.HINT_RIGHT, 0.4, 0.8, 1)
    GameTooltip:AddLine(L.HINT_ADD, 0.6, 0.6, 0.6)
    GameTooltip:Show()
end

function Pin:OnMouseLeave()
    GameTooltip:Hide()
end

-- The map framework may call any of these depending on the client version;
-- they all funnel into HandleClick, de-duplicated.
local lastClick = 0
function Pin:HandleClick(button)
    local now = GetTime()
    if now - lastClick < 0.05 then return end
    lastClick = now
    if not self.spot then return end
    if WM.moving then -- placing a moved circle on top of another one
        local map = self:GetMap()
        local spot = WM.moving
        WM.moving = nil
        if button == "LeftButton" then
            local x, y = map:GetNormalizedCursorPosition()
            local zoneID, zx, zy = WM.ToZone(map:GetMapID(), x, y)
            if zoneID then Data.MoveTo(spot, zoneID, zx, zy); ns.Print(L.MSG_MOVED) end
        else
            ns.Print(L.MSG_MOVE_CANCEL)
        end
        return
    end
    local wantsMenu = (button == "LeftButton" and IsShiftKeyDown())
        or (button == "RightButton" and not IsShiftKeyDown())
    if wantsMenu then
        -- the circle that was clicked first, then the other circles under the mouse (not the orange ones)
        local spots = {}
        if not self.spot.water then table.insert(spots, self.spot) end
        for _, p in ipairs(PinsUnderMouse(self:GetMap())) do
            if p.spot ~= self.spot and not p.spot.water then table.insert(spots, p.spot) end
        end
        if #spots > 0 then ns.Menus.SpotMenu(self, spots) end
    elseif button == "RightButton" then
        -- Shift + right-click on a circle: same as on the map (add a pool here)
        local map = self:GetMap()
        local x, y = map:GetNormalizedCursorPosition()
        if x then ns.Menus.AddHereMenu(map, map:GetMapID(), x, y) end
    elseif button == "LeftButton" and self.mode == "dot" then
        self:GetMap():SetMapID(self.spot.m)
    elseif button == "LeftButton" then
        ns.SpotSheet.Toggle(self.spot)
    end
end
function Pin:OnMouseUp(button, upInside)
    if upInside == false then return end
    self:HandleClick(button)
end
function Pin:OnClick(button) self:HandleClick(button) end
function Pin:OnMouseClickAction(button) self:HandleClick(button) end

---------------------------------------------------------------------------
-- Data provider
---------------------------------------------------------------------------
local Provider = CreateFromMixins(MapCanvasDataProviderMixin)
WM.provider = Provider

function Provider:RemoveAllData()
    self:GetMap():RemoveAllPinsByTemplate(TEMPLATE)
end

function Provider:OnMapChanged()
    self:RefreshAllData()
end

function Provider:RefreshAllData()
    self:RemoveAllData()
    self.expected, self.mapID = 0, self:GetMap():GetMapID()
    if not ns.IsEnabled() then return end
    local s = ns.db.settings
    if not s.worldmap.show then return end
    local map = self:GetMap()
    local mapID = map:GetMapID()
    if not mapID then return end

    local info = C_Map.GetMapInfo(mapID)
    local mapType = info and info.mapType
    local T = Enum and Enum.UIMapType
    local mode = "ring"
    if T and mapType then
        if mapType < T.Continent then return end -- world / cosmic: nothing
        if mapType == T.Continent then
            if not s.worldmap.continentDots then return end
            mode = "dot"
        end
    end

    local count = 0
    for _, spot in Data.All() do
        local status = Data.Status(spot)
        if Data.IsVisible(spot) and (status ~= "deleted" or (s.showDeleted and mode == "ring")) then
            local x, y = WM.Project(spot.m, spot.x, spot.y, mapID)
            if x and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
                map:AcquirePin(TEMPLATE, spot, x, y, mode)
                count = count + 1
            end
        end
    end
    -- 1.3: orange circles (open water), on zone maps only
    if mode == "ring" and ns.Water and s.worldmap.water ~= false then
        local pos = ns.Water.DisplayPositions()
        for id, w in pairs(ns.Water.All()) do
            if ns.Water.Visible(w) then
                local p = pos[id] or { w.x, w.y } -- out in the water, clear of the pools
                local x, y = WM.Project(w.m, p[1], p[2], mapID)
                if x and x >= 0 and x <= 1 and y >= 0 and y <= 1 then
                    map:AcquirePin(TEMPLATE, w, x, y, mode)
                    count = count + 1
                end
            end
        end
    end
    self.expected = count
    local msg = ("world map %d: %d pins (%s)"):format(mapID, count, mode)
    if msg ~= self.lastDebug then ns.Debug(msg); self.lastDebug = msg end
end

---------------------------------------------------------------------------
-- Shift + right-click on the map: add a pool there
---------------------------------------------------------------------------
-- "Move this circle": the next click on the map places it (right-click = cancel)
WM.moving = nil
function WM.StartMove(spot)
    WM.moving = spot
    ns.Print(L.MSG_MOVE)
end

local function CanvasClick(map, button)
    if WM.moving then
        local spot = WM.moving
        WM.moving = nil
        if button == "LeftButton" then
            local x, y = map:GetNormalizedCursorPosition()
            local zoneID, zx, zy = WM.ToZone(map:GetMapID(), x or 0, y or 0)
            if zoneID then
                Data.MoveTo(spot, zoneID, zx, zy)
                ns.Print(L.MSG_MOVED)
            else
                ns.Print(L.MSG_NO_ZONE)
            end
        else
            ns.Print(L.MSG_MOVE_CANCEL)
        end
        return true
    end
    if not (IsShiftKeyDown() and ns.IsEnabled()) then return false end
    if button ~= "RightButton" then return false end
    local x, y = map:GetNormalizedCursorPosition()
    if not (x and y) then return false end
    ns.Menus.AddHereMenu(map, map:GetMapID(), x, y)
    return true
end

-- Converts a point of the viewed map into (zone mapID, x, y).
function WM.ToZone(mapID, x, y)
    local info = C_Map.GetMapInfo(mapID)
    local T = Enum and Enum.UIMapType
    if info and T and info.mapType and info.mapType <= T.Continent then
        local zone = C_Map.GetMapInfoAtPosition and C_Map.GetMapInfoAtPosition(mapID, x, y)
        if not zone or zone.mapID == mapID then return nil end
        local zx, zy = WM.Project(mapID, x, y, zone.mapID)
        if not zx then return nil end
        return zone.mapID, zx, zy
    end
    return mapID, x, y
end

---------------------------------------------------------------------------
-- Setup
---------------------------------------------------------------------------
local installed = false
local function Install()
    if installed or not WorldMapFrame then return end
    installed = true
    WorldMapFrame:AddDataProvider(Provider)
    WorldMapFrame:HookScript("OnHide", function() WM.moving = nil end)
    if WorldMapFrame.AddCanvasClickHandler then
        WorldMapFrame:AddCanvasClickHandler(CanvasClick, 1000)
    end
    if ns.MapButton then ns.MapButton.Create() end

    -- Banner at the top of the map while a search is active (click = clear it)
    local parent = (WorldMapFrame.GetCanvasContainer and WorldMapFrame:GetCanvasContainer()) or WorldMapFrame
    local banner = CreateFrame("Button", nil, parent, "BackdropTemplate")
    banner:SetSize(260, 22)
    banner:SetPoint("TOP", parent, "TOP", 0, -6)
    banner:SetFrameLevel(parent:GetFrameLevel() + 60)
    banner:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
    banner:SetBackdropColor(0.05, 0.06, 0.08, 0.85)
    banner:SetBackdropBorderColor(1, 0.82, 0.2, 0.8)
    banner.text = banner:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    banner.text:SetPoint("CENTER")
    banner:SetScript("OnClick", function() ns.Search.Clear() end)
    banner:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
        GameTooltip:AddLine(L.SEARCH_BANNER_TT, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    banner:SetScript("OnLeave", function() GameTooltip:Hide() end)
    WM.banner = banner
    WM.UpdateBanner()

    -- Safety net: some zoom / map changes clear our circles without telling the addon.
    -- While the map is open, if circles are missing (or the map changed), draw them again.
    if hooksecurefunc and WorldMapFrame.OnMapChanged then
        hooksecurefunc(WorldMapFrame, "OnMapChanged", function()
            if C_Timer then C_Timer.After(0, function() Provider:RefreshAllData() end) end
        end)
    end
    local watch = CreateFrame("Frame", nil, WorldMapFrame)
    local elapsed = 0
    watch:SetScript("OnUpdate", function(_, dt)
        elapsed = elapsed + dt
        if elapsed < 0.4 then return end
        elapsed = 0
        if not (WorldMapFrame:IsShown() and Provider:GetMap()) then return end
        local map = Provider:GetMap()
        if Provider.mapID ~= map:GetMapID() then Provider:RefreshAllData() return end
        if (Provider.expected or 0) > 0 then
            local n = 0
            for pin in map:EnumeratePinsByTemplate(TEMPLATE) do
                if pin:IsShown() then n = n + 1 end
            end
            if n < Provider.expected then
                ns.Debug("world map: %d/%d circles left, redrawing", n, Provider.expected)
                Provider:RefreshAllData()
            end
        end
    end)
    ns.Debug("world map provider installed")
end

function WM.UpdateBanner()
    local b = WM.banner
    if not b then return end
    local a = ns.Search and ns.Search.active
    if a and ns.IsEnabled() then
        b.text:SetText(ns.ICON_SEARCH .. " " .. L.SEARCH_ACTIVE:format(a.label) .. "   " .. ns.CROSS_ICON)
        b:SetWidth(math.max(200, b.text:GetStringWidth() + 30))
        b:Show()
    else
        b:Hide()
    end
end

ns.On("LOGIN", Install)
ns.On("REFRESH", function() WM.UpdateBanner() end)
ns.On("REFRESH", function()
    if installed and WorldMapFrame:IsShown() then Provider:RefreshAllData() end
    if ns.MapButton then ns.MapButton.Update() end
end)

-- Older clients load the world map on demand.
local f = CreateFrame("Frame")
f:RegisterEvent("ADDON_LOADED")
f:SetScript("OnEvent", function(_, _, name)
    if name == "Blizzard_WorldMap" and ns.db then Install() end
end)
