# CurseForge page: Angler's Guild Forever

Everything to copy into the CurseForge project. The screenshots are added once bgR has taken them
(see "Screenshots" at the bottom).

## Project settings

| Field | Value |
|---|---|
| Name | Angler's Guild Forever |
| Page URL | https://www.curseforge.com/wow/addons/anglers-guild-forever (project ID 1842046) |
| Summary (one line) | Every fishing pool on your map, your catches recorded by themselves, shared with the other anglers. Gold per hour and market prices included. |
| Game / version | World of Warcraft Forever (interface 16001) |
| Main category | Professions |
| Other categories | Map & Minimap · Auction & Economy |
| License | MIT (the community pool data in AnglersGuildForever_Data: GPL-2.0, VMaNGOS) |
| Author | bgR |
| Project picture | `release/avatar_400.png` |
| Source | https://github.com/bgRfr/AnglersGuildForever (once the repository is public) |
| File | `AnglersGuildForever-<version>.zip` (two folders: the addon and its optional data) |
| Relations (optional dependency) | LayerSwap: https://www.curseforge.com/wow/addons/layer |

---

## Description (paste in the CurseForge editor)

# Angler's Guild Forever

*Where calm meets the catch.*

**The guild's library of fishing spots**: every fishing pool on your map, your catches recorded by
themselves, and everything shared with the other anglers who have the addon. A community record of catches
and performance that keeps growing, to make your fishing and your selling easier.

*(Version française plus bas.)*

## What it does

### Every pool on your map
- Fishing pools (fish, floating debris, special pools) shown as **quest-style circles** on the world map
  and the minimap. Circles grow when you zoom in; continent maps show small dots.
- **Colours tell you what you know**: bright green = you fished it, dark green = you validated it, light green =
  fished by another player, white = to confirm, red = doubtful, orange = open water (your catches outside the pools).
- About **500 known pool spawns** are included (community data), so the map is full from the first minute.

### Detection and catches, by themselves
- Hovering a pool spots it; **fishing in it validates it** and counts the catches (pool quota "3 / ~6").
- Every catch is recorded: item, skill, lure, zone, pool, time.
- **Loot sheet of every spot**: what it gives, in %, with your skill and with or without a lure, filters included.
- **Contents of fished chests** (Watertight Trunk...) learned each time you open one.

### Fish with one key
- **One key** (choose it in two clicks: right-click the logo > Fishing key). Each press does **one** action:
  equip the pole, put a lure, cast, reel in. Nothing is automated.
