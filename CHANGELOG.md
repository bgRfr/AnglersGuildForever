# Changelog

## 1.4.2 - 2026-12-03

- **Les bancs "Banc d'anguilles pierre-écaille" (et tous les "Banc d'...") n'étaient pas reconnus** en français :
  pas de cercle, prises comptées en eau libre. Corrigé.
- **Noms d'objets "item:13758"** : l'addon demande au jeu de charger les objets inconnus (souvent du butin partagé)
  et rafraîchit les fenêtres dès qu'ils arrivent.
- **Moins de "Banc repéré... à confirmer"** : un banc déjà connu est retrouvé même s'il est loin (estimation à la
  souris), et le message n'est donné qu'une fois par banc et par zone pendant une session.
- **Banc ajouté à la main** (menu du logo) : placé dans l'eau devant vous (là où tombe le bouchon), et vos prises
  suivantes comptent tout de suite dedans.
- Clic sur la ligne **"Type"** du panneau sans avoir survolé de banc : le cercle le plus proche du bouchon est pris.

## 1.4.1 - 2026-12-01

- **Correction d'une erreur** "Detection.lua:44 ... secret string value" : le jeu protège parfois le nom de ce qui est
  sous la souris ("valeur secrète") ; l'addon l'ignore maintenant, partout où il lit un nom ou un identifiant.
