# Manual test checklist

In-game checks only the owner can run. Tick what you saw; `[-]` is skipped by choice, with the reason.

## Install

- [x] After a **full client restart** (a new addon is not picked up by `/reload`), Bag Wrangler is listed
      and enabled in the AddOns list; no Lua error on login. (2026-12-01)
- [ ] After the picker build (2026-12-01, `Settings.lua` is a new file): **full client restart**, no Lua
      error on login.

## Combined bag

- [ ] With combined bags on, drag the bag by its title bar: it follows the mouse and stays, and the bag
      settings menu does not stay open after the drag.
- [ ] A plain click (no drag) on the title bar still opens the bag settings menu.
- [ ] Close and reopen it (keybind): it opens where you left it. Same after `/reload` and relog.
- [ ] Open the bank: the bags may shrink, but the combined bag stays in its spot, not off-screen.
- [ ] Dragging an item in the bag still moves the item, not the window.

## Settings page (the picker)

- [ ] `/bagw` opens Options > AddOns > Bag Wrangler: a drawing with the combined backpack, the reagent
      bag and the keyring, faded spots around them, two Free rows and two checkboxes; nothing cut off.
- [ ] Your earlier reagent choice (Stuck left, etc.) shows in the drawing; the keyring starts Free.
- [ ] Click each faded reagent spot with all bags open: the drawing and the real reagent bag both jump to
      that side at once, 11 px apart, edges lined up.
- [ ] With the reagent bag stuck, the keyring has no faded spot on the side facing the combined bag; if
      the keyring was on that side, picking the new reagent side sets the keyring Free.
- [ ] Click each faded keyring spot: the real keyring window sticks to that side of the reagent bag.
- [ ] Free buttons: the one in use stays lit; clicking it frees that bag in the drawing and in game.
- [ ] Hovering a faded spot lights it; the checkboxes show a tooltip.

## Reagent bag

- [ ] Free, combined bag moved, reagent bag opened (its keybind): it sits in the bottom-right corner, not
      glued to the combined bag.
- [ ] Free: drag the reagent bag: it stays at its own spot after close, reopen and `/reload`.
- [ ] Stuck: drag the combined bag, then the reagent bag's title bar: both move together either way,
      and both reopen in place after a `/reload`.
- [ ] Stuck below (or above) with the combined bag near the screen's edge: the reagent bag stays on
      screen (it may overlap the combined bag there).
- [ ] Stuck: open all bags, close them, then open only the reagent bag (its bag bar slot or keybind):
      it opens where it sat beside the combined bag, not in the corner.
- [ ] Back to Free: the reagent bag stays where it last sat.
- [ ] `/bagw reset`: every bag goes back to the stock stack.

## Keyring

- [ ] Free: click the keyring button: the keyring window shows, not hidden behind the reagent bag.
- [x] Free: drag the keyring window by its title bar: only it moves; the combined and reagent bags stay
      put. (2026-12-01)
- [ ] Free: drag the combined bag (or a stuck reagent bag): the keyring window does not move.
- [ ] Stuck to the reagent bag: drag the keyring, the reagent bag or the combined bag: the whole stuck
      group moves together (a Free reagent bag and its stuck keyring move as a pair).
- [ ] Stuck: close everything, open only the keyring: it opens where it last sat beside the reagent bag.
- [ ] Close and reopen the keyring (alone, and with all bags open): it opens at its own spot, also
      after `/reload`.

## Separate bags (combined bags off)

Build 2026-12-01: `Separate.lua` is a new file, so a **full client restart** first.

- [ ] Switch to separate bags from the backpack's portrait menu with the settings page open: the page
      swaps to the separate picker at once, and back again when switched back.
- [ ] Defaults (Grouped, Stack): open all bags: they stack like stock, the reagent bag on the stack's left.
- [ ] Grouped: drag any bag by its title bar: the whole group moves; drop it, close and reopen: the group
      opens there. Same after `/reload`.
- [ ] Column up and down, Row left and right: bags line up as drawn on the page, 11 px apart.
- [ ] Grid 2-5 wide, each grow direction: rows as drawn; a short bag never overlaps the row above.
- [ ] Open only bag 3: it sits at the group's spot (closed bags leave no gap).
- [ ] Reagent bag: click each faded spot round the drawn group: in game it jumps to that side of the whole
      group and moves with it while dragging; dragging the reagent bag drags the group.
- [ ] Reagent bag Free: it drags on its own and reopens at its spot.
- [ ] Independent: each bag drags alone and reopens at its own spot, also after `/reload`.
- [ ] Keyring in separate mode: drags alone, never moves with the group.
- [ ] Back to combined bags: the combined bag, reagent bag and keyring sit where they were before.
- [ ] `/bagw reset`: every bag back in the stock stack, in both modes.
- [x] The page in separate mode is not cut off at the bottom (Grid shows the most rows).
      (2026-12-01, the owner: the settings ran past the window. The page now scrolls.)
- [x] The page scrolls: the mouse wheel and the scroll bar on the right reach the last checkbox, in
      both modes; when everything fits, no scroll bar shows. Clicks on the drawings still work.
      (2026-12-01, the owner: "scrolling works".)
- [ ] Line up item rows on (default), Row growing left with the reagent bag stuck left: every bag's
      bottom row of items is level with the backpack's, the reagent bag's too; the backpack stays put
      and the others sit a little higher. Untick it: bottom edges line up again, at once.
- [ ] Same box with Grid growing up, and with Row growing right: rows line up across each row.
- [ ] Combined bags, reagent bag stuck left (and right): its item rows line up with the combined bag's.

## Bag spacing (2026-12-02)

A `/reload` is enough (no new file).

