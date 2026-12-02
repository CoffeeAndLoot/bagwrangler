-- Bag Wrangler: move the combined bag, stick or free the reagent bag and keyring, hide bag bar slots.
-- Source of truth: D:\wow-api\<forever build>\Interface\AddOns (Blizzard_UIPanels_Game\Mainline\ContainerFrame.lua,
-- Blizzard_MainMenuBarBagButtons\Shared\BagsBar.lua). Positions are saved in screen pixels so the
-- container scale Blizzard picks (smaller while the bank is open) does not shift them.
-- The settings page lives in Settings.lua; this file owns every bag and bar change.

local ADDON, ns = ...

-- Bag bar buttons each setting hides; the backpack and the keyring button always stay.
local SLOT_GROUPS = {
    hideBagSlots = { "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot" },
    hideReagentSlot = { "CharacterReagentBag0Slot" },
}

-- Hidden bag slots show while the cursor holds something that goes in one: a bag, or (Forever being
-- Classic data) a quiver or ammo pouch. Blizzard's own rule (MainMenuBarBagManager) expands the bar
-- for any item, a vendor's or the guild bank's too; that made the bar jump at every item moved in
-- the bags (a tester's report, 2026-12-02), so only these classes count.
local BAG_CLASSES = {
    [Enum.ItemClass.Container] = true,
    [Enum.ItemClass.Quiver] = true,
}

local function holdingABag()
    local infoType, itemID = GetCursorInfo()
    if infoType ~= "item" or not itemID then return false end
    local classID = select(6, C_Item.GetItemInfoInstant(itemID))
    return BAG_CLASSES[classID] == true
end

-- The stick chain: the reagent bag can stick to the combined bag, the keyring to the reagent bag.
-- Placed in this order, so a bag is always placed after the one it sticks to.
local ORDER = { "combined", "reagent", "keyring" }
local STICKS_TO = { reagent = "combined", keyring = "reagent" }

-- Where a stuck bag sits against the bag it sticks to: its point, that bag's point, and which way the
-- gap runs (x, y). "left" is the stock reagent spot, bottoms lined up.
local SIDES = {
    left  = { "BOTTOMRIGHT", "BOTTOMLEFT", -1, 0 },
    right = { "BOTTOMLEFT", "BOTTOMRIGHT", 1, 0 },
    above = { "BOTTOMRIGHT", "TOPRIGHT", 0, 1 },
    below = { "TOPRIGHT", "BOTTOMRIGHT", 0, -1 },
}

local db
local holding = false
local pendingAfterCombat = false

-- The gap between stuck bags ("Bag spacing"); 11 is Blizzard's own gap between bag columns.
local DEFAULT_GAP = 11
local function gap()
    return db.gap or DEFAULT_GAP
end

local function blocked(frame)
    return frame:IsProtected() and InCombatLockdown()
end

-- Bag windows ----------------------------------------------------------------

local function keyFor(frame)
    if frame == ContainerFrameCombinedBags then return "combined" end
    local id = frame.GetBagID and frame:GetBagID()
    if not id then return end
    if ContainerFrame_IsReagentBag(id) then return "reagent" end
    if id == Enum.BagIndex.Keyring then return "keyring" end
end

-- The side a bag is stuck on, or nil when it is free (the combined bag never sticks).
local function sideOf(key)
    return SIDES[db[key .. "Side"]]
end

local function shownBags()
    local shown = ContainerFrameSettingsManager:GetBagsShown()
    local bags = {}
    for _, frame in ipairs(shown) do
        local key = keyFor(frame)
        if key then bags[key] = frame end
    end
    return bags, shown
end

-- A saved spot is a corner in screen pixels: `point` (bottom-left unless given) at x, y.
local function place(frame, pos)
    local s = frame:GetEffectiveScale()
    frame:ClearAllPoints()
    frame:SetPoint(pos.point or "BOTTOMLEFT", UIParent, "BOTTOMLEFT", pos.x / s, pos.y / s)
end

local function spotOf(frame)
    local s = frame:GetEffectiveScale()
    local left, bottom = frame:GetLeft(), frame:GetBottom()
    if left and bottom then return { x = left * s, y = bottom * s } end
end

local function remember(frame, key)
    db[key] = spotOf(frame) or db[key]
end

-- How far a bag's bottom row of items sits above its bottom edge. Blizzard fills slots from the bottom
-- row up; the backpack's (and combined bag's) money bar raises its rows above the other bags'.
local function itemPad(frame)
    local bottom = frame:GetBottom()
    if not (bottom and frame.Items) then return 0 end
    local low
    for _, button in ipairs(frame.Items) do
        local b = button:IsShown() and button:GetBottom()
        if b and (not low or b < low) then low = b end
    end
    return low and (low - bottom) or 0
