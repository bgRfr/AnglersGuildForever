-- Angler's Guild - logo button on the world map (drag it anywhere on the map)
local ADDON, ns = ...
local L = ns.L

local MB = {}
ns.MapButton = MB
local button

-- Default position: bottom-left corner of the map (fractions of the map size)
local DEFAULT_X, DEFAULT_Y = 0.03, 0.95

local function Place()
    if not button then return end
    local parent = button:GetParent()
    local w, h = parent:GetWidth(), parent:GetHeight()
    if not w or w == 0 then return end
    local pos = ns.db.settings.worldmap.button
    local fx, fy = pos.x or DEFAULT_X, pos.y or DEFAULT_Y
    button:ClearAllPoints()
    button:SetPoint("CENTER", parent, "TOPLEFT", fx * w, -fy * h)
end

function MB.ResetPosition()
    local pos = ns.db.settings.worldmap.button
    pos.x, pos.y = nil, nil
    Place()
end

function MB.Update()
    if not button then return end
    local s = ns.db.settings
    button:SetShown(s.enabled)
    local on = s.worldmap.show
    button.Icon:SetDesaturated(not on)
    button.Icon:SetAlpha(on and 1 or 0.55)
    if not button.dragging then Place() end
end

-- Follows the cursor while dragging, clamped inside the map.
local function DragUpdate(self)
    local parent = self:GetParent()
    local scale = parent:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    local left, top = parent:GetLeft(), parent:GetTop()
    local w, h = parent:GetWidth(), parent:GetHeight()
    if not (left and top and w > 0 and h > 0) then return end
    local x = math.min(w - 15, math.max(15, cx / scale - left))
    local y = math.min(h - 15, math.max(15, top - cy / scale))
    local pos = ns.db.settings.worldmap.button
    pos.x, pos.y = x / w, y / h
    Place()
end

function MB.Create()
    if button or not WorldMapFrame then return end
    local parent = (WorldMapFrame.GetCanvasContainer and WorldMapFrame:GetCanvasContainer())
        or WorldMapFrame.ScrollContainer or WorldMapFrame
    button = CreateFrame("Button", "OndursShoalsMapButton", parent)
    button:SetSize(30, 30)
    button:SetFrameStrata("HIGH")
    button:SetFrameLevel(parent:GetFrameLevel() + 50)

    button.Icon = button:CreateTexture(nil, "ARTWORK")
    button.Icon:SetAllPoints()
    button.Icon:SetTexture(ns.MEDIA .. "logo")

    local hl = button:CreateTexture(nil, "HIGHLIGHT")
    hl:SetAllPoints()
    hl:SetTexture(ns.MEDIA .. "ring")
    hl:SetVertexColor(1, 0.85, 0.3, 0.8)

    button:RegisterForClicks("LeftButtonUp", "RightButtonUp")
    button:RegisterForDrag("LeftButton")
    button:SetScript("OnDragStart", function(self)
        self.dragging = true
        GameTooltip:Hide()
        self:SetScript("OnUpdate", DragUpdate)
    end)
    button:SetScript("OnDragStop", function(self)
        self:SetScript("OnUpdate", nil)
        self.dragging = false
        self.dragEnd = GetTime()
    end)
    button:SetScript("OnClick", function(self, btn)
        if self.dragEnd and GetTime() - self.dragEnd < 0.2 then return end -- end of a drag, not a click
        if btn == "RightButton" then
            ns.Menus.ButtonMenu(self)
        else
            local w = ns.db.settings.worldmap
            w.show = not w.show
            ns.Refresh()
        end
    end)
    button:SetScript("OnEnter", function(self)
        if self.dragging then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(L.ADDON_NAME, 0.2, 0.8, 0.67)
        GameTooltip:AddLine(L.BTN_TOOLTIP_L, 1, 1, 1)
        GameTooltip:AddLine(L.BTN_TOOLTIP_R, 1, 1, 1)
        GameTooltip:AddLine(L.BTN_TOOLTIP_DRAG, 1, 1, 1)
        GameTooltip:AddLine(L.BTN_TOOLTIP_SHIFT, 0.7, 0.7, 0.7, true)
        if ns.Search.active then
            GameTooltip:AddLine(L.SEARCH_ACTIVE:format(ns.Search.active.label), 1, 0.82, 0.2)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    parent:HookScript("OnSizeChanged", function() MB.Update() end)
    MB.Update()
end
