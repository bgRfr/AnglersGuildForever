# Angler's Guild - Cahier des charges

Ce document est la **mémoire du projet** : tout ce qui a été décidé avec bgR (Teth Ondur).
Il est mis à jour à chaque changement de fonctionnement. À relire avant toute modification.

- **Jeu** : World of Warcraft **Forever** (client 1.60.1, interface `16001`), sorti le 4 novembre 2026.
  Client Classic moderne, avec les mêmes restrictions d'addons que Retail (Midnight) : pas d'automatisation,
  et pas de messages entre addons en instance.
- **Dossier d'installation** : `C:\Program Files (x86)\World of Warcraft\_forever_\Interface\AddOns\AnglersGuildForever` (dossier `OndursShoals` jusqu'à la 0.6.1)
- **Auteur affiché** : bgR. **Licence** : MIT. **Langues** : français et anglais (selon le client).
- **Règle d'or** : l'addon affiche, mémorise et partage. Il n'agit jamais à la place du joueur :
  chaque action en jeu demande un appui du joueur.

## 1. Les cercles sur les cartes

- Intégrés à la **carte du monde de Blizzard**, avec un **bouton logo** sur la carte.
  - Clic gauche : afficher ou masquer les cercles. Clic droit : menu.
  - **Déplaçable à la souris** n'importe où sur la carte (position mémorisée, bouton "Remettre par défaut").
    Par défaut en bas à gauche. Pas de rangement automatique : les boutons des autres addons n'ont pas de standard commun.
- **Bouton logo sur le bord de la minicarte** (ronde ou carrée), déplaçable autour du bord, masquable.
  Clic gauche : afficher / masquer tous les cercles. Clic droit : même menu que le bouton de la carte.
- **Menu du logo** : Rechercher un butin ou un spot..., "Recherche active : X ✕" (quand une recherche est en cours),
  afficher cercles carte / minicarte / supprimés, ajouter un banc à ma position, options.
- Style **zone de quête** : contour coloré, intérieur transparent avec un **voile léger** de la même couleur
  (dégradé plus fort près du bord). Une petite icône du type au centre (poisson / caisse / étoile).
- **Taille adaptée au zoom** : petits cercles quand la carte de zone est dézoomée, plus grands en zoomant.
  Sur les cartes de continent, de **petits points**. Clic sur un point = ouverture de la zone.
  Rien n'est affiché sur la carte du monde entier.
- **Minicarte** : mêmes cercles et mêmes couleurs, en plus petit, avec une option pour les afficher.
  Gère la minicarte tournante, ronde ou carrée, et les intérieurs.

### Couleurs (du point de vue du joueur qui regarde)

| Couleur | Signification |
|---|---|
| Vert vif | J'ai pêché dedans (preuve concrète) |
| Vert foncé | Je l'ai validé à la main |
| Neutre (blanc bleuté) + % | Connu par la communauté, pas encore vu par moi |
| Rouge + % | Note communautaire faible (à partir de la v0.6) |
| Croix rouge | Supprimé par moi. Masqué par défaut, option pour l'afficher |

Les validations de bgR n'ont **aucune couleur spéciale** chez les autres joueurs.
Les noms n'apparaissent que dans l'infobulle.

## 1 bis. Recherche (fenêtre)

- Titre : "Recherche de butin et de spots". Ouverte depuis le menu du logo, le bloc centré
  "Trouver un butin ou un spot de pêche" de l'onglet Carte (icônes pêche et coffre, explication, gros bouton),
  `/os search` ou un raccourci clavier.
- Champ texte (type de banc, zone), cases Poisson / Débris / Autres, choix de la zone,
  "seulement validés par moi".
- Résultats regroupés par zone, avec nombre de spots et cases à cocher pour sélectionner plusieurs zones.
- **Montrer sur la carte** : les résultats ont un **halo** (couleur réglable) et les autres spots sont **atténués**
  (opacité réglable), sur la carte et la minicarte. Si une seule zone est cochée, la carte s'ouvre dessus.
- **Préparé, pas encore actif** (grisé, infobulle "Bientôt disponible") : recherche par **butin**
  (triée par % de chance), filtre **compétence max**, filtre **spots fiables**.
- Plus tard : lancer la tournée suggérée depuis la recherche.

## 1 ter. Options (onglets)

- **Général** : activer l'addon, spots supprimés, seuil de fiabilité (préparé, grisé), couleurs.
- **Carte** : affichage, icône, points sur le continent, taille, voile, position du bouton, opacité hors recherche.
- **Minicarte** : affichage, taille, voile, bouton de la minicarte (affichage, position).
- **Données** : compteur "**X spots référencés par Y joueurs**" (pseudos différents : créateurs et valideurs)
  et détail (ajoutés par moi, importés, validés par moi, supprimés). Boutons **Importer / Exporter**
  (préparés, grisés). **Liste des sources importées** : case à cocher, nom, auteur, date, nombre de spots,
  croix rouge pour supprimer (avec confirmation).

## 2. Infobulle (survol)

