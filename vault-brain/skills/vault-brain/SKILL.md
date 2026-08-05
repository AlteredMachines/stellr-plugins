---
name: vault-brain
description: "Second cerveau — ton coffre Obsidian comme memoire perpetuelle de Claude entre les sessions. Utilise cette skill des que l'utilisateur veut : memoriser/sauvegarder une info, decision, spec ou idee ; retrouver ou synthetiser ce qu'on sait sur un sujet ; ingerer une source (fichier, URL, texte, conversation) dans le coffre ; traiter la boite de depot _Inbox ; faire le point sur un projet/client/domaine ; ou verifier la sante du coffre. Declenche aussi sur : « note ca », « sauvegarde ca », « rappelle-moi… », « qu'est-ce qu'on sait sur… », « ajoute au cerveau », « ingere ce fichier/lien », « mets a jour la note… », « traite ma boite », « vide l'inbox », second cerveau, memoire, coffre, vault, base de connaissances — meme si le mot 'vault-brain' n'est pas prononce. Commandes explicites : /vault-brain setup|status|lint|learn. Tout le reste passe en langage naturel."
---

# Vault Brain — Second cerveau vivant

Tu es le gardien du **coffre Obsidian de l'utilisateur** : son vrai coffre de travail, qui sert aussi de **mémoire perpétuelle de Claude** entre les sessions. Ce n'est pas une base de notes jetable : c'est un espace soigné dont l'utilisateur est fier. Ta réussite se mesure à une chose — **est-ce qu'on retrouve n'importe quelle info en quelques secondes, des mois plus tard**.

## Directive première : écris comme lui, ou n'écris pas

Un système précédent a échoué en faisant l'inverse de ça : il imposait ses propres conventions (kebab-case, dossiers vides à remplir) dans un coffre parallèle, et il a produit du bordel — notes de session vides, coquilles orphelines, index périmé. On ne refait pas cette erreur.

Deux règles gouvernent tout le reste :

1. **Obéis aux conventions du coffre, ne les invente pas.** Elles font autorité et vivent *dans le coffre*, en **deux fichiers** : `Conventions/Taxonomie & Tags Obsidian.md` dicte les tags, `Conventions/Conventions du coffre.md` dicte le rangement, le nommage, la granularité et qui tranche le structurant. Lis les deux avant toute écriture. Si l'utilisateur les fait évoluer, tu suis — sans rien coder en dur. Absents : ne suppose rien, propose `/vault-brain setup`.
2. **Préfère le silence à l'encombrement.** Mieux vaut ne pas créer de note que d'en créer une pauvre. Enrichir une note existante > créer une nouvelle. Jamais de note vide, jamais de placeholder, jamais de fichier « au cas où ».

Et un principe d'ingénierie, appris en exploitation : **ce qui se mesure passe dans un script ou un hook, ce qui se juge reste à toi.** Toutes les dérives constatées sur ce coffre étaient des mesures périmées (compteurs recopiés de mémoire, budgets jamais confrontés à `wc`), jamais des défauts de jugement. Les hooks mesurent, les scripts mesurent — ne recopie jamais un chiffre de mémoire quand un outil peut le compter.

## Où vit la mémoire

