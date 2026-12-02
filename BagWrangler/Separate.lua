-- Separate bags (combined bags off): the backpack and bags 1-4 as one group in a pattern, or each on its
-- own; the reagent bag stuck to a side of the whole group or free; the keyring always on its own.
-- Design: docs/superpowers/specs/2026-12-01-separate-bags-design.md. Called from BagWrangler.lua's
-- layout pass and drag handlers, after every open bag has been pinned where Blizzard put it.

local _, ns = ...

-- The backpack and bags 1-4 (bag IDs 0..4) in ID order, plus the reagent bag and keyring if open.
local function sortBags(shown)
    local held, reagent, keyring = {}, nil, nil
    local lastBag = Constants.InventoryConstants.NumBagSlots
    for _, frame in ipairs(shown) do
        local id = frame.GetBagID and frame:GetBagID()
        if id == Enum.BagIndex.Keyring then
            keyring = frame
        elseif id and ContainerFrame_IsReagentBag(id) then
            reagent = frame
        elseif id and id >= 0 and id <= lastBag then
            held[#held + 1] = frame
        end
    end
    table.sort(held, function(a, b) return a:GetBagID() < b:GetBagID() end)
    return held, reagent, keyring
end

-- The first bag's corner the pattern grows away from; the group's saved spot is that corner.
local function groupPoint(sep)
    if sep.pattern == "stack" then return "BOTTOMRIGHT" end
    local v = (sep.pattern ~= "row" and sep.vGrow == "down") and "TOP" or "BOTTOM"
    local h = (sep.pattern ~= "column" and sep.hGrow == "right") and "LEFT" or "RIGHT"
    return v .. h
end

local function cornerSpot(frame, point)
    local s = frame:GetEffectiveScale()
    local x = point:find("LEFT") and frame:GetLeft() or frame:GetRight()
    local y = point:find("TOP") and frame:GetTop() or frame:GetBottom()
    if x and y then return { x = x * s, y = y * s, point = point } end
end

-- Patterns: each anchors bags 2..n, the first already placed. Same scale for every bag window.

local function nextInColumn(frame, prev, down)
    frame:ClearAllPoints()
    if down then
        frame:SetPoint("TOPRIGHT", prev, "BOTTOMRIGHT", 0, -ns.Gap())
    else
        frame:SetPoint("BOTTOMRIGHT", prev, "TOPRIGHT", 0, ns.Gap())
    end
end

-- Along a row; `top` lines up top edges (a grid growing down), else bottoms, lifted so the item rows
-- line up when "Line up item rows" is on.
local function nextInRow(frame, prev, right, top)
    local v = top and "TOP" or "BOTTOM"
    local y = top and 0 or ns.rowLift(prev, frame)
    frame:ClearAllPoints()
    if right then
        frame:SetPoint(v .. "LEFT", prev, v .. "RIGHT", ns.Gap(), y)
    else
        frame:SetPoint(v .. "RIGHT", prev, v .. "LEFT", -ns.Gap(), y)
    end
end

local LAY = {}

function LAY.column(held, sep)
    for i = 2, #held do nextInColumn(held[i], held[i - 1], sep.vGrow == "down") end
end

function LAY.row(held, sep)
    for i = 2, #held do nextInRow(held[i], held[i - 1], sep.hGrow == "right", false) end
end

-- Rows of `gridWidth`; a new row starts beside the last row's first bag, clear of its tallest bag.
function LAY.grid(held, sep)
    local right, down = sep.hGrow == "right", sep.vGrow == "down"
    local h = right and "LEFT" or "RIGHT"
    local rowStart, rowMax = held[1], held[1]:GetHeight()
    for i = 2, #held do
        local frame = held[i]
        if (i - 1) % sep.gridWidth == 0 then
            local lift = ns.Gap() + rowMax - rowStart:GetHeight()
            frame:ClearAllPoints()
            if down then
                frame:SetPoint("TOP" .. h, rowStart, "BOTTOM" .. h, 0, -lift)
            else
                frame:SetPoint("BOTTOM" .. h, rowStart, "TOP" .. h, 0, lift)
            end
            rowStart, rowMax = frame, frame:GetHeight()
        else
            nextInRow(frame, held[i - 1], right, down)
            -- A lifted bag's top is higher by its lift over the row's first bag.
            local lift = down and 0 or ns.rowLift(rowStart, frame)
            rowMax = math.max(rowMax, lift + frame:GetHeight())
        end
    end
end

-- Blizzard's stack (UpdateContainerFrameAnchors): up from the first bag, a new column to the left
-- when the next bag would pass the top of the screen. Copied, not kept, so the reagent bag stays out.
function LAY.stack(held)
    local screenTop = UIParent:GetTop() * UIParent:GetEffectiveScale() / held[1]:GetEffectiveScale()
    local colStart, top = held[1], held[1]:GetTop() or 0
    for i = 2, #held do
        local frame = held[i]
        if top + ns.Gap() + frame:GetHeight() > screenTop then
            frame:ClearAllPoints()
            frame:SetPoint("BOTTOMRIGHT", colStart, "BOTTOMLEFT", -ns.Gap(), 0)
            top = (colStart:GetBottom() or 0) + frame:GetHeight()
            colStart = frame
        else
            nextInColumn(frame, held[i - 1], false)
            top = top + ns.Gap() + frame:GetHeight()
        end
    end
end

-- An invisible frame over the whole group, for the sticky reagent bag to anchor to. Anchored to the
-- first bag with fixed offsets: every other bag is chained to that one, so the group moves rigidly
-- and the box (and the reagent bag) follow it live while dragging.
local box = CreateFrame("Frame", nil, UIParent)

-- Returns the lowest bag (whose item rows a reagent bag beside the box lines up with), or nil.
local function fitBox(held)
    local first = held[1]
    local sb, sx = first:GetEffectiveScale(), box:GetEffectiveScale()
    local l, r, t, b = math.huge, -math.huge, -math.huge, math.huge
    local lowest
    for _, f in ipairs(held) do
        local fl, fr, ft, fb = f:GetLeft(), f:GetRight(), f:GetTop(), f:GetBottom()
        if not (fl and fr and ft and fb) then return nil end
        if fb < b then lowest = f end
        l, r, t, b = math.min(l, fl), math.max(r, fr), math.max(t, ft), math.min(b, fb)
    end
    box:ClearAllPoints()
    box:SetPoint("TOPLEFT", first, "TOPLEFT", (l - first:GetLeft()) * sb / sx, (t - first:GetTop()) * sb / sx)
    box:SetPoint("BOTTOMRIGHT", first, "BOTTOMRIGHT", (r - first:GetRight()) * sb / sx,
        (b - first:GetBottom()) * sb / sx)
    return lowest
end

-- With the anchor on, a stuck reagent bag takes the anchor when no group bag is open.
local function anchoredAlone(db, held)
    local sep = db.separate
    return db.anchorOn and sep.layout == "grouped" and ns.SIDES[sep.reagentSide] ~= nil and not held[1]
end

-- The layout pass for separate bags. `corner` is Blizzard's first-bag anchor, read before pinning.
function ns.SeparateLayout(db, shown, corner)
    local sep = db.separate
    local held, reagent, keyring = sortBags(shown)
    local reagentPlaced = false

    if sep.layout == "independent" then
        for _, frame in ipairs(held) do
            local spot = db.bags[frame:GetBagID()]
            if spot then ns.place(frame, spot) end
        end
    elseif held[1] then
        local first = held[1]
        first:SetClampedToScreen(true)
        if db.anchorOn then
            ns.PlaceAtAnchor(first, ns.AnchorSpot(db), groupPoint(sep))
        elseif db.group then
            ns.place(first, db.group)
        elseif corner then
            first:ClearAllPoints()
            first:SetPoint(unpack(corner))
        end
        LAY[sep.pattern](held, sep)

        local lowest = reagent and ns.SIDES[sep.reagentSide] and fitBox(held)
        if lowest then
            ns.stickTo(reagent, box, sep.reagentSide, lowest)
            db.reagent = ns.spotOf(reagent) or db.reagent -- opened alone, it comes back here
            reagentPlaced = true
        end
    end

    if reagent and not reagentPlaced then
        reagent:SetClampedToScreen(true)
        if anchoredAlone(db, held) then
            ns.PlaceAtAnchor(reagent, ns.AnchorSpot(db)) -- no group bag open: it slides into the anchor
        elseif db.reagent then
            ns.place(reagent, db.reagent)
        end
    end
    if keyring then
        keyring:SetClampedToScreen(true)
        if db.keyring then ns.place(keyring, db.keyring) end
    end
end

-- The bag a drag really moves: in a group, its first bag (a sticky reagent bag too); else itself.
function ns.SeparateDragRoot(db, frame, shown)
    local sep = db.separate
    if sep.layout ~= "grouped" then return frame end
    local held, reagent = sortBags(shown)
    if not held[1] then return frame end
    for _, f in ipairs(held) do
        if f == frame then return held[1] end
    end
    if frame == reagent and ns.SIDES[sep.reagentSide] then return held[1] end
    return frame
end

-- Saves where a dropped bag now sits.
function ns.SeparateSave(db, target, shown)
    local id = target.GetBagID and target:GetBagID()
    if not id then return end
    if id == Enum.BagIndex.Keyring then
        db.keyring = ns.spotOf(target) or db.keyring
    elseif ContainerFrame_IsReagentBag(id) then
        if anchoredAlone(db, sortBags(shown)) then
            db.anchor = ns.AnchorFromDrop(target) or db.anchor
        else
            db.reagent = ns.spotOf(target) or db.reagent
        end
    elseif db.separate.layout == "grouped" and sortBags(shown)[1] == target then
        if db.anchorOn then
            db.anchor = ns.AnchorFromDrop(target, groupPoint(db.separate)) or db.anchor
        else
            db.group = cornerSpot(target, groupPoint(db.separate)) or db.group
        end
    else
        db.bags[id] = ns.spotOf(target) or db.bags[id]
    end
end