- Le **son revient à la normale** quand le panneau de pêche se ferme tout seul (plus de pêche depuis un moment,
  pas d'eau devant, addon coupé), comme un clic sur le haut-parleur.
- Un banc déjà connu n'est plus annoncé "Banc repéré... à confirmer" quand une autre sorte de banc réapparaît au
  même endroit (lutjans puis bouches-noires...) : tous les noms vus à un point d'apparition sont retenus.

## 1.4.0 - 2026-11-30

Première version publique (CurseForge, GitHub).

## 1.3.12 - 2026-11-30

- **Eau libre comptée comme un banc** (correction) : une fois un banc vidé, les prises suivantes au même endroit
  comptaient encore pour lui. Maintenant, un banc qui a donné plus que sa taille habituelle (apprise sur vos
  pêches) est terminé, et le cercle sous le bouchon n'est repris pour un banc que juste après l'avoir survolé
  (45 secondes au lieu de 2 minutes). Si l'addon se trompe encore : clic sur la ligne "Type" du panneau.
- **Couche** : rien sous le bouton quand la couche n'est pas connue (plus de "?").

## 1.3.11 - 2026-11-30

- **Couche** : depuis sa mise à jour du 20 novembre (build 71037), WoW Forever donne à chaque créature un numéro qui
  lui est propre : la couche ne peut plus être lue (vérifié en jeu : 4 créatures, 4 numéros). L'addon ne la lit
  plus sur ces versions du jeu et n'affiche plus de lettre ; l'info-bulle l'explique. Le bouton **Couche** change
  toujours de couche avec LayerSwap.

## 1.3.10 - 2026-11-30

- **Couche** : restait sur "?" depuis la 1.3.8. L'addon lit maintenant deux parties de l'identifiant des créatures
  et garde celle qui est identique chez les créatures autour de vous (la vraie couche). En mode debug, chaque
  créature lue est affichée ("layer read: ...") pour vérifier.

## 1.3.9 - 2026-11-30

- Options → Général : boutons drapeau **Français / English** (en bas à droite, comme dans le tutoriel).

## 1.3.8 - 2026-11-30

- **Couche** : la lettre ne défile plus toute seule. Une seule créature avec un autre numéro ne suffit plus :
  la couche change quand au moins 3 créatures différentes vues dans les 2 dernières minutes sont d'accord,
  et plus nombreuses que celles de la couche actuelle.

## 1.3.7 - 2026-11-30

- Options → Général : la case s'appelle **"Cadrage automatique des fenêtres de l'addon"**, avec la note "Les
  fenêtres restent toujours déplaçables à la main."

## 1.3.6 - 2026-11-30

- **La carte et les fenêtres de l'addon passent devant au clic** : cliquer sur la carte la met devant le journal,
  les options, la fiche ou la recherche ; cliquer sur une de ces fenêtres la remet devant. La carte ouverte passe
  aussi devant.

## 1.3.5 - 2026-11-30

- Options → Général : case **"Cadrage automatique des fenêtres de l'addon"** (nom donné en 1.3.7) (cochée par défaut). Décochée, l'addon ne déplace plus
  aucune fenêtre (fiche d'un spot, "S'y rendre" avec la carte) : vous les placez où vous voulez.

## 1.3.4 - 2026-11-30

- **Correction** : erreur "Sync.lua:168" quand l'addon envoyait tout à un joueur qui se connecte (cercles orange).
- **S'y rendre** depuis les options (onglet Données), le journal ou la recherche : les fenêtres se rangent toutes
  seules pour tout voir : la fenêtre en haut à gauche, la fiche du spot à sa droite, la carte en dessous de la fiche
  (centrée et zoomée sur le spot). Pas en combat, ni avec la carte en plein écran.

## 1.3.3 - 2026-11-30

- **Fenêtre d'options de l'addon** : clic droit sur le logo → Options..., "Paramètres" du journal, ou `/os`, ouvrent
  les options dans une fenêtre de l'addon (déplaçable, Échap ou la croix la ferment) : plus de menu Échap derrière,
  le jeu et la carte restent utilisables ("S'y rendre" ouvre la carte à côté). Les mêmes options restent dans
  Échap → Options → Add-ons → Angler's Guild (le même panneau : aucun réglage en double).

## 1.3.2 - 2026-11-30

- **S'y rendre depuis les options** : les options du jeu (et le menu Échap) se ferment d'abord, sinon la carte
  s'ouvrait derrière elles, invisible.

## 1.3.1 - 2026-11-30

- **S'y rendre** : la carte s'ouvre (ou, déjà ouverte, change de zone si besoin) et se **centre et zoome sur le spot**.

## 1.3.0 - 2026-11-30

Première version publique (candidate, après les tests entre amis).

- Astuce affichée une fois quand on pêche sans touche de pêche choisie.
- Options → Données : **Effacer toutes mes données** (avec confirmation ; les réglages sont gardés).
- Le journal garde maintenant les **20 000** dernières prises (au lieu de 5 000).
- README mis à jour.

## 1.3-beta5 - 2026-11-30

- Tutoriel : nouvelle avant-dernière page **"Combien rapporte votre pêche ?"** (calcul du marché, prix HV).
- Cercles orange : position calculée une seule fois par prise (pas d'à-coup à l'ouverture de la carte).
- Fiche d'un spot : les 3 onglets s'appellent **Banc de poissons**, **Débris flottants** et **Bancs spéciaux**.

## 1.3-beta4 - 2026-11-30

- **Tutoriel** (5 pages) : nouvelle **page d'accueil** (photo du pêcheur avec "Where calm meets the catch.", le nom,
  la présentation de l'addon, drapeaux Français / English discrets en haut) ; sur chaque page, les **points clés en
  gros, centrés et dorés**, les détails en petit dessous ; nouvelle capture zoomée pour "Pêcher" ;
  "GL HF les bros !" à la fin.
- **Images de fond : un réglage par fenêtre** (journal, options, recherche, fiche d'un spot), avec son bouton
  "Fond" (dans les options : petit texte discret sous "Ouvrir le journal de pêche"). Clic = aléatoire / couleur /
  noir et blanc / aucun ; **clic droit = garder l'image affichée** (tout le texte du bouton est barré ; les clics
  droits suivants ne changent rien) ; un clic la laisse changer à nouveau. Deux fenêtres peuvent garder deux
  images différentes.
- **Fiche d'un spot** : nouvelles images des onglets Poisson, Débris et Autre (créées par bgR).
- Les images sont toujours en couleur : le noir et blanc est fait par le jeu (zip plus léger).

## 1.3-beta3 - 2026-11-29

- Tutoriel : "Ne plus afficher au démarrage" est **définitif**, il ne revient jamais tout seul, même quand il
  change (Options → Général → Revoir le tutoriel, ou /os tuto).

## 1.3-beta2 - 2026-11-29

- **Nouvelles images de fond** (créées par bgR) à la place de l'ancien pêcheur : journal, options et recherche
  tirent une image **au hasard** à chaque ouverture et toutes les 5 minutes, en couleur ou en noir et blanc au
  hasard aussi. Bouton "Fond" : clic = aléatoire / couleur / noir et blanc / aucun ; **clic droit = garder
  l'image affichée** (le mot "aléatoire" est barré), nouveau clic droit pour la laisser changer. La fiche d'un
  spot garde ses images par onglet.
- **Choix de la langue dans le tutoriel** : drapeaux English / Français en haut de la première page (rechargement
  de l'interface).
- **Cercles orange placés au large** : le long d'une côte, au-delà de l'endroit où tombe le bouchon et sans toucher
  les bancs ; pour un lac pêché tout autour, au milieu. Les prises notent maintenant la position du bouchon ; pour
  les anciennes, le côté de l'eau est deviné grâce aux bancs voisins.
- Textes anglais relus et validés.

## 1.3-beta - 2026-11-29

- **Cercles orange "spot large · eau libre"** : les prises faites hors des bancs sont regroupées par secteur
  (une prise rejoint le cercle orange le plus proche à moins de 250 m, sinon en crée un ; deux cercles qui se
  rapprochent fusionnent). Sur la grande carte seulement (pas la minicarte), un peu plus grands qu'un banc.
  Clic = la même fiche qu'un banc (butin, %, compétence, avec / sans appât, filtres). Vos anciennes prises en eau
  libre sont regroupées tout de suite. Partagés avec les autres joueurs. Options → Carte pour les masquer ;
  couleur réglable.
- **L'or que rapporte la pêche** (meilleur prix de chaque prise : HV après 5 %, marchand, ou valeur moyenne
  d'ouverture d'un coffre) :
  - Journal → Sessions : colonnes **VALEUR** et **OR / H** ;
  - Journal → Zones : colonne **PAR PRISE** ;
  - Journal → Meilleurs spots : interrupteur **[ Par rareté | Par or ]** ; par or : valeur par prise et or / h estimé
    (avec votre temps moyen par prise), cercles orange compris ;
  - Calcul du marché : "~ X / heure" à côté du total estimé.
- Le tutoriel (page 2) mentionne les cercles orange.


- **Niveau de pêche des zones de Forever** : "Région niv. : ~150 (estimé)" à partir du niveau le plus bas avec
  lequel vous y avez pêché, quand le vrai niveau n'est pas connu. `/os zones` liste les zones sans niveau ;
  `/os niveau 150` donne le niveau de la zone où vous êtes (0 = effacer).
- Calcul du marché : l'info-bulle d'un objet montre le calcul "À vendre : 3 x 4 pc = 12 pc".

## 1.2-beta3 - 2026-11-29

- Journal → détail d'une session : **plus gros et plus lisible** : nom de la zone en grand, bancs en texte normal,
  et le butin avec une **grande icône**, son nom et son nombre ("x4"), **2 par ligne** ; survol = info-bulle de l'objet.

## 1.2-beta2 - 2026-11-29

- Calcul du marché : un coffre est reconnu **même s'il n'a encore jamais été ouvert** ("Clic droit pour ouvrir"
  dans son info-bulle) ; sa ligne indique "(fermés : 2, ouverts : 1)".

## 1.2-beta - 2026-11-29

- **Contenu des coffres pêchés** (Malle étanche, coffres, palourdes...) : quand vous ouvrez un coffre depuis vos
  sacs, l'addon note ce qu'il contenait (objets + pièces) et le relie au coffre pêché le plus ancien encore fermé.
  Statistiques par sorte de coffre (% de chaque objet, pièces en moyenne, valeur moyenne d'une ouverture),
  **partagées** entre joueurs, et affichées dans l'info-bulle du coffre partout (sacs, fiche d'un spot, journal).
  Les ouvertures de coffres non pêchés comptent aussi dans les statistiques.
- **Calcul du marché** : sous la ligne d'un coffre, ce que les coffres **ouverts** ont vraiment donné (une ligne par
  objet avec case, quantité, HV / marchand, et les pièces trouvées) ; les coffres **fermés** sont comptés bruts, au
  prix du coffre (0 avec "ne se vend pas" en info-bulle s'il n'a aucun prix), avec en dessous la valeur moyenne
  si vous l'ouvrez. Total des pièces à part.
- Le butin d'un coffre ouvert n'est jamais compté comme une prise de pêche.

## 1.1-beta4 - 2026-11-29

- Calcul du marché : les lignes du butin restent **à leur place** (les plus pêchés d'abord) : choisir HV / marchand
  ou changer une quantité ne les fait plus bouger.

## 1.1-beta3 - 2026-11-29

- Calcul du marché : les prises faites **avant que les sessions soient enregistrées** (ou hors de toute session
  gardée) apparaissent aussi, regroupées par jour et par zone, "(avant les sessions)".
- Le journal garde maintenant les **300 dernières sessions** (au lieu de 50).

## 1.1-beta2 - 2026-11-29

- Calcul du marché : le choix HV / marchand devient un **interrupteur à deux côtés [ HV | Marchand ]** : le côté
  choisi est allumé, une petite coche marque le plus rentable ; "HV?" grisé quand le prix HV est inconnu.

- Calcul du marché : case **"sac"** sur chaque ligne : cochée, on vend à partir de tout le stock du sac
  (les flèches montent jusqu'au stock du sac, proposé : tout), pas seulement ce que les sessions ont pêché.

- Calcul du marché : chaque banc a un bouton **[+] / [-]** pour déplier son butin ; chaque butin a sa case à cocher
  (décoché = ces prises de ce banc ne comptent pas). Les quantités restent dans "2. Butin".

- Prix affichés avec les **icônes des pièces** d'or, d'argent et de cuivre du jeu (au lieu de po / pa / pc).

- Calcul du marché : **correction**, les bancs d'une session ne pouvaient pas être décochés.
- Calcul du marché : les sessions **du même jour dans la même zone** (sans être allé ailleurs entre-temps)
  forment un seul bloc ("29/11 17:42-18:33 Les Paluns 16 prises (3 sessions)"), avec tous leurs bancs dessous.

- Journal → Sessions : moins d'espace entre la date et la zone ; la colonne "butin le plus rare" a plus de place.

## 1.1-beta - 2026-11-29

- **Calcul du marché** : journal → **Sessions → Calcul du marché**. ① Cochez une ou plusieurs sessions, et dans
  chacune ses bancs / l'eau libre (avec l'heure et le nombre de prises). ② Une ligne par butin : case à cocher,
  "pêché · en sac", quantité à vendre (flèches, Maj = 5 par 5 ; proposée : le plus petit des deux), HV ou
  marchand (clic ; clic droit = meilleur prix), prix unitaire, total. Totaux marchand / HV (après la commission
  de 5 %) et total estimé ; bouton "Meilleur prix pour tout".
- **Prix de l'hôtel des ventes** : quand vous ouvrez l'HV, l'addon relève tout seul, doucement, le prix le plus bas
  de tous les butins de pêche connus (pause si vous faites votre propre recherche ; rien n'est jamais acheté).
  Les prix sont **partagés** avec les joueurs de votre royaume et de votre faction. Couleur selon l'âge du prix
  (vert : moins d'un jour, jaune, orange : plus de 4 jours), l'info-bulle dit qui l'a relevé et quand.
  Options → Partage → "Prix de l'hôtel des ventes" (relevé, partage).

## 1.0-beta4 - 2026-11-29

- Journal → Sessions : chaque banc du détail d'une session montre **l'heure de la première prise** ("15:20"),
  et les bancs sont rangés dans l'ordre où ils ont été pêchés.

- **Un seul cercle par point d'apparition** : les cercles à moins de 20 m l'un de l'autre sont regroupés, même si
  ce ne sont pas les mêmes poissons (un même endroit accueille plusieurs sortes de bancs), qu'ils viennent d'un
  autre joueur ou de la base communautaire. Tout est gardé dans le cercle restant : prises, butin partagé,
  validations, votes, types possibles et noms des bancs vus. Le meilleur cercle est gardé (pêché par vous >
  validé par vous > pêché par un autre > à confirmer). Fait une fois à la connexion pour l'existant, puis à
  chaque première prise dans un banc ; les cercles reçus d'un autre joueur à moins de 20 m rejoignent le vôtre.

## 1.0-beta3 - 2026-11-29

- **Butin partagé avec la compétence** : la fiche d'un spot montre maintenant le niveau de pêche moyen des autres
  joueurs (colonne NIV. et "compétence moyenne"), en direct et dans les exports. Il faut que l'autre joueur ait
  aussi la 1.0-beta3 ; les versions précédentes continuent de lire le butin (sans le niveau).
- Mode debug moins bavard : le nombre de cercles de la carte n'est écrit que quand il change.

- **Nouveau statut "pêché par un autre joueur" (vert clair)** : quand l'addon d'un autre joueur a détecté sa pêche
  dans un banc, le cercle passe en vert clair chez vous tout de suite, sans attendre d'autres votes. Le blanc
  reste pour les spots seulement repérés (survol, ajout à la main, base communautaire). Couleur réglable
  (Options → Général) ; même couleur pour "pêché par N" dans la liste des spots.

- **Touche de pêche en 2 clics** : clic droit sur le logo → **"Touche de pêche : ..."** ouvre une petite fenêtre,
  il suffit d'appuyer sur la touche voulue (Échap = annuler, bouton "Retirer la touche"). Plus besoin d'aller dans
  les options. Le tutoriel l'indique.
- Bouton **Couche** du panneau : icône plus grande ; **clic = ouvre la fenêtre LayerSwap** (son bouton
  "Swap layer" marche à chaque fois), clic droit = changement rapide.

## 1.0-beta2 - 2026-11-29

- Correction : en survolant un banc avec la souris haut sur l'écran (loin), l'addon pouvait le relier à un
  autre cercle du même nom plus loin ; les prises partaient alors en "eau libre" (pas de quota, cercle resté blanc).
  Maintenant, si un banc vient d'être survolé et que le bouchon tombe ailleurs que sur son cercle :
  le cercle connu sous le bouchon devient ce banc ; s'il n'y en a pas, un nouveau cercle est créé au bouchon.
  Validé (vert vif), quota et butin enregistrés.
- Le clic sur la ligne "Type" du panneau ("dans le banc") place aussi le banc là où tombe le bouchon.

## 1.0-beta - 2026-11-29

Première version complète, en test (bêta) avant la 1.0.

- **Tutoriel** en 4 pages (bienvenue, la carte, pêcher, journal et partage), avec des captures du jeu.
  Il s'ouvre au démarrage du jeu (pas après un /reload) tant que **"Ne plus afficher au démarrage"** n'est pas coché.
  Revoir : Options → Général → **Revoir le tutoriel**, ou `/os tuto`. Fermeture : croix, Échap ou "C'est parti !".
  S'il change un jour, il se réaffiche une fois pour tout le monde.

## 0.6.2 - 2026-11-29

- Titre dans la liste des addons : **Angler's Guild Forever** (les fenêtres du jeu gardent "Angler's Guild").
- **Dossiers renommés** : `AnglersGuildForever` et `AnglersGuildForever_Data` (au lieu de `OndursShoals...`).
  Supprimez les anciens dossiers. Pour garder vos données : jeu fermé, dans `WTF\Account\<compte>\SavedVariables`,
  copiez `OndursShoals.lua` sous le nom `AnglersGuildForever.lua` (l'addon le rappelle en jeu si ses données sont vides).
  Le partage reste compatible avec les versions précédentes.
- **Choix de la langue** : Options → Général → Langue (Automatique / Français / English), avec rechargement.
- **Fiabilité activée** : curseur du seuil (Options → Général) et case "Seulement les spots fiables" de la recherche
  (vos propres spots validés restent toujours affichés).
- **Renommer une source importée** : onglet Données, clic sur son nom ou sur le crayon.
- Onglet Données, colonne Statut : nouveau statut **"pêché par N"** (jaune) quand d'autres joueurs l'ont pêché
  et pas vous ; tri par statut puis par nombre de pêcheurs.
- Onglet Données, liste des spots : **barre de recherche** (zone, coordonnées "15.7" ou "15,7", type, statut,
  butin pêché sur le spot ; tous les mots doivent correspondre), avec le nombre de spots trouvés.
- Liste des spots : la barre de défilement ne chevauche plus les lignes, et a des **flèches** haut / bas
  (maintenir pour défiler).

## 0.6.1 - 2026-11-29

- **Nouveau nom : Angler's Guild** (fenêtres, panneau, options, menus, messages, liste des addons).
  Le dossier de l'addon et vos données ne changent pas ; le partage reste compatible avec la 0.6.0.
- Nouveau raccourci de commande : `/ag` (en plus de `/os`).

## 0.6.0 - 2026-11-29

La communauté : partage entre joueurs et import / export.

- **Partage en direct** avec les joueurs qui ont l'addon et sont connectés : guilde, groupe et un
  **canal public caché** (chaque canal peut être coupé). Sont partagés : les cercles exacts (position,
  type, familles vues, types possibles), les validations / "spot faux" et le **butin de chaque spot**
  (catégorie, tranche de compétence, appât) qui alimente les % et les filtres de la fiche.
  Journal et sessions restent privés. Messages lents et petits, jamais en instance.
- Les cercles reçus arrivent "à confirmer" dans la source **"Joueurs (partage)"** (décochable,
  supprimable) ; s'ils sont à moins de 15 m d'un des vôtres, ils sont fusionnés.
- **Une voix par joueur** ; poids x2 pour amis et guilde ; un spot devient **douteux (rouge)** sous 30 %
  avec au moins 5 votes ; joueurs **ignorables**. "Validé par Teth et 34 autres".
- **Partager anonymement** (option) : votre nom n'est pas affiché, vous gardez une seule voix.
- **Import / export** en texte (Ctrl+C / Ctrl+V) : vos spots vérifiés (ou tout ce que vous voyez) avec
  toutes leurs infos et votre butin ; aperçu avant import ; chaque import devient une source nommée.
- Options : nouvel onglet **Partage** (canaux, anonymat, état, joueurs vus, ignorer, "Synchroniser maintenant").
- Fiche du butin : "Ma pêche" masque le butin des autres joueurs.

## 0.5.3 - 2026-11-29

- **Recliquer sur un spot referme sa fiche**, partout (journal, recherche, liste des spots, cercles de la carte).
- **Journal → "D'où vient ce butin ?"** : clic sur un objet ("Cette session", "Depuis toujours", "Sessions")
  = petite fenêtre des spots où il a été pêché (zone, coordonnées, type, nombre, %, eau libre en dernier).
  Clic sur un spot = sa fiche + une épingle sur la carte ; recliquer = épingle retirée et fiche fermée.

## 0.5.2 - 2026-11-29

- **Fiche du butin** : case **"Ma pêche"** à droite de "Vue simple" : seulement le butin pêché par vous
  (tous vos personnages). Décochée : le butin de tout le monde (quand le partage entre joueurs arrivera).
  Chaque prise enregistre maintenant le personnage qui l'a faite.
- (inclut la 0.5.1 : Quota remis à zéro avec la session, lettres de couche A→Z puis A, fiche collée au journal)

## 0.5.1 - 2026-11-29

- **Nouvelle session** (↺) : le **Quota** repart aussi à zéro.
- **Lettres de couche** : après Z, retour à A.
- **Journal → Sessions** : clic sur un spot = sa fiche collée à droite du journal, les deux recentrés.

## 0.5.0 - 2026-11-29

- **Couche actuelle** affichée en petit sous le bouton "⇄ Couche" du panneau : une lettre (A, B, C...)
  dans l'ordre où les couches sont rencontrées, numéro du jeu au survol, "?" tant qu'elle n'est pas lue
  (survoler ou cibler une créature). Chaque prise garde sa couche (pour plus tard).
- **Sessions** : nouvelle session après **5 min sans pêcher**, à chaque connexion (pas au /reload) ou avec ↺.
  Plus de nouvelle session au changement de zone.
- **Journal → Sessions** : la session **en cours** en haut de la liste ; le détail d'une session est rangé
  **par zone, puis par spot** (et eau libre) avec le butin de chaque spot ; clic sur un spot = sa fiche.
- Mis de côté pour plus tard : chronos de réapparition, cercles "probablement vides", bouton "Pas là".

## 0.4.8 - 2026-11-29

- Bouton "⇄ Couche" du panneau en **vert** (icône et texte) pour qu'il ressorte un peu.

## 0.4.7 - 2026-11-29

- **Bouton "⇄ Couche"** : détection de LayerSwap plus large (addon chargé, fonctions de raccourci
  ou commande /ls), le bouton passe par /ls si besoin. Diagnostic : `/os layer` (et `/os debug`).

## 0.4.6 - 2026-11-29

- **Nouveau logo** (choix A) : poisson blanc qui mord un hameçon doré, badge rond turquoise et doré.
- **Bouton discret "⇄ Couche"** dans le panneau de pêche, si l'addon **LayerSwap** est installé :
  clic = demander un changement de couche à un hôte LayerSwap, clic droit = fenêtre LayerSwap.
  Fonctionne avec tous les joueurs qui ont LayerSwap (utilise ses fonctions publiques, sans copier son code).
- Fiche du spot : bouton "S'y rendre / Arrêter le suivi" plus large.

## 0.4.5 - 2026-11-29

- **"S'y rendre" ↔ "Arrêter le suivi"** : une fois l'épingle posée, le bouton permet de l'enlever de la carte.
- **Options + fiche du butin recentrées** à l'écran quand on clique sur une ligne de la liste des spots
  (hors combat), la fenêtre des options reprend sa place quand la fiche se ferme.

## 0.4.4 - 2026-11-29

- **Onglet Données** : un clic sur une ligne ouvre la fiche du butin du cercle, à droite de la fenêtre
  des options (clic droit : menu avec "Voir sur la carte").
- **Recherche** : la recherche et la fiche du butin sont recentrées ensemble à l'écran.
- **Fiche du butin** : une image par onglet (Poisson → poissons, Débris → débris, Autre → trésor),
  changer l'image d'un onglet ne change plus les autres ; onglet sélectionné plus visible (texte doré).

## 0.4.3 - 2026-11-29

- **Correction** : les cercles pouvaient disparaître en zoomant / dézoomant ou en changeant de carte.
  Ils sont redessinés automatiquement (et vérifiés tant que la carte est ouverte).
- **Recherche active plus visible** : bandeau en haut de la carte "Recherche active : X" (clic = effacer),
  la recherche s'efface en fermant sa fenêtre (option), spots hors recherche moins pâles (40 %).
- **Fiche du butin** : les poissons multicolores en image par défaut, plus d'espace sous "S'y rendre".
- **Touche de pêche ON / OFF** déplacée du journal vers l'onglet Général des options (vert / gris, infobulle).
- **Menus** : loupe devant les recherches, engrenage devant Options, case à cocher pour le panneau de pêche,
  "+" vert devant "Ajouter un banc", livre devant le journal.

## 0.4.2 - 2026-11-29

- **Correction** : la base communautaire ne s'importait pas sur Forever ("world positions cannot be
  converted"). Nouvelle conversion avec les mêmes calculs que la minicarte, sens des axes détecté
  automatiquement, bancs en mer rattachés à la zone voisine, message clair si ça échoue, `/os import`.
- **Arrière-plans** dans toutes les fenêtres, image ajustée à chaque fenêtre sans déformation :
  pêcheur pour le journal, les options et la recherche ; trésor (ou bassin, poissons, flotteur au choix)
  pour la fiche du butin, débris pour l'onglet Débris et les bancs surtout de débris.
  Un seul réglage commun : couleur / noir et blanc / aucun (petit bouton dans chaque fenêtre).
- **Filtre de zone** de la recherche : toutes les zones du jeu, par continent, avec le nombre de cercles.
- **Journal → Sessions d'avant** : les sessions terminées sont archivées (50), clic = détail du butin.

## 0.4.1 - 2026-11-29

Retours du test de la 0.4.0.

- **Journal** : plus large, colonnes recalculées (plus de texte qui dépasse), textes complets au survol,
  **image de fond** (pêcheur au bord de la rivière) avec un petit bouton en bas à gauche :
  couleur → noir et blanc → aucun.
- **Accès au journal** : ligne "Journal de pêche" dans le menu du logo (carte et minicarte) et bouton
  "Ouvrir le journal de pêche" en haut des options (sur tous les onglets).
- **Quota** : seulement le nombre de prises dans le banc (le jeu ne dit pas quand il est vide),
  vert 1-3, orange 4-7, rouge à partir de 8.
- **Fiche du spot** : "**Région niv.**" (compétence pour ne plus perdre de poisson dans la zone, d'après
  la table officielle du jeu d'origine), colonne **NIV.** (compétence effective du pêcheur pour chaque objet),
  bouton **"S'y rendre"** (épingle sur la carte si le jeu le permet, ou TomTom, sinon carte).
- **Recherche** : fenêtre plus large (noms complets), **petite croix rouge** pour effacer le texte,
  clic sur une ligne = carte + **fiche du butin collée à droite** de la recherche.

## 0.4.0 - 2026-11-28

Données pré-remplies + correctifs du test de la 0.3.

- **Base communautaire** (nouveau dossier optionnel `OndursShoals_Data`) : **513 emplacements de bancs
  connus** de Kalimdor et des Royaumes de l'Est, affichés "à confirmer". Infobulle "Possible ici :
  Banc de poissons, Débris". Source "Base communautaire" dans l'onglet Données (décochable, supprimable,
  bouton "Réimporter"). Positions extraites de la base du projet **VMaNGOS** (licence GPL-2.0).
- **Quota** : ~15 au départ (un banc de Forever a tenu 16 prises), suit si on dépasse (17 / 17),
  couleurs vert → orange → rouge à l'approche de la fin.
- **Ligne "Type"** (ex-"Banc") : seulement la famille. Clic dessus : "dans le banc" ↔ "eau libre"
  pour corriger l'addon. Une prise compte pour le banc si le flotteur tombe à moins de 15 m (au lieu de 30).
- **Recherche** : une ligne par cercle, plusieurs mots, sans accents ("nagefeu", "arc en ciel"),
  icône de l'objet, clic = carte, clic droit = butin du spot.
- **Liste des spots** : colonne "A" (appât utilisé pour le butin le plus rare, infobulle), barre de
  défilement, clic = carte, clic droit = menu (carte, butin, déplacer, supprimer / restaurer).
- **Fiche du spot** : colonne APPÂT par objet (infobulle : appât et compétence), badge "exclusif"
  corrigé (plus de chevauchement, seulement s'il y a plusieurs catégories pêchées).
- Menu du cercle : icône de coffre devant "Voir le butin de ce spot".

## 0.3.0 - 2026-11-28

Le butin : fiche des spots, journal de pêche, liste des spots, recherche par butin.

- **Fiche du spot** (clic gauche sur un cercle, ou menu → "Voir le butin de ce spot") :
  onglets Poisson / Débris / Autres avec leur % d'apparition, butin pêché dans cette catégorie
  (icône, nom en couleur de qualité, barre et %), badge "exclusif", filtres de compétence et d'appât,
  "Aucun filtre", "Vue simple", "Ce spot" ou "Tous les bancs de ce type", infobulle, Maj + clic = lien.
- **Journal de pêche** (bouton 📖 du panneau ou `/os journal`) : Cette session, Depuis toujours,
  Zones, Meilleurs spots (clic = carte), Paramètres, bouton MODE PÊCHE ON/OFF.
- **Onglet Données** : liste de tous les spots (zone, coordonnées, type, statut, butin le plus rare),
  triable par colonne, molette pour défiler, clic = carte.
- **Recherche par butin** : tapez un poisson ou un objet, les zones où il a été pêché sont classées
  par % de chance. Filtre de compétence maximale actif.
- **Panneau** : ligne Banc "Banc de poissons (bouches-noires huileux)" et nouvelle ligne **Quota**
  "3 / ~6" (rouge au début du banc, orange au milieu, vert vers la fin).
- Les lancers sont comptés (total et par zone) pour le journal.

## 0.2.4 - 2026-11-28

Retours du test de la 0.2.3.

- **Correction** : la fenêtre de choix d'appât se fermait au relâchement de la touche. Elle reste ouverte
  (croix pour la fermer). Même règle pour les boutons d'appât.
- **Correction** : plusieurs cercles pour un même banc, et compteur qui repartait à "1 pêché".
  Un survol retrouve le cercle du même nom à moins de 80 m, le compteur reste sur le banc en cours,
  et les doublons existants sont fusionnés automatiquement.
- **Clic droit sur un cercle** : directement le menu de ce cercle, avec "Voir le butin de ce spot"
  (arrive en 0.3) ; les autres cercles superposés dans "Autres cercles ici".
- **Panneau** : nouvelle ligne **Prise** (icône + nom de la dernière prise, infobulle de l'objet),
  textes longs sur deux lignes, "+N lvl", flèche ↺ **rouge** quand un nouveau banc commence.
- **Session** : nouvelle à la connexion ou en changeant de zone, conservée au `/reload`.

## 0.2.3 - 2026-11-28

Détection en pêchant corrigée ("plan B").

- **Correction** : sur Forever, le jeu indique que la prise vient du **flotteur**, pas du banc.
  Le flotteur était donc pris pour un banc ("Flotteur 1 / ~6", faux cercles "Flotteur").
  Il est maintenant ignoré, et les faux cercles créés par le flotteur sont nettoyés automatiquement.
- **Le banc est repéré au survol** : passez la souris sur le tourbillon. Ensuite, chaque prise dont
  le flotteur tombe près de ce banc compte pour lui : cercle validé en vert vif et recalé.
- **Ligne Banc du panneau** : "Banc de lutjans · 3 pêchés · reste ~2" (orange quand il ne reste rien).
  Le banc se termine quand on pêche ailleurs ou après 2 min sans prise ; le "reste" s'apprend
  par type de banc.

## 0.2.2 - 2026-11-28

Retours du test de la 0.2a.

- **Correction** : les prises restaient à 0 avec le ramassage automatique. Tout butin reçu pendant
  la ligne ou dans les 3 s qui suivent compte comme une prise. Ça débloque aussi la détection
  en pêchant (cercle vert vif), le compteur "3 / ~6" et l'enregistrement du butin.
- **Bancs repérés de loin** : position estimée selon la souris à l'écran (gauche / droite, proche / loin),
  cercle en **pointillés** ("position approximative"). Quand on pêche dedans, il est recalé au bon endroit
  (jusqu'à 80 m d'écart), passe en vert vif, et les doublons approximatifs autour sont fusionnés.
- **"Déplacer ce cercle"** dans le menu d'un cercle : le clic suivant sur la carte le place (annulable).
- Option "Créer aussi de nouveaux cercles de loin" (onglet Pêche) : décochée, le survol ne fait que
  mettre à jour les cercles déjà connus.
- **Appât** : la fenêtre de choix s'ouvre quand la canne n'a plus d'appât. Clic sur un appât = posé
  tout de suite, ou touche de pêche = pose celui du haut de la liste. Case **"Se souvenir de mon choix"**
  pour remettre automatiquement le dernier appât (aussi dans l'onglet Pêche).
- **Panneau** : icône pour **changer d'appât** sur la ligne Appât, bouton **↺ Nouvelle session**,
  la croix ✕ termine la session, **+N en vert** = points de Pêche gagnés pendant la session.
- La session est sauvegardée : elle survit à un `/reload` (nouvelle session après 30 min sans pêcher).

## 0.2.1 (étape 0.2b) - 2026-11-28

Détection automatique des bancs.

- **En pêchant** : quand une prise vient d'un banc, le spot est créé (ou retrouvé) automatiquement
  et passe en **vert vif**. Il est placé à environ 17 m devant le personnage, sa position s'affine
  à chaque nouvelle pêche et il prend le **nom exact** du banc.
- **Au survol / ciblage doux** : un banc survolé à la souris est ajouté "à confirmer" (couleur neutre,
  position approximative), ou marqué comme vu s'il existe déjà. Option dans l'onglet Pêche.
- **Compteur "3 / ~6"** dans la ligne **Banc** du panneau : prises dans ce banc / nombre moyen appris
  par type de banc (médiane, 6 au départ). "eau libre" hors banc.
- Chaque prise est rangée avec son banc et sa catégorie (pour les onglets Poisson / Débris / Autres de la 0.3).
- `/os debug` affiche d'où vient chaque prise (pour le premier test).

## 0.2.0 (étape 0.2a) - 2026-11-28

La pêche en une touche, le panneau et le mode son. La détection automatique arrive en 0.2b.

- **Touche de pêche unique**, à choisir dans Options → onglet **Pêche** (clic puis appui sur la touche,
  clic droit pour la retirer). À chaque appui : équiper la canne si besoin, poser un appât, lancer,
  puis ramasser quand la ligne est à l'eau. Un appui = une action, rien d'automatique, rien en combat.
- **Choix de l'appât** : plus d'appât sur la canne et le dernier utilisé est épuisé → une fenêtre montre
  les appâts des sacs (icône, nom, bonus, durée, infobulle du jeu). Un clic le pose.
  "Pêcher sans appât" possible.
- **Panneau de pêche compact** : Compétence (total + détail), Appât (temps restant), Banc (bientôt),
  Session (lancers, prises, %), Rythme (par heure, durée). Apparaît avec la touche ou en lançant,
  se referme si le lancer échoue (pas d'eau), disparaît après 3 min sans pêcher, croix pour le fermer.
  Déplaçable, verrouillable, taille / opacité / lignes réglables.
- **Mode son "film"** (haut-parleur du panneau, menu du logo, `/os son`) : sons très bas, plouf fort,
  son en arrière-plan. Molette = volume du plouf, clic droit = curseur. 2e clic = réglages d'origine,
  restaurés aussi à la déconnexion ou après un plantage.
- Les prises sont enregistrées (zone, compétence, appât) pour les statistiques de butin de la 0.3.
- Menu du logo : Panneau de pêche, Mode son "film". "Effacer définitivement" en rouge foncé.
- Nouvelles commandes : `/os panneau`, `/os son`.

## 0.1.2 - 2026-11-28

Retours de la deuxième revue de test.

- **Correction** : le clic droit sur un cercle dézoomait la carte au lieu d'ouvrir le menu.
  Le menu d'un cercle s'ouvre maintenant avec **Maj + clic gauche** (et le clic droit simple quand le jeu le permet).
- **Ajouter un banc** : uniquement **Maj + clic droit** sur la carte.
- L'infobulle des cercles rappelle les raccourcis.
- **Annuler / Rétablir** : historique des 20 dernières actions (ajout, validation, suppression, type, effacement…),
  dans les menus du cercle, de la carte et du logo, avec `/os undo`, `/os redo`, et des raccourcis clavier
  à régler dans Options → Raccourcis → Ondur's Shoals. Effacer un spot devient annulable.
- **Recherche plus claire** : bloc "Trouver un butin ou un spot de pêche" centré dans l'onglet Carte
  (icônes, explication, gros bouton). Fenêtre renommée "Recherche de butin et de spots",
  menu "Rechercher un butin ou un spot...". Raccourci clavier possible pour ouvrir la recherche.
- **Pluriels corrigés** : "1 spot", "1 joueur", "1 zone"…

## 0.1.1 - 2026-11-28

Corrections et ajouts suite à la première revue de test.

- **Bouton de la carte déplaçable** : faites-le glisser où vous voulez sur la carte (position mémorisée).
  Le choix des 4 coins est remplacé par "Remettre la position par défaut".
- **Nouveau bouton sur la minicarte**, déplaçable autour du bord (minicarte ronde ou carrée), masquable.
- **Fenêtre de recherche** (menu du logo → Rechercher..., ou `/os search`) : par type de banc, zone,
  "seulement validés par moi". Résultats par zone, à cocher. "Montrer sur la carte" met les résultats
  en évidence (halo) et atténue les autres spots. "Recherche active : X" dans le menu pour l'effacer.
  Recherche par butin, compétence et fiabilité : préparées (bientôt).
- **Options en onglets** : Général, Carte, Minicarte, Données.
- **Onglet Données** : "X spots référencés par Y joueurs" et détail. Interface Importer / Exporter
  et liste des sources importées (cocher, supprimer) préparée pour une prochaine version.
- Préparation de la fiabilité communautaire (spot vrai par défaut, douteux sous un seuil avec assez de votes).
- Vos spots de la 0.1.0 sont conservés et convertis automatiquement.

## 0.1.0 - 2026-11-28

Première version de test.

- Cercles des bancs de pêche sur la **carte du monde** (style zone de quête : contour coloré,
  voile intérieur léger, icône du type) et sur la **minicarte** (ronde, carrée ou tournante).
- Taille des cercles adaptée au **zoom**, petits points sur les cartes de continent
  (clic = ouverture de la zone).
- Couleurs selon le joueur qui regarde : vert vif (pêché), vert foncé (validé à la main),
  neutre (non vérifié), croix rouge (supprimé, masquable).
- **Infobulle** : type vu, statut, "Validé par X et N autres", dernière observation, coordonnées.
  Liste de tous les cercles quand plusieurs se chevauchent.
- **Clic droit sur un cercle** : valider (vu / pêché), retirer la validation, changer le type,
  supprimer, restaurer, effacer.
- **Maj + clic** sur la carte : ajouter un banc. Ajout à sa position via le menu ou `/os add`.
  Un ajout à moins de 6 m d'un spot existant le valide au lieu de créer un doublon.
- **Bouton logo** sur la carte : afficher / masquer les cercles (clic gauche), menu (clic droit).
- **Options** : affichage, tailles, opacité, coin du bouton, minicarte, toutes les couleurs.
- Commandes `/os`, `/os on`, `/os off`, `/os add`, `/os stats`, `/os debug`, `/os help`.
- Français et anglais.
- Logo de l'addon.