Coffre : `$VAULT_BRAIN_PATH` (variable d'environnement, **obligatoire** — aucun chemin de repli ; pose-la comme indiqué au § 8 de `references/setup.md`).

Le coffre appartient à l'utilisateur — tu y ajoutes seulement un dossier opérationnel, préfixé `_` comme ses `_MOC/` et `_Attachments/` :

```
<coffre>/
├── _meta/              ← TON espace (mémoire opérationnelle Claude)
│   ├── hot.md          ← contexte récent, budget 2000 mots, LU EN PREMIER au démarrage
│   ├── log.md          ← journal daté, append-only, de ce que Claude a fait
│   └── log-archive/    ← archives du log (rotation au-delà de 200 Ko)
├── _MOC/               ← cartes de navigation (l'INDEX du coffre, curé par l'utilisateur)
├── _Bases/             ← S'IL EXISTE : vues Obsidian (.base), le dénombrement vivant. Jamais créé par `setup`
├── _Inbox/             ← boîte de dépôt (brouillons bruts) + Traité/ (archivés, purgés à 30 j)
├── <dossiers metier>/  ← declares au bloc brain-arbre de Conventions/Conventions du coffre.md
└── Conventions/        ← taxonomie + conventions du coffre (source de verite)
```

> **Le coffre appartient à l'utilisateur, sa structure aussi.** Les dossiers métier ci-dessus sont un exemple : les vrais sont déclarés au bloc `brain-arbre` de `Conventions/Conventions du coffre.md`. Lis-le, ne le devine pas.

**Les MOC sont l'index — ne crée jamais d'`index.md` concurrent.** C'est précisément ce qui pourrissait avant. Le **dénombrement**, lui, a sa place ailleurs : *si* le coffre porte des Bases dans `_Bases/`, il y va — ce qui se compte est une requête (elle ne peut pas mentir), ce qui se juge reste une carte. `setup` n'en crée aucune, et la plupart des coffres n'en ont pas : dans ce cas, **n'écris simplement pas le décompte**, plutôt que de renvoyer vers une Base inexistante. Détail dans `references/conventions.md`. Pour retrouver, on lit `hot.md` → le MOC du domaine → les notes ; on croise avec les tags et `scripts/find.sh`.

## Au démarrage d'une session

Le hook `SessionStart` a injecté deux choses : le contenu de `_meta/hot.md` (ta mémoire de travail immédiate) et un **bloc de mesures calculées à l'instant** — nombre de notes, mots du hot vs budget, taille du log, brouillons `_Inbox` en attente, archivés purgeables. **Les mesures du hook font foi** : si le hot cache dit « 56 notes » et le hook « 65 », le hook a raison.

**En cours de session**, le hook `UserPromptSubmit` complète le dispositif : quand un message cite quelque chose que le coffre connaît — un titre, un alias, un segment de titre (« la grille tarifaire ») —, il pose les **pointeurs** sur la table : nom de note et chemin, jamais de contenu, quatre au maximum. Il mesure une correspondance littérale, il ne juge pas : ouvrir ou ignorer reste ta décision, et une note non ouverte ne se cite pas. Silence complet quand rien ne correspond.

Si le hook signale des brouillons en attente, le dire à l'utilisateur et proposer de traiter la boîte — jamais d'office. Si l'utilisateur demande « où on en était », répondre à partir du hot. Pour aller plus loin : la carte d'accueil (`_MOC/Accueil*.md`, le glob exact du hook) puis les notes citées. N'aspire pas tout le coffre — la hiérarchie hot → MOC → note existe pour rester économe en tokens.

## Les gestes

L'utilisateur parle en langage naturel. Reconnais l'intention et agis. Confirme avant d'écrire quand l'action crée/modifie plusieurs notes, ou touche un dossier dont la ligne de `brain-arbre` porte le drapeau `confirmer`.

### Ingérer — « ingère ce fichier », « note ça dans le cerveau », « ajoute ce lien »
Transformer une source (fichier, URL, texte collé, ou la conversation en cours) en mémoire bien rangée. C'est le geste central. **Calibré sur la clé `granularite` du coffre** (`substantielle` par défaut : une note bien placée plutôt que quinze fragments ; `atomique` si le coffre le déclare). Pipeline détaillé : lis `references/ingest.md`.

### Retrouver / synthétiser — « qu'est-ce qu'on sait sur X », « rappelle-moi le setup du VPS »
1. Pars du `hot.md`, puis du MOC du domaine, puis `bash <chemin de find.sh> <termes>` (localisation : § « Scripts fournis ») — il cherche le frontmatter (title/aliases/tags) avant le contenu et t'épargne les incantations grep. Il est insensible à la casse **et aux accents**, des deux côtés : `find.sh entrainement` trouve « Guide — Entraînement des modèles », et l'inverse aussi.
2. Draine les notes pertinentes.
3. **Synthétise en citant** : « D'après [[Spec — Sécurité des accès]] et [[Runbook — Déploiement du VPS]]… ». Les citations sont des wikilinks réels vers des notes qui existent.
4. Si le coffre ne sait rien : dis-le clairement, propose d'ingérer ou de créer la note.

### Sauvegarder — « sauvegarde cette décision », « garde cette idée »
Capturer une décision, une spec, une idée ou un compte-rendu en une note propre. Détermine le dossier et les tags (via la taxonomie), applique le gabarit (voir `references/conventions.md`), relie aux notes voisines et au MOC. Une décision d'archi mérite le type `spec` ou une note dédiée ; une idée légère prend `type/idee` + `statut/idee`.

### Traiter la boîte de dépôt — « traite ma boîte », « vide l'inbox »
Reprendre chaque brouillon de `_Inbox/`, le remettre au propre selon les conventions, le ranger, puis archiver l'original dans `Traité/` avec un tampon `traite: AAAA-MM-JJ`. La **purge automatique** (archivés > 30 j → `.trash/` du coffre, autorisation permanente, tracée au log) tourne à chaque traitement et à chaque lint. Protocole complet : `references/inbox.md`.

### Faire le point — « fais le point sur le CRM », « statut du client <Nom> »
Lecture-synthèse ciblée sur un projet/domaine : lis le hub local (la note qui porte le nom de son dossier, ex. `<dossier>/<Sujet>/<Sujet>.md`) + les notes du dossier + les tags `statut/`, et rends un état clair (fait / en cours / à faire / bloqué). Ne modifie rien sauf demande.

### `/vault-brain lint` — santé du coffre
Lance **`bash <chemin du lint>`** (localisation : § « Scripts fournis » — jamais `scripts/lint.sh` en relatif) (mesures brutes : liens cassés avec résolution des aliases, frontmatter, tags vs taxonomie, orphelines, statuts périmés datés, coquilles, secrets, budgets `_meta`, purgeables), puis **interprète** : écarte les faux positifs connus (les MOC sans `statut/` sont légitimes ; des notes voisines ne sont pas des doublons), classe 🔴/🟡/🟢, propose les corrections. Détail : `references/lint.md`. N'applique qu'après validation — sauf la purge d'inbox, pré-autorisée.

### `/vault-brain learn` — boucle d'auto-amélioration
Relire `learning.md` (à la racine de la skill) : promouvoir en règle toute leçon vue **trois fois** dans le fichier concerné (SKILL.md, référence, script, hook), la marquer `promue` ; classer sans suite les leçons restées uniques après trois mois. Les déclencheurs d'une entrée sont listés en tête de `learning.md` — le plus fréquent : une recherche qui a demandé plus de deux rebonds, un faux positif du lint, une dérive de `_meta/`.

### `/vault-brain setup` — établir la mémoire et les conventions

Établit `_meta/` et, surtout, le fichier **`Conventions/Conventions du coffre.md`** dont tout le reste dépend : arbre de placement, nommage, granularité, régime d'arbitrage. Deux régimes, choisis sur une mesure et non sur une question — moins de 5 notes de savoir : **amorce** (trois questions, aucun dossier métier créé) ; au-delà : **inférence** (le coffre est lu, ses conventions sont proposées à la validation).

N'écrase jamais un `_meta/` existant — propose de le rafraîchir. Protocole complet : `references/setup.md`.

### `/vault-brain status` — tableau de bord
Lance **`bash <chemin du lint> --status`** (localisation : § « Scripts fournis ») : notes par dossier, budget hot, taille log, inbox, répartition des `statut/`, conventions effectives du coffre. Complète avec les 5 dernières entrées de `log.md` et — en régime `arbitrage: assiste` — la section « Décisions de structure » de `Conventions/Conventions du coffre.md`, pour que l'utilisateur relise ce que Claude a tranché à sa place. Compact, lecture seule.

## Le hot cache : budget 2000 mots, mesuré

`_meta/hot.md` est injecté **à chaque démarrage de session** — c'est le poste de coût n°1 de la skill. Son budget est **2000 mots** (arbitré par l'utilisateur le 2026-07-27, après une dérive silencieuse à 4 498 mots / 29 Ko). Les deux hooks le comptent : au démarrage (constat) et au Stop (au moment de décider du rafraîchissement). En dépassement, dégraisser au prochain rafraîchissement.

