-- New items fill bags left to right, and Sort bags right to left: the game's own switches
-- (C_Container Get/Set InsertItemsLeftToRight and SortBagsRightToLeft, ContainerDocumentation.lua),
-- which no Blizzard window offers. Copied from Goblin Things' Loot tab with what it learned there
-- (its docs/manual-test-checklist.md, 2026-11-15):
--   * the game forgets them at /reload, so a choice is saved and handed back;
--   * handing it back as the world loaded did not stick, so it is checked again at every bag change;
--   * the game's read lags its write, so a box shows the saved choice once there is one;
--   * never chosen, the game's own value is left alone.
-- New here (the owner, 2026-12-01: loot taken before the bags were ever opened went the wrong way):
-- it is also handed back a few seconds after each loading screen and just before loot is taken.
-- While Goblin Things is loaded it owns them: two addons handing values back would fight.

local _, ns = ...

local ORDER = {
    insert = { key = "bagsFillLeft", get = "GetInsertItemsLeftToRight", set = "SetInsertItemsLeftToRight" },
    sort = { key = "bagsSortRight", get = "GetSortBagsRightToLeft", set = "SetSortBagsRightToLeft" },
}

-- The game's value, true or false; nil when it gives no answer.
local function gameValue(which)
    local fn = C_Container and C_Container[ORDER[which].get]
    if not fn then return nil end
    local ok, value = pcall(fn)
    if ok and type(value) == "boolean" then return value end
end

local function setGame(which, on)
    local fn = C_Container and C_Container[ORDER[which].set]
    if fn then pcall(fn, on == true) end
end

function ns.BagOrderOwnedElsewhere()
    return C_AddOns and C_AddOns.IsAddOnLoaded and C_AddOns.IsAddOnLoaded("GoblinThings") and true or false
end

-- What a box shows: the saved choice once there is one, else the game's.
function ns.BagOrderGet(db, which)
    local chosen = db[ORDER[which].key]
    if type(chosen) == "boolean" then return chosen end
    return gameValue(which) == true
end

function ns.BagOrderSet(db, which, on)
    if ns.BagOrderOwnedElsewhere() then return end
    db[ORDER[which].key] = on == true
    setGame(which, on)
end

-- Hands saved choices back to the game. `always` sets them even where the game already reads the
-- same (its read is not to be trusted at login); otherwise only where it differs.
function ns.BagOrderApply(db, always)
    if ns.BagOrderOwnedElsewhere() then return end
    for which, o in pairs(ORDER) do
        local chosen = db[o.key]
        if type(chosen) == "boolean" and (always or gameValue(which) ~= chosen) then
            setGame(which, chosen)
        end
    end
end

-- One line for /bagw probe.
function ns.BagOrderProbe(db)
    local function part(label, which)
        return label .. ": game " .. tostring(gameValue(which)) .. ", saved "
            .. tostring(db[ORDER[which].key])
    end
    return part("fill left to right", "insert") .. "; " .. part("sort right to left", "sort")
        .. (ns.BagOrderOwnedElsewhere() and "; Goblin Things owns them" or "")
        .. " (nil: no answer, or never chosen)."
end
