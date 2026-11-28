-- Ondur's Shoals - shared look of a spot (used by the world map and the minimap)
local ADDON, ns = ...
local Look = {}
ns.Look = Look

local GLYPH = {
    fish = "glyph_fish",
    debris = "glyph_debris",
    other = "glyph_other",
}

function Look.Color(status)
    local c = ns.db.settings.colors[status] or ns.DEFAULT_COLORS[status] or ns.DEFAULT_COLORS.unverified
    return c.r, c.g, c.b
end

function Look.ColorHex(status)
    local r, g, b = Look.Color(status)
    return ("|cff%02x%02x%02x"):format(r * 255, g * 255, b * 255)
end

-- Creates the textures of a circle on any frame (pin or minimap icon).
function Look.Build(frame)
    if frame.osBuilt then return end
    frame.osBuilt = true
    local M = ns.MEDIA
    frame.Fill = frame.Fill or frame:CreateTexture(nil, "BACKGROUND")
    frame.Ring = frame.Ring or frame:CreateTexture(nil, "ARTWORK")
    frame.Icon = frame.Icon or frame:CreateTexture(nil, "OVERLAY")
    frame.Cross = frame.Cross or frame:CreateTexture(nil, "OVERLAY")
    frame.Dot = frame.Dot or frame:CreateTexture(nil, "OVERLAY")
    frame.Glow = frame.Glow or frame:CreateTexture(nil, "BACKGROUND", nil, -1)
    frame.Glow:SetTexture(M .. "glow")
    frame.Glow:ClearAllPoints()
    frame.Glow:SetPoint("CENTER")
    frame.Fill:SetTexture(M .. "fill")
    frame.Ring:SetTexture(M .. "ring")
    frame.Cross:SetTexture(M .. "cross")
    frame.Dot:SetTexture(M .. "dot")
    for _, t in ipairs({ frame.Fill, frame.Ring, frame.Cross, frame.Dot }) do
        t:ClearAllPoints()
        t:SetAllPoints(frame)
    end
    frame.Icon:ClearAllPoints()
    frame.Icon:SetPoint("CENTER")
end

-- mode: "ring" (zoomed zone map / minimap) or "dot" (continent map)
-- opts: { size, fillAlpha, ringAlpha, showIcon, dotSize }
-- An active search highlights matching spots (halo) and dims the others.
function Look.Apply(frame, spot, mode, opts)
    Look.Build(frame)
    local status = ns.Data.Status(spot)
    local r, g, b = Look.Color(status)

    frame.Fill:Hide(); frame.Ring:Hide(); frame.Icon:Hide(); frame.Cross:Hide(); frame.Dot:Hide()
    frame.Glow:Hide()

    local role = ns.Search and ns.Search.Role(spot)
    frame:SetAlpha(role == "dim" and ns.db.settings.search.dimAlpha or 1)
    if role == "hit" then
        local hr, hg, hb = Look.Color("highlight")
        local base = (mode == "dot") and opts.dotSize or opts.size
        frame.Glow:SetSize(base * 2, base * 2)
        frame.Glow:SetVertexColor(hr, hg, hb, 0.9)
        frame.Glow:Show()
    end

    if mode == "dot" then
        frame:SetSize(opts.dotSize, opts.dotSize)
        frame.Dot:SetVertexColor(r, g, b, 1)
        frame.Dot:Show()
        return
    end

    local size = opts.size
    frame:SetSize(size, size)

    if status == "deleted" then
        frame.Cross:SetVertexColor(r, g, b, 0.9)
        frame.Cross:Show()
        return
    end

    frame.Fill:SetVertexColor(r, g, b, spot.approx and opts.fillAlpha * 0.5 or opts.fillAlpha)
    frame.Fill:Show()
    frame.Ring:SetTexture(ns.MEDIA .. (spot.approx and "ring_dashed" or "ring"))
    frame.Ring:SetVertexColor(r, g, b, opts.ringAlpha or 0.95)
    frame.Ring:Show()

    if opts.showIcon and size >= 14 then
        frame.Icon:SetTexture(ns.MEDIA .. (GLYPH[spot.fam] or GLYPH.other))
        local isz = math.floor(size * 0.45 + 0.5)
        frame.Icon:SetSize(isz, isz)
        frame.Icon:SetVertexColor(r, g, b, 0.85)
        frame.Icon:Show()
    end
end

---------------------------------------------------------------------------
-- Tooltip lines for one spot
---------------------------------------------------------------------------
function Look.TooltipLines(tt, spot, compact)
    local L = ns.L
    local status = ns.Data.Status(spot)
    local title = spot.tname or L["FAM_" .. (spot.fam or "other") .. "_LONG"]
    if compact then
        tt:AddDoubleLine("• " .. title, L["STATUS_" .. status], 1, 1, 1, Look.Color(status))
        return
    end
    tt:AddLine(title, 1, 1, 1)
    tt:AddLine(L["STATUS_" .. status], Look.Color(status))
    local who = ns.Data.ValidatorsText(spot)
    if who then tt:AddLine(who, 0.8, 0.8, 0.8, true) end
    if spot.seen then
        tt:AddLine(L.LAST_SEEN:format(ns.FormatAge(time() - spot.seen)), 0.7, 0.7, 0.7)
    else
        tt:AddLine(L.NEVER_SEEN, 0.7, 0.7, 0.7)
    end
    tt:AddLine(("%s  %.1f, %.1f"):format(ns.Data.ZoneName(spot.m), spot.x * 100, spot.y * 100), 0.5, 0.5, 0.5)
    if spot.approx then tt:AddLine(L.APPROX, 1, 0.65, 0.2, true) end
    if spot.possible then
        local list = {}
        for _, fam in ipairs(ns.FAMILIES) do
            if spot.possible[fam] then table.insert(list, L["FAM_" .. fam .. "_LONG"]) end
        end
        if #list > 0 then tt:AddLine(L.POSSIBLE:format(table.concat(list, ", ")), 0.6, 0.8, 1, true) end
    end
    if spot.src == "prefill" then tt:AddLine(L.PREFILL_TT, 0.6, 0.6, 0.6, true) end
end
