# EllesmereUI TheCrazyGeek Toolbox

Addon indépendant pour World of Warcraft Retail, développé par TheCrazyGeek. L’intégration à EllesmereUI est optionnelle : le cœur et les modules ne doivent pas en dépendre, et aucun fichier original d’EllesmereUI n’est modifié.

## Roadmap officielle

La roadmap validée comporte exactement ces cinq modules :

1. **Health Pourcent** — priorité initiale.
2. **Advanced World Map** — adaptation de la fonctionnalité correspondante d’ElvUI à EllesmereUI.
3. **War Mode Status** — affichage et interaction avec l’état du mode Guerre.
4. **Collection Tracker** — compteurs de montures, mascottes et jouets collectés.
5. **Mount & Pet Photo Studio** — studio photo du personnage avec monture ou mascotte, ou sans compagnon, avec informations et hauts-faits facultatifs.

Aucun autre module ne fait partie de la roadmap.

## État des modules

| Module | État | Activation initiale |
| --- | --- | --- |
| Health Pourcent | Implémenté et validé en jeu | Activé |
| Advanced World Map | Implémenté et validé en jeu | Désactivé |
| War Mode Status | Implémenté, à valider en jeu | Activé |
| Collection Tracker | À développer | — |
| Mount & Pet Photo Studio | À développer | — |

### Health Pourcent

Affiche le pourcentage de vie de la cible dans une fenêtre séparée. Elle ne modifie pas les textes des cadres Blizzard ou EllesmereUI. La fenêtre se déplace avec **Maj + glisser** et sa position est sauvegardée.

### Advanced World Map

Fournit un skin autonome de la carte Blizzard : panneau sombre, accents cyan et style visuel pour la navigation et les panneaux de quêtes. Les interactions natives de la carte sont conservées. Le module est désactivé par défaut pour éviter le chevauchement avec le skin World Map d’EllesmereUI Blizzard Skins+.

Avant de l’activer, désactivez le skin World Map d’EllesmereUI Blizzard Skins+ si celui-ci est utilisé. Le module peut ensuite être activé avec `/eutgt on AdvancedWorldMap` et désactivé avec `/eutgt off AdvancedWorldMap`.

### War Mode Status

Affiche dans une fenêtre séparée si le mode Guerre est actif, souhaité mais indisponible dans la zone, désactivé ou indisponible sur le personnage. Le survol donne le détail de l’état, des restrictions de zone et du bonus éventuel. Un clic demande directement la bascule avec l’API Blizzard si `CanToggleWarMode` l’autorise ; en cas de refus, l’addon l’indique dans le chat. La fenêtre se déplace avec **Maj + glisser** et mémorise sa position. Il est activé par défaut ; le comportement de la bascule directe reste à confirmer en jeu.

## Architecture

- `Core/` : initialisation, paramètres sauvegardés, compatibilité Retail et gestionnaire de modules.
- `Modules/<ModuleName>/` : code isolé de chaque module et ses valeurs par défaut.
- `Integration/` : intégrations facultatives à EllesmereUI.
- `Locales/` : textes enUS par défaut et traductions frFR.
- `Media/` : ressources visuelles, dont l’icône de l’addon.
- `Tools/Deploy-ToRetail.ps1` : copie locale contrôlée vers le dossier de test Retail.

Chaque module conserve ses propres paramètres sous `EUTGTDB.modules`. L’addon reste utilisable sans EllesmereUI ; si l’interface est présente, le Toolbox peut ajouter une page de réglages et appliquer son skin aux fenêtres qui lui appartiennent.

## Commandes en jeu

- `/eutgt list` — affiche l’état des modules.
- `/eutgt on <ModuleName>` — active un module.
- `/eutgt off <ModuleName>` — désactive un module.

Les noms de modules sont sensibles à la casse. Exemple : `/eutgt on HealthPourcent`.

## Déploiement local

Depuis la racine du dépôt, dans PowerShell :

```powershell
.\Tools\Deploy-ToRetail.ps1 -WhatIf
.\Tools\Deploy-ToRetail.ps1
```

Le script copie le `.toc` et les dossiers runtime (`Core`, `Integration`, `Locales`, `Media`, `Modules`) vers le dossier de test configuré dans le script. Il ne supprime pas les fichiers de destination. Fermez puis relancez WoW pour charger un nouveau manifeste ou de nouveaux fichiers.

## Développement

- Cible : WoW Retail, interface `120107` dans le `.toc` au moment de la dernière mise à jour.
- Langage : Lua 5.1.
- Annotations WoW : extension VS Code WoW API de Ketho, configurée dans `.vscode/settings.json`.
- Après chaque changement, correctif ou nouvelle fonctionnalité, mettre ce README à jour avec son comportement et son état de validation.
