# GitHub: what to do on publication day

## Repository "About" box (Settings is not reachable from Claude: bgR fills it on github.com)
- **Description**: Fishing pools on your map for World of Warcraft Forever: detection, loot sheets, journal, gold per hour, market prices, shared between players.
- **Topics**: `world-of-warcraft` `wow-addon` `fishing` `lua` `curseforge`
- **Website**: https://www.curseforge.com/wow/addons/anglers-guild-forever

## Release (tag `v<version>`, title "Angler's Guild Forever <version>")
Attach `AnglersGuildForever-<version>.zip`. Text:

> First public version of **Angler's Guild Forever**, the guild's library of fishing spots for World of Warcraft Forever.
>
> - Every fishing pool on your map and minimap (about 500 known spawns included), coloured by what you know.
> - Automatic detection, catches recorded, loot sheet of every spot, contents of fished chests.
> - One-key fishing (one press = one action), fishing panel, "movie" sound mode.
> - Fishing journal: sessions, zones, best spots, value and gold per hour; market calculation with auction prices read by themselves.
> - Automatic sharing between players who have the addon; import / export.
> - Tutorial in English and French.
>
> Install: unzip into `World of Warcraft\_forever_\Interface\AddOns\` (two folders). Full history: CHANGELOG.md.

## Steps (Claude does 2 to 4, with bgR's go-ahead)
1. bgR: repository public (Settings > General > Danger Zone > Change visibility > Make public).
2. Final version number (CHANGELOG, toc, Config), tests, zip.
3. Pull request `dev` → `main`, merged.
4. Release `v<version>` with the zip and the text above.
5. bgR: upload the same zip on CurseForge, paste `release/CURSEFORGE.md`, add the screenshots.
