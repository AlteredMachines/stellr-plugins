# vault-brain

Mémoire perpétuelle pour Claude Code, adossée à un coffre Obsidian. Le coffre
*est* le second cerveau — vault-brain le lit et l'écrit directement, selon les
conventions du coffre lui-même, et préfère ne rien écrire plutôt qu'encombrer.

Installation : `claude plugin marketplace add AlteredMachines/stellr-plugins`, puis
`claude plugin install vault-brain@stellr`. Le [README racine](../README.md)
déroule toute la mise en route — prérequis Obsidian, `VAULT_BRAIN_PATH`, premier
geste.

## Ce qu'il fait

- **Démarrage de session** — un hook `SessionStart` injecte `_meta/hot.md` (cache
  de contexte récent, budget de 2000 mots) **plus un bloc de mesures live** :
  nombre de notes, taille du hot cache face à son budget, taille du log face au
  seuil de rotation, brouillons d'inbox en attente, archives purgeables. Les
  nombres mesurés valent mieux que les nombres mémorisés — toute dérive observée
  sur le coffre était un chiffre recopié à la main et devenu faux.
- **Setup** — `/vault-brain setup` écrit `Conventions/Conventions du coffre.md`, le
  fichier dont tout le reste dépend : où vont les notes, comment elles sont
  nommées, à quel grain elles sont découpées, et qui arbitre les choix
  structurants. Voir *Configuration* plus bas.
- **Ingestion** — transformer un fichier / une URL / un texte collé / la
  conversation en une note bien rangée et bien taguée, découpée à la granularité
  que déclare le coffre.
