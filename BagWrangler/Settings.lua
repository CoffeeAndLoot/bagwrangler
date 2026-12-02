-- Bag Wrangler's page in Options > AddOns: a small drawing of the bags to pick where the reagent bag
-- and keyring stick, and the bag bar checkboxes. A canvas category (Blizzard_ImplementationReadme.lua):
-- plain frames and colour textures, no art files. It only writes `db` and calls back into the core.

local _, ns = ...

-- The drawing, in scene coordinates (x right, y down from the top-left). Not to scale with real bags.
local SCENE_W, SCENE_H = 560, 370
local GAP = 8
local COMBINED = { x = 215, y = 140, w = 130, h = 100 }
local REAGENT = { w = 70, h = 70 }
local KEYRING = { w = 50, h = 36 }
local FREE_REAGENT = { x = 430, y = 60 }
local FREE_KEYRING = { x = 20, y = 20 }
local SIDE_NAMES = { "left", "right", "above", "below" }
local OPPOSITE = { left = "right", right = "left", above = "below", below = "above" }

-- Brown, gold and white, after the game's own bag windows.
local LOOK = {
    combined = { fill = { 0.22, 0.15, 0.09 }, edge = { 0.80, 0.62, 0.25 } },
    reagent  = { fill = { 0.13, 0.24, 0.12 }, edge = { 0.45, 0.75, 0.35 } },
    keyring  = { fill = { 0.12, 0.17, 0.30 }, edge = { 0.45, 0.60, 0.90 } },
    ghost    = { fill = { 1, 1, 1, 0.04 }, edge = { 1, 1, 1, 0.25 }, hover = { 1, 1, 1, 0.14 } },
}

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
    f.label:SetWidth(w - 4)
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

local function tooltip(f, text)
    f:SetScript("OnEnter", function()
        GameTooltip:SetOwner(f, "ANCHOR_RIGHT")
        GameTooltip:SetText(text, 1, 1, 1, 1, true)
        GameTooltip:Show()
    end)
    f:SetScript("OnLeave", function() GameTooltip:Hide() end)
end