- Compact **fishing panel**: skill, lure, pool, quota, last catch, session, pace; **layer** button (with [LayerSwap](https://www.curseforge.com/wow/addons/layer) installed, change layer in one click).
- **"Movie" sound mode**: music and ambience down, the bobber splash up.

### Your fishing journal
- Sessions, zones, best spots (**by rarity or by gold**), with **value** and **gold per hour**.
- **Market calculation**: tick your sessions, choose auction house or vendor for each loot, the addon adds it
  all up. **Auction house prices are read by themselves** when you open the auction house, and shared with the
  players of your faction.

### Shared with the other anglers
- Automatic sharing between players who have the addon (guild, group, hidden channel): circles, loot,
  validations, auction prices, chest contents. One voice per player; anonymous mode available.
- Import / export a list as text (Discord...).

### And also
- Tutorial at first launch (English / Français), search by fish or by spot, "Go there" with the map centred on
  the spot, undo / redo, random background pictures, options in their own window.

## Commands
`/os` or `/ag` options · `/os journal` · `/os search` · `/os tuto` · `/os off` / `/os on` · `/os help`

## Install
Unzip into `World of Warcraft\_forever_\Interface\AddOns\`: you get the folders `AnglersGuildForever` (the addon)
and `AnglersGuildForever_Data` (optional: the known pools). Restart the game or type `/reload`.

## Recommended addon
[LayerSwap](https://www.curseforge.com/wow/addons/layer) (optional): change layer in one click from the fishing panel.

## Feedback
Bugs and ideas: **write them in the comments** of this page, they are all read. For an error message, install
BugGrabber + BugSack and copy the error.

## Credits
- Addon by **bgR**. Background pictures created by bgR.
- Known pool spawns: [VMaNGOS](https://github.com/vmangos/core) database (GPL-2.0).
- "Layer" button: uses the [LayerSwap](https://www.curseforge.com/wow/addons/layer) addon (by Adam5288) if installed; no code of LayerSwap is included.
- World of Warcraft © Blizzard Entertainment. Free addon, not affiliated with Blizzard.

---

# Angler's Guild Forever (français)

*Where calm meets the catch.*

**La bibliothèque des spots de pêche de la guilde** : tous les bancs de pêche sur votre carte, vos prises
notées toutes seules, et tout partagé avec les autres pêcheurs qui ont l'addon. Un recueil communautaire de
performances et de butin, enrichi en continu, qui facilite votre pêche et votre revente.

## Ce que fait l'addon
- **Les bancs sur la carte et la minicarte**, en cercles style quête, avec des couleurs qui disent ce que vous
  savez : vert vif (pêché par vous), vert foncé (validé), vert clair (pêché par un autre joueur), blanc (à
  confirmer), rouge (douteux), orange (eau libre). Environ **500 bancs connus** sont inclus.
- **Détection automatique** : survoler un banc le repère, pêcher dedans le valide et compte les prises.
- **Fiche de chaque spot** : butin, %, compétence, avec / sans appât. **Contenu des coffres pêchés**.
- **Pêche en une touche** (un appui = une action, rien d'automatisé), panneau de pêche, mode son "film", bouton **Couche** (avec [LayerSwap](https://www.curseforge.com/wow/addons/layer) installé).
- **Journal de pêche** : sessions, zones, meilleurs spots (par rareté ou par or), valeur et **or par heure**.
- **Calcul du marché** : ce que rapporte votre butin, prix marchand et **prix HV relevés tout seuls**.
- **Partage automatique** entre les joueurs qui ont l'addon, import / export.
- Tutoriel au premier lancement (français / anglais), recherche, "S'y rendre", fenêtre d'options à part.

## Commandes
`/os` ou `/ag` options · `/os journal` · `/os search` · `/os tuto` · `/os off` / `/os on` · `/os help`

## Installation
Décompressez dans `World of Warcraft\_forever_\Interface\AddOns\` (dossiers `AnglersGuildForever` et
`AnglersGuildForever_Data`), puis relancez le jeu ou tapez `/reload`.

## Addon conseillé
[LayerSwap](https://www.curseforge.com/wow/addons/layer) (optionnel) : changer de couche en un clic depuis le panneau de pêche.

## Retours
Bugs et idées : **écrivez-les dans les commentaires** de cette page, ils sont tous lus. Pour une erreur,
installez BugGrabber + BugSack et copiez le message.

---

## Screenshots (in this order, files in `release/screenshots/`)

| # | File | Caption (EN) | Légende (FR) |
|---|---|---|---|
| 1 | 01_map_circles.png | Every fishing pool on your map, coloured by what you know | Tous les bancs sur votre carte, colorés selon ce que vous savez |
| 2 | 02_map_and_sheet.png | Click a circle: the loot sheet of the spot | Clic sur un cercle : la fiche de butin du spot |
| 3 | 02c_sheet_three_tabs.png | Fish pools, floating debris, special pools: %, skill and lure | Bancs de poissons, débris, bancs spéciaux : %, niveau, appât |
| 4 | 03_fishing_in_a_pool.png | One-key fishing and the fishing panel | Pêche en une touche et panneau de pêche |
| 5 | 04_market.png | What your fishing is worth: vendor and auction house prices | Ce que rapporte votre pêche : prix marchand et HV |
| 6 | 05_journal_sessions.png | Your sessions, their value and gold per hour | Vos sessions, leur valeur et l'or par heure |
| 7 | 08_best_spots_gold.png | Where fishing pays the most (open water included) | Où la pêche rapporte le plus (eau libre comprise) |
| 8 | 09_search_and_sheet.png | Find a fish or a spot | Trouver un poisson ou un spot |
| 9 | 06_minimap_menu.png | Circles on the minimap, everything one right-click away | Cercles sur la minicarte, tout à un clic droit |
| 10 | 07_tutorial_welcome.png | A short tutorial, in English or French | Un court tutoriel, en anglais ou en français |
| 11 | 10_options.png | Options in their own window | Les options dans leur propre fenêtre |

Spare pictures: 01b_map_tooltip.png, 02_sheet_a/b/c_*.png, 09b_search.png.
