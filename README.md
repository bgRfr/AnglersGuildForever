<p align="center"><img src="docs/logo.png" width="96" alt="Angler's Guild Forever logo"></p>

# Angler's Guild Forever

*(anciennement Ondur's Shoals ; dossiers `AnglersGuildForever` et `AnglersGuildForever_Data` depuis la 0.6.2)*

**Les bancs de pêche sur votre carte, pour World of Warcraft Forever.**
*Fishing pools on your map, for World of Warcraft Forever.* ([English below](#english))

Version **1.3-beta3** - par **bgR** - licence MIT

---

## Français

### Ce que fait l'addon (v1.3-beta3)

- Affiche les **bancs de pêche** (poissons, débris, bancs spéciaux) sous forme de **cercles** sur la
  **carte du monde** et la **minicarte**, dans le style des zones de quête.
- Les cercles **grandissent quand vous zoomez** sur la carte d'une zone. Sur une carte de continent,
  ils deviennent de **petits points** : cliquez sur un point pour ouvrir sa zone.
- Vous pouvez **ajouter**, **valider**, **supprimer** ou **restaurer** chaque spot.
- Ses couleurs dépendent de **votre** point de vue :

| Couleur | Signification |
|---|---|
| 🟢 Vert vif | Vous avez pêché dedans |
| 🌲 Vert foncé | Vous l'avez validé à la main |
| 🍏 Vert clair | Pêché par un autre joueur (détecté par son addon) |
| 🟠 Orange | Spot large, eau libre : vos prises hors des bancs dans ce secteur |
| ⚪ Neutre | Connu, mais pas encore vérifié par vous ni pêché par un autre joueur |
| 🔴 Rouge | Note communautaire faible |
| ❌ Croix rouge | Supprimé par vous (masqué par défaut) |

Prochaines versions : détection automatique en pêchant, compteur de prises, touche de pêche unique,
mode son "film", fiches de butin, journal, réapparitions, partage entre joueurs.
Voir [SPEC.md](SPEC.md) et [CHANGELOG.md](CHANGELOG.md).

### Installation

Le zip contient **deux dossiers** : `AnglersGuildForever` (l'addon) et `AnglersGuildForever_Data` (optionnel : les
emplacements de bancs connus, pour avoir une carte déjà remplie).

1. Téléchargez le fichier `AnglersGuildForever-x.y.z.zip`.
2. Décompressez-le dans
   `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\`
   Vous devez obtenir le dossier `...\AddOns\AnglersGuildForever\` qui contient `AnglersGuildForever.toc`.
   **Mise à jour depuis une version ≤ 0.6.1** : supprimez les anciens dossiers `OndursShoals` et `OndursShoals_Data`, puis,
   jeu fermé, dans `WTF\Account\<compte>\SavedVariables\` copiez `OndursShoals.lua` sous le nom `AnglersGuildForever.lua`
   pour garder vos spots et votre journal.
3. Relancez le jeu, ou tapez `/reload` s'il est déjà lancé.
4. Si l'addon n'apparaît pas, cochez **"Charger les add-ons périmés"** dans la liste des add-ons.

### Utilisation

| Action | Comment |
|---|---|
| Afficher / masquer les cercles | Clic gauche sur le **logo** de la carte ou de la minicarte |
| Menu rapide | Clic droit sur le logo |
| Déplacer un logo | Le faire glisser (clic gauche maintenu) |
| Rechercher un butin ou des spots | Menu du logo → **Rechercher un butin ou un spot...**, ou `/os search` |
| Ajouter un banc à un endroit précis | **Maj + clic droit** sur la carte d'une zone |
| Ajouter un banc là où vous êtes | Menu du logo, ou `/os add poisson` |
| **Voir le butin d'un spot** | **Clic gauche sur un cercle** (onglets Poisson / Débris / Autres, filtres) |
| **Calcul du marché** | Journal → Sessions → Calcul du marché : ce que rapporterait la vente du butin (marchand / HV) |
| **Journal de pêche** | Menu du logo, bouton en haut des options, bouton 📖 du panneau, ou `/os journal` |
| **S'y rendre** | Bouton dans la fiche d'un spot (épingle sur la carte) |
| **Partage entre joueurs** | Automatique avec les joueurs qui ont l'addon (guilde, groupe, canal caché). Options → onglet **Partage** |
| **Importer / exporter** | Options → Données → Importer / Exporter (texte à copier-coller) |
| Valider, changer le type, supprimer | **Maj + clic gauche sur un cercle** (ou clic droit) |
| Annuler / rétablir la dernière action | Dans les menus, `/os undo` / `/os redo`, ou un raccourci clavier |
| **Pêcher en une touche** | Choisir la touche dans Options → **Pêche**, puis appuyer : équiper, appât, lancer, ramasser |
| Panneau de pêche | Apparaît en pêchant, ou `/os panneau`. La ligne **Banc** affiche le compteur "3 / ~6" |
| **Détection automatique** | Survoler un banc (le tourbillon) l'ajoute ou le repère, puis pêcher dedans le valide tout seul (vert vif) et compte les prises |
| Mode son "film" | Haut-parleur du panneau (molette = volume du plouf), ou `/os son` |
| Voir les infos d'un spot | Passer la souris dessus |
| Ouvrir une zone depuis le continent | Clic gauche sur un point |

### Commandes

| Commande | Effet |
|---|---|
| `/os` | Ouvre les options |
| `/os on` / `/os off` | Active / désactive **tout** l'addon (réglage mémorisé) |
| `/os add [poisson\|debris\|autre]` | Ajoute un banc à votre position |
| `/os search` | Ouvre la recherche |
| `/os undo` / `/os redo` | Annule / rétablit la dernière action |
| `/os journal` | Ouvre le journal de pêche |
| `/os tuto` | Revoir le tutoriel |
| `/os import` | Réimporte la base communautaire (bancs connus) |
| `/os panneau` | Affiche / masque le panneau de pêche |
| `/os son` | Active / désactive le mode son "film" |
| `/os stats` | Nombre de spots connus |
| `/os debug` | Messages de diagnostic (utile pour signaler un bug) |
| `/os help` | Liste des commandes |

### Options

Menu du jeu → Options → AddOns → **Angler's Guild Forever**, ou `/os`. Quatre onglets :
- **Général** : activer / désactiver l'addon, spots supprimés, seuil de fiabilité, langue, couleurs
- **Carte** : affichage, icône du type, points sur les continents, taille, voile intérieur,
  position du bouton, opacité des spots hors recherche
- **Minicarte** : affichage, taille, voile, bouton de la minicarte
- **Données** : nombre de spots et de joueurs, import / export et sources importées (renommables)

### En cas de problème

- `/os off` coupe tout immédiatement. En dernier recours, désactivez l'addon dans la liste des add-ons.
- Installez **BugGrabber + BugSack** pour copier le message d'erreur exact, et envoyez-le avec une capture d'écran.

---

### Crédits

- Emplacements des bancs connus (`AnglersGuildForever_Data`) : base de données du projet
  [VMaNGOS](https://github.com/vmangos/core), licence GPL-2.0.
- Bouton "Couche" : utilise l'addon LayerSwap (par Adam5288)
  s'il est installé ; aucun code de LayerSwap n'est inclus.
- World of Warcraft © Blizzard Entertainment. Addon gratuit, non affilié à Blizzard.

---

## English

### What it does (v1.3-beta3)

- Shows **fishing pools** (fish, debris, special pools) as quest-style **circles** on the **world map**
  and the **minimap**.
- Circles **grow when you zoom** on a zone map. On continent maps they become **small dots**:
  click a dot to open its zone.
- You can **add**, **validate**, **delete** or **restore** each spot. Colours depend on **your** point of view:
  bright green = you fished it, dark green = you validated it by hand, neutral = not verified by you,
  red = low community score (soon), red cross = deleted by you (hidden by default).

### Install

Unzip `AnglersGuildForever-x.y.z.zip` into `World of Warcraft\_forever_\Interface\AddOns\`
(you must get `AddOns\AnglersGuildForever\AnglersGuildForever.toc`). Updating from 0.6.1 or older: delete the old
`OndursShoals` folders and, game closed, copy `WTF\Account\<account>\SavedVariables\OndursShoals.lua` to `AnglersGuildForever.lua`. Restart the game or type `/reload`.
Tick **"Load out of date AddOns"** if needed.

### Usage

- Left-click the **logo** on the world map or the minimap to show / hide circles, right-click it for the menu,
  drag it to move it. Menu → **Search...** (or `/os search`) to find and highlight spots.
- **Shift + right-click** on a zone map to add a pool there.
- **Shift + left-click a circle** (or right-click) to validate, change the type, delete or restore it.
- Undo / redo your last actions from the menus, with `/os undo`, `/os redo` or a key binding.
- **One-key fishing**: choose the key in Options → Fishing. Each press equips the pole, puts a lure
  (or shows the lure choice), casts, then reels in. Compact fishing panel and "movie" sound mode
  (`/os panel`, `/os sound`).
- Commands: `/os` (options), `/os on`, `/os off`, `/os add [fish|debris|other]`, `/os search`, `/os undo`, `/os redo`, `/os stats`, `/os debug`, `/os help`.

### Options

Game Menu → Options → AddOns → **Angler's Guild Forever** (or `/os`), with four tabs:
General (enable, deleted spots, reliability threshold, language, colours), Map, Minimap and Data (spot counter, import / export soon).

---

## Pour les développeurs / For developers

- `AnglersGuildForever/` : le dossier de l'addon. `Config.lua` regroupe tous les réglages visuels par défaut.
- `tools/make_media.py` : génère les textures et le logo (`python3 tools/make_media.py`).
- `tools/test_harness.lua` : tests hors jeu de la logique (`lua5.1 tools/test_harness.lua`).
- `tools/build_zip.sh` : construit le zip installable dans `dist/`.
- `SPEC.md` : cahier des charges complet. `CHANGELOG.md` : historique des versions.