-- Builds and registers the page; returns its category. `on.layout` re-places the open bags,
-- `on.bar` re-applies the bag bar.
function ns.BuildSettings(db, on)
    local page = CreateFrame("Frame")

    local title = page:CreateFontString(nil, "ARTWORK", "GameFontNormalLarge")
    title:SetPoint("TOPLEFT", 16, -16)
    title:SetText("Bag Wrangler")
    local hint = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
    hint:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -6)
    hint:SetWidth(SCENE_W)
    hint:SetJustifyH("LEFT")
    hint:SetText("Click a faded spot to stick a bag there. Bags still drag in game; a stuck bag drags its whole group.")

    local scene = CreateFrame("Frame", nil, page)
    scene:SetSize(SCENE_W, SCENE_H)
    scene:SetPoint("TOPLEFT", hint, "BOTTOMLEFT", 0, -10)
    local sceneBg = scene:CreateTexture(nil, "BACKGROUND")
    sceneBg:SetAllPoints()
    sceneBg:SetColorTexture(0, 0, 0, 0.3)

    local refresh

    local function setSide(key, side)
        db[key .. "Side"] = side
        -- The keyring cannot sit where the combined bag is.
        if key == "reagent" and db.keyringSide == OPPOSITE[side] then db.keyringSide = "free" end
        on.layout()
        refresh()
    end

    local combined = box(scene, COMBINED.w, COMBINED.h, LOOK.combined, "Combined backpack", "GameFontNormal")
    moveTo(combined, COMBINED.x, COMBINED.y)

    local reagentGhosts, keyringGhosts = {}, {}
    for _, side in ipairs(SIDE_NAMES) do
        reagentGhosts[side] = ghost(scene, REAGENT.w, REAGENT.h, "reagent\n" .. side,
            function() setSide("reagent", side) end)
        keyringGhosts[side] = ghost(scene, KEYRING.w, KEYRING.h, "key\n" .. side,
            function() setSide("keyring", side) end)
    end
    local reagent = box(scene, REAGENT.w, REAGENT.h, LOOK.reagent, "Reagent")
    local keyring = box(scene, KEYRING.w, KEYRING.h, LOOK.keyring, "Keyring")

    -- A row under the drawing: "<label>  [Free]  <state>".
    local function freeRow(anchor, label, key)
        local name = page:CreateFontString(nil, "ARTWORK", "GameFontNormal")
        name:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -12)
        name:SetWidth(100)
        name:SetJustifyH("LEFT")
        name:SetText(label)
        local free = CreateFrame("Button", nil, page, "UIPanelButtonTemplate")
        free:SetSize(70, 22)
        free:SetPoint("LEFT", name, "RIGHT", 4, 0)
        free:SetText("Free")
        free:SetScript("OnClick", function() setSide(key, "free") end)
        local state = page:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
        state:SetPoint("LEFT", free, "RIGHT", 10, 0)
        return name, free, state
    end
    local reagentRow, reagentFree, reagentState = freeRow(scene, "Reagent bag", "reagent")
    local keyringRow, keyringFree, keyringState = freeRow(reagentRow, "Keyring", "keyring")

    local checks = {}
    local function hideCheck(anchor, key, label, tip)
        local c = CreateFrame("CheckButton", nil, page, "UICheckButtonTemplate")
        c:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", -4, -14)
        c.Text:SetFontObject("GameFontHighlight")
        c.Text:SetText(label)
        c:SetScript("OnClick", function(self)
            db[key] = self:GetChecked() and true or false
            on.bar()
        end)
        tooltip(c, tip .. " It shows again while you hold an item, so you can still drop a new bag in.")
        checks[key] = c
        return c
    end
    local bagCheck = hideCheck(keyringRow, "hideBagSlots", "Hide bag slots",
        "Hide the four bag slots on the bag bar; the backpack stays.")
    hideCheck(bagCheck, "hideReagentSlot", "Hide reagent bag slot", "Hide the reagent bag slot on the bag bar.")

    refresh = function()
        local rSide, kSide = db.reagentSide, db.keyringSide
        local r = { w = REAGENT.w, h = REAGENT.h }
        if rSide == "free" then
            r.x, r.y = FREE_REAGENT.x, FREE_REAGENT.y
        else
            r.x, r.y = stick(COMBINED, r.w, r.h, rSide)
        end
        moveTo(reagent, r.x, r.y)
        reagent.label:SetText(rSide == "free" and "Reagent\nfree" or "Reagent")

        for side, g in pairs(reagentGhosts) do
            moveTo(g, stick(COMBINED, REAGENT.w, REAGENT.h, side))
            g:SetShown(side ~= rSide)
        end
        for side, g in pairs(keyringGhosts) do
            moveTo(g, stick(r, KEYRING.w, KEYRING.h, side))
            g:SetShown(side ~= kSide and side ~= OPPOSITE[rSide])
        end
        if kSide == "free" then
            moveTo(keyring, FREE_KEYRING.x, FREE_KEYRING.y)
        else
            moveTo(keyring, stick(r, KEYRING.w, KEYRING.h, kSide))
        end
        keyring.label:SetText(kSide == "free" and "Key\nfree" or "Keyring")

        reagentState:SetText(rSide == "free" and "Drag it anywhere on its own."
            or "Stuck " .. rSide .. " of the combined bag.")
        keyringState:SetText(kSide == "free" and "Drag it anywhere on its own."
            or "Stuck " .. kSide .. " of the reagent bag.")
        if rSide == "free" then reagentFree:LockHighlight() else reagentFree:UnlockHighlight() end
        if kSide == "free" then keyringFree:LockHighlight() else keyringFree:UnlockHighlight() end
        for key, c in pairs(checks) do c:SetChecked(db[key]) end
    end

    -- Called by the settings panel (see Blizzard_ImplementationReadme.lua).
    page.OnRefresh = refresh
    page.OnDefault = function()
        db.reagentSide, db.keyringSide = "free", "free"
        db.hideBagSlots, db.hideReagentSlot = true, true
        on.layout()
        on.bar()
        refresh()
    end

    refresh()
    local category = Settings.RegisterCanvasLayoutCategory(page, "Bag Wrangler")
    Settings.RegisterAddOnCategory(category)
    return category
end
