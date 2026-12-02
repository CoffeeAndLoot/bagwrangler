# Bag Wrangler

A small WoW Forever addon. It works with combined bags and with separate bags, and its page in
Options > AddOns > Bag Wrangler shows the choices for the one you use.

**Combined bags**

- **Drag the combined bag** anywhere; it stays put.
- **Stick the reagent bag and keyring** where you like on a little drawing of your bags: the reagent
  bag to any side of the combined bag, the keyring to any side of the reagent bag, or either one
  **Free** to drag on its own. A stuck bag drags its whole group.

**Separate bags**

- **Grouped**: drag any bag and they all move, laid out as a **Stack** (Blizzard's own), a **Column**,
  a **Row** or a **Grid** 2-5 wide, each growing the way you pick.
- **Independent**: every bag drags on its own and keeps its own spot.
- **Reagent bag**: stuck to any side of the whole group, or Free.
- **Keyring**: always drags on its own.
- **Line up item rows** (on by default): the backpack's money bar makes it taller at the bottom, so bags
  beside it sit a little higher and every row of items lines up. It works for a reagent bag beside the
  combined bag too.

**Bag spacing**: a slider for the gap between stuck bags, 0 to 40 px (11 by default, the game's own).

**Anchor** (off by default)

- **Anchor the bags**: one spot your bags build out from, set with a corner button (bottom right, bottom
  left, top right, top left) or by dropping the first bag anywhere. The first open bag sits on it and
  stuck bags hang off it; close that bag on its own (its bag bar button or its X) and the next one
  slides into the spot. A keybind that opens or closes all your bags moves them all at once, so nothing
  slides then. Free bags keep their own spots.

**Closing the bag closes the reagent bag and keyring** (off by default): close the combined bag (with
separate bags, the backpack) any way you like and the other two close with it.

**Bag order**

- **New items fill bags left to right** and **Sort bags right to left**: the game's own settings, which
  it forgets at every reload; Bag Wrangler remembers your choice and hands it back, at login and before
  each loot. While Goblin Things is enabled, it handles these instead.

**Bag bar**

- **Hide bag slots** (on by default): only the backpack shows. The slots come back while you hold a bag
  (or a quiver or ammo pouch), so you can still swap one in; moving any other item leaves the bar alone.
  The reagent bag slot has its own **Hide reagent bag slot** box.

**Screenshots**

| | |
|---|---|
| ![Combined bag with the reagent bag stuck to its left](images/screenshots/bags-combined.png) | ![The combined-bags picker on the settings page](images/screenshots/settings-combined.png) |
| ![Separate bags in a row, the reagent bag stuck above](images/screenshots/bags-row.png) | ![The separate-bags picker on the settings page](images/screenshots/settings-separate.png) |
| ![Separate bags laid out around the backpack](images/screenshots/bags-grid.png) | ![The rest of the settings page](images/screenshots/settings-options.png) |

Slash: `/bagw` opens the settings, `/bagw reset` puts every bag back in its stock spot, `/bagw probe`
prints the bag mode and the bag order settings (include it in bug reports).

Install: copy or junction `BagWrangler\` into `World of Warcraft\_forever_\Interface\AddOns\`, then
fully restart the client.
