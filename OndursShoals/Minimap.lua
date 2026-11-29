-- Angler's Guild - circles on the minimap
local ADDON, ns = ...
local L = ns.L
local Data, Geo, Look = ns.Data, ns.Geo, ns.Look

local MM = {}
ns.Minimap = MM

-- Diameter of the minimap in yards for each zoom level (same values as the game).
local MINIMAP_YARDS = {
    indoor  = { [0] = 300, [1] = 240, [2] = 180, [3] = 120, [4] = 80, [5] = 50 },
    outdoor = { [0] = 466 + 2 / 3, [1] = 400, [2] = 333 + 1 / 3, [3] = 266 + 2 / 3, [4] = 200, [5] = 133 + 1 / 3 },
}

local icons, used = {}, 0
local candidates, candInst = nil, nil

local function OnEnter(self)
    if not self.spot then return end
    GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
    Look.TooltipLines(GameTooltip, self.spot, false)
    GameTooltip:Show()
end

local function GetIcon(i)
    local f = icons[i]
    if not f then
        f = CreateFrame("Frame", nil, Minimap)
        f:SetFrameStrata(Minimap:GetFrameStrata())
        f:SetFrameLevel(Minimap:GetFrameLevel() + 5)
        Look.Build(f)
        f:EnableMouse(true)
        if f.SetPassThroughButtons then
            pcall(f.SetPassThroughButtons, f, "LeftButton", "RightButton")
        end
        f:SetScript("OnEnter", OnEnter)
        f:SetScript("OnLeave", function() GameTooltip:Hide() end)
        icons[i] = f
    end
    return f
end

local function HideFrom(n)
    for i = n, #icons do icons[i]:Hide() end
end

-- Spots of the current continent with their world position (rebuilt on change).
local function BuildCandidates(inst)
    candidates, candInst = {}, inst
    for _, spot in Data.All() do
        local i, wx, wy = Geo.WorldPos(spot.m, spot.x, spot.y)
        if i == inst and Data.IsVisible(spot) then
            table.insert(candidates, { spot = spot, wx = wx, wy = wy })
        end
    end
end

local function Update()
    local s = ns.db and ns.db.settings
    if not s or not s.enabled or not s.minimap.show then HideFrom(1) return end

    local mapID, x, y = Geo.PlayerPos()
    if not mapID then HideFrom(1) return end
    local inst, pwx, pwy = Geo.WorldPos(mapID, x, y)
    if not inst then HideFrom(1) return end
    if not candidates or candInst ~= inst then BuildCandidates(inst) end

    local zoom = Minimap:GetZoom() or 0
    local diameter = (IsIndoors and IsIndoors() and MINIMAP_YARDS.indoor or MINIMAP_YARDS.outdoor)[zoom] or 466
    local radiusYards = diameter / 2
    local radiusPx = Minimap:GetWidth() / 2
    local scale = radiusPx / radiusYards

    local rotate = GetCVar("rotateMinimap") == "1"
    local facing = rotate and GetPlayerFacing and GetPlayerFacing() or 0
    local cosA, sinA = math.cos(-facing), math.sin(-facing)
    local square = GetMinimapShape and GetMinimapShape() == "SQUARE"

    local size = s.minimap.size
    local limit = radiusPx - size / 2
    local opts = { size = size, fillAlpha = s.minimap.fillAlpha, ringAlpha = 0.95, showIcon = true }
    local n = 0
    local maxYards = radiusYards * 1.5

    for _, c in ipairs(candidates) do
        local spot = c.spot
        if Data.Status(spot) ~= "deleted" or s.showDeleted then
            local dwx, dwy = c.wx - pwx, c.wy - pwy
            if math.abs(dwx) < maxYards and math.abs(dwy) < maxYards then
                local east, south = Geo.ToEastSouth(mapID, dwx, dwy)
                if east then
                    local px, py = east * scale, -south * scale
                    if rotate then
                        px, py = px * cosA - py * sinA, px * sinA + py * cosA
                    end
                    local inside
                    if square then
                        inside = math.abs(px) <= limit and math.abs(py) <= limit
                    else
                        inside = (px * px + py * py) <= limit * limit
                    end
                    if inside then
                        n = n + 1
                        local f = GetIcon(n)
                        if f.spot ~= spot or f.status ~= Data.Status(spot) or f.size ~= size then
                            Look.Apply(f, spot, "ring", opts)
                            f.spot, f.status, f.size = spot, Data.Status(spot), size
                        end
                        f:ClearAllPoints()
                        f:SetPoint("CENTER", Minimap, "CENTER", px, py)
                        f:Show()
                    end
                end
            end
        end
    end
    HideFrom(n + 1)
end

local driver = CreateFrame("Frame")
local elapsed = 0
driver:SetScript("OnUpdate", function(_, dt)
    elapsed = elapsed + dt
    if elapsed < 0.05 then return end
    elapsed = 0
    Update()
end)

ns.On("REFRESH", function()
    candidates = nil
    for _, f in ipairs(icons) do f.spot = nil end
end)
