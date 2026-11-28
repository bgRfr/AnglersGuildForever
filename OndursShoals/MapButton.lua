-- Ondur's Shoals - small logo button on the world map
local ADDON, ns = ...
local L = ns.L

local MB = {}
ns.MapButton = MB
local button

local function Anchor()
    if not button then return end
    local corner = ns.db.settings.worldmap.buttonCorner or "TOPRIGHT"
    local parent = button:GetParent()
    local ox = corner:find("LEFT") and 8 or -8
    local oy = corner:find("TOP") and -8 or 8
    button:ClearAllPoints()
    button:SetPoint(corner, parent, corner, ox, oy)
end

function MB.Update()
    if not button then return end
    local s = ns.db.settings
    button:SetShown(s.enabled)
    local on = s.worldmap.show
    button.Icon:SetDesaturated(not on)
    button.Icon:SetAlpha(on and 1 or 0.55)
    Anchor()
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
    button:SetScript("OnClick", function(self, btn)
        if btn == "RightButton" then
            ns.Menus.ButtonMenu(self)
        else
            local w = ns.db.settings.worldmap
            w.show = not w.show
            ns.Refresh()
        end
    end)
    button:SetScript("OnEnter", function(self)
        GameTooltip:SetOwner(self, "ANCHOR_LEFT")
        GameTooltip:AddLine(L.ADDON_NAME, 0.2, 0.8, 0.67)
        GameTooltip:AddLine(L.BTN_TOOLTIP_L, 1, 1, 1)
        GameTooltip:AddLine(L.BTN_TOOLTIP_R, 1, 1, 1)
        GameTooltip:AddLine(L.BTN_TOOLTIP_SHIFT, 0.7, 0.7, 0.7, true)
        GameTooltip:Show()
    end)
    button:SetScript("OnLeave", function() GameTooltip:Hide() end)
    MB.Update()
end
