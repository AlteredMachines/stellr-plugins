# vault-brain — installation manuelle (sans marketplace)

Cette page installe vault-brain sans passer par `claude plugin marketplace add`. Elle est autonome : vous n'avez besoin d'aucune autre page de ce dépôt pour la suivre jusqu'au bout, ni de l'auteur à côté de vous.

## ⚠️ Avant de commencer : sauvegardez votre coffre

**Ce plugin écrit dans vos notes.** Il crée des fichiers, en modifie, en déplace — et une opération s'exécute **sans vous redemander votre avis** : les brouillons archivés dans `_Inbox/Traité/` depuis plus de 30 jours partent vers la corbeille `.trash/` du coffre, à chaque traitement d'inbox et à chaque lint. C'est une autorisation permanente, assumée et tracée au journal, mais vous devez la connaître avant d'installer quoi que ce soit.

Faites-en donc une copie, ou mettez-le sous git, avant d'aller plus loin. Le logiciel est fourni sans aucune garantie (voir le fichier `LICENSE` § 4, voisin immédiat de cette page dans l'archive) : si quelque chose se passe mal dans vos notes, votre sauvegarde est le seul recours.

## Ce que cette voie suppose

Cette page s'adresse à qui ne peut pas lancer `claude plugin marketplace add` — le plus souvent une restriction posée par un administrateur Claude Enterprise. Elle pose le contenu d'une archive à la main, dossier par dossier, là où l'installation par marketplace l'aurait fait pour vous.

Elle suppose que les **hooks au niveau utilisateur** et les **skills personnelles** restent, eux, autorisés — seule la commande `marketplace add` est bloquée. Si les contrôles du § 5 n'aboutissent pas, le § 7 dit précisément quoi en conclure : ce n'est pas forcément une erreur de votre part.

Deux prérequis, avant de commencer :

- un coffre Obsidian — un dossier de fichiers `.md`, même vide ;
- Claude Code lancé au moins une fois sur cette machine, pour que `~/.claude/` existe déjà.

## 1. Poser le dossier

Décompressez l'archive reçue, puis déplacez le dossier `vault-brain` qu'elle contient dans `~/.claude/skills/`. Le résultat attendu, à l'identique :

```
~/.claude/skills/vault-brain/
├── SKILL.md
├── learning.md
├── references/
├── scripts/
└── hooks/
```

⚠️ Sur macOS, `~/.claude` est un dossier masqué : le Finder ne l'affiche pas. Et **on ne peut pas « aller » à un dossier qui n'existe pas** — `skills` peut très bien manquer, il n'est créé que par une première skill personnelle. Créez-le donc d'abord, dans un terminal ; la commande ne fait rien s'il est déjà là :

```bash
mkdir -p ~/.claude/skills
```

Ensuite seulement, le Finder sait vous y emmener : **Aller ▸ Aller au dossier…** (⇧⌘G), puis tapez `~/.claude/skills`.

Contrôle de l'étape :

```bash
ls ~/.claude/skills/vault-brain/SKILL.md ~/.claude/skills/vault-brain/scripts/lint.sh
```

Les deux chemins doivent s'afficher. Une erreur `No such file` signifie que le dossier déplacé n'était pas le bon niveau — c'est `vault-brain` qui se déplace, pas son contenu, ni son parent.

## 2. Déclarer les quatre hooks

⚠️ **La consigne qui suit vient avant le bloc, lisez-la d'abord.** Le fichier à éditer est `~/.claude/settings.json`. S'il existe déjà et contient une clé `env` ou une clé `hooks`, coller le bloc ci-dessous tel quel **écrase la configuration existante en silence**. Il faut au contraire ajouter les clés qui manquent et fusionner celles qui existent déjà, en gardant à l'arrivée un JSON valide.

Le bloc, à coller intégralement si `settings.json` est vide ou n'existe pas encore :

```json
{
  "env": {
    "VAULT_BRAIN_PATH": "/Users/<vous>/Documents/Obsidian/<MonCoffre>"
  },
  "hooks": {
    "SessionStart": [
      { "matcher": "", "hooks": [ { "type": "command",
        "command": "bash \"$HOME/.claude/skills/vault-brain/hooks/brain-session-start.sh\"",
        "timeout": 10, "statusMessage": "Lecture du hot cache..." } ] }
    ],
    "UserPromptSubmit": [
      { "matcher": "", "hooks": [ { "type": "command",
        "command": "bash \"$HOME/.claude/skills/vault-brain/hooks/brain-recall.sh\"",
        "timeout": 10, "statusMessage": "Rappel du coffre..." } ] }
    ],
    "PostToolUse": [
      { "matcher": "Write|Edit|MultiEdit|NotebookEdit", "hooks": [ { "type": "command",
        "command": "bash \"$HOME/.claude/skills/vault-brain/hooks/brain-note-check.sh\"",
        "timeout": 15, "statusMessage": "Controle de la note..." } ] }
    ],
    "Stop": [
      { "matcher": "", "hooks": [ { "type": "command",
        "command": "bash \"$HOME/.claude/skills/vault-brain/hooks/brain-session-stop.sh\"",
        "timeout": 10, "statusMessage": "Memoire du coffre..." } ] }
    ]
  }
}
```

