# Changelog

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
