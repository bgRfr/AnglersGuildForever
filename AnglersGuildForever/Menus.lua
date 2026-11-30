-- Angler's Guild - right-click menus
local ADDON, ns = ...
local L = ns.L
local Data, Look = ns.Data, ns.Look

local Menus = {}
ns.Menus = Menus

StaticPopupDialogs["ONDURSSHOALS_ERASE"] = {
    text = "Angler's Guild\n\n%s",
    button1 = YES or "Yes",
    button2 = NO or "No",
    OnAccept = function(self, spot)
        spot = spot or self.data
        if spot then Data.Erase(spot) end
    end,
    timeout = 0,
    whileDead = true,
    hideOnEscape = true,
    preferredIndex = 3,
}

local function Open(owner, builder)
    if MenuUtil and MenuUtil.CreateContextMenu then
        MenuUtil.CreateContextMenu(owner, builder)
    else
        ns.Print(L.MSG_MENU_MISSING)
    end
end

local function FamName(fam) return L["FAM_" .. fam] end

-- Actions for one spot, added to a menu (or a sub-menu)
local function AddSpotActions(root, spot)
    local status = Data.Status(spot)
    -- loot of this spot: the spot sheet
    local chest = "|T" .. ns.MEDIA .. "glyph_debris:14:14:0:0:32:32:0:32:0:32:255:210:80|t"
    root:CreateButton(chest .. " |cff66ccff" .. L.M_LOOT .. "|r", function() ns.SpotSheet.Open(spot) end)
    if status == "deleted" then
        root:CreateButton(L.M_RESTORE, function() Data.Restore(spot) end)
    else
        if status ~= "manual" and status ~= "fished" then
            root:CreateButton(L.M_VALIDATE, function() Data.Validate(spot, "manual") end)
        end
        if status ~= "fished" then
            root:CreateButton(L.M_VALIDATE_FISHED, function() Data.Validate(spot, "fished") end)
        end
        if status == "manual" or status == "fished" then
            root:CreateButton(L.M_UNVALIDATE, function() Data.Unvalidate(spot) end)
        end
        root:CreateButton(L.M_MOVE, function() ns.WorldMap.StartMove(spot) end)
        local sub = root:CreateButton(L.M_CHANGE_TYPE)
        for _, fam in ipairs(ns.FAMILIES) do
            sub:CreateRadio(FamName(fam),
                function() return spot.fam == fam end,
                function() Data.SetSeenType(spot, fam) end)
        end
        root:CreateButton("|cffff5544" .. L.M_DELETE .. "|r", function() Data.Delete(spot) end)
    end
    if Data.CanErase(spot) then
        root:CreateButton("|cffc0392b" .. L.M_ERASE .. "|r", function()
            StaticPopup_Show("ONDURSSHOALS_ERASE", L.ERASE_CONFIRM, nil, spot)
        end)
    end
end

local function SpotTitle(spot)
    local status = Data.Status(spot)
    return Look.ColorHex(status) .. (spot.tname or L["FAM_" .. (spot.fam or "other") .. "_LONG"]) .. "|r"
end

-- Right-click on one or several overlapping circles
function Menus.SpotMenu(owner, spots)
    Open(owner, function(_, root)
        -- the clicked circle: its menu directly
        root:CreateTitle(SpotTitle(spots[1]))
        AddSpotActions(root, spots[1])
        -- other circles under the mouse, if any
        if #spots > 1 then
            root:CreateDivider()
            local others = root:CreateButton(L.M_OTHERS:format(#spots - 1))
            for i = 2, #spots do
                local sub = others:CreateButton(SpotTitle(spots[i]))
                AddSpotActions(sub, spots[i])
            end
        end
        if ns.History.CanUndo() or ns.History.CanRedo() then
            root:CreateDivider()
            ns.History.AddMenuLines(root)
        end
    end)
end

-- Shift + right-click on the map
function Menus.AddHereMenu(map, mapID, x, y)
    local zoneID, zx, zy = ns.WorldMap.ToZone(mapID, x, y)
    if not zoneID then
        ns.Print(L.MSG_NO_ZONE)
        return
    end
    Open(map, function(_, root)
        root:CreateTitle(ns.ICON_PLUS .. " " .. L.M_ADD_HERE)
        for _, fam in ipairs(ns.FAMILIES) do
            root:CreateButton(L["FAM_" .. fam .. "_LONG"], function()
                Data.Add(zoneID, zx, zy, fam, "manual")
                ns.Print(L.MSG_ADDED, FamName(fam), Data.ZoneName(zoneID))
            end)
        end
        root:CreateDivider()
        if ns.History.AddMenuLines(root) then root:CreateDivider() end
        root:CreateButton(L.M_CANCEL, function() end)
    end)
end

-- Right-click on the map button
function Menus.ButtonMenu(owner)
    local s = ns.db.settings
    Open(owner, function(_, root)
        root:CreateTitle(L.ADDON_NAME)
        root:CreateButton(ns.ICON_BOOK .. " |cff66ccff" .. L.M_JOURNAL .. "|r", function() ns.Journal.Show() end)
        root:CreateButton(ns.ICON_SEARCH .. " " .. L.M_SEARCH, function() ns.Search.Open() end)
        if ns.Search.active then
            root:CreateButton(ns.ICON_SEARCH .. " |cffffd133" .. L.SEARCH_ACTIVE:format(ns.Search.active.label) .. "|r  " .. ns.CROSS_ICON,
                function() ns.Search.Clear() end)
        end
        root:CreateDivider()
        root:CreateCheckbox(L.M_SHOW_MAP,
            function() return s.worldmap.show end,
            function() s.worldmap.show = not s.worldmap.show; ns.Refresh() end)
        root:CreateCheckbox(L.M_SHOW_MINIMAP,
            function() return s.minimap.show end,
            function() s.minimap.show = not s.minimap.show; ns.Refresh() end)
        root:CreateCheckbox(L.M_SHOW_DELETED,
            function() return s.showDeleted end,
            function() s.showDeleted = not s.showDeleted; ns.Refresh() end)
        root:CreateDivider()
        root:CreateButton(L.M_FISH_KEY:format(ns.KeyPicker.KeyText()), function() ns.KeyPicker.Open() end)
        root:CreateCheckbox(L.M_PANEL, function() return ns.Panel.IsShown() end, function() ns.Panel.Toggle() end)
        root:CreateCheckbox(L.M_SOUND, function() return ns.Sound.IsActive() end, function() ns.Sound.Toggle() end)
        root:CreateDivider()
        local add = root:CreateButton(ns.ICON_PLUS .. " " .. L.M_ADD_PLAYER)
        for _, fam in ipairs(ns.FAMILIES) do
            add:CreateButton(L["FAM_" .. fam .. "_LONG"], function() ns.AddSpotAtPlayer(fam) end)
        end
        root:CreateDivider()
        if ns.History.AddMenuLines(root) then root:CreateDivider() end
        root:CreateButton(ns.ICON_GEAR .. " " .. L.M_OPTIONS, function() ns.OpenOptions() end)
    end)
end