- [ ] The page shows a Bag spacing slider reading 11 px, in both modes; nothing has moved.
- [x] Separate bags in a Row with the reagent bag stuck: drag the slider to 0 and to 40: the bags close
      up and spread out at once, the reagent bag too; the value reads in px. `/reload`: it keeps it.
      (2026-12-02, the owner: "Works".)
- [ ] Column, Grid and Stack follow it too; a Grid's rows stay clear of each other at 0.
- [ ] Combined bags with the reagent bag and keyring stuck: they follow it too.
- [ ] Defaults on the page puts it back to 11.

## Anchor (2026-12-01)

`Anchor.lua` is a new file, so a **full client restart** first. Off by default: until ticked, nothing
changes.

- [ ] Tick Anchor the bags: a row of four corner buttons shows under it, Bottom right lit. Untick: the
      row goes and the bags behave as before.
- [ ] Combined bags, reagent bag and keyring stuck, all open, Bottom right: the combined bag's
      bottom-right corner sits 20 px in from the right and clear of the action bars; the reagent bag and
      keyring hang off it as stuck.
- [x] Close the combined bag: the reagent bag slides into the anchor, the keyring still on it. Reopen
      the combined bag: it takes the anchor back and the others step out beside it.
      (2026-12-01, the owner: works when clicking the bag bar buttons. A keybind that toggles all bags
      opens and closes them together, so nothing slides; expected, and now said in the tooltip.)
- [ ] Hover Anchor the bags: the tooltip says a bag closed on its own slides the next one in, and that
      an all-bags keybind moves them together.
- [ ] Combined open, reagent bag closed, keyring open: the keyring takes the reagent bag's side of the
      combined bag.
- [ ] Each corner button: the chain moves to that corner at once and grows toward the screen's middle.
- [ ] Drag any chain bag and drop it in the top-left quarter: it pins by its top-left corner there; the
      corner row reads "Set where you last dropped the bags." Close and reopen: same spot. `/reload`: same.
- [ ] A Free reagent bag (or keyring) keeps its own spot; only stuck bags follow the anchor.
- [ ] Separate bags, Grouped: the group's first bag sits on the anchor; close every group bag with the
      reagent bag stuck and open: the reagent bag takes the anchor.
- [ ] `/bagw reset`: back to the bottom-right preset, the box stays ticked.

## Closing the bag closes the rest (2026-12-01)

A `/reload` is enough (no new file). Off by default.

- [ ] Off: close the combined bag with the backpack button on the bag bar: the reagent bag and keyring
      stay open (as before).
- [x] Tick it, open the combined bag, reagent bag and keyring; close the combined bag with the backpack
      button: all three close. Same with the backpack keybind, and with the bag's X.
      (2026-12-01, the owner: "works".)
- [ ] With it ticked, open the reagent bag alone (its slot or keybind): it opens; the combined bag
      does not open with it, nor close it.
- [x] With it ticked, B (Open All Bags) opens every bag, and B again closes them all. (Bug seen
      2026-12-01: B never closed, since the reagent bag and keyring were shut before Blizzard counted
      them. The hook now waits a frame.) (2026-12-01, the owner: "B works now".)
- [ ] With it ticked and only the combined bag open, B opens every bag (the reagent bag and keyring stay
      open, not shut a frame later).
- [ ] Separate bags: close the backpack (its button, keybind or X): the reagent bag and keyring close
      too; bags 1-4 behave as Blizzard has them.
- [ ] Switch between combined and separate bags with all open: no Lua error, and the bags reopen in the
      new mode as Blizzard does.

## Bag order (2026-12-01)

`BagOrder.lua` is a new file, so a **full client restart** first. Goblin Things **disabled** for all but
the last two lines.

- [ ] The page shows New items fill bags left to right and Sort bags right to left under Line up item
      rows, each reading the game's own setting before you click it.
- [ ] Tick New items fill bags left to right, loot or buy something: it lands at the other end of your
      bags from before. Untick: back to the first end.
- [ ] Tick it, log out fully and back in, and **without opening any bag** kill and loot a mob: the loot
      lands at the ticked end. Same after a `/reload`. If not, run `/bagw probe` and send its line.
- [ ] Sort bags right to left: tick and untick, the box keeps your choice through a `/reload`.
- [ ] `/bagw probe` reads "fill left to right: game true, saved true" (or false and false) after a choice.
- [ ] Goblin Things enabled again: both boxes are greyed with "(Goblin Things handles this)", clicking
      does nothing, and Goblin Things' own boxes still work as before.
- [ ] With both enabled, loot several items: no flip-flopping of where they land.

## Bag bar

- [x] Hide bag slots on (default): only the backpack (and keyring) is on the bar, with no empty frame
      where the bags were. (2026-12-01)
- [ ] Untick Hide reagent bag slot: the reagent slot shows right next to the backpack, the four bags
      stay hidden, no gap. Tick it again: gone.
- [-] Pick up any item: the bag slots reappear; drop or place it: they hide again. (Replaced 2026-12-02:
      a tester found the bar jumping at every item moved, so only a bag shows the slots now.)
- [x] Pick up a potion, cloth or a piece of gear from your bags: the bar stays as it is.
      (2026-12-02, the owner: "it works".)
- [x] Pick up a bag (and, if you have one, a quiver or ammo pouch): the hidden slots show; put it
      down: they hide again. Drop it onto a slot: it equips. (2026-12-02, the owner: "it works".)
- [ ] Equip a new bag by dragging it onto a slot while they show.
- [ ] Unticking a Hide box shows those slots at once, ticking hides them again, no `/reload`.
- [ ] Bag keybinds (backpack, reagent bag, open all bags) still work with the slots hidden.
- [ ] In combat, pick up an item: no "action blocked" error (the slots may wait until combat ends).
