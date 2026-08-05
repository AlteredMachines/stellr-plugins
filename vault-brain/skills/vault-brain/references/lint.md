# Santé du coffre — `/vault-brain lint`

Audit de santé **réglé sur les conventions du coffre lui-même** — celles que déclare `Conventions/Conventions du coffre.md`, jamais celles d'un autre coffre. But : repérer la dette avant qu'elle ne s'accumule (c'est l'accumulation silencieuse qui avait rendu l'ancien coffre bordélique). **Ne corrige rien sans validation** — produis un rapport, propose, puis applique si l'utilisateur dit oui. Une seule exception pré-autorisée : la **purge d'inbox** (voir `inbox.md`).

⚠️ **Lis d'abord ce que le coffre déclare, avant d'interpréter le moindre constat.** Sans le fichier de conventions, le lint dégrade en **neutre** : aucun arbre de placement connu, contrôle du nommage éteint, `granularite=substantielle`, `arbitrage=expert`. Deux endroits le disent :

- la ligne **`Conventions du coffre : …`** du bloc `=== MESURES ===` (donc de `--status` comme du rapport complet) — soit le chemin du fichier avec ses quatre valeurs effectives, soit `ABSENTES — lance /vault-brain setup…` ;
- **`lint.sh --conf`**, qui restitue la configuration entière : les cinq clés avec leur provenance (`(coffre)` ou `(defaut)`) et une ligne `arbre=<chemin>|<critère>|<drapeaux>` par dossier déclaré, **triées de la plus spécifique à la moins spécifique** (`Projets/Entretiens/` avant `Projets/`) — la première qui correspond est donc la bonne. Une clé marquée `(defaut)` alors que le fichier existe signale une ligne non lue : tabulation manquante, faute de frappe, ou bloc mal fermé.

## Deux régimes : le contrôle à l'écriture, l'audit à la demande

Le lint existe désormais à deux échelles, avec le même code et le même partage des rôles :

- **À chaque écriture** — le hook `PostToolUse` lance `lint.sh --file <note>` sur la note qui vient d'être écrite : frontmatter, `statut/` unique, `type/` présent, tags vs taxonomie, **nommage** (voir juste après), liens sortants, secrets, rattachement au graphe. Il **avertit sans interdire** : en `PostToolUse` l'écriture a déjà eu lieu, le code de sortie 2 est seulement le canal qui fait remonter le constat. Un hook qui bloquerait imposerait ses conventions au coffre — l'échec exact du système précédent.
- **À la demande** — `/vault-brain lint` lance le rapport complet ci-dessous. Il seul voit ce qu'une note isolée ne peut pas montrer : orphelines, doublons de sujet, budgets `_meta`, purge d'inbox, statuts périmés à l'échelle du coffre.

**Le contrôle du nommage n'existe que là, et seulement si le coffre le demande.** Il est piloté par la clé `nommage-controle` : à `on`, un slug kebab-case est signalé, dans le style que déclare `nommage` (`title-case-fr` / `title-case-en`) ; à `off` — le défaut d'un coffre sans fichier de conventions — la règle est éteinte et un nom en kebab-case est parfaitement légitime. Ne dis jamais à l'utilisateur qu'un nom « ne va pas » sans avoir lu la ligne `Conventions du coffre :`. Et **le rapport complet ne contrôle pas le nommage du tout** : n'y cherche pas de section, il n'y en a pas — c'est un contrôle à l'écriture, pas un audit.

Deux écarts délibérés du mode `--file` : il construit les cibles de liens en **un seul passage awk** (le rapport complet en fait un par note — sous MSYS, la différence se compte en secondes, et ce mode tourne à chaque écriture), et il **exempte les MOC** de `date`, de `statut/` et du callout d'ouverture. Cette exemption est le faux positif connu n°1 du rapport complet : le répéter à chaque édition de carte aurait rendu le hook inaudible en une journée.

## Le périmètre : ce qui est une note, ce qui est un artefact

Tout ce qui porte l'extension `.md` dans le coffre n'est pas une note de savoir. Le script tranche en **un seul endroit** (bloc « Perimetre » de `lint.sh`), et la distinction vaut aussi pour ta lecture du rapport :

