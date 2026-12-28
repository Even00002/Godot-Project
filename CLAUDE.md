# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Projet

« Projet-JVJAAT » : jeu de survie par vagues en vue de dessus, en GDScript, sous Godot 4.8 (renderer Mobile). Il n'y a ni tests, ni linter, ni preset d'export, ni addon.

## Commandes

Adapter `godot` au nom du binaire Godot 4.8 (il n'est pas forcément dans le `PATH`). Depuis la racine :

```sh
godot --headless --path . --import   # (Ré)importe les assets, enregistre les class_name ; à faire après un clone
godot --path .                       # Lance le jeu (menu principal)
godot --path . -e                    # Ouvre l'éditeur
```

Pour jouer une partie, passer par le menu : `scenes/main.tscn` lancée directement n'a ni mode ni vagues configurés, donc aucun ennemi n'apparaît.

`scripts/tools/trim_cards.gd` est un `EditorScript` (à lancer depuis l'éditeur) qui rogne **sur place** les PNG de `assets/textures/ui/card_arts/`.

## Architecture

### Déroulement d'une partie

`main_menu` → `gamemode_menu` → `main.tscn` → `game_over`, ou retour au menu après une victoire.

- Les modes (`GameMode` : Classic, Endless, Custom) et les cartes (`LevelSelect`) sont des sous-ressources de `scenes/ui/gamemode_menu.tscn`, pas des fichiers `.tres`.
- Le menu duplique le mode choisi, puis le transmet avec la carte par les variables statiques de `GameSession` (`scripts/game_session.gd`).
- `scripts/game_logic.gd` (racine de `main.tscn`) applique la session, instancie le niveau, construit les vagues et fait apparaître les ennemis. Une vague est terminée quand plus aucun enfant de `Enemies` n'est dans le groupe `Enemies`.
- Autoloads : `PauseManager`, `Settings` (`user://settings.cfg`), `Profile` (pièces et cosmétiques, `user://profile.cfg`). Les presets du mode Custom sont dans `user://presets.cfg`.

### Données et comportement

Les classes de `scripts/resources/` définissent les données, les `.tres` de `resources/` les valeurs, et des scènes génériques les interprètent : `enemy.tscn` avec un `Enemy`, `boss.tscn` avec un `Boss`, `projectile_scene.tscn` avec un `Projectile`.

**Toujours `duplicate()` une ressource avant de la modifier en jeu** : les `.tres` sont partagés. `duplicate()` est superficiel, d'où la copie séparée des sous-ressources dans `_make_enemy()`, par où passe toute la mise à l'échelle de la difficulté (y compris pour les ennemis invoqués).

`enemy.gd` et `boss.gd` sont deux scripts indépendants, sans classe de base commune. Un changement de comportement partagé (`damage`, `stun`, `die`, `speed_factor`…) est à faire dans les deux.

### Contrats implicites entre scènes

- Un niveau doit contenir `SpawnPath/Spawner` (`PathFollow2D`) et une région de navigation.
- Les ennemis ajoutent projectiles, dangers et effets à `get_parent().get_parent()` (la racine `Main`), et non à `Enemies`.
- Le joueur accède à `UpgradeMenu` et à `current_wave_idx` par son parent `Main`.
- Les projectiles lisent le rayon de `Col` sur les ennemis ; les boss lisent celui de `Collider` sur le joueur.
- `Profile.apply_to()` attend un nœud `Visual` contenant `CharSprite` ; il sert au joueur et à l'aperçu de la boutique.

### Pause et temporisation

- Ne pas modifier `get_tree().paused` directement : utiliser `PauseManager.request_pause(raison)` / `release_pause(raison)`, et `clear()` avant un changement de scène.
- En jeu, créer les timers avec `create_timer(durée, false)` pour qu'ils respectent la pause. Après un `await`, vérifier `is_instance_valid()` si la cible a pu mourir.

### Combat et progression

- L'élément d'un sort n'est pas stocké, `player.gd:cast_projectile()` le déduit : `splashRadius > 0` = feu, sinon `chainTargets > 0` = foudre, sinon glace.
- Contrôles tactiles : `scripts/ui/touch_controls.gd`, ajouté en jeu si `Settings.touch_controls` est actif (par défaut sur mobile, réglable dans les options). Dans `player.gd`, lire les actions avec `_just_pressed()` et la visée avec `_aim_point()`, jamais directement avec `Input` ou la souris, sinon le tactile ne suit pas. Une nouvelle action de jeu demande aussi un bouton dans `BUTTONS`.
- Les récompenses (niveaux, armes de boss) passent par la file `_rewards` du joueur et s'affichent une par une.
- Une attaque de boss avec `abilities` ignore ses réglages mêlée/distance. Une attaque de mêlée exige une animation dans `boss.tscn` avec une piste `AttackZone/Col:position` : ses deux premières clés définissent le trajet et le moment du coup. La taille de la zone (annonce et dégâts) vient de `meleeRadius`, dans `EnemyAttack`.
- Un boss saute les attaques hors de portée, mais ne relance la dernière par ce biais qu'après `CHASE_TIME` secondes de poursuite. Un `attackDelay` de 0 enchaîne sans pause.

## Ajouter du contenu

- **Upgrade** : créer le `.tres` et l'ajouter à `resources/global/upgrade_pool.tres`. Trois formes possibles :
  - statistique : liste de `Modifier` ; les noms de l'enum `PLAYERSTATS` doivent être exactement ceux des variables de `player.gd` ;
  - perk : `PerkUpgrade` avec un identifiant `perk`, dont l'effet est codé dans `player.gd` (`perks.get(&"...")`) ;
  - sous-classe d'`Upgrade` redéfinissant `_apply_effect(target)`.

  Les deux dernières exigent `isAdvanced = true`, sinon `_apply_effect` n'est jamais appelé.
- **Capacité de boss** : étendre `AttackAbility` et redéfinir `_execute()`. `bossPattern` et `patternAnims` sont parallèles (même index).
- **Cosmétique** : un `.tres` dans `resources/cosmetics/` est détecté automatiquement. Ne jamais renommer son `id`, enregistré dans les profils.
- **Arme** : `weaponAnim` doit être une animation du nœud `Anim` de `player_char.tscn`.
- **Ennemi ou boss** : l'ajouter aux pools ou aux vagues des modes dans `gamemode_menu.tscn`.
- **Réglage de mode** : ajouter la propriété à `GameMode`, un flag à la fin de `editable`, et une entrée dans `SETTINGS` (`gamemode_menu.gd`) dont `bit` est la position du flag.

Les enums et flags exportés sont enregistrés sous forme d'entiers dans les `.tres` et `.tscn` : ajouter les nouvelles valeurs à la fin, sans réordonner.

## Conventions

- En-tête des scripts : `# Titre: …` puis `# Auteur: …` (le code généré par Claude est crédité `ClaudeAI`).
- Commentaires de code en français ; textes affichés au joueur et descriptions `##` des propriétés exportées en anglais.
- Déplacer ou renommer un script avec son fichier `.gd.uid`, qui est versionné.
- Respecter la casse exacte des chemins `res://` : le projet est ouvert sous Windows et sous Linux.
- `concepts/*.txt` contient des idées d'effets de sorts et d'upgrades, pas une description de ce qui est implémenté.

## Livraison des modifications

Ne pas faire de `git push` : chaque modification est livrée sous forme de patch dans `git-diff/`, nommé `NNNN-description-courte.patch` (numérotation croissante).

- Un patch ne contient que les fichiers de la modification concernée : `git diff --binary HEAD -- <fichiers> > git-diff/NNNN-description.patch`. Pour un nouveau fichier, faire d'abord `git add -N <fichier>`, sinon il est absent du diff.
- Si un fichier contient déjà des changements livrés dans un patch précédent et non commités, ne pas les inclure une seconde fois.
- Vérifier le patch avec `git apply --check -R git-diff/NNNN-description.patch` ; il s'applique ailleurs avec `git apply`.
- `git-diff/` est exclu de Git localement (`.git/info/exclude`) et ignoré par Godot (`.gdignore`).