- **Rappel** — `hot.md` → la MOC du domaine → `scripts/find.sh` (recherche
  littérale, frontmatter d'abord), puis synthèse avec des citations `[[wikilink]]`.
- **Sauvegarde** — capturer une décision / une spec / une idée en une note propre
  et reliée.
- **Boîte de dépôt** — traiter les brouillons de `_Inbox/` en vraies notes ; les
  originaux sont archivés dans `Traité/` avec un tampon de date `traite:`, puis
  **purgés automatiquement vers le `.trash/` du coffre au bout de 30 jours**
  (réversible, journalisé, autorisation permanente).
- **Lint** — `/vault-brain lint` lance le `scripts/lint.sh` fourni (liens cassés
  résolus contre les noms de fichiers + les **aliases** du frontmatter + les
  pièces jointes, tags face à la taxonomie, statuts périmés, orphelines,
  ébauches, secrets, budgets `_meta`), puis Claude interprète : les faux positifs
  connus sont filtrés, des correctifs sont proposés, rien de destructif sans
  confirmation.
- **Apprentissage** — `/vault-brain learn` : journal d'auto-amélioration déclenché
  par événement (`learning.md`). Une leçon vue trois fois est promue dans la
  skill, dans ses références ou dans ses scripts.
- **En cours de session** — deux autres hooks travaillent pendant que vous parlez.
  `UserPromptSubmit` teste votre message contre les vraies cibles de liens du
  coffre (noms de fichiers + aliases + segments de titre) et pose **au plus quatre
  pointeurs** — nom de note et chemin, jamais de contenu, silence quand rien ne
  correspond. `PostToolUse` lance `lint.sh --file` sur chaque note qui vient
  d'être écrite et rend compte de ce qu'il a mesuré. Tous deux **avertissent, ne
  bloquent jamais** : l'écriture a déjà eu lieu, et un hook qui mettrait son veto
  imposerait ses conventions au coffre.
- **Fin de session** — un hook `Stop` se déclenche **au plus une fois par session**
  (garde anti-boucle déterministe) et injecte un rappel qui contient le **nombre
  de mots mesuré du hot cache**, pour que la dérive de budget soit visible au
  moment exact où Claude décide s'il rafraîchit. Le hook n'écrit jamais dans le
  coffre lui-même.

## Principes de conception

1. **Obéir aux conventions du coffre, ne pas en imposer de nouvelles.** Les deux
   fichiers de conventions vivent dans le coffre et sont lus au moment d'écrire :
   `Conventions/Taxonomie & Tags Obsidian.md` (les tags) et `Conventions/Conventions
   du coffre.md` (arbre de placement, nommage, granularité, régime d'arbitrage).
   La taxonomie évolue sur deux étages : les valeurs feuilles démontrables
   (`tech/x`, `client/x`) sont ajoutées en autonomie et journalisées ; les
   changements structurants (`domaine/`, `type/`, nouveaux axes) suivent la clé
   `arbitrage` du coffre — `expert` propose et ne décide jamais, `assiste` décide
   et réécrit la décision datée dans le fichier de conventions.
2. **Préférer le silence à l'encombrement.** Pas de notes vides, pas de fichiers
   placeholder, pas de dossiers créés « pour plus tard ». Enrichir une note
   existante avant d'en créer une nouvelle.
3. **Les MOC sont l'index.** Pas d'`index.md` auto-généré qui leur ferait
   concurrence.
4. **Les scripts mesurent, Claude juge.** Les comptages, les budgets et la
   résolution des liens vivent dans du bash déterministe ; l'interprétation et le
   goût restent au modèle.

## Arborescence

```
vault-brain/
├── .claude-plugin/plugin.json
├── skills/vault-brain/
│   ├── SKILL.md
│   ├── learning.md                # journal d'auto-amélioration (par événement)
│   ├── references/{setup,conventions,ingest,inbox,lint}.md
│   └── scripts/
│       ├── lint.sh                # toutes les mesures de santé du coffre (mode --status)
│       └── find.sh                # recherche littérale, frontmatter d'abord
└── hooks/
    ├── hooks.json                 # 4 hooks « command » : SessionStart, UserPromptSubmit,
    │                              #   PostToolUse (Write|Edit), Stop
    └── scripts/
        ├── brain-session-start.sh # injecte hot.md + les mesures live du coffre
        ├── brain-recall.sh        # UserPromptSubmit : ≤4 pointeurs vers les notes citées
        ├── brain-note-check.sh    # PostToolUse : lint.sh --file sur la note qui vient d'être écrite
        └── brain-session-stop.sh  # rappel one-shot avec la taille mesurée du hot, anti-boucle
```

## Configuration

*Résumé pour l'installation. Le protocole qui fait foi — les deux régimes, les
gabarits, les commandes de vérification — vit dans
`skills/vault-brain/references/setup.md`.*

### `VAULT_BRAIN_PATH` — obligatoire, sans repli

Il n'existe **aucun chemin de coffre par défaut**. Sur une machine qui n'est pas
celle de l'auteur, une variable manquante doit échouer bruyamment plutôt que
d'aller parcourir en silence le disque de quelqu'un d'autre. Posez-la dans la
clé `env` de `~/.claude/settings.json`, **en barres obliques**, sans barre
finale, sans `~` :

```json
{
  "env": {
    "VAULT_BRAIN_PATH": "C:/Users/<vous>/Documents/Obsidian/<MonCoffre>"
  }
}
```

La clé est lue **au démarrage de la session** — ouvrez une nouvelle session après
l'avoir modifiée. Les six fichiers qui utilisent la variable ne réagissent pas
tous pareil : `lint.sh` et `find.sh` sortent en 1 en nommant la variable, le hook
`SessionStart` imprime la ligne de settings à recopier, et les trois autres hooks
**se désactivent en silence** (un hook qui crierait à chaque message serait pire
que le problème). Un silence n'est donc pas un feu vert — vérifiez, un bloc
`=== MESURES ===` signifiant que le coffre a bien été trouvé :

```bash
VAULT_BRAIN_PATH="C:/Users/<vous>/Documents/Obsidian/<MonCoffre>" \
  bash <chemin>/lint.sh --status
```

**La variable se repose devant**, au terminal : la clé `env` ci-dessus n'est lue
que par Claude Code et ne suit pas jusqu'à votre terminal. L'oublier fait
répondre `VAULT_BRAIN_PATH n'est pas definie` à une installation parfaitement
saine.

### `Conventions/Conventions du coffre.md` — le coffre parle pour lui-même

L'arbre de placement, le style de nommage des fichiers, la granularité des notes
et **qui arbitre les choix structurants** sont des propriétés de *votre* coffre,
pas de cette skill. Ils vivent dans `Conventions/Conventions du coffre.md`, écrit
par **`/vault-brain setup`** — qui choisit son régime sur une mesure et non sur
une question : sous 5 notes de savoir, *amorce* (trois questions, aucun dossier
métier créé) ; à partir de 5, *inférence* (le coffre est lu, ses conventions sont
proposées à la validation).

Deux blocs délimités de ce fichier sont parsés par `lint.sh` (**de vraies
tabulations**, pas des espaces) :

| Bloc | Lignes | Clés / champs |
|---|---|---|
| `brain-conf` | `clé<TAB>valeur` | `nommage` (`title-case-fr` · `title-case-en` · `libre`) · `nommage-controle` (`on` · `off`) · `granularite` (`substantielle` · `atomique`) · `arbitrage` (`expert` · `assiste`) · `langue` (`fr` · `en`) |
| `brain-arbre` | `chemin<TAB>critère<TAB>drapeaux` | en général une ligne par dossier de premier niveau, mais **un sous-dossier obtient sa propre ligne quand il mérite un drapeau que son parent n'a pas** (`Projets/` sans drapeau, `Projets/Entretiens/` avec `confirmer`). Quand deux lignes couvrent le même chemin, **la plus spécifique — la plus longue — gagne** ; `--conf` les imprime de la plus longue à la plus courte, si bien que la première correspondance est la bonne. Le seul drapeau est `confirmer` (demander avant d'écrire là) |

Sans ce fichier, la skill dégrade en **neutre** — aucun arbre de placement,
contrôle du nommage éteint, `granularite=substantielle`, `arbitrage=expert`,
`langue=fr`. C'est un silence, pas une panne : c'est `/vault-brain status` qui le
signale. Contrôlez la configuration effective avec `bash <chemin>/lint.sh --conf` ;
une clé marquée `(defaut)` signifie que sa ligne n'a jamais été lue (tabulation
manquante, faute de frappe, ou bloc non refermé).

