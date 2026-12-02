# CLAUDE.md

# Bag Wrangler

WoW Forever addon (interface 16001, game type `camelot`): drag the combined bag, stick or free the
reagent bag and keyring, hide the bag bar's slots. The design and its dated amendments:
`docs/superpowers/specs/2026-12-01-bagwrangler-design.md`. In-game checks:
`docs/manual-test-checklist.md`.

## Rules

- Blizzard source of truth: `D:\wow-api\<newest 1.60.1.*>\Interface\AddOns`. `12.1.5.*` is Retail and
  never the authority. Never guess an API, event or template name.
- "Verified in source" is not "verified in game". Only the owner runs the client; every UI or
  behaviour change adds a checklist entry, ticked only for what the owner saw.
- `BagWrangler.lua` owns every bag and bag bar change; `Settings.lua` is the options page and only
  writes `db` and calls back. No libraries.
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

## Deploy

`New-Item -ItemType Junction -Path "D:\World of Warcraft\_forever_\Interface\AddOns\BagWrangler" -Target "D:\BagWrangler\BagWrangler"`

## Commands

```
$env:PATH = "$HOME\AppData\Local\Programs\Lua\bin;$env:PATH"
$env:LUA_PATH = "$HOME\.luarocks\share\lua\5.4\?.lua;$HOME\.luarocks\share\lua\5.4\?\init.lua;;"
lua "$HOME\.luarocks\share\lua\5.4\luacheck\main.lua" BagWrangler --no-color --no-cache
```

Keep it at zero warnings. A new WoW global goes in `.luacheckrc`.