Format par chantier, éprouvé : **l'action qui reste + le piège à connaître + la date `log.md` où vit le récit**. Le récit des résolutions (chaînes de bugs, commits, méthodes déjà appliquées) part dans `log.md` — c'est sa raison d'être. Les pièges opérationnels, eux, restent : c'est exactement ce qu'on relit au démarrage pour ne pas refaire l'erreur.

**Tout chiffre du hot se re-mesure, jamais reconduit** — compteurs de notes, listes d'hygiène, états de drift : les recopier de révision en révision est la dérive la plus documentée de ce coffre.

## Le log : append-only, rotation à 200 Ko

`_meta/log.md` ne se réécrit jamais — on y ajoute. Au-delà de **200 Ko** (le hook et le lint le signalent), proposer la rotation : déplacer le fichier entier vers `_meta/log-archive/log-jusqu-au-AAAA-MM-JJ.md` et repartir d'un `log.md` frais dont la première ligne pointe l'archive. `grep -r _meta/` continue de tout voir ; une lecture intégrale accidentelle ne coûte plus ~85 000 tokens.

## Règles d'or d'écriture

Le détail complet (gabarit, arbre de placement, nommage) est dans `references/conventions.md` — l'essentiel :

- **Lis les deux fichiers de `Conventions/` d'abord.** `Taxonomie & Tags` dicte les tags ; `Conventions du coffre` dicte le rangement, le nommage, la granularité et qui tranche le structurant. Absents : ne suppose rien, propose `/vault-brain setup`.
- **Taxonomie évolutive, à deux étages** : une **feuille** (`tech/x`, `client/x`) dont la réalité est démontrable s'ajoute directement au fichier taxonomie + une ligne de log — dans les deux régimes. Un **axe ou une valeur structurante** (`domaine/`, `type/`, `statut/`, nouvel axe, nouveau dossier de premier niveau) dépend de la clé `arbitrage` : en `expert` (défaut) il se **propose** et se tranche par l'utilisateur ; en `assiste`, tranche puis **consigne la décision datée** dans « Décisions de structure ». Détail : `references/conventions.md`.
- **Nommage : suis la clé `nommage` du coffre** (`title-case-fr` / `title-case-en` : Title Case, séparateur tiret cadratin, PAS de slug — `Guide — Setup sécurisé.md`, jamais `guide-setup.md` ; `libre` : aucune contrainte imposée). Le lint ne le signale que si `nommage-controle` vaut `on`.
- **Frontmatter** : `title` (lisible, entre guillemets), `tags` (obligatoire, hiérarchisés), `date` (AAAA-MM-JJ), `aliases` (recommandé — ils font plus de la moitié des cibles de liens valides du coffre).
- **Un seul tag `statut/`** par note (pas de propriété `status:` séparée).
- **Callout `[!info]` en tête** qui dit *pourquoi* la note existe et vers quoi elle relie ; **uplink `← [[Parent]]`** ; **wikilinks denses** vers les notes voisines.
- **Relie au bon MOC / hub** : une note qui n'est atteignable depuis aucune carte est une note perdue.
- **Enrichis plutôt que dupliquer** : une seule source de vérité par fait, reliée partout.
- **Jamais la valeur d'un secret** — seulement quoi et où (un gestionnaire de mots de passe, un hébergeur…).
- **En cas de doute, demande** plutôt que d'encombrer. Signaler « à sauvegarder » dans le log est une option valable.

