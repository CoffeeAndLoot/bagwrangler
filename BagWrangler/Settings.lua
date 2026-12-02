-- Bag Wrangler's page in Options > AddOns: a small drawing of the bags for the mode in use (combined or
-- separate bags), and the bag bar checkboxes. A canvas category (Blizzard_ImplementationReadme.lua):
-- plain frames and colour textures, no art files. It only writes `db` and calls back into the core.

local _, ns = ...

local WIDTH = 560
local GAP = 8 -- between boxes in a drawing
local SIDE_NAMES = { "left", "right", "above", "below" }
local OPPOSITE = { left = "right", right = "left", above = "below", below = "above" }

-- Brown, gold and white, after the game's own bag windows.
local LOOK = {
    bag      = { fill = { 0.22, 0.15, 0.09 }, edge = { 0.80, 0.62, 0.25 } },
    reagent  = { fill = { 0.13, 0.24, 0.12 }, edge = { 0.45, 0.75, 0.35 } },
    keyring  = { fill = { 0.12, 0.17, 0.30 }, edge = { 0.45, 0.60, 0.90 } },
    ghost    = { fill = { 1, 1, 1, 0.04 }, edge = { 1, 1, 1, 0.25 }, hover = { 1, 1, 1, 0.14 } },
}

-- Drawing helpers --------------------------------------------------------------------

-- "left of", "right of", "above", "below": for "Stuck <where> the reagent bag."
local function where(side)
    return (side == "left" or side == "right") and (side .. " of") or side
end

-- Top-left of a w x h box stuck on `side` of box b; mirrors the core's anchors (scene y runs down).
local function stick(b, w, h, side)
    if side == "left" then return b.x - GAP - w, b.y + b.h - h end
    if side == "right" then return b.x + b.w + GAP, b.y + b.h - h end
    if side == "above" then return b.x + b.w - w, b.y - GAP - h end
    return b.x + b.w - w, b.y + b.h + GAP
end

local function box(parent, w, h, look, text, font)
    local f = CreateFrame("Button", nil, parent)
    f:SetSize(w, h)
    f.bg = f:CreateTexture(nil, "BACKGROUND")
    f.bg:SetAllPoints()
    f.bg:SetColorTexture(unpack(look.fill))
    local edges = {
        { "TOPLEFT", "TOPRIGHT", nil, 1 }, { "BOTTOMLEFT", "BOTTOMRIGHT", nil, 1 },
        { "TOPLEFT", "BOTTOMLEFT", 1, nil }, { "TOPRIGHT", "BOTTOMRIGHT", 1, nil },
    }
    for _, e in ipairs(edges) do
        local t = f:CreateTexture(nil, "BORDER")
        t:SetColorTexture(unpack(look.edge))
        t:SetPoint(e[1])
        t:SetPoint(e[2])
        if e[3] then t:SetWidth(e[3]) else t:SetHeight(e[4]) end
    end
    f.label = f:CreateFontString(nil, "ARTWORK", font or "GameFontHighlightSmall")
    f.label:SetPoint("CENTER")
    f.label:SetText(text)
    return f
end

local function ghost(parent, w, h, text, onClick)
    local g = box(parent, w, h, LOOK.ghost, text, "GameFontDisableSmall")
    g:SetScript("OnEnter", function() g.bg:SetColorTexture(unpack(LOOK.ghost.hover)) end)
    g:SetScript("OnLeave", function() g.bg:SetColorTexture(unpack(LOOK.ghost.fill)) end)
    g:SetScript("OnClick", onClick)
    return g
end

local function moveTo(f, x, y)
    f:ClearAllPoints()
    f:SetPoint("TOPLEFT", f:GetParent(), "TOPLEFT", x, -y)
end

local function sized(f, w, h)
    f:SetSize(w, h)
    return f
end

local function scene(parent, h)
    local s = CreateFrame("Frame", nil, parent)
    s:SetSize(WIDTH, h)
    local bg = s:CreateTexture(nil, "BACKGROUND")
    bg:SetAllPoints()
    bg:SetColorTexture(0, 0, 0, 0.3)
    return s
end

local function text(parent, font, value)
    local fs = parent:CreateFontString(nil, "ARTWORK", font)
    fs:SetJustifyH("LEFT")
    fs:SetText(value or "")
    return fs
end

