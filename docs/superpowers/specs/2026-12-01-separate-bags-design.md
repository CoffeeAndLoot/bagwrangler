# Separate bags design (2026-12-01)

Bag Wrangler so far wrangles the combined bag. The owner's ask: detect whether the player uses combined
bags; if so, keep today's options; if not, let the separate bag windows move **as one group or each on
its own**, stuck together in a few **patterns**. Approved choices from the conversation are marked
(owner); the rest are Claude's calls, open to change.

## Goals

- **Detect the mode** with `ContainerFrameSettingsManager:IsUsingCombinedBags()` and follow
  `USE_COMBINED_BAGS_CHANGED` live (the backpack portrait menu flips the `combinedBags` CVar;
  `Mainline\ContainerFrame.lua:726`, `:2443`, `:2460`). Combined mode is unchanged.
- **Separate mode, two layouts** (owner):
  - **Independent**: every bag window (backpack, bags 1-4, reagent, keyring) drags on its own and keeps
    its own saved spot, keyed by bag ID.
  - **Grouped**: dragging any bag in the group moves the whole group; the group's spot is saved.
- **Patterns** for Grouped (Claude's sketch, not objected to):
  - **Stack**: Blizzard's own (up from the corner, a new column to the left when the screen runs out),
    only moved as a whole. The default, so a player who never touches it sees the stock layout.
  - **Column**: one column; grows **up** or **down**, right edges lined up.
  - **Row**: one row; grows **left** or **right**, bottoms lined up.
  - **Grid**: rows **2-5** wide (default 3); a row fills left or right, new rows go up or down; within a
    row bottoms line up, and a row sits on the tallest bag below it.
  - Order is by bag ID: backpack, then bags 1-4. The backpack's corner is the group's anchor.
  - The group **closes ranks** over closed bags (no gaps), as Blizzard's stack does: open only bag 3 and
    it sits at the group's spot. (Claude's call.)
- **Keyring** (owner): always its own drag and saved spot in separate mode, never part of the group.
  (In combined mode it can still stick to the reagent bag, as today.)
- **Reagent bag** (owner): **Sticky** or **Free**.
  - **Free**: its own drag and saved spot.
  - **Sticky** (owner, option B): on a chosen side of the **whole group** (left, right, above, below),
    with the same gap and edge alignment as on the combined bag; it moves with the group, and dragging it
    drags the group. Only offered in Grouped; in Independent it is simply another independent bag.
- **Settings page**: draws the picker for the mode in use, with one line saying which mode that is and
  that the backpack's portrait menu changes it. The separate picker: Independent | Grouped, the four
  patterns as small clickable drawings, the grow direction(s), the grid width, and the reagent bag as
  faded spots on the four sides of the drawn group plus a Free button. The two Hide boxes stay below.
- `/bagw reset` clears every saved spot in both modes.

## Non-goals

Bank bags; per-character layouts; the keyring in a pattern; a reagent bag inside the pattern (option A,
declined); saving a layout per mode beyond what is listed.

## How

- Same hook as today: a post-hook on `UpdateContainerFrameAnchors` (it runs for separate bags too, with
  `ContainerFrameSettingsManager:GetBagsShown()` listing the open frames). Frames are reused for any bag
  ID, so a frame is known by `GetBagID()` at each pass. Pin every open bag first (as now), then place.
- **Grouped, non-Stack**: the addon places the bags itself, each anchored to the one before it in the
  pattern, the first at the saved group spot (or, never moved, Blizzard's corner). **Stack**: Blizzard's
  anchors are kept and only the first bag is moved, so the rest follow.
- **Group box**: a hidden frame whose four edges are anchored to the outermost bag on each side
  (`SetPoint("LEFT", leftmost, "LEFT")` and so on), recomputed each pass. The sticky reagent bag anchors
  to it, so it follows the group live while dragging.
- **Drag**: in Grouped, any group bag (and a sticky reagent bag) drags the anchor bag; on drop the group
  spot is saved and the layout re-run. Independent and Free bags drag themselves.
- **Saved data** (`BagWranglerDB`): `separate = { layout, pattern, hGrow, vGrow, gridWidth,
  reagentSide }`, `group` (spot), `bags[bagID]` (Independent spots). `reagent` and `keyring` spots are
  shared with combined mode (Claude's call: one Free spot each).
- Defaults: `layout = "grouped"`, `pattern = "stack"`, `hGrow = "left"`, `vGrow = "up"`,
  `gridWidth = 3`, `reagentSide = "left"` (Blizzard's stock spot is beside the stack).
- Untested facts to check in game first: that `UpdateContainerFrameAnchors` runs on every open, close and
  resize in separate mode, and that `USE_COMBINED_BAGS_CHANGED` reaches an addon frame.

## Amendment 2026-12-01: as built

- Both untested facts were checked in source (not yet in game): `ContainerFrame_GenerateFrame`,
  `ContainerFrame_OnHide` and `DISPLAY_SIZE_CHANGED` all call `UpdateContainerFrameAnchors`, and
  `USE_COMBINED_BAGS_CHANGED` is a documented game event (`ContainerDocumentation.lua`, payload
  `useCombinedBags`). The addon re-runs the layout and redraws its page one frame after it.
- **Stack is copied, not kept**: Blizzard sometimes anchors a bag on top of the reagent bag, so keeping
  its anchors would drag that bag along when the reagent bag moves aside. `LAY.stack` redoes Blizzard's
  rule (up from the first bag, a new column to the left when the next bag would pass the screen's top).
- **The group box** cannot pin each edge to a different bag: in WoW a `LEFT` point also fixes the
  vertical centre, so four single-edge anchors fight. It is anchored to the group's first bag with
  offsets measured that pass; every other bag is chained to the first, so the group moves rigidly and
  the box (and a sticky reagent bag) follow live.
- The group's saved spot is the first bag's corner the pattern grows from (`groupPoint`), stored with
  its point, so a group growing right or down keeps its corner when dropped.
- Code: `Separate.lua` (layout, drag root, save), called from `BagWrangler.lua`; the page draws the
  separate picker in `Settings.lua` (pattern as buttons with a live drawing of the five bags, not as
  separate thumbnails, to keep the page short).

## Amendment 2026-12-01: line up item rows

Seen in game (the owner's screenshot: separate bags in a Row growing left, the reagent bag stuck left):
every bag's bottom edge lined up, but the backpack's money bar raises its item rows above the others'.
The owner asked for an option to offset for it. **Line up item rows** (`db.alignRows`, default on, a
checkbox above the Hide boxes): wherever bags sit side by side with bottoms lined up, the second is
lifted by the difference in how far each one's bottom row of items sits above its bottom edge
(`itemPad`: the lowest shown button in `frame.Items`, `ContainerFrame.lua:1048`; Blizzard fills slots
from the bottom row up). That covers separate Row and Grid (a grid growing up; rows growing down line
up top edges and are left alone), a reagent bag stuck left or right (lined up with the group's lowest
bag, or the combined bag, which has the same money bar) and a keyring stuck left or right of the
reagent bag. Column and Stack line up right edges, so nothing changes there. The backpack keeps its
spot; the bags beside it rise.

## Approaches considered

1. **Hook Blizzard's layout pass** (chosen): the same machinery as combined mode; Stack keeps Blizzard's
   own placement.
2. Replace `UpdateContainerFrameAnchors` outright: full control, but taints Blizzard's bag code and
   breaks when Blizzard changes it.
3. Reagent bag at the end of the pattern (option A): simpler, but the owner wants it on a chosen side.
