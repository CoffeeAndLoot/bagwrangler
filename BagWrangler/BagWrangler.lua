-- Bag Wrangler: move the combined bag, keep the reagent bag apart, hide the bag bar's bag slots.
-- Source of truth: D:\wow-api\<forever build>\Interface\AddOns (Blizzard_UIPanels_Game\Mainline\ContainerFrame.lua,
-- Blizzard_MainMenuBarBagButtons\Shared\BagsBar.lua). Positions are saved in screen pixels so the
-- container scale Blizzard picks (smaller while the bank is open) does not shift them.

local ADDON = ...

-- Bag bar buttons each setting hides; the backpack and the keyring (no keybind in Forever) always stay.
local SLOT_GROUPS = {
    hideBagSlots = { "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot" },
    hideReagentSlot = { "CharacterReagentBag0Slot" },
}

-- Same cursor types Blizzard's MainMenuBarBagManager expands the bar for.
local HOLDING_TYPES = {
    [Enum.UICursorType.Item] = true,
    [Enum.UICursorType.Merchant] = true,
    [Enum.UICursorType.GuildBank] = true,
}

local db
local holding = false
local pendingAfterCombat = false

local function blocked(frame)
    return frame:IsProtected() and InCombatLockdown()
end

-- Bag windows ----------------------------------------------------------------

local function isReagent(frame)
    return frame.GetBagID and ContainerFrame_IsReagentBag(frame:GetBagID())
end

local function isKeyring(frame)
    return frame.GetBagID and frame:GetBagID() == Enum.BagIndex.Keyring
end

local function keyFor(frame)
    if frame == ContainerFrameCombinedBags then return "combined" end
    if isReagent(frame) then return "reagent" end
    if isKeyring(frame) then return "keyring" end
end

-- Where a stuck reagent bag sits against the combined bag: its point, the combined bag's point, x, y.
-- 11 is Blizzard's own gap between bag columns; "left" is the stock spot, bottoms lined up.
local GAP = 11
local SIDES = {
    left  = { "BOTTOMRIGHT", "BOTTOMLEFT", -GAP, 0 },
    right = { "BOTTOMLEFT", "BOTTOMRIGHT", GAP, 0 },
    above = { "BOTTOMRIGHT", "TOPRIGHT", 0, GAP },
    below = { "TOPRIGHT", "BOTTOMRIGHT", 0, -GAP },
}

local function stuckSide()
    return SIDES[db.reagentSide]
end

local function place(frame, pos)
    local s = frame:GetEffectiveScale()
    frame:ClearAllPoints()
    frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", pos.x / s, pos.y / s)
end

local function spotOf(frame)
    local s = frame:GetEffectiveScale()
    local left, bottom = frame:GetLeft(), frame:GetBottom()
    if left and bottom then return { x = left * s, y = bottom * s } end
end

local function remember(frame, key)
    db[key] = spotOf(frame) or db[key]
end

-- The keyring keeps its own spot and is never part of the combined and reagent pair. Blizzard puts
-- it in a new column left of the combined bag, where a stuck-left reagent bag would cover it.
-- Never dragged, it takes the corner the moved combined bag left (`corner`).
local function placeKeyring(keyring, corner, shown)
    if blocked(keyring) then return end
    -- A bag Blizzard stacked on top of the keyring stays put when the keyring moves.
    for _, frame in ipairs(shown) do
        if frame ~= keyring and select(2, frame:GetPoint(1)) == keyring then
            local pos = spotOf(frame)
            if pos and not blocked(frame) then place(frame, pos) end
        end
    end
    if db.keyring then
        place(keyring, db.keyring)
    elseif corner then
        keyring:ClearAllPoints()
        keyring:SetPoint(unpack(corner))
    else
        -- Pin it where Blizzard put it, so it does not ride along with a bag it was stacked on.
        local pos = spotOf(keyring)
        if pos then place(keyring, pos) end
    end
end

-- Runs after Blizzard stacks the open bags from the bottom-right corner.
local function afterAnchors()
    local combined = ContainerFrameCombinedBags
    local shown = ContainerFrameSettingsManager:GetBagsShown()
    local reagent, keyring
    for _, frame in ipairs(shown) do
        if isReagent(frame) then reagent = frame end
        if isKeyring(frame) then keyring = frame end
    end

    -- Blizzard's corner, read before the combined bag leaves it.
    local corner = db.combined and combined:IsShown() and { combined:GetPoint(1) } or nil

    -- Clamped: a stuck side, or a spot saved at another resolution, can run off the screen's edge.
    if reagent then reagent:SetClampedToScreen(true) end
    if keyring then
        keyring:SetClampedToScreen(true)
        placeKeyring(keyring, corner, shown)
    end

    local side = stuckSide()
    if side and reagent and combined:IsShown() then
        if blocked(combined) or blocked(reagent) then return end
        if db.combined then place(combined, db.combined) end
        reagent:ClearAllPoints()
        reagent:SetPoint(side[1], combined, side[2], side[3], side[4])
        -- Remember where that put it, so opened alone (combined bag closed) it comes back here.
        remember(reagent, "reagent")
        return
    end

    if combined:IsShown() and db.combined and not blocked(combined) then
        -- Cut the reagent bag loose: it takes the corner the combined bag just left.
        if reagent and not db.reagent and not blocked(reagent) then
            reagent:ClearAllPoints()
            reagent:SetPoint(unpack(corner))
        end
        place(combined, db.combined)
    end
    if reagent and db.reagent and not blocked(reagent) then
        place(reagent, db.reagent)
    end