- Type = **dernier type vu sur place**, et "Vu il y a X min".
- Statut pour moi.
- **"Validé par Teth Ondur, Bob et 34 autres"** : moi d'abord, puis mes amis, puis un nombre.
- Zone et coordonnées.
- Si plusieurs cercles se chevauchent : liste de tous les cercles sous la souris.

## 3. Actions

| Où | Commande | Action |
|---|---|---|
| Sur un cercle | **Clic droit** ou **Maj + clic gauche** | Menu du cercle cliqué (+ "Autres cercles ici ▸" si superposés) |
| Sur la carte | **Maj + clic droit** | Ajouter un banc ici (+ Annuler / Rétablir) |
| Sur un point (continent) | Clic gauche | Ouvrir la zone |
| Sur la carte | Clic droit simple | Dézoom normal du jeu |

- **Menu du cercle** : valider (vu), valider (pêché), retirer ma validation,
  type vu maintenant, supprimer (masquer pour moi), restaurer, effacer définitivement (seulement mes propres spots),
  Annuler / Rétablir.
- **Annuler / Rétablir** : historique des 20 dernières actions de la session (ajout, validation, suppression,
  type, effacement). Une nouvelle action vide la liste "à rétablir". `/os undo`, `/os redo`,
  raccourcis clavier (Options → Raccourcis → Angler's Guild).
- L'infobulle des cercles rappelle les raccourcis.
- **Menu du bouton** : affichages, ajouter un banc à ma position, options.
- **Fusion** : un ajout à moins de 6 mètres d'un spot existant le valide au lieu de créer un doublon.
- **Repositionnement collectif (v0.6)** : la position devient la moyenne des observations.
  Les pêches pèsent plus que les survols. Le cercle glisse doucement pour tout le monde.

## 4. Détection automatique (v0.2)

1. **En pêchant** : le butin indique de quel banc il vient. Sinon : position + direction + portée du lancer,
   puis aimantation sur le spot connu le plus proche. Validation "pêché" automatique : un spot ajouté
   à la main (vert foncé) ou venant des autres (neutre) passe en vert vif, sa position est affinée
   et son type corrigé avec le nom exact du jeu.
2. **Au survol** : l'infobulle d'un banc à l'écran est lue et le spot est ajouté comme "vu, à confirmer".
3. **Ciblage doux** (soft target) : à tester en jeu.
4. **Ajout manuel** (déjà en v0.1).

Il n'existe pas de radar d'objets dans l'API. Un banc jamais survolé ni pêché ne peut pas être détecté.

Réglages de la détection (Detection.lua) : bouchon à 17 m devant le joueur, une pêche à moins de 15 m
d'un spot connu = ce spot, un survol à moins de 35 m = ce spot. Un spot "repéré de loin" (approximatif,
cercle en pointillés) peut être à 80 m du vrai banc : la pêche le recale et fusionne les doublons.
Survol : direction et distance estimées avec la position de la souris à l'écran (caméra supposée derrière
le personnage, l'addon ne connaît pas l'angle de la caméra). Option pour ne pas créer de cercle au survol.
Menu du cercle : "Déplacer ce cercle" (clic suivant sur la carte, annulable). Les noms de banc sont reconnus en
français et en anglais (banc de, débris, épave, nappe…) et l'identifiant d'objet appris en pêchant.
Un spot repéré de loin est marqué "position approximative" jusqu'à la première pêche.

**Plan B (0.2.3)** : sur Forever, le butin d'une prise vient du **flotteur** (objet 35591), jamais du banc.
Le banc est donc repéré par le **survol** (ou ciblage doux) : il devient le banc "visé". Une prise dont
le flotteur (17 m devant) tombe à moins de 30 m du banc visé (80 m s'il est approximatif), ou à moins de
15 m d'un spot survolé récemment, compte pour ce banc. Le banc se termine si on pêche ailleurs ou après
2 min sans prise. Statistique "prises par banc" par **nom** de banc. Panneau : "X pêchés · reste ~Y".

## 5. Compteur et panneau de pêche (v0.2)

- **Compteur "3 / ~6"** : mes prises dans le banc / médiane apprise par type de banc (départ = 6).
- **Touche de pêche unique**, choisie dans les **options de l'addon** (onglet Pêche : clic puis appui sur la touche,
  clic droit pour la retirer, case "touche active"). Un appui = une action.
  Techniquement : la touche clique un bouton sécurisé ; pendant que la ligne est à l'eau, elle devient
  "Interagir avec la cible" (ciblage doux réglé automatiquement : SoftTargetInteract, arc, portée,
  restaurés à la déconnexion).
  - Canne pas équipée : l'équiper depuis les sacs (option).
  - Pas d'appât : **fenêtre de choix** (icône, nom, bonus, durée, infobulle du jeu, un clic pour le poser,
    ou la touche de pêche pose celui du haut, "Pêcher sans appât"). Case **"Se souvenir de mon choix"** :
    le dernier appât est remis automatiquement sans demander.
  - Une prise = un butin reçu pendant la ligne ou dans les 3 s après (le jeu est trop lent à le signaler
    avec le ramassage automatique).
  - Pas de ligne : lancer.
  - Ligne à l'eau : ramasser (comme un clic droit sur le bouchon).
  - Pas d'automatisation de la morsure. Rien en combat (restriction du jeu).
