# vault-brain — installation manuelle (sans marketplace)

Cette page installe vault-brain sans passer par `claude plugin marketplace add`. Elle est autonome : vous n'avez besoin d'aucune autre page de ce dépôt pour la suivre jusqu'au bout, ni de l'auteur à côté de vous.

## ⚠️ Avant de commencer : sauvegardez votre coffre

**Ce plugin écrit dans vos notes.** Il crée des fichiers, en modifie, en déplace — et une opération s'exécute **sans vous redemander votre avis** : les brouillons archivés dans `_Inbox/Traité/` depuis plus de 30 jours partent vers la corbeille `.trash/` du coffre, à chaque traitement d'inbox et à chaque lint. C'est une autorisation permanente, assumée et tracée au journal, mais vous devez la connaître avant d'installer quoi que ce soit.

Faites-en donc une copie, ou mettez-le sous git, avant d'aller plus loin. Le logiciel est fourni sans aucune garantie (voir le fichier `LICENSE` § 4, voisin immédiat de cette page dans l'archive) : si quelque chose se passe mal dans vos notes, votre sauvegarde est le seul recours.

## Ce que cette voie suppose

Cette page s'adresse à qui ne peut pas lancer `claude plugin marketplace add` — le plus souvent une restriction posée par un administrateur Claude Enterprise. Elle pose le contenu d'une archive à la main, dossier par dossier, là où l'installation par marketplace l'aurait fait pour vous.

Elle suppose que les **hooks au niveau utilisateur** et les **skills personnelles** restent, eux, autorisés — seule la commande `marketplace add` est bloquée. Si le § 5 ne montre aucun des trois contrôles attendus, le § 7 dit précisément quoi en conclure : ce n'est pas forcément une erreur de votre part.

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

⚠️ Sur macOS, `~/.claude` est un dossier masqué : le Finder ne l'affiche pas. Passez par **Aller ▸ Aller au dossier…** (⇧⌘G), puis tapez `~/.claude/skills`. Si `skills` n'existe pas encore, créez-le.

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

`plutil` est livré avec macOS, rien à installer. La première commande doit répondre `~/.claude/settings.json: OK` — toute autre sortie signifie que le fichier n'est pas du JSON valide : corrigez avant d'aller plus loin, sinon **aucun** hook ne se chargera, en silence. La seconde doit rendre `4` : un nombre plus petit signifie qu'une des quatre entrées a disparu pendant la fusion — relisez le bloc ci-dessus et comparez-le à ce qui est réellement écrit dans votre fichier. Ce décompte porte sur des **lignes**, pas sur la structure JSON : il attrape l'entrée perdue tant que votre fichier garde la mise en forme du bloc ci-dessus, mais un `settings.json` réécrit sur une seule ligne lui fera répondre `1` sans que rien ne manque.

## 3. Redémarrer Claude Code — une fois

Les quatre hooks du § 2 et la clé `env` qu'il contient se lisent tous deux au démarrage d'une session. Fermez et rouvrez Claude Code.

Si `~/.claude/skills/` vient d'être créé à l'étape 1, ce redémarrage est **obligatoire** : Claude Code ne surveille pas un dossier de skills qui était absent à son lancement. Le poser après coup dans une session déjà ouverte ne suffit pas — il faut repartir d'une session neuve.

## 4. Premier geste

Dans cette nouvelle session, demandez à Claude, en toutes lettres :

> lance le setup de vault-brain

`setup` inspecte le coffre, vous pose le minimum de questions, et écrit `Conventions/Conventions du coffre.md` — le fichier dont tout le reste dépend.

Le raccourci `/vault-brain setup` fait la même chose, mais **n'est pas une entrée de la palette `/`** : c'est la skill qui le reconnaît en langage naturel, pas une commande enregistrée. Si la palette vous propose autre chose quand vous tapez `/vault-brain`, ignorez-la — la phrase en français fonctionne toujours.

## 5. Vérifier — trois contrôles qui peuvent échouer

Trois des quatre hooks sont muets par conception : ils n'affichent rien quand tout va bien, pour ne pas parler à chaque message. « Rien ne s'affiche » ne prouve donc rien — voici trois contrôles qui, eux, peuvent réellement échouer.

