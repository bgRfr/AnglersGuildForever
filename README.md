<p align="center"><img src="docs/logo.png" width="96" alt="Ondur's Shoals logo"></p>

# Ondur's Shoals

**Les bancs de pêche sur votre carte, pour World of Warcraft Forever.**
*Fishing pools on your map, for World of Warcraft Forever.* ([English below](#english))

Version **0.1.0** - par **bgR** - licence MIT

---

## Français

### Ce que fait l'addon (v0.1)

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
| ⚪ Neutre | Connu, mais pas encore vérifié par vous |
| 🔴 Rouge | Note communautaire faible (bientôt) |
| ❌ Croix rouge | Supprimé par vous (masqué par défaut) |

Prochaines versions : détection automatique en pêchant, compteur de prises, touche de pêche unique,
mode son "film", fiches de butin, journal, réapparitions, partage entre joueurs.
Voir [SPEC.md](SPEC.md) et [CHANGELOG.md](CHANGELOG.md).

### Installation

1. Téléchargez le fichier `OndursShoals-x.y.z.zip`.
2. Décompressez-le dans
   `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\`
   Vous devez obtenir le dossier `...\AddOns\OndursShoals\` qui contient `OndursShoals.toc`.
3. Relancez le jeu, ou tapez `/reload` s'il est déjà lancé.
4. Si l'addon n'apparaît pas, cochez **"Charger les add-ons périmés"** dans la liste des add-ons.

### Utilisation

| Action | Comment |
|---|---|
| Afficher / masquer les cercles | Clic gauche sur le **logo** dans le coin de la carte |
| Menu rapide | Clic droit sur le logo |
| Ajouter un banc à un endroit précis | **Maj + clic** sur la carte d'une zone |
| Ajouter un banc là où vous êtes | Menu du logo, ou `/os add poisson` |
| Valider, changer le type, supprimer | **Clic droit sur un cercle** |
| Voir les infos d'un spot | Passer la souris dessus |
| Ouvrir une zone depuis le continent | Clic gauche sur un point |

### Commandes

| Commande | Effet |
|---|---|
| `/os` | Ouvre les options |
| `/os on` / `/os off` | Active / désactive **tout** l'addon (réglage mémorisé) |
| `/os add [poisson\|debris\|autre]` | Ajoute un banc à votre position |
| `/os stats` | Nombre de spots connus |
| `/os debug` | Messages de diagnostic (utile pour signaler un bug) |
| `/os help` | Liste des commandes |

### Options

Menu du jeu → Options → AddOns → **Ondur's Shoals**, ou `/os` :
- Activer / désactiver l'addon, afficher les spots supprimés
- Carte du monde : affichage, icône du type, points sur les continents, taille des cercles,
  opacité du voile intérieur, coin du bouton
- Minicarte : affichage, taille des cercles
- Couleurs : chaque couleur est modifiable, avec un bouton de retour aux couleurs par défaut

### En cas de problème

- `/os off` coupe tout immédiatement. En dernier recours, désactivez l'addon dans la liste des add-ons.
- Installez **BugGrabber + BugSack** pour copier le message d'erreur exact, et envoyez-le avec une capture d'écran.

---

## English

### What it does (v0.1)

- Shows **fishing pools** (fish, debris, special pools) as quest-style **circles** on the **world map**
  and the **minimap**.
- Circles **grow when you zoom** on a zone map. On continent maps they become **small dots**:
  click a dot to open its zone.
- You can **add**, **validate**, **delete** or **restore** each spot. Colours depend on **your** point of view:
  bright green = you fished it, dark green = you validated it by hand, neutral = not verified by you,
  red = low community score (soon), red cross = deleted by you (hidden by default).

### Install

Unzip `OndursShoals-x.y.z.zip` into `World of Warcraft\_forever_\Interface\AddOns\`
(you must get `AddOns\OndursShoals\OndursShoals.toc`). Restart the game or type `/reload`.
Tick **"Load out of date AddOns"** if needed.

### Usage

- Left-click the **logo** on the world map to show / hide circles, right-click it for the menu.
- **Shift + click** on a zone map to add a pool there.
- **Right-click a circle** to validate, change the type, delete or restore it.
- Commands: `/os` (options), `/os on`, `/os off`, `/os add [fish|debris|other]`, `/os stats`, `/os debug`, `/os help`.

### Options

Game Menu → Options → AddOns → **Ondur's Shoals** (or `/os`): enable / disable, deleted spots,
world map display, type icon, continent dots, circle size, inner veil opacity, button corner,
minimap display and size, and every colour.

---

## Pour les développeurs / For developers

- `OndursShoals/` : le dossier de l'addon. `Config.lua` regroupe tous les réglages visuels par défaut.
- `tools/make_media.py` : génère les textures et le logo (`python3 tools/make_media.py`).
- `tools/test_harness.lua` : tests hors jeu de la logique (`lua5.1 tools/test_harness.lua`).
- `tools/build_zip.sh` : construit le zip installable dans `dist/`.
- `SPEC.md` : cahier des charges complet. `CHANGELOG.md` : historique des versions.