Budgets (contrôlés en dur par les hooks et le lint) : `hot.md` ≤ 2000 mots ·
`log.md` bascule vers `_meta/log-archive/` au-delà de 200 Ko · les archives
d'inbox se purgent à 30 jours.

## Usage

Surtout du langage naturel — *« ingère ce fichier »*, *« qu'est-ce qu'on sait sur
X »*, *« sauvegarde cette décision »*, *« traite ma boîte »*. Gestes explicites :
`/vault-brain status`, `/vault-brain lint`, `/vault-brain learn`,
`/vault-brain setup`.

Après une installation ou une mise à jour, **redémarrez Claude Code** pour que
les hooks se chargent.

## Notes d'environnement (chèrement acquises)

- Les scripts sont du bash pur : `jq` est absent de la machine cible ; les fins
  de ligne doivent être en LF.
- Ne jamais combiner `grep -i` et `-F` — le grep de Git Bash/MSYS part en SIGABRT
  sur ce couple. La correspondance insensible à la casse passe par
  `awk index(tolower(...))` à la place.
- Les filtres `find -not -path` échouent en silence avec des chemins Windows
  absolus sous MSYS : toujours `cd` dans le coffre et utiliser des chemins
  relatifs.
- **Aucune extension GNU.** Le plugin tourne aussi sur macOS, dont les outils
  sont ceux de BSD et dont `/bin/bash` est encore en 3.2. Sont donc proscrits, y
  compris dans les commandes que la documentation fait taper : `find -printf`,
  `date -d`, `sed -i` sans suffixe, `grep -P`, `readlink -f`, `stat -c`,
  `mktemp -d` sans gabarit, `printf '%b'` sur `\uXXXX`, et toute dépendance à une
  locale nommée (`C.UTF-8` n'existe pas sur macOS). Les mêmes calculs passent par
  de l'arithmétique en `awk` POSIX, qui ne demande rien au système. Ces
  constructions-là échouent **sans bruit** : la mesure disparaît, le rapport
  reste vert, et c'est le mode de défaillance le plus cher de ce dépôt.

## Provenance

Dérivé d'un plugin interne, révision `ee4f12a` (2026-08-04). Les correctifs de
fond se portent des deux côtés — il n'y a pas de synchronisation automatique.

## Fabriquer l'archive d'installation manuelle

La commande suivante se lance **depuis la racine du dépôt** (pas depuis ce
dossier `vault-brain/`) et tourne sur le poste de l'auteur — c'est lui qui
produit l'archive, pas le lecteur qui la reçoit :

```bash
V=1.1.0
set -e
STAGE=$(mktemp -d "${TMPDIR:-/tmp}/vb-pack.XXXXXX")
mkdir -p "$STAGE/vault-brain-$V/vault-brain"
cp vault-brain/INSTALLATION.md LICENSE "$STAGE/vault-brain-$V/"
cp -R vault-brain/skills/vault-brain/. "$STAGE/vault-brain-$V/vault-brain/"
mkdir -p "$STAGE/vault-brain-$V/vault-brain/hooks"
cp vault-brain/hooks/scripts/brain-*.sh "$STAGE/vault-brain-$V/vault-brain/hooks/"
cat > "$STAGE/pack.ps1" <<'PS1'
param([string]$Src, [string]$Base, [string]$Dest)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression
Add-Type -AssemblyName System.IO.Compression.FileSystem
if (Test-Path -LiteralPath $Dest) { Remove-Item -LiteralPath $Dest }
$zip = [System.IO.Compression.ZipFile]::Open($Dest, 'Create')
Get-ChildItem -LiteralPath $Src -Recurse -File | ForEach-Object {
  $rel = $_.FullName.Substring($Base.Length + 1).Replace('\', '/')
  [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $_.FullName, $rel) | Out-Null
}
$zip.Dispose()
PS1
powershell -NoProfile -ExecutionPolicy Bypass -File "$(cygpath -w "$STAGE/pack.ps1")" \
  -Src "$(cygpath -w "$STAGE/vault-brain-$V")" -Base "$(cygpath -w "$STAGE")" \
  -Dest "$(cygpath -w "$STAGE/vault-brain-$V.zip")"
ZIP="$STAGE/vault-brain-$V.zip"
unzip -l "$ZIP"
COUNT=$(unzip -Z1 "$ZIP" | wc -l)
if [ "$COUNT" -ne 15 ]; then
  echo "ARCHIVE INVALIDE : $COUNT entrees, 15 attendues — voir le listing ci-dessus" >&2
  exit 1
fi
echo "$ZIP"
```

Quatre points qui font la différence entre une archive juste et une archive muette :

- **Les hooks sont mis à plat.** Le dépôt les range sous `hooks/scripts/`, l'archive les pose
  dans `hooks/`. La résolution du `lint.sh` couvre les deux, mais `INSTALLATION.md` décrit la
  forme à plat — c'est elle que l'archive doit livrer.
- **Ni `plugin.json` ni `hooks.json` n'entrent dans l'archive.** Hors marketplace ils ne sont
  lus par personne ; `${CLAUDE_PLUGIN_ROOT}` n'y étant jamais posée, un `hooks.json` livré
  donnerait quatre hooks qui échouent en silence.
- **Pourquoi PowerShell plutôt que `zip`.** Le poste de l'auteur n'a ni `zip` ni `7z` sur le
  PATH. `Compress-Archive` existe, mais stocke ses chemins avec des antislashes — hors norme
  ZIP, ça peut abîmer l'ouverture sur macOS ou Linux. La commande construit donc l'archive à la
  main via `System.IO.Compression.ZipArchive`, en forçant des `/` dans chaque entrée. Et parce
  que MSYS ne traduit un chemin façon `/tmp/...` en chemin Windows que lorsqu'il forme un
  argument isolé — jamais lorsqu'il est noyé dans une chaîne, comme dans un `-Command` — chaque
  chemin remis à PowerShell transite d'abord par `cygpath -w`, sans quoi il arrive tel quel et
  se résout à un endroit qui n'existe pas.
- **`set -e`, `-LiteralPath` et le décompte final ne sont pas décoratifs.** Sans `set -e`, un
  `cp` qui échoue (lancer la commande depuis `vault-brain/` au lieu de la racine, par exemple)
  laisse PowerShell zipper ce qu'il trouve — potentiellement rien — et la commande sort en 0
  avec un chemin d'apparence réussie. Sans `-LiteralPath` sur `Test-Path`, `Remove-Item` et
  `Get-ChildItem`, un `$TMPDIR` contenant des crochets (`[`, `]`) se fait réinterpréter comme un
  motif par PowerShell et produit la même archive vide, silencieusement — `set -e` seul ne
  l'attrape pas, puisque la commande PowerShell se termine quand même avec un code 0. Le décompte
  d'entrées est donc le seul filet qui couvre les deux pannes à la fois : c'est lui qui échoue
  bruyamment quand l'archive ne contient pas ce qu'elle devrait.
