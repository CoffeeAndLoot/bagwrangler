# Bag Wrangler design (2026-12-01)

WoW Forever addon (interface 16001, game type `camelot`). Built from the owner's ask: move the combined
bag, keep the reagent bag separate, hide the bag bar's bags (not the backpack) since keybinds open them.

## Goals

- Drag the combined bag anywhere; it stays there (account-wide, `BagWranglerDB`).
- The reagent bag is not towed by the combined bag. Once the combined bag is moved, the reagent bag
  takes the corner spot the combined bag left; it can be dragged to its own saved spot too.
- One checkbox in Options > AddOns > Bag Wrangler: **Hide bag slots** (default on). Hides
  `CharacterBag0Slot`..`CharacterBag3Slot` and `CharacterReagentBag0Slot`; the backpack and keyring stay.
  The slots show again while the cursor holds an item (Blizzard's own expand rule), so a bag can still be
  swapped in. The bar is trimmed to the shown buttons. Off means the stock bar. No `/reload`.
- `/bagw` opens the settings; `/bagw reset` drops both saved spots. (`/bw` is BigWigs'.)

## Non-goals

Retail, an options window of our own, libraries, per-character positions, bank frames.

## How (verified in `D:\wow-api\1.60.1.70862`, not yet in game)

- `UpdateContainerFrameAnchors` (global, `Mainline\ContainerFrame.lua:1380`) re-stacks every shown bag
  from the bottom-right on each open and resize, anchoring the reagent bag to the combined bag's left.
  A `hooksecurefunc` post-hook re-places our frames. Positions are saved in screen pixels
  (`GetLeft() * GetEffectiveScale()`) because Blizzard rescales bags (smaller while the bank is open).
- Container frames are reused for any bag ID, so every `ContainerFrameContainer.ContainerFrames` frame
  gets the drag hooks, which act only while it holds the reagent bag (`ContainerFrame_IsReagentBag`).
- Forever's `BagsBar` has `hideExpandToggle = true`, so the `expandBagBar` CVar does nothing there.
  The addon hides the slot buttons and calls `BagsBar:Layout()`, which anchors only shown buttons.
  Layout sizes the bar for all buttons; a `SetSize` post-hook trims it (Blizzard's callbacks hold the
  unhooked `Layout`, so hooking `Layout` would miss them).
- Keybinds (`Bindings_Camelot.xml`) call `ToggleBackpack`, `ToggleBag(5)`, `ToggleAllBags`, never the
  buttons, so hidden slots do not break them. The keyring has no keybind, so it is never hidden.
- Defensive: nothing is moved or shown on a protected frame in combat; the bag bar change waits for
  `PLAYER_REGEN_ENABLED`.

## Amendment 2026-12-01: sticky reagent bag

The owner asked for the reagent bag to optionally stick to the combined bag, all four sides. A
**Reagent bag** dropdown (`reagentSide`, default `free`): Free (as above), Stuck left (the stock spot,
bottoms lined up), right (bottoms lined up), above and below (right edges lined up), 11 px apart
(Blizzard's column gap). Stuck, the reagent bag is anchored to the combined bag, and dragging its title
bar drags the combined bag instead, so both move together. Only the combined bag's spot is saved then.
The reagent bag is clamped to the screen so a side that runs off the edge stays visible (it may
overlap). When the combined bag is closed, a stuck reagent bag behaves as Free.

Also learned in game: the title bar is covered by an invisible `ContainerFramePortraitButtonRouterTemplate`
button that sends mouse-down to the bag settings menu, so the drag handle is that button; a drag
closes the menu its mouse-down opened.

## Amendment 2026-12-01: the picker page and a sticky keyring

The owner asked for the keyring to stick to the reagent bag, and for a small drawing in place of the
dropdown (a clickable mockup was approved first). Now:

- **Stick chain** `combined <- reagent <- keyring` (`STICKS_TO`), sides in `db.reagentSide` and
  `db.keyringSide` (`free` or a side; the keyring defaults to `free`). Each pass of
  `UpdateContainerFrameAnchors` pins every open bag where Blizzard put it, then places them in chain
  order: stuck to an open base (and its spot remembered), else its saved spot, else the corner the moved
  combined bag left (first come, first served). Dragging a stuck bag drags the root of its chain.
- **The page** (`Settings.lua`) is a canvas category: plain frames and colour textures in the bag
  windows' brown, gold and white. A fixed sketch, not to scale: click a faded spot around the combined
  bag to stick the reagent bag, around the reagent bag to stick the keyring, or a Free button. The
  keyring has no spot on the side facing the combined bag. The two Hide boxes sit under the drawing as
  plain `UICheckButtonTemplate` checkboxes (the Settings API controls need a vertical-list page).
  `OnRefresh` redraws from `db`; `OnDefault` frees both and ticks both Hide boxes.

## Amendment 2026-12-01: the keyring window

Seen in game: the keyring window seemed gone. Read from source, not yet confirmed in game: Blizzard
stacks it in a new column left of the combined bag, the very spot a stuck-left reagent bag takes, so
the reagent bag covers it. The owner asked for it to move on its own, saved apart, and never to be
carried by the combined and reagent bags. So it is a third key, `keyring` (bag ID
`Enum.BagIndex.Keyring`): its own drag and saved spot, clamped to the screen. Never dragged, it takes
the corner the moved combined bag left, or is pinned where Blizzard put it. A bag Blizzard stacked on
top of it is pinned in place first, so moving the keyring carries nothing. `/bagw reset` clears it too.
Known overlap, accepted: a Free reagent bag that was never dragged also takes that corner.

## Amendment 2026-12-01: a stuck reagent bag opened alone

Seen in game: stuck, the reagent bag opened from its own slot (combined bag closed) landed in
Blizzard's corner, since a stuck bag had no spot of its own. Now every time it is stuck beside the
combined bag its screen spot is saved as `db.reagent`, so opened alone it comes back there. A drag
re-runs `UpdateContainerFrameAnchors` so the carried reagent bag records its new spot too. Side effect,
accepted: switching back to Free leaves the reagent bag where it last sat while stuck.

## Amendment 2026-12-01: reagent slot on its own box

The owner wanted the reagent bag slot back on the bar without the four bags. **Hide bag slots** now
covers `CharacterBag0Slot`..`CharacterBag3Slot` only; **Hide reagent bag slot** (`hideReagentSlot`,
default on, so nothing changed for an existing install) covers `CharacterReagentBag0Slot`.

## Amendment 2026-12-01: the anchor (a setting)

A user's ask, relayed by the owner: one spot on screen the bags build out from, say the bottom-right
corner. The first open bag in the stuck chain sits on it and the rest hang off it; close that bag and
the next one slides into the anchor. Approved as a **setting, off by default** ("Anchor the bags",
`db.anchorOn`); off, everything behaves as before.

- **The spot** (`db.anchor = { x, y, point }`, screen pixels and the bag corner pinned there) is shared
  by both modes. Set it two ways (the owner chose both): **corner buttons** (Bottom right, Bottom left,
  Top right, Top left; 20 px in from the sides and top, 90 up from the bottom to clear the action bars;
  `preset` marks which), or **dropping** the chain's first bag, where the screen quarter its centre
  lands in picks the corner (so bags grow toward the middle). Never set: the bottom-right preset.
- **Combined mode**: the chain is the combined bag, then the reagent bag if stuck, then the keyring if
  stuck and the reagent bag is in the chain. The first open member sits on the anchor (its `point`
  corner); each later open member sticks to the last open one, taking the side of the first closed slot
  between them (combined open, reagent closed, keyring open: the keyring takes the reagent bag's side of
  the combined bag). Dragging any chain member drags the first open one; dropping it sets the anchor.
  Free bags keep their own spots.
- **Separate mode** (Grouped): the anchor is the group's spot, the first open group bag's pattern
  corner (`groupPoint`) pinned on it. A stuck reagent bag takes the anchor when no group bag is open.
  The keyring is never in the chain there. Independent: no anchor.
- `/bagw reset` drops the spot (the setting stays).

## Amendment 2026-12-02: bag spacing (a setting)

The owner asked, after a screenshot of separate bags in a row, for the gap between stuck bags to be
adjustable. **Bag spacing** (`db.gap`, a slider from 0 to 40 px, default 11, Blizzard's own column gap,
so nothing moves until it is dragged) sits on the page in both modes, above the checkboxes. It is
every stuck gap (Claude's call, not objected to): between bags in a pattern, a stuck reagent bag and
the group or combined bag, and the keyring and the reagent bag. `SIDES` now hold only a direction and
`stickTo` and `Separate.lua` read the gap each layout pass (`ns.Gap()`). The page's drawings keep a
fixed sketch gap.

## Amendment 2026-12-02: slots show only for a bag

A tester (via the owner's Discord) found the bar "reverting to its original look" whenever any item was
picked up in the bags: the hidden slots followed Blizzard's expand rule, any item, vendor or guild bank
cursor. Now they show only while `GetCursorInfo()` holds an item whose class
(`C_Item.GetItemInfoInstant`, 6th return) is `Enum.ItemClass.Container` or `Quiver` (Forever is Classic
data: quivers and ammo pouches go in bag slots). No setting: an off switch would only choose the worse
behaviour. Dropped: dragging straight from a vendor or guild bank no longer shows the slots (buy it,
then pick it up from the bags).

## Amendment 2026-12-01: closing the bag closes the rest (a setting)

A user's ask, relayed by the owner: closing the bag closes the reagent bag and keyring too. In source,
the combined bag's X already does (`ContainerFrameCombinedBagsMixin:Close` calls `CloseAllBags`, which
closes bags 1-5 and the keyring), but the backpack button and keybind (`CloseBackpack`) close the
combined bag alone. **Closing the bag closes the reagent bag and keyring** (`db.closeTogether`, off by
default) hooks the main bag's `OnHide`, so every way of closing it counts: the combined bag, or with
separate bags the backpack. It then calls `CloseBag(Enum.BagIndex.ReagentBag)` and
`CloseBag(Enum.BagIndex.Keyring)`, stuck or free. Opening the bag opens nothing else. Seen working in
game with the bag bar button (v2026.12.01.4).

Bug, seen 2026-12-01: with it ticked, B (`OPENALLBAGS`, `ToggleAllBags`) never closed the bags.
`ToggleAllBags` hides the backpack, then counts the keyring and the reagent bag as open while closing
them, and reopens every bag if fewer were open than exist. The hook closed those two the instant the
combined bag hid, so they went uncounted and B reopened everything. Fixed: the hook waits one frame
(`C_Timer.After(0)`) and closes the two only if the main bag is still closed, which also leaves alone
a toggle that closes and then reopens everything.

## Amendment 2026-12-01: bag order (copied from Goblin Things)

The owner asked for Goblin Things' two bag switches here too, Goblin Things left as it is:
**New items fill bags left to right** and **Sort bags right to left** (`C_Container` Get/Set
`InsertItemsLeftToRight` / `SortBagsRightToLeft`, in this build's `ContainerDocumentation.lua`).
`BagOrder.lua` keeps the four rules Goblin Things learned on 2026-11-15 (its checklist, "Bag directions
kept through a reload"): the game forgets them at `/reload`, so a choice is saved and handed back;
handing back as the world loads did not stick, so it is checked at every `BAG_UPDATE_DELAYED`; the
game's read lags its write, so a box shows the saved choice once there is one; never chosen, the
game's value is left alone.

New here, from the owner's report: loot taken after login before the bags were ever opened went the
wrong way. `BAG_UPDATE_DELAYED` fires after an item lands, so the first loot could beat the re-apply.
Now the choice is also set unconditionally at `PLAYER_ENTERING_WORLD`, 2 and 10 seconds after it, and
at `LOOT_READY` (before loot is taken). Untested in game. `/bagw probe` prints the game's value beside
the saved choice for each.

While Goblin Things is loaded (`C_AddOns.IsAddOnLoaded("GoblinThings")`) Bag Wrangler changes
nothing and greys both boxes, "(Goblin Things handles this)": both addons re-applying at every bag
change would fight whenever their saved choices differ. The saved keys are Bag Wrangler's own
(`bagsFillLeft`, `bagsSortRight` in `BagWranglerDB`), so a choice made in Goblin Things is not carried
over.

## Approaches considered

1. Standalone addon (chosen; the owner asked for a new addon).
2. A switch on GoblinThings' Loot tab: one fewer addon, but tied to its release pipeline.
3. The `expandBagBar` CVar: dead on Forever (see above).
