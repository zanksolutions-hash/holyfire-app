# Holy Fire – appli iPhone

Temps avec Dieu : aux moments choisis, les applis se mettent en pause jusqu'à la fin du temps de prière ou de lecture. Une flamme grandit avec la régularité. Option « Dès le réveil » (écran Moments) : le verrou est posé pendant la nuit (3:00 par défaut) et attend le premier regard du matin.

SwiftUI natif (iOS 16 et plus), sans serveur : tout reste sur le téléphone. Compilé sur un Mac de GitHub (le PC est sous Windows).

## Contenu

| Dossier | Rôle |
|---|---|
| `HolyFire/` | L'appli : accueil, verrou, prière guidée, lecture, moments, flamme (XP, niveaux, missions, badges), urgence et jokers |
| `Partage/` | Code commun à l'appli et aux extensions (moments, voile Temps d'écran) |
| `Moniteur/` | Extension DeviceActivity : pose le voile à l'heure de chaque moment, et après un joker |
| `Bouclier/` | Extension ShieldConfiguration : l'écran « Ce temps est pour Dieu » à la place des applis en pause |
| `project.yml` | Projet complet (XcodeGen), avec le verrou |
| `project-sans-verrou.yml` | Version d'essai sans Temps d'écran, pour TestFlight avant l'accord d'Apple |
| `scripts/icone.py` | Redessine l'icône (`python scripts/icone.py`) |
| `HolyFire/Bibles/` | 5 Bibles hors ligne (Segond 1910, Darby, Martin, KJV, WEB), refaites par `python -I scripts/bibles.py <dossier>` depuis getbible.net |

Le `.xcodeproj` n'est pas commité : XcodeGen le recrée sur le Mac de GitHub.

## Identifiants

- Appli : `be.zanksolutions.holyfire`
- Extensions : `be.zanksolutions.holyfire.moniteur`, `be.zanksolutions.holyfire.bouclier`
- Groupe d'applis : `group.be.zanksolutions.holyfire`

## À faire par Nicolas chez Apple (une fois)

1. **developer.apple.com > Identifiers** : créer le groupe `group.be.zanksolutions.holyfire`, puis les 3 identifiants ci-dessus avec les capacités **Family Controls (Development)** et **App Groups** (cocher le groupe).
2. **Demander Family Controls (Distribution)** pour les 3 identifiants : developer.apple.com/contact/request/family-controls-distribution. Sans cet accord, la version complète ne passe pas sur TestFlight ni sur l'App Store (quelques jours à quelques semaines).
3. **App Store Connect > Apps > +** : nouvelle appli « Holy Fire », identifiant `be.zanksolutions.holyfire`, SKU `holyfire`.
4. **GitHub** : dépôt privé `holyfire-app`, puis les 4 secrets de Domicile (`APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`). La clé API doit avoir le rôle Admin pour créer les profils.

## Compiler

GitHub > Actions > « iOS vers TestFlight » > Run workflow.
- `verrou` décoché : version d'essai (tout sauf la mise en pause des applis).
- `verrou` coché : version complète, après l'accord d'Apple.

La version affichée vient du fichier `VERSION` ; le numéro de build est celui du lancement GitHub.

## Limites connues

- Aucune compilation locale possible (Windows) : les erreurs Swift apparaissent au premier lancement sur GitHub.
- Versions modernes (Segond 21, Semeur, NBS…) protégées : il faudrait une licence de l'éditeur.
- 10 plans de lecture (Psaumes de la soif, Jean, Marc, Proverbes, Quand j'ai peur, Le pardon, Évangiles, Nouveau Testament, tous les Psaumes, Bible en un an) dans `Contenu.swift`.
- iOS impose une plage d'au moins 15 minutes par moment programmé ; le voile reste posé jusqu'à la fin du temps avec Dieu, même après la plage.

## Compilation par Codemagic (gratuit, 500 min/mois)

`codemagic.yaml` à la racine : workflows « avec verrou » et « sans verrou ». Groupe de variables `apple` (Secret) dans Codemagic : `APPLE_TEAM_ID`, `ASC_KEY_ID`, `ASC_ISSUER_ID`, `ASC_KEY_P8`. Lancement à la main depuis codemagic.io (Start new build).
