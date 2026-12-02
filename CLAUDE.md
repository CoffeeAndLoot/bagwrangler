# CLAUDE.md

# Bag Wrangler

WoW Forever addon (interface 16001, game type `camelot`): drag the combined bag, stick or free the
reagent bag and keyring, lay out separate bags as a group or each alone, hide the bag bar's slots.
Designs and their dated amendments: `docs/superpowers/specs/2026-12-01-bagwrangler-design.md`
(combined bags, bag bar, picker page) and `docs/superpowers/specs/2026-12-01-separate-bags-design.md`
(separate bags). In-game checks: `docs/manual-test-checklist.md`.

## Rules

- Blizzard source of truth: `D:\wow-api\<newest 1.60.1.*>\Interface\AddOns`. `12.1.5.*` is Retail and
  never the authority. Never guess an API, event or template name.
- "Verified in source" is not "verified in game". Only the owner runs the client; every UI or
  behaviour change adds a checklist entry, ticked only for what the owner saw.
- `BagWrangler.lua` owns every bag and bag bar change and the combined-bags layout; `Separate.lua` is
  the separate-bags layout, called from it; `Anchor.lua` is the anchor spot (presets, drops, pinning)
  both layouts use when "Anchor the bags" is on; `BagOrder.lua` is the two bag order switches copied from
  Goblin Things (it stands down while Goblin Things is loaded; keep the two in step by hand);
  `Settings.lua` is the options page and only writes `db` and calls back. No libraries.
- Adding a file to the TOC needs a full client restart, not `/reload`. Say so.
- Calendar versions (`2026.12.01`, `.2` for a second that day), written only in the TOC.
- Commit after each change: `Area: plain sentence`. Push only when the owner asks. CI runs a Lua 5.1
  syntax check and luacheck on every push.
- A release: the owner has ticked the checklist for everything since the last tag, the TOC version is
  bumped to today, then `git tag v<TOC version>` and push the tag. The release workflow (copied from
  Goblin Things) checks the tag matches the TOC, zips the addon with the licence, writes the changelog
  from the commits since the previous tag and attaches both to a GitHub release. It also uploads to
  Wago and CurseForge, each only once the repo has its token secret (`WAGO_API_TOKEN`,
  `CURSEFORGE_API_TOKEN`) and the TOC its project ID (`X-Wago-ID`, `X-Curse-Project-ID`); without
  them those steps skip.
- CurseForge (2026-12-01): project `bag-wrangler`, ID 1845981 (the TOC's `X-Curse-Project-ID`), at
  authors.curseforge.com/#/projects/1845981, MIT, third-party distribution allowed, category Bags &
  Inventory. Hidden until a moderator approves it, which needs a first file. Its logo is the owner's
  own upload, not `images/logo.png`. Its description is a shorter Markdown version of the README, so
  when a feature changes, edit it there by hand (the API uploads files only). No Wago project, by the
  owner's choice. The first release, v2026.12.01, went up from the workflow (game version ID 17053,
  file 9961672), 2026-12-01, released by the owner's call before the checklist was walked.
- `images/logo.png` is generated, never hand-edited: `python tools/make_logo.py`.

## Deploy

`New-Item -ItemType Junction -Path "D:\World of Warcraft\_forever_\Interface\AddOns\BagWrangler" -Target "D:\BagWrangler\BagWrangler"`

## Commands

```
$env:PATH = "$HOME\AppData\Local\Programs\Lua\bin;$env:PATH"
$env:LUA_PATH = "$HOME\.luarocks\share\lua\5.4\?.lua;$HOME\.luarocks\share\lua\5.4\?\init.lua;;"
lua "$HOME\.luarocks\share\lua\5.4\luacheck\main.lua" BagWrangler --no-color --no-cache
```

Keep it at zero warnings. A new WoW global goes in `.luacheckrc`.
