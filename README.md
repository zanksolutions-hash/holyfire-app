# Holy Fire – appli iPhone

Temps avec Dieu : aux moments choisis, les applis se mettent en pause jusqu'à la fin du temps de prière ou de lecture. Une flamme grandit avec la régularité. Verrou réglable dans Moments : toutes les applis (sauf Holy Fire et les applis permises) ou seulement les applis choisies. Option « Dès le réveil » (écran Moments) : le verrou est posé pendant la nuit (3:00 par défaut, allumé dès l'installation) et attend le premier regard du matin. Les applis à mettre en pause sont demandées à la fin de l'accueil.

SwiftUI natif (iOS 17 et plus). Tout reste sur le téléphone, sauf le binôme (prénom, série, niveau et missions du jour, sur le Worker `holyfire-binome`). Compilé sur un Mac de GitHub (le PC est sous Windows).

## Contenu

| Dossier | Rôle |
|---|---|
| `HolyFire/` | L'appli : accueil, verrou, prière guidée, lecture, moments, flamme (XP, niveaux, missions, badges), urgence et jokers |
| `Commun/` | Code commun à l'appli et aux widgets (dessin de la flamme, instantané pour les widgets, Live Activity) |
| `Widgets/` | Widgets « Ma flamme », « Prochain moment » et « Verset du jour » (écran d'accueil et verrouillé), minuteur de prière dans la Dynamic Island |
| `binome-worker/` | Serveur du binôme (Cloudflare Worker + KV) : https://holyfire-binome.zank-solutions.workers.dev |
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
- Extensions : `be.zanksolutions.holyfire.moniteur`, `be.zanksolutions.holyfire.bouclier`, `be.zanksolutions.holyfire.widgets` (groupe d'applis, créé par la compilation)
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

## 1.9.0

- Questionnaire (premier lancement et onglet Moments) : moments, lever et coucher, durée, jours, mode de blocage, puis programme à ajuster avant de l'activer. Les moments ajoutés à la main ne sont pas touchés.
- Essai d'une minute (moment « essai », jamais programmé ni enregistré, arrêtable), page « Pourquoi mes applis sont bloquées ? », barres de progression, minutes restantes sur le voile.
- Mèche ouvre les yeux un peu plus à chaque niveau et sourit à chaque gain d'XP, affiché sur tous les onglets.
- Widget « Prochain moment », bilan du dimanche (notification à 19 h, minutes par jour, comparaison, moment le mieux tenu).

## 1.3.0

- Flamme vivante (respire, sursaute au toucher, pâlit les jours sans prière sans jamais s'éteindre), nouveau niveau en plein écran, fond qui suit l'heure, vibrations à chaque étape, applis qui se rallument une à une à la fin d'un moment.
- Widgets (flamme, verset du jour), minuteur de prière dans la Dynamic Island, raccourcis Siri et bouton Action (« Prier avec Holy Fire »), liens `holyfire://priere` et `holyfire://lecture`.
- Notification à chaque moment (toucher = la prière démarre) et relance douce à 20:30 si rien n'a été fait.
- Reprise de la prière et de la lecture là où on s'était arrêté ; la prière continue de compter téléphone verrouillé.
- Premier lancement en 3 écrans (intro, heure et durée, premier plan).
- Joker de repos (un jour manqué par semaine, regagné en lisant deux jours de suite), journal des sujets et des exaucements, récap de la semaine à partager, 3 versets du jour à remettre dans l'ordre (+5 XP chacun), binôme.
- Prière guidée : retour libre entre les 5 étapes ; mode Hard (micro, volume seulement, rien d'enregistré) qui triple l'XP si la voix est entendue 90 % du temps hors étape Écoute.
- Écran de la flamme : petit monde (ciel selon l'heure, foyer, décor qui s'enrichit par niveau) et choix Mèche, Tison ou Classique. Appli toujours en mode clair.

Déployer le serveur du binôme : `node ../../suivi-worker/node_modules/wrangler/bin/wrangler.js deploy` depuis `binome-worker/`.