Trois précisions, à lire avant de personnaliser quoi que ce soit :

- **Une seule valeur à changer : `VAULT_BRAIN_PATH`.** Les quatre commandes se collent telles quelles — `$HOME` est développé par le shell qui exécute le hook, sur toute machine, sans rien à adapter.
- **Le chemin du coffre s'écrit en barres obliques, en entier, sans `~` et sans barre finale.** Le raccourci `~` n'est pas interprété dans cette valeur : posé tel quel, il fait partie du nom de dossier cherché, qui n'existe pas.
- **Aucun repli.** Tant que `VAULT_BRAIN_PATH` n'est pas posée, la mémoire du coffre reste inactive. C'est délibéré : un outil qui écrirait dans un dossier deviné serait pire que muet.

**Avant de redémarrer, vérifiez le fichier que vous venez d'éditer.** Si `~/.claude/settings.json` existait déjà — le cas le plus probable, vu le prérequis du début de page — la fusion à la main est le chemin attendu, pas l'exception. Deux fautes y sont indiscernables au moment de coller : une virgule en trop invalide tout le fichier, et une des quatre entrées de hooks peut se perdre dans la fusion sans qu'aucun message ne le signale avant le redémarrage.

```bash
plutil -lint ~/.claude/settings.json
grep -c 'brain-.*\.sh' ~/.claude/settings.json
```

`plutil` est livré avec macOS, rien à installer. La première commande doit répondre par une ligne **qui se termine par `: OK`**. Ne comparez pas le début de la ligne à ce que vous avez tapé : le shell remplace `~` par votre dossier personnel avant même que `plutil` ne soit appelé, si bien que la sortie s'écrit `/Users/<vous>/.claude/settings.json: OK`. C'est normal, et c'est le `: OK` final qui fait foi. Une sortie qui ne s'y termine pas signifie que le fichier n'est pas du JSON valide : corrigez avant d'aller plus loin, sinon **aucun** hook ne se chargera, en silence. La seconde doit rendre `4` : un nombre plus petit signifie qu'une des quatre entrées a disparu pendant la fusion — relisez le bloc ci-dessus et comparez-le à ce qui est réellement écrit dans votre fichier. Ce décompte porte sur des **lignes**, pas sur la structure JSON : il attrape l'entrée perdue tant que votre fichier garde la mise en forme du bloc ci-dessus, mais un `settings.json` réécrit sur une seule ligne lui fera répondre `1` sans que rien ne manque.

## 3. Redémarrer Claude Code — une fois

Les quatre hooks du § 2 et la clé `env` qu'il contient se lisent tous deux au démarrage d'une session. Fermez et rouvrez Claude Code.

Si `~/.claude/skills/` vient d'être créé à l'étape 1, ce redémarrage est **obligatoire** : Claude Code ne surveille pas un dossier de skills qui était absent à son lancement. Le poser après coup dans une session déjà ouverte ne suffit pas — il faut repartir d'une session neuve.

## 4. Premier geste

Dans cette nouvelle session, demandez à Claude, en toutes lettres :

> lance le setup de vault-brain

`setup` inspecte le coffre, vous pose le minimum de questions, et écrit `Conventions/Conventions du coffre.md` — le fichier dont tout le reste dépend.

Le raccourci `/vault-brain setup` fait la même chose, mais **n'est pas une entrée de la palette `/`** : c'est la skill qui le reconnaît en langage naturel, pas une commande enregistrée. Si la palette vous propose autre chose quand vous tapez `/vault-brain`, ignorez-la — la phrase en français fonctionne toujours.

⚠️ **Si ce premier geste ne donne rien** — Claude dit ne pas trouver le coffre, ne semble pas connaître vault-brain, ou répond à côté — ne réessayez pas et ne corrigez rien au hasard. Allez au **§ 5, contrôle 1** : une seule sortie y nomme la cause, et il n'y en a que trois.

## 5. Vérifier — trois contrôles qui peuvent échouer