end

-- The lift that lines `frame`'s item rows up with `base`'s when their bottoms sit side by side
-- (the "Line up item rows" box). Same scale for every bag window.
local function rowLift(base, frame)
    if not db.alignRows then return 0 end
    return itemPad(base) - itemPad(frame)
end

-- Sticks `frame` on `side` of `base`; beside it (left, right), its item rows line up with `rowBase`'s.
local function stickTo(frame, base, side, rowBase)
    local s = SIDES[side]
    local x, y = s[3] * gap(), s[4] * gap()
    if side == "left" or side == "right" then y = y + rowLift(rowBase or base, frame) end
    frame:ClearAllPoints()
    frame:SetPoint(s[1], base, s[2], x, y)
end

-- Shared with Separate.lua.
ns.Gap, ns.SIDES, ns.place, ns.spotOf, ns.rowLift, ns.stickTo = gap, SIDES, place, spotOf, rowLift, stickTo

local function usingCombined()
    return ContainerFrameSettingsManager:IsUsingCombinedBags()
end

-- The anchored chain in combined mode: the combined bag, then the reagent bag if stuck, then the
-- keyring if stuck and the reagent bag is in the chain.
local function anchorChain()
    local chain = { "combined" }
    if sideOf("reagent") then
        chain[2] = "reagent"
        if sideOf("keyring") then chain[3] = "keyring" end
    end
    return chain
end

local function inAnchorChain(key)
    if not db.anchorOn then return false end
    for _, k in ipairs(anchorChain()) do
        if k == key then return true end
    end
    return false
end

-- The first open chain bag sits on the anchor; each later open one sticks to the last open one,
-- taking the side of the first closed slot between them (the chain closes ranks).
-- Returns the keys it placed.
local function placeAnchorChain(bags)
    local placed = {}
    local spot = ns.AnchorSpot(db)
    local base, slotSide
    for _, key in ipairs(anchorChain()) do
        placed[key] = true
        local frame = bags[key]
        if frame then
            if base then
                stickTo(frame, base, slotSide or db[key .. "Side"])
            else
                ns.PlaceAtAnchor(frame, spot)
            end
            base, slotSide = frame, nil
        elseif base and not slotSide then
            slotSide = db[key .. "Side"]
        end
    end
    return placed
end

-- Runs after Blizzard stacks the open bags from the bottom-right corner, each anchored to the last.
local function afterAnchors()
    local bags, shown = shownBags()
    for _, frame in ipairs(shown) do
        if blocked(frame) then return end
    end
    local combinedMode = usingCombined()

    -- Blizzard's corner, read before the first bag leaves it.
    local corner
    if combinedMode then
        corner = db.combined and bags.combined and { bags.combined:GetPoint(1) } or nil
    else
        corner = shown[1] and { shown[1]:GetPoint(1) } or nil
    end

    -- Pin every open bag where Blizzard put it, so moving one never carries another along.
    local spots = {}
    for _, frame in ipairs(shown) do spots[frame] = spotOf(frame) end
    for frame, pos in pairs(spots) do place(frame, pos) end

    if not combinedMode then
        ns.SeparateLayout(db, shown, corner)
        return
    end

    local anchored = db.anchorOn and placeAnchorChain(bags) or {}

    for _, key in ipairs(ORDER) do
        local frame = bags[key]
        if frame and not anchored[key] then
            frame:SetClampedToScreen(true) -- a stuck side, or a spot saved elsewhere, can run off screen
            local side, base = sideOf(key), bags[STICKS_TO[key]]
            if side and base then
                stickTo(frame, base, db[key .. "Side"])
                -- Remember where that put it, so opened alone it comes back here.
                remember(frame, key)
            elseif db[key] then
                place(frame, db[key])
            elseif corner and key ~= "combined" then
                -- Never dragged: take the corner the moved combined bag left (first come, first served).
                frame:ClearAllPoints()
                frame:SetPoint(unpack(corner))
                corner = nil
            end
        end
    end
end

-- The bag a drag really moves: a stuck bag moves the one it is stuck to, down the whole chain.
-- With the anchor on, a chain bag moves the chain's first open bag.
local function dragRoot(frame)
    local bags = shownBags()
    local key = keyFor(frame)
    if inAnchorChain(key) then
        for _, k in ipairs(anchorChain()) do
            if bags[k] then return bags[k] end
        end
    end
    while key and sideOf(key) and bags[STICKS_TO[key]] do
        key = STICKS_TO[key]
    end
    return key and bags[key]
