-- Bag Wrangler: move the combined bag, keep the reagent bag apart, hide the bag bar's bag slots.
-- Source of truth: D:\wow-api\<forever build>\Interface\AddOns (Blizzard_UIPanels_Game\Mainline\ContainerFrame.lua,
-- Blizzard_MainMenuBarBagButtons\Shared\BagsBar.lua). Positions are saved in screen pixels so the
-- container scale Blizzard picks (smaller while the bank is open) does not shift them.

local ADDON = ...

-- Hidden by the setting; the backpack and the keyring (no keybind in Forever) always stay.
local SLOT_NAMES = {
    "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot",
    "CharacterReagentBag0Slot",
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

local function keyFor(frame)
    if frame == ContainerFrameCombinedBags then return "combined" end
    if isReagent(frame) then return "reagent" end
end

local function place(frame, pos)
    local s = frame:GetEffectiveScale()
    frame:ClearAllPoints()
    frame:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", pos.x / s, pos.y / s)
end

-- Runs after Blizzard stacks the open bags from the bottom-right corner.
local function afterAnchors()
    local combined = ContainerFrameCombinedBags
    local reagent
    for _, frame in ipairs(ContainerFrameSettingsManager:GetBagsShown()) do
        if isReagent(frame) then reagent = frame end
    end

    if combined:IsShown() and db.combined and not blocked(combined) then
        -- Cut the reagent bag loose: it takes the corner the combined bag just left.
        if reagent and not db.reagent and not blocked(reagent) then
            reagent:ClearAllPoints()
            reagent:SetPoint(combined:GetPoint(1))
        end
        place(combined, db.combined)
    end
    if reagent and db.reagent and not blocked(reagent) then
        place(reagent, db.reagent)
    end
end

local moving = {}

local function onDragStart(frame)
    if not keyFor(frame) or blocked(frame) then return end
    -- The title bar's mouse-down opened the bag settings menu; a drag is not a click.
    local menuButton = frame.PortraitButton
    if menuButton and menuButton:IsMenuOpen() then menuButton:CloseMenu() end
    moving[frame] = true
    frame:StartMoving()
end

local function onDragStop(frame)
    local key = keyFor(frame)
    if not (key and moving[frame]) then return end
    moving[frame] = nil
    frame:StopMovingOrSizing()
    frame:SetUserPlaced(false) -- ours to keep, not the client's layout cache
    local s = frame:GetEffectiveScale()
    db[key] = { x = frame:GetLeft() * s, y = frame:GetBottom() * s }
    place(frame, db[key])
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
    if not db.hideBagSlots or holding then return end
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
    local hide = db.hideBagSlots and not holding
    for _, name in ipairs(SLOT_NAMES) do
        local button = _G[name]
        if button then button:SetShown(not hide) end
    end
    BagsBar:Layout()
end

-- Settings and slash ---------------------------------------------------------------

local category

local function registerSettings()
    category = Settings.RegisterVerticalLayoutCategory("Bag Wrangler")
    local setting = Settings.RegisterAddOnSetting(category, "BagWrangler_HideBagSlots", "hideBagSlots",
        db, Settings.VarType.Boolean, "Hide bag slots", true)
    setting:SetValueChangedCallback(applyBagBar)
    Settings.CreateCheckbox(category, setting,
        "Hide the four bag slots and the reagent bag slot on the bag bar; the backpack stays. "
        .. "They show again while you hold an item, so you can still drop a new bag in.")
    Settings.RegisterAddOnCategory(category)
end

SLASH_BAGWRANGLER1 = "/bagw"
SlashCmdList.BAGWRANGLER = function(msg)
    if strtrim(msg or ""):lower() == "reset" then
        db.combined, db.reagent = nil, nil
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
            if db.hideBagSlots then applyBagBar() end
        end
    elseif event == "PLAYER_REGEN_ENABLED" and pendingAfterCombat then
        pendingAfterCombat = false
        applyBagBar()
    end
end)