**Aucun des quatre hooks n'écrit à l'écran.** Trois se taisent par conception, pour ne pas parler à chaque message ; et celui du démarrage, qui produit bien un texte, l'envoie dans le contexte de Claude — pas sous vos yeux. Vous ne verrez donc, en temps normal, ni bannière ni message d'aucune sorte. **« Rien ne s'affiche » ne prouve rien, ni dans un sens ni dans l'autre** : ne cherchez pas un signe au démarrage, il n'y en a pas.

Voici trois contrôles qui, eux, produisent une sortie que vous lisez vraiment, et qui peuvent réellement échouer.

1. **Demandez le tableau de bord.** Dans la session ouverte au § 4, demandez à Claude, en toutes lettres :

   > fais le point sur le coffre

   Sa réponse doit contenir un bloc `=== MESURES ===`, et dedans ces deux lignes — les chiffres et la version diffèrent chez vous, la forme non :

   ```
   Script : lint.sh v3.5 (2026-08-04) — /Users/<vous>/.claude/skills/vault-brain/scripts/lint.sh
   Notes de savoir : 3 | livrables Output-*/ : 0 | perimetre linte : 3
   ```

   La ligne `Script :` nomme le fichier qui a réellement répondu, **et d'où** : ce doit être le dossier que vous avez posé au § 1. La ligne `Notes de savoir :` prouve le reste de la chaîne d'un coup — la variable du § 2 a été lue, le coffre a été trouvé à l'endroit qu'elle indique, et les mesures s'y calculent.

   Le même tableau s'obtient depuis un terminal, mais **il faut y reposer la variable à la main** : la clé `env` du § 2 ne vaut que pour les processus lancés par Claude Code, jamais pour votre terminal — l'y oublier produit une erreur qui accuse à tort votre installation.

   ```bash
   VAULT_BRAIN_PATH="/Users/<vous>/Documents/Obsidian/<MonCoffre>" \
     bash ~/.claude/skills/vault-brain/scripts/lint.sh --status
   ```

   **Trois échecs possibles, trois causes distinctes :**

   - **`ERREUR : VAULT_BRAIN_PATH n'est pas definie`**, demandé *en session* — la clé `env` du § 2 n'a pas été lue. Soit `settings.json` n'est pas du JSON valide (refaites le `plutil` du § 2), soit la session n'a pas été rouverte depuis que vous l'avez éditée (§ 3).
   - **`ERREUR : coffre introuvable a …`** — la variable est bien lue, c'est sa **valeur** qui est fausse. Relisez les trois règles du § 2 : barres obliques, chemin complet depuis la racine, sans `~`, sans barre finale.
   - **Aucun bloc de mesures, et Claude ne semble pas connaître de coffre** — la skill n'a pas été trouvée. Refaites le contrôle du § 1 : c'est le dossier `vault-brain` qui se déplace, pas son contenu ni son parent ; puis rouvrez une session.

   ⚠️ **Ce contrôle ne dit rien des hooks.** Il prouve la skill, la variable et le coffre — c'est-à-dire tout ce dont dépendent les gestes que vous taperez. Les hooks, eux, ne s'observent pas directement : ce sont le `grep -c` du § 2, sur ce qui est écrit dans `settings.json`, et le contrôle 2 ci-dessous, sur les fichiers du disque, qui en répondent.

2. **Les quatre fichiers existent aux chemins exacts du bloc du § 2** :

```bash
for h in session-start recall note-check session-stop; do
  p="$HOME/.claude/skills/vault-brain/hooks/brain-$h.sh"
  if [ -f "$p" ]; then echo "OK      $p"; else echo "MANQUE  $p"; fi
done
```

   Quatre `OK` attendus. Ce contrôle porte sur les **fichiers sur le disque**, pas sur ce qui est réellement enregistré dans `settings.json` : il ne peut pas voir une entrée de hook perdue pendant la fusion du § 2. C'est le `grep -c` posé là-bas, sur `settings.json`, qui compte les quatre entrées — sur le texte du fichier, pas sur sa structure, avec la limite dite au § 2 ; celui-ci vérifie seulement que les scripts qu'elles visent existent bien sur le disque.

3. **Provoquez le contrôle d'écriture.** Demandez à Claude d'écrire, **dans un dossier de notes existant — pas dans `_Inbox/`**, qui échappe délibérément à ce contrôle, une note d'essai contenant un lien vers une note qui n'existe pas, par exemple `[[Carte qui n existe pas]]`. Un avertissement `LIEN CASSE` remonte **normalement** dans la réponse de Claude. C'est Claude, pas vous, qui choisit l'emplacement exact : demandez-le-lui, puis supprimez la note d'essai à cet endroit.

   ⚠️ **Son absence ne prouve pas à elle seule que le hook est mort.** Le hook écrit son constat sur sa sortie d'erreur ; c'est Claude qui le lit et qui décide de vous le rapporter — il le fait presque toujours, jamais par obligation. Un essai muet est un indice, pas un verdict : ce sont le contrôle 2 et la sortie `--status` du contrôle 1 qui tranchent.