end

local moving = {}

local function onDragStart(frame)
    local target
    if usingCombined() then
        target = dragRoot(frame)
    else
        target = ns.SeparateDragRoot(db, frame, ContainerFrameSettingsManager:GetBagsShown())
    end
    if not target or blocked(target) then return end
    -- The title bar's mouse-down opened the bag settings menu; a drag is not a click.
    local menuButton = frame.PortraitButton
    if menuButton and menuButton:IsMenuOpen() then menuButton:CloseMenu() end
    moving[frame] = target
    target:StartMoving()
end

local function onDragStop(frame)
    local target = moving[frame]
    if not target then return end
    moving[frame] = nil
    target:StopMovingOrSizing()
    target:SetUserPlaced(false) -- ours to keep, not the client's layout cache
    if usingCombined() then
        local key = keyFor(target)
        if inAnchorChain(key) then
            db.anchor = ns.AnchorFromDrop(target) or db.anchor -- the chain's first open bag
        elseif key then
            remember(target, key)
        end
    else
        ns.SeparateSave(db, target, ContainerFrameSettingsManager:GetBagsShown())
    end
    -- Re-run the layout so bags stuck to this one record their new spots too.
    UpdateContainerFrameAnchors()
end

-- An invisible button (ContainerFramePortraitButtonRouterTemplate) covers the whole title bar and
-- forwards mouse-down to the portrait's menu, so the title bar is the drag handle, not the frame.
local function titleBarOf(frame)
    for _, child in ipairs({ frame:GetChildren() }) do
        if child.routeToSibling == "PortraitButton" then return child end
    end
end

-- "Closing the bag closes the reagent bag and keyring": when the main bag hides, however it was
-- closed, the other two go with it. The main bag is the combined bag, or with separate bags the
-- backpack. Its X already does this (CloseAllBags); the backpack button and keybind do not.
-- One frame later, and only if the main bag is still closed: ToggleAllBags (the B key) hides the
-- main bag, then counts the reagent bag and keyring as open while closing them, and reopens every
-- bag if too few were open. Closing them at once lost that count, so B could never close the bags
-- (seen 2026-12-01). Waiting also leaves alone a toggle that closes and then reopens everything.
local function mainBagOpen()
    if usingCombined() then return ContainerFrameCombinedBags:IsShown() end
    return IsBagOpen(Enum.BagIndex.Backpack)
end

local function closeTheRest(frame)
    if not db.closeTogether then return end
    local main
    if usingCombined() then
        main = frame == ContainerFrameCombinedBags
    else
        main = frame ~= ContainerFrameCombinedBags and frame.GetBagID
            and frame:GetBagID() == Enum.BagIndex.Backpack
    end
    if not main then return end
    C_Timer.After(0, function()
        if mainBagOpen() then return end
        CloseBag(Enum.BagIndex.ReagentBag)
        CloseBag(Enum.BagIndex.Keyring)
    end)
end

local function hookDrag(frame)
    local handles = { frame, titleBarOf(frame) }
    for _, handle in ipairs(handles) do
        handle:RegisterForDrag("LeftButton")
        handle:HookScript("OnDragStart", function() onDragStart(frame) end)
        handle:HookScript("OnDragStop", function() onDragStop(frame) end)
    end
end

-- Bag bar ----------------------------------------------------------------------

local function shownLength(bar)
    local horizontal = bar:IsHorizontal()
    local total, count = 0, 0
    for _, button in MainMenuBarBagManager:EnumerateBagButtons() do
        if button:IsShown() then
            total = total + (horizontal and button:GetWidth() or button:GetHeight())
            count = count + 1
        end
    end
    return total + math.max(count - 1, 0) * (bar.bagPadding or 0)
end

-- Blizzard's Layout sizes the bar for every button, shown or not; trim it to the shown ones.
-- Hooked on SetSize, not Layout: Blizzard's own callbacks hold the unhooked Layout function.
local function afterBarSetSize(bar)
    if holding or not (db.hideBagSlots or db.hideReagentSlot) then return end
    if bar:IsHorizontal() then
        bar:SetWidth(shownLength(bar))
    else
        bar:SetHeight(shownLength(bar))
    end
end