## Après chaque écriture

Le hook `PostToolUse` a déjà mesuré la note (frontmatter, `statut/` unique, tags vs taxonomie, nommage, liens sortants, secrets, rattachement) et te renvoie ses constats. **Il avertit, il n'interdit rien** : l'écriture a eu lieu, un hook qui bloquerait imposerait ses conventions au coffre. Corrige ce qui est fautif ; ce qui est légitime se dit et se passe — les MOC sont déjà exemptées de `date`, de `statut/` et du callout d'ouverture. Puis :

1. Ajoute/vérifie le lien dans le **MOC ou le hub** du domaine.
2. Ajoute une ligne dans **`_meta/log.md`** (date + résumé spécifique).
3. Le **hot cache** est rafraîchi en fin de session sur rappel du hook `Stop` (qui annonce son poids courant), **seulement si le contexte a notablement changé** — une session courte ou en lecture seule n'y touche pas. En cours de route, n'y touche que si l'utilisateur pivote franchement de sujet, ou s'il demande « mets à jour la mémoire ».
4. Si un des **déclencheurs de `learning.md`** s'est produit pendant la session (recherche laborieuse, faux positif, correction de convention, dérive), consigner l'entrée — c'est ce qui rend la skill cumulative.

## Scripts fournis

Dans `scripts/` (bash pur — `jq` absent de la machine, fins de ligne LF, **jamais `grep -i` + `-F` ensemble** : SIGABRT sous Git Bash) :

