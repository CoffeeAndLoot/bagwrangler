# Manual test checklist

In-game checks only the owner can run. Tick what you saw; `[-]` is skipped by choice, with the reason.

## Install

- [ ] After a **full client restart** (a new addon is not picked up by `/reload`), Bag Wrangler is listed
      and enabled in the AddOns list; no Lua error on login.

## Combined bag

- [ ] With combined bags on, drag the bag by its title bar: it follows the mouse and stays, and the bag
      settings menu does not stay open after the drag.
- [ ] A plain click (no drag) on the title bar still opens the bag settings menu.
- [ ] Close and reopen it (keybind): it opens where you left it. Same after `/reload` and relog.
- [ ] Open the bank: the bags may shrink, but the combined bag stays in its spot, not off-screen.
- [ ] Dragging an item in the bag still moves the item, not the window.

## Reagent bag

- [ ] Combined bag moved, reagent bag opened (its keybind): it sits in the bottom-right corner, not
      glued to the combined bag.
- [ ] Drag the reagent bag: it stays at its own spot after close, reopen and `/reload`.
- [ ] `/bagw reset`: both go back to the stock stack (reagent left of the combined bag).
- [ ] Settings > Reagent bag: pick each of Stuck left, right, above and below with both bags open: the
      reagent bag jumps to that side at once (no `/reload`), 11 px apart, edges lined up.
- [ ] Stuck: drag the combined bag, then the reagent bag's title bar: both move together either way,
      and both reopen in place after a `/reload`.
- [ ] Stuck below (or above) with the combined bag near the screen's edge: the reagent bag stays on
      screen (it may overlap the combined bag there).
- [ ] Stuck: open all bags, close them, then open only the reagent bag (its bag bar slot or keybind):
      it opens where it sat beside the combined bag, not in the corner. Same after moving the
      combined bag and after a `/reload`.
- [ ] Back to Free: the reagent bag returns to its own dragged spot (or the corner if it never had one).

## Keyring

- [ ] Combined bag moved, reagent bag Stuck left, click the keyring button: the keyring window shows in
      the bottom-right corner, not hidden behind the reagent bag.
- [ ] Drag the keyring window by its title bar: only it moves; the combined and reagent bags stay put.
- [ ] Drag the combined bag (or a stuck reagent bag): the keyring window does not move.
- [ ] Close and reopen the keyring (alone, and with all bags open): it opens at its own spot, also
      after `/reload`.
- [ ] `/bagw reset` puts it back with the others.

## Bag bar

- [ ] Hide bag slots on (default): only the backpack (and keyring, if Forever shows one) is on the bar,
      with no empty frame where the bags were.
- [ ] Untick Hide reagent bag slot: the reagent slot shows right next to the backpack, the four bags
      stay hidden, no gap. Tick it again: gone.
- [ ] Pick up any item: the bag slots reappear; drop or place it: they hide again.
- [ ] Equip a new bag by dragging it onto a slot while they show.
- [ ] `/bagw` opens Options > AddOns > Bag Wrangler; unticking the box shows the stock bar at once,
      ticking it hides the slots again, no `/reload`.
- [ ] Bag keybinds (backpack, reagent bag, open all bags) still work with the slots hidden.
- [ ] In combat, pick up an item: no "action blocked" error (the slots may wait until combat ends).