| Famille | Dénombrée ? | Lintée ? | Cible de lien ? |
|---|---|---|---|
| Notes de savoir | oui | tout | oui |
| Livrables `Output-<skill>/` | **à part** | tout **sauf** nommage et péremption | oui |
| Brouillons `_Inbox/` (racine et `Traité/`) | non | non | oui |

Le raisonnement, dans les deux cas où le périmètre a menti :

- **Un brouillon archivé n'est plus une note.** Le compter faisait qu'un traitement d'inbox réussi **dégradait** le rapport : l'archive tamponnée remontait en orpheline, sans `type/` et sans frontmatter — trois constats sur un fichier qui n'existe que pour garder une trace. La purge à 30 j, elle, continue de les voir : sortir du périmètre d'hygiène n'est pas sortir du coffre.
- **Un livrable est un artefact daté.** Il ne se met jamais à jour, il se re-produit en `v{N+1}` — donc « actif périmé à 30 jours » ne veut rien dire pour lui, et son nom en kebab-case porte le `-v{N}` qui interdit l'écrasement (voir `conventions.md`). Tout le reste lui est appliqué : **un livrable qu'aucune carte n'atteint reste une note perdue**, et le rapport doit le dire.

⚠️ Un chiffre de dénombrement qui n'est pas calculé sur ce périmètre ment. La répartition par dossier se déduit du périmètre lui-même, jamais d'un `find` indépendant : deux mesures parallèles finissent toujours par diverger, et c'est le total qui part en premier.

## Quelle version parle ?

La première ligne de `--status` — et l'en-tête de chaque avertissement du hook — porte **la version du script et son chemin**. Ce n'est pas de la décoration : le hook exécute la **copie installée**, pas le repo de dev. Deux fichiers, même nom, versions différentes. Un correctif écrit et commité n'existe pas en session tant que cette copie n'a pas changé — **push + `/plugin marketplace update <marketplace>`** en marketplace (et pas un `/reload-plugins`, qui recharge ce qui est déjà installé sans aller chercher les nouveaux commits), **remplacement du dossier** en installation manuelle (détail et motif : `SKILL.md`, § « Scripts fournis »). D'ici là, le contrôle continue de signaler ce qu'on croit avoir corrigé. Au moindre doute (« ce faux positif est censé être réparé »), lire cette ligne avant de re-diagnostiquer.

Corollaire : **un mode inconnu sort en erreur** (`exit 2`), il ne retombe pas sur le rapport complet. `lint.sh --file` lancé contre une version trop ancienne rendait trois rapports complets et deux minutes de calcul, sans un message.

## Le partage des rôles : le script mesure, tu interprètes

Lance d'abord **`bash <chemin du lint>`** (il lit `VAULT_BRAIN_PATH`). ⚠️ **`scripts/lint.sh` en relatif ne marche pas** : le dossier courant d'une session n'est jamais celui de la skill installée, et `$CLAUDE_PLUGIN_ROOT` est vide hors hook. Localise le script d'abord — la commande est au § 1 de `setup.md`, elle est aussi rappelée au § « Scripts fournis » de `SKILL.md`. Il sort toutes les mesures brutes en quelques secondes, là où un lint manuel coûtait des dizaines de commandes exploratoires — et il porte les leçons apprises sur ce coffre, codées en dur. Ne réécris jamais ces vérifications à la main : si le script rate quelque chose, corrige **le script** et consigne la leçon dans `learning.md`.

Ce que le script couvre :

1. **Mesures `_meta`** — notes de savoir / livrables / périmètre linté, répartition par dossier, mots de `hot.md` vs budget (2000), taille de `log.md` vs seuil de rotation (200 Ko), `_Inbox` en attente, archivés purgeables.
2. **Liens cassés** — résolus contre fichiers + **aliases du frontmatter** + pièces jointes `_Attachments/`, spans de code inline exclus. (Sans les aliases : faux positifs garantis — ils font plus de la moitié des cibles valides du coffre.)
3. **Frontmatter** — `title`/`tags` obligatoires, `date` recommandée.
4. **Tags vs taxonomie** — valeurs inconnues, plusieurs `statut/`, sans `type/`, sans `statut/`.
5. **Statuts actifs périmés** — `en-cours`/`a-faire`/`bloque`/`cadrage` avec `date` > 30 j (ou sans date).
6. **Orphelines** — jamais citées par une autre note, ni par nom ni par alias.
7. **Coquilles** — < 900 octets.
8. **Secrets en clair** — motifs de clés/mots de passe/chaînes de connexion.

