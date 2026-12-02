-- The anchor ("Anchor the bags", off by default): one spot on screen the bags build out from. The
-- first open bag in the stuck chain sits on it; close that bag and the next slides in. A spot is
-- `{ x, y, point }`: screen pixels and the bag corner pinned there; `preset` marks a corner button.
-- Design: docs/superpowers/specs/2026-12-01-bagwrangler-design.md, "the anchor".

local _, ns = ...

-- In from the screen's edges, in UIParent units; the bottom clears the action bars.
local SIDE, TOP, BOTTOM = 20, 20, 90

ns.ANCHOR_CORNERS = {
    { "BOTTOMRIGHT", "Bottom right" }, { "BOTTOMLEFT", "Bottom left" },
    { "TOPRIGHT", "Top right" }, { "TOPLEFT", "Top left" },
}

-- The spot for a corner button.
function ns.AnchorPreset(point)
    local s = UIParent:GetEffectiveScale()
    local x = point:find("LEFT") and (UIParent:GetLeft() + SIDE) or (UIParent:GetRight() - SIDE)
    local y = point:find("TOP") and (UIParent:GetTop() - TOP) or (UIParent:GetBottom() + BOTTOM)
    return { x = x * s, y = y * s, point = point, preset = point }
end

function ns.AnchorSpot(db)
    return db.anchor or ns.AnchorPreset("BOTTOMRIGHT")
end

-- The spot a dropped bag sets: its `point` corner, or (none given) the corner of the screen quarter
-- its centre is in, so the bags grow toward the middle of the screen.
function ns.AnchorFromDrop(frame, point)
    local s, us = frame:GetEffectiveScale(), UIParent:GetEffectiveScale()
    if not point then
        local cx, cy = frame:GetCenter()
        if not (cx and cy) then return nil end
        local midX = (UIParent:GetLeft() + UIParent:GetRight()) / 2 * us
        local midY = (UIParent:GetBottom() + UIParent:GetTop()) / 2 * us
        point = (cy * s < midY and "BOTTOM" or "TOP") .. (cx * s > midX and "RIGHT" or "LEFT")
    end
    local x = point:find("LEFT") and frame:GetLeft() or frame:GetRight()
    local y = point:find("TOP") and frame:GetTop() or frame:GetBottom()
    if x and y then return { x = x * s, y = y * s, point = point } end
end

-- Pins `frame` on the spot by `point` (default the spot's own corner).
function ns.PlaceAtAnchor(frame, spot, point)
    local s = frame:GetEffectiveScale()
    frame:SetClampedToScreen(true)
    frame:ClearAllPoints()
    frame:SetPoint(point or spot.point, UIParent, "BOTTOMLEFT", spot.x / s, spot.y / s)
end