- **Session** : nouvelle à la **connexion** ou au **changement de zone**, conservée au /reload, bouton ↺
  (devient **rouge** quand un nouveau banc commence : c'est le joueur qui décide), la croix ✕ du panneau
  termine la session.
- Ligne **Prise** du panneau : icône + nom de la dernière prise (couleur de qualité, infobulle).
  Les textes longs passent sur deux lignes (largeur fixe 300, le panneau grandit en hauteur).
- **Ligne Banc** : "🐟 Banc de poissons (bouches-noires huileux)" (famille puis espèce en gris).
  **Ligne Quota** : "3 / ~6", couleur en proportion du total estimé (rouge < 45 %, orange < 80 %, vert au-delà).
- **Panneau compact** (style sombre et épuré) : Compétence (total effectif + détail du bonus réel canne + appât
  + **"+N" vert = points gagnés pendant la session**), Appât (temps restant, icône pour changer d'appât),
  Banc (type + compteur), Session (lancers, prises, %), Rythme (par heure, temps de pêche).
  En-tête : bouton **Journal** + bouton **haut-parleur**. Pas d'infos de réapparition ni de % de butin dans ce panneau.
  Il apparaît en même temps que l'action de la touche (ou au lancer), se referme si le lancer échoue
  faute d'eau (le jeu ne dit pas aux addons s'il y a de l'eau devant), disparaît après 3 min sans pêcher
  (réglable), croix ✕ pour le fermer. Déplaçable, verrouillable,
  taille et transparence réglables, chaque ligne peut être activée ou désactivée.
- **Haut-parleur ("mode film")** :
  - 1er clic : mémorise les réglages de son, met musique / ambiance / dialogues au minimum
    (sans les couper), pousse les effets sonores, et active **le son en arrière-plan**.
  - 2e clic : restaure tout. Restauration automatique à la reconnexion après un crash.
  - **Volume du plouf** : molette sur le haut-parleur, clic droit = petit curseur vertical, aussi dans les options.
- **Bouton "MODE PÊCHE : ON/OFF"** pour activer ou couper la touche unique.

## 6. Fiche d'un spot (v0.3, clic gauche)

- Fiche épinglée. Onglets **[Poisson] [Débris] [Autres]**, avec sous chacun le **% d'apparition** sur ce spot.
  Les onglets sont toujours visibles et grisés à 0 %.
- Butin affiché directement (sans "+"), **uniquement celui pêché quand le spot était de cette catégorie**.
  Icônes réelles et couleur de qualité, barres de %, infobulle du jeu, Maj + clic pour lier dans le chat.
- Badge **"exclusif"** pour un objet jamais obtenu dans une autre catégorie.
  Filtre par type précis à l'intérieur d'un onglet.
- **Filtres à cocher** : tranches de compétence effective et appât oui / non.
  "Aucun filtre" (tout décoché) = tout le butin. Interrupteur **"Vue simple"** = juste les objets possibles.
- Vue "Ce spot" ou "Tous les bancs de ce type". Les % calculés sur peu de prises sont affichés grisés.
- Compétence, canne et appât sont enregistrés automatiquement à chaque prise.

## 7. Journal (v0.3)

Fenêtre avec un menu à gauche : **Cette session** (cases Lancers / Prises / Taux / Par heure,
"Ce que tu as pêché", "Prises récentes", bouton Nouvelle session), **Depuis toujours**,
**Zones** (clic = carte), **Meilleurs spots** (construit à partir de nos données, clic = carte), **Paramètres**.
On s'inspire de la disposition, sans copier les textes ni le contenu d'un autre addon.

## 8. Réapparition et couches (v0.5)

**Décision de bgR (0.5.0)** : chronos, délais appris, cercles "probablement vides" et bouton "Pas là" reportés
(on ne sait pas détecter automatiquement qu'un banc est épuisé). Fait en 0.5.0 : lecture de la couche
(partie "serveur" du GUID des créatures, lettres A, B... par connexion), couche enregistrée sur chaque prise.
Sessions : nouvelle après 5 min sans pêcher, à la connexion ou avec ↺ (plus au changement de zone).

- Pas de timer officiel. Valeurs de départ tirées des guides, toujours affichées comme "estimées" :
  environ 1 h pour un même spot, plus court par zone, 3 à 6 prises par banc,
  30 à 50 % des emplacements actifs en même temps.
- **Chrono perso** : "vidé il y a 4 min (couche 3)", sur le spot et par zone.
- **Estimation apprise** : temps entre "vidé" et "nouveau banc vu dans la zone". Médiane, et le biais
  "on le voit en retard" est corrigé avec le nombre de mesures.
- **Partage des durées** (et non des états en direct) : ça fonctionne malgré les couches.
- **Couches** : détection de la couche (identifiant lu sur les PNJ), observations rattachées à leur couche,
  et changement d'affichage quand le joueur change de couche (Layer-swap).
  Les identifiants changent après une maintenance.
- **"Pas là en ce moment"** n'agit que sur la réapparition, jamais sur le % d'existence.

## 9. Communauté (v0.6)

**Fait en 0.6.0** (Share.lua, Sync.lua, ImportExport.lua) : préfixe "OndursShoals", canal "OndursShoalsCom"
caché des fenêtres de discussion, messages H (bonjour), S (spots), L (butin agrégé item.famille.tranche.appât.nombre),
file d'envoi 4 messages/s, nouvel arrivant servi en chuchotement, changements envoyés toutes les 30 s.
**Décisions de bgR (à réévaluer après les tests)** : partage guilde + groupe + canal caché public
(case pour le couper) ; partage des cercles, validations, "spot faux" et du butin en **totaux par spot**
(sessions et journal privés) ; nom visible par défaut, case "Partager anonymement" ; une voix par joueur,
poids x2 pour amis et guilde, joueurs ignorables ; import / export en texte. Tests : il faut un 2e joueur.


- **Fiabilité** : un spot est **vrai par défaut**. Il ne devient "douteux" (rouge) que si son % descend
  **sous un seuil réglable (30 % par défaut) avec assez de votes (5)**, jamais sur un seul vote.
- **% d'existence** = part des votes "existe" (validations, pêches) contre "spot faux".
  Les votes récents pèsent un peu plus. Une voix par joueur et par spot, poids plus fort pour amis et guilde,
  possibilité d'ignorer un joueur.
- **Synchronisation** : canal caché, échange des différences à la connexion, en direct, puis tick régulier à faible débit,
  plus un bouton "Synchroniser". La base partagée est incluse dans chaque mise à jour.
  Propagation de joueur en joueur. Gestion des différences de versions du protocole.
- **Export / import** en texte à copier-coller (un addon ne peut pas lire ni écrire de fichiers).
  Export : "mes spots seulement" ou "tout ce que j'affiche". Import : aperçu avant validation.
  Chaque import devient une **source** (nom renommable, date, auteur) qu'on peut cocher, décocher ou supprimer.
  Supprimer une source ne supprime jamais mes spots ni ceux que j'ai validés. Doublons fusionnés.
  Le fonctionnement sera rediscuté avant d'être codé (l'interface existe depuis la 0.1.1).
- **Confidentialité** : partage anonyme possible, et synchronisation désactivable.
- Purge des vieilles données.

## 10. Données pré-remplies (v0.4)

**Fait en 0.4.0** : module séparé `OndursShoals_Data` (licence GPL-2.0, crédits VMaNGOS), généré par
`tools/extract_pools.py` à partir des migrations SQL de VMaNGOS (la base CMaNGOS classic-db n'avait que
134 bancs, surtout d'événement). 513 emplacements (bancs d'événement et d'instance exclus), chacun avec
ses types possibles. Import au chargement : coordonnées du monde converties avec
C_Map.GetMapPosFromWorldPos (ordre des axes vérifié sur un point connu à Comté-de-l'Or), source
"prefill" ("Base communautaire"), spots "à confirmer", fusion avec mes spots à moins de 15 m,
pas de réimport automatique si la source a été supprimée (bouton "Réimporter").

- Bases de données Vanilla open source (positions et nombre max actif par zone) : vérifier la licence avant usage.
- Wowhead : consultation seulement (leurs conditions interdisent l'aspiration).
- Ne rien copier de GatherMate2 / GatherMate2_Data (licence ARR). Lecture possible de sa base en direct si installé.
- Hyjal et Riverglades : données à construire (détection et communauté).
- Spots pré-remplis = "non vérifiés" jusqu'à validation.

## 10 bis. Niveaux de pêche par zone et "S'y rendre" (0.4.1)

- "Région niv." = compétence à partir de laquelle aucun poisson n'est perdu = niveau de base de la zone + 95,
  table skill_fishing_base_level de CMaNGOS (57 zones du jeu d'origine), noms des zones lus en jeu
  (C_Map.GetAreaInfo). Nouvelles zones de Forever : "?".
- "S'y rendre" : épingle du jeu (C_Map.SetUserWaypoint + suivi) si disponible, sinon TomTom, sinon la carte
  s'ouvre sur le spot mis en évidence.
- Journal : image de fond (artwork officiel, à remplacer avant une publication), couleur / noir et blanc / aucun.

## 10 ter. Arrière-plans et sessions (0.4.2)

- Images (artworks fournis par bgR, à remplacer avant une publication publique) assombries, en couleur et
  en noir et blanc, recadrées pour remplir chaque fenêtre (Look.SetBackground). Réglage commun bgMode.
  Journal / options / recherche : pêcheur. Fiche : trésor par défaut (bassin, poissons, flotteur au choix),
  débris pour l'onglet Débris ou un banc surtout de débris.
- Sessions archivées à chaque nouvelle session (bouton, zone, connexion) : 50 dernières, onglet du journal.

## 11. Commandes

`/os` (options), `/os on`, `/os off` (désactive tout, mémorisé), `/os add [poisson|debris|autre]`,
`/os search`, `/os undo`, `/os redo`, `/os journal`, `/os import`, `/os panneau`, `/os son`, `/os stats`, `/os debug`, `/os help`.
Textes au singulier et au pluriel ("1 spot", "2 spots").

## 12. Plan des versions

| Version | Contenu |
|---|---|
| 0.1 | Cercles carte + minicarte, zoom, bouton, ajout manuel, valider / supprimer, options, `/os on/off`, docs, logo |
| 0.1.2 | Clic sur les cercles (Maj + clic gauche), Maj + clic droit pour ajouter, Annuler / Rétablir, recherche plus claire, pluriels |
| 0.1.1 | Retours de test : boutons déplaçables (carte + minicarte), recherche, options en onglets, onglet Données (compteur, interface import / export et sources), préparation fiabilité et sources |
| 0.2a (0.2.0) | Touche unique, choix de l'appât, panneau compact, mode son, journal des prises enregistré |
| 0.6.1 | Renommé "Angler's Guild" (nom affiché ; dossier OndursShoals, données OndursShoalsDB, préfixe de partage inchangés), /ag |
| 0.6.2 | Choix de la langue, seuil de fiabilité et filtre "spots fiables" actifs, dossiers renommés AnglersGuildForever (titre "Angler's Guild Forever"), renommer une source, statut "pêché par N", recherche et défilement de la liste des spots |
| 1.0-beta | Tutoriel 4 pages au démarrage (case "ne plus afficher", bouton dans Options → Général, /os tuto) |
| 1.0-beta2 | Correction : banc relié à un cercle lointain (survol imprécis) → prises en eau libre ; le cercle sous le bouchon devient le banc |
| 1.0-beta3 | Touche de pêche depuis le menu du logo, bouton Couche (clic = fenêtre LayerSwap), vert clair "pêché par un autre joueur", niveau de pêche dans le butin partagé, debug moins bavard |
| 1.0-beta4 | Un seul cercle par point d'apparition (20 m, tous noms, avec toutes les données), heure de la première prise devant chaque banc dans les sessions |
| 1.1-beta | Calcul du marché (journal → Sessions), prix marchand, relevé automatique des prix HV à l'ouverture de l'HV, prix HV partagés (royaume + faction) |
| 1.1-beta2 | Calcul du marché : sessions regroupées (même jour + même zone), bancs décochables (bug), butin dépliable par banc, case "sac", interrupteur HV / Marchand, pièces en icônes ; colonnes des sessions resserrées |
| 1.1-beta3 | Calcul du marché : prises d'avant les sessions (par jour et zone) ; 300 sessions gardées |
| 1.1-beta4 | Calcul du marché : ordre fixe des lignes du butin |
| 1.2-beta | Contenu des coffres pêchés : ouvertures apprises, statistiques partagées, info-bulle ; calcul du marché avec coffres ouverts / fermés |
| 1.2-beta2 | Coffres reconnus même jamais ouverts (fermés / ouverts) |
| 1.2-beta3 | Détail des sessions plus lisible : grandes icônes, 2 butins par ligne |
| 1.3-beta | Cercles orange eau libre (250 m, carte seulement, partagés), or par heure (sessions, zones, meilleurs spots par or, calcul du marché), niveaux des zones de Forever (estimation, /os zones, /os niveau), calcul "3 x 4 pc" dans l'info-bulle |
| 1.3-beta2 | Images de bgR au hasard (couleur / N&B au hasard, clic droit = fixer), drapeaux de langue dans le tutoriel, cercles orange au large, anglais validé |
| 1.3-beta3 | "Ne plus afficher" le tutoriel est définitif (décidé par bgR) |
| 1.3-beta4 | Tutoriel 5 pages (accueil, points clés en gros, GL HF), fonds réglés par fenêtre (clic droit = garder), images des onglets de la fiche par bgR |
| 1.3-beta5 | Onglets de la fiche renommés, page "Combien rapporte votre pêche" dans le tutoriel, cercles orange plus rapides |
| 1.3.0 | Candidate publique : astuce touche de pêche, effacer toutes mes données, 20 000 prises gardées |
| 1.3.1 | S'y rendre : carte ouverte, centrée et zoomée sur le spot |
| 1.3.2 | S'y rendre depuis les options : options fermées d'abord |
| 1.3.3 | Fenêtre d'options propre à l'addon (sans menu Échap), options toujours aussi dans Échap → Add-ons |
| 1.3.4 | Correction Sync.lua:168, fenêtres rangées automatiquement avec la carte pour "S'y rendre" |
| 1.3.5 | Option "Ranger les fenêtres pour moi" |
| 1.3.6 | Carte et fenêtres de l'addon : celle cliquée passe devant |
| 1.3.7 | Option renommée "Cadrage automatique des fenêtres de l'addon" |
| 1.3.8 | Couche : changement seulement si plusieurs créatures sont d'accord (fini le défilement A, B, C...) |
| 1.3.11 | Couche illisible depuis le build 71037 de Forever : plus de lecture ni de lettre (bouton LayerSwap gardé) |
| 1.4.0 | Première version publique (GitHub + CurseForge) |
| 0.6.0 | Partage en direct (guilde, groupe, canal caché), butin agrégé par spot, votes (1 voix, poids amis/guilde, douteux), anonymat, ignorer, import / export texte, onglet Partage |
| 0.5.3 | Recliquer referme la fiche partout, "d'où vient ce butin ?" dans le journal (fiche + épingle, recliquer = retirer) |
| 0.5.2 | Case "Ma pêche" dans la fiche (prises du joueur, tous ses personnages ; les prises partagées auront un champ src) |
| 0.5.1 | Quota remis à zéro avec la session, lettres de couche A→Z puis A, fiche collée au journal |
| 0.5.0 | Couche lue (lettre sous le bouton Couche), sessions : 5 min sans pêcher / connexion / bouton, journal des sessions par zone puis spot. Chronos et réapparitions reportés |
| 0.4.6 | Logo A, bouton "Couche" via LayerSwap (licence ARR : pas de copie, appel de ses fonctions publiques LayerSwap_SwapKey / LayerSwap_PanelKey), bouton suivi plus large |
| 0.4.5 | S'y rendre / Arrêter le suivi, options + fiche recentrées |
| 0.4.4 | Fiche ouverte depuis la liste des spots, recherche + fiche recentrées, une image par onglet de la fiche |
| 0.4.3 | Cercles redessinés après zoom, bandeau de recherche active, poissons par défaut, touche ON/OFF dans Général, icônes des menus |
| 0.4.2 | Import de la base communautaire réparé, arrière-plans partout (réglage commun), filtre de zone complet, sessions d'avant |
| 0.4.1 | Journal plus large + fond au choix, accès au journal partout, quota en prises (vert/orange/rouge), Région niv., colonne NIV., S'y rendre, recherche élargie + effacer + fiche collée |
| 0.4.0 | Base communautaire (513 bancs connus, module séparé GPL), quota ~15 qui suit, ligne Type + interrupteur, recherche par cercle, colonne A, appât par objet |
| 0.3.0 | Fiche du spot (butin par catégorie, filtres), journal, liste des spots, recherche par butin, lignes Banc + Quota |
| 0.2.4 | Fenêtre d'appâts qui reste ouverte, doublons fusionnés, menu direct, ligne Prise, +N lvl, ↺ rouge, session par zone |
| 0.2.3 | Plan B : flotteur ignoré + nettoyage, banc repéré au survol, "X pêchés · reste ~Y" |
| 0.2.2 | Prises avec ramassage auto, choix d'appât à chaque fois (+ "se souvenir"), session sauvegardée, ↺, +N |
| 0.2b (0.2.1) | Détection auto (pêche + survol + ciblage doux), compteur "3 / ~6", ligne Banc du panneau |
| 0.3 | Fiche des spots, butin, filtres, journal complet |
| 0.4 | Données pré-remplies |
| 0.5 | Chronos, estimations apprises, couches |
| 0.6 | Synchronisation, % communautaire, export / import, anonymat |
| 1.0 | Finitions, tournée suggérée, publication CurseForge |
| 2.0 | **"S'y rendre" avec itinéraire intelligent** sur la carte et la minicarte (bgR : pas prioritaire, la mise en évidence de la zone suffit) |

## 13. Tests en jeu à faire (inconnues techniques)

- [x] v0.1 : l'addon se charge, `/os` et les options fonctionnent, les cercles s'affichent sur la carte et la minicarte.
- [x] v0.1 : affichage des cercles avec l'addon **OpenMap** installé.
- [x] v0.1.1 : déplacement des boutons, fenêtre de recherche, halo / atténuation, onglets des options.
- [x] v0.1.2 : Maj + clic gauche et clic droit sur un cercle, menu, Maj + clic droit pour ajouter, Annuler / Rétablir.
- [x] v0.1 : position des cercles sur une minicarte **carrée** (AggeMinimap).
- [ ] v0.1 : position des cercles sur une minicarte **tournante**.
- [x] v0.2a : la touche lance, pose l'appât, équipe la canne ; la fenêtre de choix d'appât.
- [x] v0.2a : la touche ramasse quand le bouchon bouge (ciblage doux).
- [x] v0.2a : panneau (apparition, fermeture auto, 3 min) et mode son "film" (restauration).
- [x] v0.2b : GetLootSourceInfo donne le **bouchon** (objet 35591), pas le banc → plan B (survol / ciblage doux + proximité).
- [x] v0.2 : le survol et le ciblage doux détectent les bancs.
- [ ] v0.6 : partage en direct entre deux joueurs qui ont l'addon (canal caché, guilde, groupe).
- [ ] v0.6 : export puis import d'une liste (texte copié-collé), source visible dans l'onglet Données.
- [x] v0.6.2 / 1.3.9 : choix de la langue (drapeaux Français / English, tutoriel et options) + rechargement (testé par bgR).
- [ ] v0.6.2 : curseur du seuil de fiabilité, filtre "Seulement les spots fiables" de la recherche.
- [ ] v0.6.2 : renommer une source importée (clic sur le nom ou le crayon).
- [ ] v0.6.2 : statut "pêché par N" (jaune) dans la liste des spots de l'onglet Données.
- [ ] v0.6.2 : barre de recherche de la liste des spots, flèches et barre de défilement décalée.
- [x] 1.3.3 à 1.3.7 : fenêtre d'options sans menu Échap, "S'y rendre" (carte centrée sur le spot), fenêtres toutes déplaçables, carte devant au clic (testé par bgR).
- [ ] 1.0-beta : tutoriel (ouverture au démarrage, case, bouton Revoir, images, Échap).
- [x] 1.1-beta2 : relevé automatique des prix à l'HV (testé par bgR : 14 prix relevés sur 33 objets demandés).
- [ ] 1.1 : partage des prix HV avec un autre joueur.

## 13 bis. À faire (notés pendant les tests)

- [x] Fiche du spot : le bouton "Arrêter le suivi" est trop étroit, "suivi" touche le bord. Agrandir le bouton
      (ou réduire le texte).
- [x] (0.4.6, logo A) Changer le logo de l'addon (bgR ne le trouve pas beau) : en reparler ensemble avant de le refaire
      (idées, style, couleurs).
- [x] (1.0-beta) Didacticiel : une fenêtre qui s'ouvre (au premier lancement), avec une case "Ne plus montrer
      cette fenêtre". Contenu à définir avec bgR : en reparler ensemble avant de le faire.
- [~] (0.4.6 : bouton "Couche" qui passe par LayerSwap s'il est installé ; détection de la couche à faire en 0.5)
      Intégrer un système de changement de couche ("layer swap", comme l'addon LayerSwap utilisé par bgR)
      avec la 0.5 (couches) : en reparler ensemble (fonctionnement, ce qui est permis par Blizzard).

- [x] (0.5.3) Fiche du spot : recliquer sur le même spot doit **refermer** la fiche — **partout** (journal, recherche,
      liste des spots de l'onglet Données).
- [x] (0.5.3) Journal → "Depuis toujours" : clic sur un objet pêché = petite fenêtre avec les spots où il a été pêché
      (zone, coordonnées, type, nombre, %) ; clic sur un spot = sa fiche + épingle sur la carte ;
      recliquer = retire l'épingle (et referme la fiche).

- [x] (0.6.1) **Nom choisi par bgR : "Angler's Guild"**. Nouveau nom d'addon, plus explicite (bibliothèque communautaire, amis pêcheurs, passion, partage d'infos),
      en anglais ou en français : à choisir avec bgR pour la prochaine version. Garder le dossier et les données
      (OndursShoalsDB) pour ne rien perdre : seul le nom affiché change.

- [x] (1.1-beta, à tester en jeu) **Calcul du marché** : ce que rapporterait
      la vente du butin d'une ou plusieurs sessions.
      - **Place** : journal, sous-onglet décalé **sous "Sessions"** ("↳ Calcul du marché"), dans la même fenêtre.
      - **Étape 1, la sélection** : cocher une ou plusieurs sessions, et dans chacune ses bancs / l'eau libre par zone
        (heure, nombre de prises). Une grande sélection ne pose pas de problème : les prix sont déjà enregistrés.
      - **Étape 2, le butin** : une ligne par objet : case à cocher, "pêché N · en sac M", quantité à vendre proposée
        (le plus petit des deux) réglable avec ▲▼, choix HV / marchand, prix unitaire, total de la ligne.
        Bouton "meilleur prix pour tout". Total marchand + total HV (commission 5 % déduite) + total estimé.
      - **Prix marchand** : donné par le jeu (GetItemInfo).
      - **Prix HV** : relevé automatiquement en arrière-plan quand un joueur ouvre l'HV (tous les butins de pêche
        connus : pêchés par moi, par les joueurs du partage, plus une liste de base), au rythme permis par l'HV,
        en pause si le joueur fait sa propre recherche ; prix le plus bas + date. **Partagé** entre joueurs du
        même royaume et de la même faction (le plus récent gagne). Couleur selon l'âge (vert récent, orange
        vieux de plusieurs jours, gris "?" inconnu) ; l'info-bulle dit qui l'a relevé et quand, ou comment l'obtenir.
      - API d'HV de Forever vérifiée par bgR : **moderne** (C_AuctionHouse ; pas de QueryAuctionItems).
        Relevé : C_AuctionHouse.SendSearchQuery par objet (ItemKey), en attendant les événements de résultats
        (COMMODITY_SEARCH_RESULTS_UPDATED / ITEM_SEARCH_RESULTS_UPDATED), au rythme permis.
      - Ensuite : or par heure, meilleurs spots / zones pour l'or.

- [x] (1.3-beta, validé par bgR : 250 m, pas de minicarte ; à tester en jeu) **Cercles orange "eau libre"** (spot large, hors des bancs).
      - Une prise en eau libre rejoint le cercle orange le plus proche si elle est à moins de **250 m** de son centre,
        sinon un nouveau cercle est créé ; le centre suit la moyenne des prises. Deux cercles qui se rapprochent
        à moins de 250 m fusionnent. Résultat : peu de cercles, un par secteur (un lac, un bout de côte) ;
        deux lacs ou deux côtes séparés gardent chacun le leur.
      - Cercle orange un peu plus grand qu'un banc, sur la carte (minicarte : à décider) ; info-bulle
        "Spot large · eau libre (hors des bancs)" + nombre de prises.
      - Clic = la même fiche qu'un banc : butin, %, compétence, avec / sans appât, filtres. Mêmes statistiques.
      - Les anciennes prises en eau libre (elles ont une position) sont regroupées dès l'installation.
      - Partagés avec les autres joueurs comme les bancs.

- [-] (idée de bgR, testée : pas faisable sur Forever pour l'instant) **Repère visuel au-dessus du bouchon** (cercle / halo animé, coloré).
      Limites : un addon ne peut pas dessiner dans le monde 3D, ni savoir quand le poisson mord (aucun
      événement du jeu pour ça : c'est pour ça que le mode son existe). Piste : la "plaque de nom" de la cible
      douce d'interaction (CVar SoftTargetNameplateInteract), affichée par le jeu au-dessus du bouchon, sur
      laquelle un addon peut accrocher une animation. À tester sur Forever : /console SoftTargetNameplateInteract 1.
      Testé par bgR (1.0-beta2) : la commande ne fait rien sur Forever. Abandonné ; le mode son reste l'avertisseur.

- [ ] (après la publication, décidé avec bgR) **Changement de couche intégré**, sans l'addon LayerSwap.
      LayerSwap est "tous droits réservés" : rien n'est copié, tout est écrit de zéro.
      - Hôtes : les joueurs d'Angler's Guild qui cochent "Accepter d'aider à changer de couche" (Options → Partage).
        Ils annoncent leur couche (lettre lue par l'addon) dans le message "H" du partage.
      - Demande : bouton Couche → l'addon choisit un hôte connecté sur une AUTRE couche, lui envoie "demande"
        (message caché) ; l'hôte reçoit une petite fenêtre "Teth demande une invitation [Inviter] [Ignorer]"
        (un clic = une action : pas d'invitation automatique), ou l'invite tout seul s'il a coché "invitation
        automatique" (à vérifier avec les règles de Blizzard).
      - Le demandeur accepte, change de couche au chargement, puis quitte le groupe (bouton "Quitter le groupe"
        proposé par l'addon) ; la nouvelle couche s'affiche sous le bouton.
      - Limites : pas en instance ni en combat ; un hôte n'est sollicité qu'une fois par minute ; liste noire.
      - LayerSwap reste utilisé s'il est installé (plus d'hôtes).

- [x] (1.2-beta, à tester en jeu) **Contenu des coffres pêchés** (Malle étanche, coffres...) : le jeu ne donne pas
      leur contenu d'avance, mais l'addon peut l'apprendre quand le joueur en ouvre un (butin reçu juste après
      que le coffre a disparu du sac). Affichage sous la ligne du coffre (journal, fiche du spot, calcul du marché),
      avec %, partagé entre joueurs ; valeur moyenne d'un coffre pour le calcul du marché.
      Décidé avec bgR : coffre fermé sans prix = 0 ("ne se vend pas" en info-bulle) ; ouvertures de coffres
      non pêchés comptées dans les statistiques ; statistiques partagées.

- [ ] (idée de bgR, gardée pour plus tard) **Buzzer dépliable dans le panneau de pêche** : petite flèche ▶ sur le
      bord droit du panneau, qui déplie un carré de la hauteur du panneau avec un gros bouton façon buzzer
      d'arcade (relief, halo). Un clic = l'action de la touche de pêche (une action par clic) ; texte et couleur
      suivent l'étape : ÉQUIPER (gris), APPÂT (bleu), LANCER (orange), ÇA MORD ! (rouge, ligne à l'eau).
      À tester d'abord en jeu : ramasser le bouchon depuis un bouton cliquable (la touche utilise "interagir
      avec la cible", réservé aux touches) ; sinon le buzzer signale seulement le moment.
      Maquette : docs/mockups/buzzer_panel.png.
- [ ] (idée de bgR, à revoir) **Interrupteur ON / OFF de la touche de pêche** dans le panneau, et **touche de la
      souris** (molette, boutons 4 / 5) comme touche de pêche. Décidé avec bgR : boutons **plus petits et discrets,
      en bas à droite** du panneau (pas dans l'en-tête comme sur la maquette).

- [ ] (retour de bgR, pour la prochaine mise à jour) **Le son revient à la normale quand le panneau se ferme tout
      seul** (fin de pêche, plus d'eau devant, 3 min sans pêcher...) : comme si on avait cliqué sur le haut-parleur.

- [ ] (retour de bgR, prochaine mise à jour) **Objets affichés "item:13758"** au lieu de leur nom : objets que le
      jeu n'a pas encore chargés (souvent du butin partagé par un autre joueur, jamais vu par soi). Correction :
      demander au jeu de charger l'objet (C_Item.RequestLoadItemDataByID) et rafraîchir les fenêtres ouvertes
      (fiche, journal, recherche, liste des spots) quand il arrive (GET_ITEM_INFO_RECEIVED).

## 14. Structure des données (SavedVariables `OndursShoalsDB`)

```
spots[id] = {
  id, m (uiMapID), x, y (0..1),
  fam ("fish"|"debris"|"other"), tname (nom exact affiché par le jeu),
  seen, created, creator,
  types = { [fam] = nombre d'observations },
  val   = { [joueur] = { t = time, how = "manual"|"fished" } },
  mine  = nil | "manual" | "fished" | "deleted",   -- mon état
  src   = "me" | id de source importée,
  votes = { yes, no },   -- votes communautaires (v0.6)
}
sources[id] = { id, name, author, date, count, enabled }
```