Ton travail commence après :

- **Écarter les faux positifs connus** : les MOC et les notes-hub sans `statut/` sont légitimes ; des notes voisines assumées (une trilogie concept → SDK → natif) ne sont pas des doublons ; une note de doc utilisateur peut légitimement manquer de `date`.
- **Chercher ce qu'un script ne voit pas** : doublons de *sujet* sous des titres différents, note mal placée, section hygiène du hot qui reconduit des chiffres au lieu de les re-mesurer.
- **Classer et proposer** (format ci-dessous), corrections sûres et réversibles d'abord.

## Format du rapport

```
# Lint du coffre — AAAA-MM-JJ

Notes scannées : N (mesure lint.sh)

## 🔴 À corriger
- Liens cassés (X) : [[…]] dans « Note » → cible inexistante
- Secret en clair (X) : « Note » ligne L
## 🟡 À revoir
- Statuts périmés datés (X) : « Note » (date …)
- Coquilles (X) · Doublons possibles (X)
- Budgets : hot.md X/2000 mots · log.md X/200 Ko
## 🟢 Santé
- Orphelines : 0 · Tags conformes · Purge inbox : X déplacés vers .trash/
```

## Corrections

Après le rapport, propose un lot de corrections **sûres et réversibles** d'abord (rattacher un lien, corriger une faute de tag, passer un statut, tamponner/purger l'inbox). Pour tout ce qui supprime ou fusionne des notes du coffre, demande explicitement. Applique par petits lots, journalise dans `_meta/log.md`.

### Rotation du log (seuil 200 Ko)

Quand le script signale `[ROTATION A PROPOSER]` : proposer, puis sur accord —

1. `mkdir -p _meta/log-archive` (si absent) ;
2. déplacer `_meta/log.md` → `_meta/log-archive/log-jusqu-au-AAAA-MM-JJ.md` ;
3. recréer `_meta/log.md` avec l'en-tête du journal et une première ligne : `> Archives : _meta/log-archive/ (dernière rotation : AAAA-MM-JJ)` ;
4. consigner la rotation… dans le nouveau log.

C'est un déplacement, pas une suppression — `grep -r _meta/` continue de tout voir. Ne jamais réécrire ni résumer une archive : le log est append-only jusque dans sa retraite.

### Purge d'inbox (pré-autorisée)

Le script liste les purgeables (`Traité/`, tampon `traite:` > 30 j, mtime en repli). Les déplacer vers `.trash/` du coffre et journaliser — sans redemander : l'autorisation est permanente (2026-07-27) et le geste réversible. Protocole : `inbox.md`.

## Leçons apprises (ne pas régresser)

- **2026-07-27** — un lint manuel sans résolution d'aliases a produit un faux lien cassé ; la section hygiène du hot avait dérivé (drift résorbé toujours signalé, 3 stubs listés sur 6 réels) ; le hot pesait 9× son budget sans alerte. Les trois sont couverts par `lint.sh` + les hooks : **tout chiffre d'hygiène se re-mesure, jamais reconduit**.
- **`grep -i` + `-F` interdit** dans tout script du coffre : SIGABRT sous Git Bash/MSYS. Matching insensible à la casse = `awk index(tolower(...))` (voir `find.sh`).
- **2026-08-03** — le périmètre du lint ne distinguait pas les notes des artefacts : un brouillon archivé remontait en orpheline, un livrable se faisait refuser son nom versionné, et « 82 notes » en comptait 77 plus 5 artefacts. Un périmètre décidé **section par section** dérive section par section — d'où le bloc unique. Même mesure, même famille : un `grep -rh` filtré sur le chemin ne filtre rien (avec `-h`, le chemin n'est plus imprimé) — la répartition des `statut/` comptait ceux cités dans le hot et le log.