local function applyBagBar()
    if not BagsBar then return end
    if blocked(BagsBar) then
        pendingAfterCombat = true
        return
    end
    for key, names in pairs(SLOT_GROUPS) do
        local hide = db[key] and not holding
        for _, name in ipairs(names) do
            local button = _G[name]
            if button then button:SetShown(not hide) end
        end
    end
    BagsBar:Layout()
end

-- Slash ---------------------------------------------------------------------------------

local category, refreshSettings

SLASH_BAGWRANGLER1 = "/bagw"
SlashCmdList.BAGWRANGLER = function(msg)
    local word = strtrim(msg or ""):lower()
    if word == "reset" then
        db.combined, db.reagent, db.keyring, db.group, db.anchor = nil, nil, nil, nil, nil
        db.bags = {}
        UpdateContainerFrameAnchors()
        print("|cffd4a017Bag Wrangler:|r bags back in their stock spots.")
    elseif word == "probe" then
        print("|cffd4a017Bag Wrangler:|r " .. (usingCombined() and "combined" or "separate") .. " bags; "
            .. ns.BagOrderProbe(db))
    else
        Settings.OpenToCategory(category:GetID())
    end
end

-- Events ------------------------------------------------------------------------------

local events = CreateFrame("Frame")
events:RegisterEvent("ADDON_LOADED")
events:RegisterEvent("PLAYER_ENTERING_WORLD")
events:RegisterEvent("CURSOR_CHANGED")
events:RegisterEvent("PLAYER_REGEN_ENABLED")
events:RegisterEvent("USE_COMBINED_BAGS_CHANGED")
events:RegisterEvent("BAG_UPDATE_DELAYED")
events:RegisterEvent("LOOT_READY")

-- Separate-mode defaults: Blizzard's own stack, so nothing moves until the player picks something.
local SEPARATE_DEFAULTS = {
    layout = "grouped", pattern = "stack", hGrow = "left", vGrow = "up", gridWidth = 3, reagentSide = "left",
}

events:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= ADDON then return end
        BagWranglerDB = BagWranglerDB or {}
        db = BagWranglerDB
        if db.hideBagSlots == nil then db.hideBagSlots = true end
        if db.hideReagentSlot == nil then db.hideReagentSlot = true end
        if db.alignRows == nil then db.alignRows = true end
        db.gap = db.gap or DEFAULT_GAP
        db.reagentSide = db.reagentSide or "free"
        db.keyringSide = db.keyringSide or "free"
        db.separate = db.separate or {}
        for key, value in pairs(SEPARATE_DEFAULTS) do
            if db.separate[key] == nil then db.separate[key] = value end
        end
        db.bags = db.bags or {}

        category, refreshSettings = ns.BuildSettings(db, {
            bar = applyBagBar,
            layout = function() UpdateContainerFrameAnchors() end,
            combined = usingCombined,
        })
        hooksecurefunc("UpdateContainerFrameAnchors", afterAnchors)
        hookDrag(ContainerFrameCombinedBags)
        ContainerFrameCombinedBags:HookScript("OnHide", closeTheRest)
        for _, frame in ipairs(ContainerFrameContainer.ContainerFrames or {}) do
            hookDrag(frame)
            frame:HookScript("OnHide", closeTheRest)
        end
        if BagsBar then hooksecurefunc(BagsBar, "SetSize", afterBarSetSize) end
        events:UnregisterEvent("ADDON_LOADED")
    elseif not db then
        return
    elseif event == "PLAYER_ENTERING_WORLD" then
        applyBagBar()
        -- Bag order: the game may drop it while the world finishes loading, so hand it back now and
        -- twice more, before any loot can land.
        ns.BagOrderApply(db, true)
        C_Timer.After(2, function() ns.BagOrderApply(db, true) end)
        C_Timer.After(10, function() ns.BagOrderApply(db, true) end)
    elseif event == "LOOT_READY" then
        ns.BagOrderApply(db, true) -- just before the loot is taken
    elseif event == "BAG_UPDATE_DELAYED" then
        ns.BagOrderApply(db, false)
    elseif event == "CURSOR_CHANGED" then
        local now = holdingABag()
        if now ~= holding then
            holding = now
            if db.hideBagSlots or db.hideReagentSlot then applyBagBar() end
        end
    elseif event == "PLAYER_REGEN_ENABLED" and pendingAfterCombat then
        pendingAfterCombat = false
        applyBagBar()
    elseif event == "USE_COMBINED_BAGS_CHANGED" then
        -- Blizzard reopens the bags in the new mode on the same event; lay them out once it has.
        C_Timer.After(0, function()
            UpdateContainerFrameAnchors()
            refreshSettings()
        end)
    end
end)
