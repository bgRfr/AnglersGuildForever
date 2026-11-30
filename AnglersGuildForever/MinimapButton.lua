-- Angler's Guild - logo button on the minimap edge (drag it around the minimap)
local ADDON, ns = ...
local L = ns.L

local MMB = {}
ns.MinimapButton = MMB
local button

-- Places the button on the edge of a round or square minimap.
local function Place()
    if not button then return end
    local angle = math.rad(ns.db.settings.minimap.buttonAngle or 200)
    local x, y = math.cos(angle), math.sin(angle)
    local w = Minimap:GetWidth() / 2 + 5
    local h = Minimap:GetHeight() / 2 + 5
    local square = GetMinimapShape and GetMinimapShape() == "SQUARE"
    if square then
        -- project on the square border
        local m = math.max(math.abs(x), math.abs(y))
        x, y = x / m * w, y / m * h
    else
        x, y = x * w, y * h
    end
    button:ClearAllPoints()
    button:SetPoint("CENTER", Minimap, "CENTER", x, y)
end

function MMB.ResetPosition()
    ns.db.settings.minimap.buttonAngle = ns.DEFAULTS.minimap.buttonAngle
    Place()
end

function MMB.Update()
    if not button then return end
    local s = ns.db.settings
    button:SetShown(s.enabled and s.minimap.button)
    local on = s.worldmap.show or s.minimap.show
    button.Icon:SetDesaturated(not on)
    Place()
end

local function DragUpdate()
    local mx, my = Minimap:GetCenter()
    local scale = Minimap:GetEffectiveScale()
    local cx, cy = GetCursorPosition()
    cx, cy = cx / scale, cy / scale
    ns.db.settings.minimap.buttonAngle = math.deg(math.atan2(cy - my, cx - mx)) % 360
    Place()
end

local function Create()
    if button then return end
    button = CreateFrame("Button", "OndursShoalsMinimapButton", Minimap)
    button:SetSize(31, 31)
    button:SetFrameStrata("MEDIUM")
    button:SetFrameLevel(Minimap:GetFrameLevel() + 8)

    local bg = button:CreateTexture(nil, "BACKGROUND")
    bg:SetSize(22, 22)
    bg:SetPoint("CENTER")
    bg:SetTexture("Interface\\Minimap\\UI-Minimap-Background")
    button.Icon = button:CreateTexture(nil, "ARTWORK")
    button.Icon:SetSize(21, 21)
    button.Icon:SetPoint("CENTER")
    button.Icon:SetTexture(ns.MEDIA .. "logo")
    local border = button:CreateTexture(nil, "OVERLAY")
    border:SetSize(52, 52)
    border:SetPoint("TOPLEFT")
    border:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
    button:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")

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
        if self.dragEnd and GetTime() - self.dragEnd < 0.2 then return end
        if btn == "RightButton" then
            ns.Menus.ButtonMenu(self)
        else
            -- show / hide every circle (map + minimap) at once
            local s = ns.db.settings
            local on = not (s.worldmap.show or s.minimap.show)
            s.worldmap.show, s.minimap.show = on, on
            ns.Refresh()
        end
    end)
    button:SetScript("OnEnter", function(self)
        if self.dragging then return end
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(L.ADDON_NAME, 0.2, 0.8, 0.67)
        GameTooltip:AddLine(L.MMB_TOOLTIP_L, 1, 1, 1)
        GameTooltip:AddLine(L.BTN_TOOLTIP_R, 1, 1, 1)
        GameTooltip:AddLine(L.MMB_TOOLTIP_DRAG, 1, 1, 1)
        if ns.Search.active then
            GameTooltip:AddLine(L.SEARCH_ACTIVE:format(ns.Search.active.label), 1, 0.82, 0.2)
        end
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    Minimap:HookScript("OnSizeChanged", Place)
    MMB.Update()
end

ns.On("LOGIN", Create)
ns.On("REFRESH", MMB.Update)