-- "<label>  [a] [b] ..." with the chosen one lit. `choices` is a list of { value, text }.
local function choiceRow(parent, label, choices, onPick, buttonWidth)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(WIDTH, 22)
    local name = text(row, "GameFontNormal", label)
    name:SetPoint("LEFT")
    name:SetWidth(100)
    row.buttons = {}
    local prev = name
    for _, c in ipairs(choices) do
        local b = CreateFrame("Button", nil, row, "UIPanelButtonTemplate")
        b:SetSize(buttonWidth or 80, 22)
        b:SetText(c[2])
        b:SetPoint("LEFT", prev, "RIGHT", 4, 0)
        b:SetScript("OnClick", function() onPick(c[1]) end)
        row.buttons[c[1]] = b
        prev = b
    end
    row.state = text(row, "GameFontHighlightSmall")
    row.state:SetPoint("LEFT", prev, "RIGHT", 10, 0)
    function row:Select(value)
        for v, b in pairs(self.buttons) do
            if v == value then b:LockHighlight() else b:UnlockHighlight() end
        end
    end
    return row
end

-- "<label>  [slider]  <value> px": whole numbers from `min` to `max`. `row:Refresh()` reads `get()`.
local function sliderRow(parent, label, min, max, get, set)
    local row = CreateFrame("Frame", nil, parent)
    row:SetSize(WIDTH, 26)
    local name = text(row, "GameFontNormal", label)
    name:SetPoint("LEFT")
    name:SetWidth(100)
    local slider = CreateFrame("Slider", nil, row, "UISliderTemplate")
    slider:SetSize(220, 17)
    slider:SetPoint("LEFT", name, "RIGHT", 8, 0)
    slider:SetMinMaxValues(min, max)
    slider:SetValueStep(1)
    slider:SetObeyStepOnDrag(true)
    local value = text(row, "GameFontHighlightSmall")
    value:SetPoint("LEFT", slider, "RIGHT", 10, 0)
    slider:SetScript("OnValueChanged", function(_, v)
        v = math.floor(v + 0.5)
        value:SetText(v .. " px")
        if v ~= get() then set(v) end
    end)
    function row:Refresh()
        slider:SetValue(get())
        value:SetText(get() .. " px")
    end
    row.slider = slider
    return row
end