end

local moving = {}

local function onDragStart(frame)
    local key = keyFor(frame)
    if not key then return end
    -- A stuck reagent bag drags the combined bag, which carries it along.
    local target = frame
    local combined = ContainerFrameCombinedBags
    if key == "reagent" and stuckSide() and combined:IsShown() then target = combined end
    if blocked(target) then return end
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
    local key = keyFor(target)
    if not key then return end
    remember(target, key)
    -- Re-run the layout so a stuck reagent bag, carried along, records its new spot too.
    UpdateContainerFrameAnchors()
end

-- An invisible button (ContainerFramePortraitButtonRouterTemplate) covers the whole title bar and
-- forwards mouse-down to the portrait's menu, so the title bar is the drag handle, not the frame.
local function titleBarOf(frame)
    for _, child in ipairs({ frame:GetChildren() }) do
        if child.routeToSibling == "PortraitButton" then return child end
    end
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

-- Settings and slash ---------------------------------------------------------------

local category

local function registerSettings()
    category = Settings.RegisterVerticalLayoutCategory("Bag Wrangler")

    local function hideCheckbox(key, label, tooltip)
        local setting = Settings.RegisterAddOnSetting(category, "BagWrangler_" .. key, key,
            db, Settings.VarType.Boolean, label, true)
        setting:SetValueChangedCallback(applyBagBar)
        Settings.CreateCheckbox(category, setting, tooltip
            .. " It shows again while you hold an item, so you can still drop a new bag in.")
    end
    hideCheckbox("hideBagSlots", "Hide bag slots", "Hide the four bag slots on the bag bar; the backpack stays.")
    hideCheckbox("hideReagentSlot", "Hide reagent bag slot", "Hide the reagent bag slot on the bag bar.")

    local side = Settings.RegisterAddOnSetting(category, "BagWrangler_ReagentSide", "reagentSide",
        db, Settings.VarType.String, "Reagent bag", "free")
    side:SetValueChangedCallback(function() UpdateContainerFrameAnchors() end)
    Settings.CreateDropdown(category, side, function()
        local choices = Settings.CreateControlTextContainer()
        choices:Add("free", "Free", "Drag it on its own; it no longer follows the combined bag.")
        choices:Add("left", "Stuck left", "Blizzard's own spot, bottoms lined up.")
        choices:Add("right", "Stuck right")
        choices:Add("above", "Stuck above")
        choices:Add("below", "Stuck below")
        return choices:GetData()
    end, "Stuck, it moves with the combined bag; dragging either one moves both.")

    Settings.RegisterAddOnCategory(category)
end

SLASH_BAGWRANGLER1 = "/bagw"
SlashCmdList.BAGWRANGLER = function(msg)
    if strtrim(msg or ""):lower() == "reset" then
        db.combined, db.reagent, db.keyring = nil, nil, nil
        UpdateContainerFrameAnchors()
        print("|cffd4a017Bag Wrangler:|r bags back in their stock spots.")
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

events:SetScript("OnEvent", function(_, event, ...)
    if event == "ADDON_LOADED" then
        if ... ~= ADDON then return end
        BagWranglerDB = BagWranglerDB or {}
        db = BagWranglerDB
        if db.hideBagSlots == nil then db.hideBagSlots = true end
        if db.hideReagentSlot == nil then db.hideReagentSlot = true end
        if db.reagentSide == nil then db.reagentSide = "free" end

        registerSettings()
        hooksecurefunc("UpdateContainerFrameAnchors", afterAnchors)
        hookDrag(ContainerFrameCombinedBags)
        for _, frame in ipairs(ContainerFrameContainer.ContainerFrames or {}) do
            hookDrag(frame)
        end
        if BagsBar then hooksecurefunc(BagsBar, "SetSize", afterBarSetSize) end
        events:UnregisterEvent("ADDON_LOADED")
    elseif not db then
        return
    elseif event == "PLAYER_ENTERING_WORLD" then
        applyBagBar()
    elseif event == "CURSOR_CHANGED" then
        local _, newCursorType = ...
        local now = HOLDING_TYPES[newCursorType] == true
        if now ~= holding then
            holding = now
            if db.hideBagSlots or db.hideReagentSlot then applyBagBar() end
        end
    elseif event == "PLAYER_REGEN_ENABLED" and pendingAfterCombat then
        pendingAfterCombat = false
        applyBagBar()
    end
end)