1. **Au redémarrage, le bloc `=== VAULT BRAIN — Contexte de session ===` apparaît.** Il prouve d'un coup : JSON valide, hooks enregistrés, variable posée, coffre trouvé, mesures calculées.

   ⚠️ **S'il manque, regardez d'abord ce qui s'affiche à la place.** Une ligne qui commence par `[vault-brain] VAULT_BRAIN_PATH pointe vers un dossier introuvable` (ou `n'est pas definie`) ne veut **pas** dire que les hooks ne se chargent pas — au contraire, elle prouve qu'ils tournent. Elle veut dire que la valeur écrite au § 2 est fausse : relisez-la — barres obliques, chemin complet, sans `~` — corrigez-la, puis redémarrez à nouveau. Ce n'est que si **rien du tout** n'apparaît — ni bannière, ni ligne `[vault-brain]` — qu'il faut vous arrêter et lire le § 7.

2. **Les quatre fichiers existent aux chemins exacts du bloc du § 2** :

```bash
for h in session-start recall note-check session-stop; do
  p="$HOME/.claude/skills/vault-brain/hooks/brain-$h.sh"
  if [ -f "$p" ]; then echo "OK      $p"; else echo "MANQUE  $p"; fi
done
```

   Quatre `OK` attendus. Ce contrôle porte sur les **fichiers sur le disque**, pas sur ce qui est réellement enregistré dans `settings.json` : il ne peut pas voir une entrée de hook perdue pendant la fusion du § 2. C'est le `grep -c` posé là-bas, sur `settings.json`, qui compte les quatre entrées — sur le texte du fichier, pas sur sa structure, avec la limite dite au § 2 ; celui-ci vérifie seulement que les scripts qu'elles visent existent bien sur le disque.

3. **Provoquez le contrôle d'écriture.** Demandez à Claude d'écrire, **dans un dossier de notes existant — pas dans `_Inbox/`**, qui échappe délibérément à ce contrôle, une note d'essai contenant un lien vers une note qui n'existe pas, par exemple `[[Carte qui n existe pas]]`. Un avertissement `LIEN CASSE` doit remonter dans la réponse. C'est Claude, pas vous, qui choisit l'emplacement exact : demandez-le-lui, puis supprimez la note d'essai à cet endroit.

## 6. Mettre à jour, désinstaller

**Mise à jour :** remplacez le dossier `~/.claude/skills/vault-brain/` par celui de la nouvelle archive — rien ne va chercher de version tout seul, la mise à jour est toujours manuelle.

**Désinstallation**, trois lignes :

1. supprimez le dossier `~/.claude/skills/vault-brain/` ;
2. retirez les quatre entrées de `hooks` et la clé `VAULT_BRAIN_PATH` de `~/.claude/settings.json` ;
3. redémarrez Claude Code.

## 7. Si ça ne marche pas

Deux cas distincts.

- **Rien du tout n'apparaît au démarrage — ni bannière, ni ligne `[vault-brain]` — et les quatre `OK` du contrôle 2 sont là.** (Si une ligne `[vault-brain] VAULT_BRAIN_PATH ...` s'affiche à la place de la bannière, ce n'est pas ce cas : relisez le § 5, contrôle 1 — c'est le chemin du coffre qui est faux, pas les hooks.) Les hooks ne se chargent pas, mais **la skill continue de fonctionner** : les gestes en langage naturel, `setup`, `status`, `lint` restent disponibles. Vous êtes en mode dégradé — pas de mémoire chargée au démarrage, pas de rappel en session, pas de contrôle à l'écriture. C'est le cas d'un administrateur qui interdirait aussi les hooks au niveau utilisateur, pas seulement le marketplace.

- **Autre chose.** Une seule sortie suffit à diagnostiquer : `bash <chemin du lint> --status`, qui nomme le script ayant répondu, sa version, le coffre trouvé et ses mesures. Localisez ce chemin par :

```bash
find "${CLAUDE_CONFIG_DIR:-$HOME/.claude}" -name lint.sh -path '*vault-brain*' -type f 2>/dev/null
```

  Transmettez cette sortie telle quelle, en disant ce que vous attendiez. Si la commande n'affiche rien du tout, dites-le aussi : c'est déjà une information.