## 6. Mettre à jour, désinstaller

**Mise à jour :** remplacez le dossier `~/.claude/skills/vault-brain/` par celui de la nouvelle archive — rien ne va chercher de version tout seul, la mise à jour est toujours manuelle.

**Désinstallation**, trois lignes :

1. supprimez le dossier `~/.claude/skills/vault-brain/` ;
2. retirez les quatre entrées de `hooks` et la clé `VAULT_BRAIN_PATH` de `~/.claude/settings.json` ;
3. redémarrez Claude Code.

## 7. Si ça ne marche pas

⚠️ **Ne partez jamais de « rien ne s'affiche ».** Ce n'est pas un symptôme : c'est l'état normal, hooks chargés comme hooks absents (§ 5). Un diagnostic bâti là-dessus vous ferait réparer une panne qui n'existe pas. Partez de ce qui **produit une sortie** : le contrôle 1, le contrôle 2, et le `grep -c` du § 2.

Trois cas, dans l'ordre où il faut les écarter.

- **Une ligne `[vault-brain] VAULT_BRAIN_PATH …` vous passe sous les yeux.** Vous n'avez pas à la chercher — elle n'apparaît pas toujours, et son absence ne veut rien dire. Mais si vous la voyez, elle dit deux choses d'un coup : les hooks **tournent** (c'est le hook de démarrage qui l'écrit), et la valeur du § 2 est **fausse**. Corrigez-la — barres obliques, chemin complet depuis la racine, sans `~`, sans barre finale — puis redémarrez.

- **Le contrôle 1 échoue.** Ne cherchez pas ailleurs : ses trois sorties d'échec et leurs remèdes sont listés au § 5, sous le contrôle lui-même. Chacune désigne une étape précise de cette page — § 2 pour la clé `env` et sa valeur, § 3 pour le redémarrage, § 1 pour le dossier posé.

- **Le contrôle 1 donne son bloc `=== MESURES ===`, le contrôle 2 rend ses quatre `OK`, le `grep -c` du § 2 rend `4` — et le contrôle 3 reste muet, plusieurs essais de suite.** C'est l'hypothèse qui reste : les hooks ne se chargent pas. Vérifiez-la en demandant à Claude, dans la session, s'il a bien vu un rapport après votre écriture — c'est lui qui reçoit le constat du hook, pas vous. Si non, **la skill continue de fonctionner** : les gestes en langage naturel, `setup`, `status`, `lint` restent disponibles. Vous êtes en mode dégradé — pas de mémoire chargée au démarrage, pas de rappel en session, pas de contrôle à l'écriture. C'est le cas d'un administrateur qui interdirait aussi les hooks au niveau utilisateur, pas seulement le marketplace.

**Dans tous les cas, une seule sortie suffit à trancher** : celle du contrôle 1, qui nomme le script ayant répondu, sa version, le coffre trouvé et ses mesures. Au terminal, elle se relance telle quelle — **la variable reposée devant**, pour la raison déjà dite au § 5 : la clé `env` du § 2 n'est lue que par Claude Code et ne suit pas jusqu'à votre terminal. L'oublier fait répondre `VAULT_BRAIN_PATH n'est pas definie` à une installation parfaitement saine.

```bash
VAULT_BRAIN_PATH="/Users/<vous>/Documents/Obsidian/<MonCoffre>" \
  bash ~/.claude/skills/vault-brain/scripts/lint.sh --status
```

En installation manuelle, le chemin du script est connu d'avance : c'est celui que vous avez posé au § 1. S'il ne l'était pas :

```bash
find "${CLAUDE_CONFIG_DIR:-$HOME/.claude}" -name lint.sh -path '*vault-brain*' -type f 2>/dev/null
```

**Et vous avez un interlocuteur : celui qui est déjà dans la fenêtre.** Collez cette sortie telle quelle dans la session Claude Code et demandez-lui de l'interpréter, en disant ce que vous attendiez — la skill sait lire son propre `--status` et vous dira quelle ligne cloche. Si la commande n'affiche rien du tout, dites-le aussi : c'est déjà une information. Rien de ce que vous collez là ne sort de votre machine autrement que par la conversation que vous avez déjà.