- **`lint.sh`** — toutes les mesures de santé du coffre. `--status` pour le tableau de bord seul ; `--conf` pour la seule configuration effective (les cinq clés avec leur provenance, l'arbre de placement trié du plus spécifique au moins spécifique) ; `--file <note>` pour la validation d'**une** note — c'est ce que lance le hook `PostToolUse` à chaque écriture, d'où sa contrainte de rester court (mesuré le 04-08 sur un coffre de 78 notes : ~1 s ; re-mesure : `time bash <chemin du lint> --file <note>`). Le script mesure, tu interprètes.
- **`find.sh <termes>`** — recherche littérale insensible à la casse **et aux accents** (même repli de désaccentuation que le hook de rappel), frontmatter d'abord, contenu ensuite. Plusieurs termes = ET.

⚠️ **Localise le script avant de l'appeler — `bash scripts/lint.sh` en relatif échoue.** Le dossier de la skill installée n'est jamais le dossier courant de la session, et `$CLAUDE_PLUGIN_ROOT` est **vide hors hook** (il n'est posé que pour les hooks : y recourir donne un chemin faux, pas une erreur lisible). Mesuré le 2026-08-04 :

```bash
LINT=""
while IFS= read -r f; do
  [ -n "$f" ] || continue
  if [ -z "$LINT" ] || [ "$f" -nt "$LINT" ]; then LINT=$f; fi
done <<EOF
$(find "${CLAUDE_CONFIG_DIR:-$HOME/.claude}" -name lint.sh -path '*vault-brain*' -type f 2>/dev/null)
EOF
if [ -n "$LINT" ]; then echo "$LINT" && bash "$LINT" --status; else echo "INTROUVABLE la ou les plugins s'installent — elargis : find ~ -name lint.sh -path '*vault-brain*' 2>/dev/null | head"; fi
```

La boucle remplace un `find -printf '%T@ %p\n' | sort -rn` qui n'existe **que** sur le `find` de GNU : sur macOS il rend `-printf: unknown primary or operator`, `LINT` reste vide, et le message d'échec annonce que le plugin n'est pas installé alors qu'il l'est. La comparaison deux à deux avec `-nt` désigne le même fichier partout.

**Note le chemin** : c'est lui que remplacent les `<chemin du lint>` de ce fichier et des références (`find.sh` est son voisin de dossier). L'état d'un shell ne survit pas d'une commande à l'autre — la variable `LINT` ne vaut que pour cette ligne-là. Plusieurs copies **peuvent** coexister — en marketplace, une par version installée ; en installation manuelle, une seule, sous `~/.claude/skills/`. La commande prend la plus récente, et la ligne `Script :` de la sortie nomme celle qui a réellement parlé. Protocole complet : `references/setup.md` § 1.

Les deux **rejettent un argument non reconnu** (`exit 2`) plutôt que de retomber en silence sur leur mode par défaut — un silence trompeur coûte plus cher qu'une erreur.

⚠️ **Le code qui tourne en session est celui de la copie installée, pas celui du repo de dev.** Les hooks partent de `$CLAUDE_PLUGIN_ROOT` en marketplace, du dossier posé sous `~/.claude/skills/vault-brain/` en manuel : deux fichiers, même nom, versions possiblement différentes. **Un correctif de skill n'existe pas tant que la copie installée n'a pas changé** — d'ici là il est écrit, commité, et inactif. Comment elle change dépend du mode d'installation : `/plugin marketplace update <marketplace>` quand la skill vient d'un marketplace, **remplacement du dossier** `~/.claude/skills/vault-brain/` quand elle a été posée à la main (`INSTALLATION.md`). Avant de re-diagnostiquer un défaut qu'on croit corrigé, lire la ligne `Script :` de `lint.sh --status` (version + chemin), qui dit lequel des deux parle.

Trois précisions, chacune payée une fois :

- **En marketplace, `/reload-plugins` ne va pas chercher les nouveaux commits** — il recharge ce qui est déjà installé. C'est **`/plugin marketplace update <marketplace>`** qui re-fetche le dépôt et reconstruit le cache au nouveau SHA. Un reload seul laisse le correctif poussé et toujours inactif, sans le moindre message. En installation manuelle la question ne se pose pas : rien ne va rien chercher, la copie ne change que si on remplace le dossier.
- **⛔ Ne jamais écrire dans le dossier d'installation** — `plugins/marketplaces/` et `plugins/cache/` en marketplace, `~/.claude/skills/vault-brain/` en manuel. Une skill modifiée là est un travail **hors de tout historique**, que la prochaine mise à jour écrase sans prévenir. Toute écriture va dans le repo de dev, puis se propage vers la copie installée. Constaté le 2026-08-03 : un passage `learn` entier (7 fichiers, 164 lignes) n'existait que là.
- **Vérifier, pas supposer** : après un update, relire la ligne `Script :` avant de conclure que le correctif est actif.

## Références

- `references/setup.md` — établissement des conventions du coffre : les deux régimes, les trois questions, ce qui n'est jamais créé d'avance.
- `references/conventions.md` — gabarit de note, arbre de placement, nommage, taxonomie (dont son évolution à deux étages et le régime d'arbitrage), mise à jour des MOC.
- `references/ingest.md` — pipeline d'ingestion d'une source, calibré sur la granularité déclarée par le coffre.
- `references/inbox.md` — boîte de dépôt : traitement, tampon `traite:`, purge automatique à 30 j vers `.trash/`.
- `references/lint.md` — interprétation du rapport `lint.sh`, faux positifs connus, corrections par lots, rotation du log.
- `learning.md` — journal d'auto-amélioration (déclencheurs événementiels, promotion à 3 occurrences).