local function tooltip(f, tip)
    f:HookScript("OnEnter", function()
        GameTooltip:SetOwner(f, "ANCHOR_RIGHT")
        GameTooltip:SetText(tip, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    f:HookScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Combined bags view ----------------------------------------------------------------------

local C_SCENE_H = 370
local COMBINED = { x = 215, y = 140, w = 130, h = 100 }
local C_REAGENT = { w = 70, h = 70 }
local C_KEYRING = { w = 50, h = 36 }
local C_FREE_REAGENT = { x = 430, y = 60 }
local C_FREE_KEYRING = { x = 20, y = 20 }

-- Returns the view's frames (top to bottom) and its refresh.
local function combinedView(page, db, setSide)
    local hint = sized(text(page, "GameFontHighlightSmall",
        "Click a faded spot to stick a bag there. Bags still drag in game; a stuck bag drags its whole group."),
        WIDTH, 14)
    local sc = scene(page, C_SCENE_H)

    local combined = box(sc, COMBINED.w, COMBINED.h, LOOK.bag, "Combined backpack", "GameFontNormal")
    moveTo(combined, COMBINED.x, COMBINED.y)
    local reagentGhosts, keyringGhosts = {}, {}
    for _, side in ipairs(SIDE_NAMES) do
        reagentGhosts[side] = ghost(sc, C_REAGENT.w, C_REAGENT.h, "reagent\n" .. side,
            function() setSide("reagent", side) end)
        keyringGhosts[side] = ghost(sc, C_KEYRING.w, C_KEYRING.h, "key\n" .. side,
            function() setSide("keyring", side) end)
    end
    local reagent = box(sc, C_REAGENT.w, C_REAGENT.h, LOOK.reagent, "Reagent")
    local keyring = box(sc, C_KEYRING.w, C_KEYRING.h, LOOK.keyring, "Keyring")

    local reagentRow = choiceRow(page, "Reagent bag", { { "free", "Free" } }, function() setSide("reagent", "free") end)
    local keyringRow = choiceRow(page, "Keyring", { { "free", "Free" } }, function() setSide("keyring", "free") end)

    local function refresh()
        local rSide, kSide = db.reagentSide, db.keyringSide
        local r = { w = C_REAGENT.w, h = C_REAGENT.h }
        if rSide == "free" then
            r.x, r.y = C_FREE_REAGENT.x, C_FREE_REAGENT.y
        else
            r.x, r.y = stick(COMBINED, r.w, r.h, rSide)
        end
        moveTo(reagent, r.x, r.y)
        reagent.label:SetText(rSide == "free" and "Reagent\nfree" or "Reagent")
        for side, g in pairs(reagentGhosts) do
            moveTo(g, stick(COMBINED, C_REAGENT.w, C_REAGENT.h, side))
            g:SetShown(side ~= rSide)
        end
        for side, g in pairs(keyringGhosts) do
            moveTo(g, stick(r, C_KEYRING.w, C_KEYRING.h, side))
            g:SetShown(side ~= kSide and side ~= OPPOSITE[rSide])
        end
        if kSide == "free" then
            moveTo(keyring, C_FREE_KEYRING.x, C_FREE_KEYRING.y)
        else
            moveTo(keyring, stick(r, C_KEYRING.w, C_KEYRING.h, kSide))
        end
        keyring.label:SetText(kSide == "free" and "Key\nfree" or "Keyring")
        reagentRow:Select(rSide)
        reagentRow.state:SetText(rSide == "free" and "Drag it anywhere on its own."
            or "Stuck " .. where(rSide) .. " the combined bag.")
        keyringRow:Select(kSide)
        keyringRow.state:SetText(kSide == "free" and "Drag it anywhere on its own."
            or "Stuck " .. where(kSide) .. " the reagent bag.")
    end

    return { hint, sc, reagentRow, keyringRow }, refresh
end

-- Separate bags view ----------------------------------------------------------------------

local S_SCENE_H = 260
local MINI_GAP = 5
local S_REAGENT = { w = 30, h = 30 }
local S_KEYRING = { w = 46, h = 24 }
local S_FREE_REAGENT = { x = 16, y = 16 }
local BAG_LABELS = { "Pack", "1", "2", "3", "4" }
-- Independent: the five bags scattered, as if each was dragged somewhere.
local SCATTER = { { 70, 150 }, { 170, 50 }, { 270, 170 }, { 360, 70 }, { 450, 160 } }

local function miniSize(i)
    if i == 1 then return 36, 40 end
    return 36, 30
end

-- The five bags laid out in a pattern, mirroring Separate.lua, as rects with y running up.
local function miniRects(sep)
    local right, down = sep.hGrow == "right", sep.vGrow == "down"
    local w1, h1 = miniSize(1)
    local r = { { l = 0, b = 0, w = w1, h = h1 } }
    local rowStart, rowMax, colStart = r[1], h1, r[1]
    for i = 2, 5 do
        local w, h = miniSize(i)
        local p = r[i - 1]
        local n = { w = w, h = h }
        if sep.pattern == "column" then
            n.l = p.l + p.w - w
            n.b = down and (p.b - MINI_GAP - h) or (p.b + p.h + MINI_GAP)
        elseif sep.pattern == "row" then
            n.l = right and (p.l + p.w + MINI_GAP) or (p.l - MINI_GAP - w)
            n.b = p.b
        elseif sep.pattern == "grid" then
            if (i - 1) % sep.gridWidth == 0 then
                n.l = right and rowStart.l or (rowStart.l + rowStart.w - w)
                if down then
                    n.b = rowStart.b + rowStart.h - rowMax - MINI_GAP - h
                else
                    n.b = rowStart.b + rowMax + MINI_GAP
                end
                rowStart, rowMax = n, h
            else
                n.l = right and (p.l + p.w + MINI_GAP) or (p.l - MINI_GAP - w)
                n.b = down and (p.b + p.h - h) or p.b
                rowMax = math.max(rowMax, h)
            end
        else -- stack: up, then a new column to the left (after three here, a short screen)
            if (i - 1) % 3 == 0 then
                n.l, n.b = colStart.l - MINI_GAP - w, colStart.b
                colStart = n
            else
                n.l, n.b = p.l + p.w - w, p.b + p.h + MINI_GAP
            end
        end
        r[i] = n
    end
    return r
end

-- Rects (y up) to scene boxes (y down), the group centred; also the group's bounds.
local function centred(rects)
    local l, r, b, t = math.huge, -math.huge, math.huge, -math.huge
    for _, q in ipairs(rects) do
        l, r, b, t = math.min(l, q.l), math.max(r, q.l + q.w), math.min(b, q.b), math.max(t, q.b + q.h)
    end
    local ox, oy = (WIDTH - (r - l)) / 2, (S_SCENE_H - (t - b)) / 2
    local out = {}
    for i, q in ipairs(rects) do
        out[i] = { x = ox + q.l - l, y = oy + t - (q.b + q.h), w = q.w, h = q.h }
    end
    return out, { x = ox, y = oy, w = r - l, h = t - b }
end

local PATTERN_NOTE = {
    stack = "Blizzard's own stack: up from the corner, a new column to the left when the screen runs out.",
    column = "One column.",
    row = "One row.",
    grid = "Rows of bags.",
}

local function separateView(page, db, on, redraw)
    local sep = db.separate
    local function set(key, value)
        sep[key] = value
        on.layout()
        redraw()
    end

    local layoutRow = choiceRow(page, "Bags", { { "grouped", "Grouped" }, { "independent", "Independent" } },
        function(v) set("layout", v) end, 100)
    local patternRow = choiceRow(page, "Pattern",
        { { "stack", "Stack" }, { "column", "Column" }, { "row", "Row" }, { "grid", "Grid" } },
        function(v) set("pattern", v) end)
    local hRow = choiceRow(page, "Grows", { { "left", "Left" }, { "right", "Right" } },
        function(v) set("hGrow", v) end)
    local vRow = choiceRow(page, "Grows", { { "up", "Up" }, { "down", "Down" } },
        function(v) set("vGrow", v) end)
    local widthRow = choiceRow(page, "Grid width", { { 2, "2" }, { 3, "3" }, { 4, "4" }, { 5, "5" } },
        function(v) set("gridWidth", v) end, 36)
    local sc = scene(page, S_SCENE_H)

    local bags = {}
    for i = 1, 5 do
        local w, h = miniSize(i)
        bags[i] = box(sc, w, h, LOOK.bag, BAG_LABELS[i])
    end
    local ghosts = {}
    for _, side in ipairs(SIDE_NAMES) do
        ghosts[side] = ghost(sc, S_REAGENT.w, S_REAGENT.h, "+", function() set("reagentSide", side) end)
        tooltip(ghosts[side], "Stick the reagent bag " .. side .. " of the group.")
    end
    local reagent = box(sc, S_REAGENT.w, S_REAGENT.h, LOOK.reagent, "R")
    local keyring = box(sc, S_KEYRING.w, S_KEYRING.h, LOOK.keyring, "Key")
    moveTo(keyring, WIDTH - S_KEYRING.w - 16, 16)
    local note = text(sc, "GameFontDisableSmall")
    note:SetPoint("BOTTOMLEFT", 8, 6)
    note:SetWidth(WIDTH - 16)

    local reagentRow = choiceRow(page, "Reagent bag", { { "free", "Free" } },
        function() set("reagentSide", "free") end)
    local keyringNote = sized(text(page, "GameFontHighlightSmall",
        "Keyring: always drags on its own and keeps its own spot."), WIDTH, 14)

    local rows = { layoutRow, patternRow, hRow, vRow, widthRow, sc, reagentRow, keyringNote }

    local function refresh()
        local grouped = sep.layout == "grouped"
        local p = sep.pattern
        layoutRow:Select(sep.layout)
        patternRow:Select(p)
        hRow:Select(sep.hGrow)
        vRow:Select(sep.vGrow)
        widthRow:Select(sep.gridWidth)
        patternRow:SetShown(grouped)
        hRow:SetShown(grouped and (p == "row" or p == "grid"))
        vRow:SetShown(grouped and (p == "column" or p == "grid"))
        widthRow:SetShown(grouped and p == "grid")
        reagentRow:SetShown(grouped)

        if not grouped then
            for i, b in ipairs(bags) do moveTo(b, SCATTER[i][1], SCATTER[i][2]) end
            for _, g in pairs(ghosts) do g:Hide() end
            moveTo(reagent, S_FREE_REAGENT.x, S_FREE_REAGENT.y)
            note:SetText("Each bag drags on its own and keeps its own spot; so does the reagent bag.")
            return
        end

        local spots, bounds = centred(miniRects(sep))
        for i, b in ipairs(bags) do moveTo(b, spots[i].x, spots[i].y) end
        local rSide = sep.reagentSide
        for side, g in pairs(ghosts) do
            moveTo(g, stick(bounds, S_REAGENT.w, S_REAGENT.h, side))
            g:SetShown(side ~= rSide)
        end
        if rSide == "free" then
            moveTo(reagent, S_FREE_REAGENT.x, S_FREE_REAGENT.y)
        else
            moveTo(reagent, stick(bounds, S_REAGENT.w, S_REAGENT.h, rSide))
        end
        reagentRow:Select(rSide)
        reagentRow.state:SetText(rSide == "free" and "Drag it anywhere on its own."
            or "Stuck " .. where(rSide) .. " the group. Click a faded spot to move it.")
        note:SetText(PATTERN_NOTE[p] .. " Drag any bag to move the group.")
    end

    return rows, refresh
end

-- The page ----------------------------------------------------------------------------

-- Builds and registers the page; returns its category and a refresh. `on.layout` re-places the open
-- bags, `on.bar` re-applies the bag bar, `on.combined` says whether combined bags are in use.
function ns.BuildSettings(db, on)
    -- The settings panel shows `panel`; everything sits on `page`, its scroll child, so the page
    -- scrolls (mouse wheel or bar) when it is taller than the panel. ScrollFrameTemplate
    -- (SecureUIPanelTemplates.xml) makes the bar in its OnLoad.
    local panel = CreateFrame("Frame")
    local scroller = CreateFrame("ScrollFrame", nil, panel, "ScrollFrameTemplate")
    scroller:SetPoint("TOPLEFT", 0, -4)
    scroller:SetPoint("BOTTOMRIGHT", -28, 4)
    if scroller.ScrollBar then scroller.ScrollBar:SetHideIfUnscrollable(true) end
    local page = CreateFrame("Frame", nil, scroller)
    page:SetSize(WIDTH + 32, 1)
    scroller:SetScrollChild(page)
    local refresh

    local title = text(page, "GameFontNormalLarge", "Bag Wrangler")
    title:SetPoint("TOPLEFT", 16, -16)
    local mode = sized(text(page, "GameFontHighlightSmall"), WIDTH, 14)

    local function setSide(key, side)
        db[key .. "Side"] = side
        -- The keyring cannot sit where the combined bag is.
        if key == "reagent" and db.keyringSide == OPPOSITE[side] then db.keyringSide = "free" end
        on.layout()
        refresh()
    end

    local combinedRows, refreshCombined = combinedView(page, db, setSide)
    local separateRows, refreshSeparate = separateView(page, db, on, function() refresh() end)

    -- A checkbox; `get()` is what it shows, `set(on)` saves and applies a click, `locked()` greys it out.
    local checks = {}
    local function check(label, tip, get, set, locked)
        local c = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
        c.Text:SetFontObject("GameFontHighlight")
        c.Text:SetText(label)
        c.label, c.get, c.locked = label, get, locked
        c:SetScript("OnClick", function(self)
            set(self:GetChecked() and true or false)
            refresh()
        end)
        tooltip(c, tip)
        checks[#checks + 1] = c
        return c
    end
    local function dbCheck(key, label, tip, apply)
        return check(label, tip, function() return db[key] end, function(v) db[key] = v; apply() end)
    end
    local function orderCheck(which, label, tip)
        check(label, tip .. " The game forgets it at every reload; Bag Wrangler hands your choice back. "
            .. "Until you click it, the game's own setting is left alone.",
            function() return ns.BagOrderGet(db, which) end,
            function(v) ns.BagOrderSet(db, which, v) end,
            ns.BagOrderOwnedElsewhere)
    end

    local gapRow = sliderRow(page, "Bag spacing", 0, 40, function() return db.gap end, function(v)
        db.gap = v
        on.layout()
    end)
    tooltip(gapRow.slider, "The gap between stuck bags: between bags in a pattern, a stuck reagent bag and the "
        .. "group or combined bag, and the keyring and the reagent bag. 11 is Blizzard's own.")

    local anchorCheck = dbCheck("anchorOn", "Anchor the bags",
        "One spot your bags build out from. The first open bag sits on it and stuck bags hang off it.\n\n"
        .. "Close that bag on its own (click its button on the bag bar, or its X) and the next open one "
        .. "slides into the spot. A keybind that opens or closes all your bags moves them all at once, so "
        .. "nothing slides then.\n\n"
        .. "Set the spot with a corner button, or drop the first bag anywhere. Free bags keep their own "
        .. "spots.", on.layout)
    local cornerRow = choiceRow(page, "Anchor at", ns.ANCHOR_CORNERS, function(point)
        db.anchor = ns.AnchorPreset(point)
        on.layout()
        refresh()
    end, 84)

    dbCheck("closeTogether", "Closing the bag closes the reagent bag and keyring",
        "When you close the combined bag (with separate bags, the backpack), however you close it, the "
        .. "reagent bag and keyring close with it. Opening it does not open them.", function() end)

    local slotTip = " It shows again while you hold a bag (or a quiver or ammo pouch), so you can still drop it "
        .. "in; moving any other item leaves the bar alone."
    dbCheck("alignRows", "Line up item rows",
        "The backpack's and combined bag's money bar makes them taller at the bottom. Bags beside them sit "
        .. "a little higher so every row of items lines up across them.", on.layout)
    orderCheck("insert", "New items fill bags left to right", "Where loot and purchases land in your bags.")
    orderCheck("sort", "Sort bags right to left", "Which way the game sorts your bags.")
    dbCheck("hideBagSlots", "Hide bag slots",
        "Hide the four bag slots on the bag bar; the backpack stays." .. slotTip, on.bar)
    dbCheck("hideReagentSlot", "Hide reagent bag slot", "Hide the reagent bag slot on the bag bar." .. slotTip, on.bar)

    -- Stacks the shown rows top to bottom under the title, and sizes the page to fit them.
    local function flow(rows)
        local prev, height = title, 16 + title:GetStringHeight()
        for _, row in ipairs(rows) do
            if row:IsShown() then
                row:ClearAllPoints()
                row:SetPoint("TOPLEFT", prev, "BOTTOMLEFT", 0, -8)
                prev = row
                height = height + 8 + row:GetHeight()
            end
        end
        page:SetHeight(height + 16)
    end

    refresh = function()
        local combined = on.combined()
        mode:SetText(combined
            and "You use combined bags. The backpack's portrait menu switches to separate bags."
            or "You use separate bags. The backpack's portrait menu switches to combined bags.")
        for _, row in ipairs(combinedRows) do row:SetShown(combined) end
        for _, row in ipairs(separateRows) do row:SetShown(not combined) end
        if combined then refreshCombined() else refreshSeparate() end
        for _, c in ipairs(checks) do
            c:SetChecked(c.get() == true)
            local locked = c.locked and c.locked()
            c:SetEnabled(not locked)
            c.Text:SetText(locked and (c.label .. "  (Goblin Things handles this)") or c.label)
        end

        cornerRow:SetShown(db.anchorOn == true)
        if db.anchor and not db.anchor.preset then
            cornerRow:Select(nil)
            cornerRow.state:SetText("Your dropped spot.")
        else
            cornerRow:Select(db.anchor and db.anchor.preset or "BOTTOMRIGHT") -- never set: bottom right
            cornerRow.state:SetText("")
        end

        gapRow:Refresh()

        local rows = { mode }
        for _, row in ipairs(combined and combinedRows or separateRows) do rows[#rows + 1] = row end
        rows[#rows + 1] = gapRow
        for _, c in ipairs(checks) do
            rows[#rows + 1] = c
            if c == anchorCheck then rows[#rows + 1] = cornerRow end
        end
        flow(rows)
    end

    -- Called by the settings panel (see Blizzard_ImplementationReadme.lua).
    panel.OnRefresh = refresh
    panel.OnDefault = function()
        db.reagentSide, db.keyringSide = "free", "free"
        db.hideBagSlots, db.hideReagentSlot, db.alignRows = true, true, true
        db.anchorOn, db.closeTogether, db.gap = false, false, 11
        local sep = db.separate
        sep.layout, sep.pattern, sep.hGrow, sep.vGrow, sep.gridWidth, sep.reagentSide =
            "grouped", "stack", "left", "up", 3, "left"
        on.layout()
        on.bar()
        refresh()
    end

    refresh()
    local category = Settings.RegisterCanvasLayoutCategory(panel, "Bag Wrangler")
    Settings.RegisterAddOnCategory(category)
    return category, refresh
end
