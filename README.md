# vault-brain

vault-brain fait d'un coffre Obsidian la mémoire permanente de Claude Code : ce que vous lui dites une fois part dans une note rangée, et vous revient tout seul aux sessions suivantes, sans que vous ayez à le recoller dans le chat. Il écrit selon les conventions de *votre* coffre — où va une note, comment elle se nomme, à quel grain elle se découpe : ce sont des propriétés du coffre, déclarées dans un fichier que le coffre porte lui-même, pas des opinions du plugin. Tout reste en Markdown sur votre disque : aucun service, aucune base de données, rien à synchroniser.

## Prérequis : un coffre Obsidian

[Obsidian](https://obsidian.md) est gratuit (Windows, macOS, Linux). Un « coffre » (*vault*) n'est rien d'autre qu'un dossier de fichiers `.md` : installez Obsidian, créez un coffre, et retenez son chemin sur le disque — c'est la seule chose que vault-brain vous demandera.

Un coffre **vide fait l'affaire**. À la première utilisation, `setup` compte les notes et choisit son régime tout seul : sous cinq notes de savoir, il pose trois questions et ne crée aucun dossier métier ; au-delà, il lit le coffre existant et vous propose ses conventions à valider. Obsidian n'a pas besoin d'être ouvert pour que le plugin travaille — il lit et écrit les fichiers directement.

## ⚠️ Avant de commencer : sauvegardez votre coffre

**Ce plugin écrit dans vos notes.** Il crée des fichiers, en modifie, en déplace — et une opération s'exécute **sans vous redemander votre avis** : les brouillons archivés dans `_Inbox/Traité/` depuis plus de 30 jours partent vers la corbeille `.trash/` du coffre à chaque traitement d'inbox et à chaque lint. C'est une autorisation permanente, assumée et tracée au journal, mais vous devez la connaître avant d'installer.

Faites-en donc une copie, ou mettez-le sous git, **avant** de lancer `setup`. Le logiciel est fourni sans aucune garantie (voir [`LICENSE`](LICENSE) § 4) : si quelque chose se passe mal dans vos notes, votre sauvegarde est le seul recours.

## 1. Installation

**Dans un terminal** — pas dans la conversation Claude Code :

```
claude plugin marketplace add AlteredMachines/stellr-plugins
claude plugin install vault-brain@stellr
```

La première commande déclare ce dépôt comme source de plugins ; la seconde installe celui qu'il contient.

⚠️ **Le suffixe est le nom du *marketplace*, pas celui du dépôt.** Le dépôt s'appelle `stellr-plugins`, le marketplace `stellr` — c'est le champ `name` du manifeste qui fait foi, et c'est lui qu'attend `install`.

⚠️ **Le dépôt doit vous être accessible.** `marketplace add` fait un clone git. S'il est privé et que votre compte GitHub n'y a pas été invité, la commande échoue sur une erreur git brute — du genre `repository not found` — qui ne vous dira pas que le problème est un droit d'accès.

**Vérifiez que ça a pris**, dans le même terminal :

```
claude plugin list
```

La liste doit contenir une entrée `vault-brain@stellr` avec `Status: ✔ enabled`. Si elle n'y est pas, inutile d'aller plus loin : c'est l'une des deux commandes ci-dessus qui a échoué, et c'est son message d'erreur qu'il faut lire.

**Ne redémarrez pas encore Claude Code.** L'étape suivante se lit elle aussi au démarrage d'une session : en la faisant maintenant, un seul redémarrage suffit pour les deux.

### Si votre organisation bloque les marketplaces

Certains comptes gérés interdisent `claude plugin marketplace add`. Dans ce cas
vault-brain s'installe en posant le dossier à la main : la procédure complète est dans
[`vault-brain/INSTALLATION.md`](vault-brain/INSTALLATION.md), et l'auteur vous fournit
l'archive correspondante. Le reste de cette page suppose l'installation par marketplace.

## 2. Configuration : `VAULT_BRAIN_PATH`

Le plugin ne devine pas où se trouve votre coffre et **n'a aucun chemin de repli** : tant que la variable n'est pas posée, il se tait. C'est délibéré — un plugin qui irait écrire dans un dossier deviné serait pire qu'un plugin muet.

### Où est le fichier

Le fichier à éditer est `~/.claude/settings.json`, où `~` désigne votre dossier personnel :

| Système | Dossier |
|---|---|
| Windows | `C:\Users\<vous>\.claude\` |
| macOS | `/Users/<vous>/.claude/` |
| Linux | `/home/<vous>/.claude/` |

Le dossier `.claude` **existe déjà** si vous avez lancé Claude Code au moins une fois — vous n'avez pas à le créer. Il commence par un point, donc c'est un **dossier masqué** : l'Explorateur Windows ne l'affiche pas par défaut, et il refuse même d'en créer un par « Nouveau dossier ». Pour y entrer, collez son chemin directement dans la **barre d'adresse** de l'Explorateur et validez. Le fichier `settings.json`, lui, peut manquer : dans ce cas, créez-le.

### Quoi écrire dedans

Ajoutez-y la clé `env` :

```json
{
  "env": {
    "VAULT_BRAIN_PATH": "C:/Users/<vous>/Documents/Obsidian/<MonCoffre>"
  }
}
```

Sur macOS ou Linux, même forme : `"/Users/<vous>/Documents/Obsidian/<MonCoffre>"`.

⚠️ **Ne confondez pas les deux chemins de cette page.** Celui du tableau ci-dessus dit *où se trouve le fichier*, et s'écrit comme le système l'écrit — avec des antislashes sous Windows. Celui du bloc JSON est *une valeur à l'intérieur du fichier*, et obéit aux règles de JSON, qui ne sont pas celles de l'Explorateur. Trois règles s'appliquent à cette valeur, chacune source d'une panne silencieuse :

- **des barres obliques `/`**, y compris sous Windows. Jamais d'antislash `\` : en JSON, c'est un caractère d'échappement, et le chemin arrive déformé sans qu'aucune erreur ne s'affiche.
- **pas de barre finale, pas de `~`** — dans la valeur, le chemin s'écrit en entier depuis la racine ; le raccourci `~` n'y est pas interprété.
- si `settings.json` contient déjà quelque chose, ajoutez `env` **à côté** des clés présentes au lieu de remplacer le fichier ; l'ensemble doit rester un JSON valide.

## 3. Redémarrez Claude Code — une fois

Fermez et rouvrez Claude Code. Les quatre hooks du plugin et la clé `env` se lisent tous les deux **au démarrage d'une session** : ce redémarrage-là active l'installation et la configuration d'un coup.

## 4. Premier geste

Dans cette nouvelle session, demandez à Claude, en toutes lettres :

> lance le setup de vault-brain

Le raccourci `/vault-brain setup` fait la même chose. Mais ce n'est **pas** une commande de la palette `/` : c'est la skill qui le reconnaît. Si la palette vous propose autre chose quand vous tapez `/vault-brain`, ignorez-la — la phrase en français marche toujours.

`setup` inspecte le coffre, vous pose le minimum de questions, et écrit `Conventions/Conventions du coffre.md` — le fichier dont tout le reste dépend. Ensuite, parlez normalement : « note ça », « qu'est-ce qu'on sait sur X », « ingère ce fichier », « traite ma boîte ».

Deux autres gestes utiles, à demander de la même façon :

- **« fais le point sur le coffre »** (`/vault-brain status`) — le tableau de bord. Il vous dit, entre autres, si le coffre a bien été trouvé : c'est ce qu'il faut lancer si vous avez l'impression que rien ne se passe, car trois des quatre hooks se désactivent **en silence** quand la variable manque.
- **« vérifie la santé du coffre »** (`/vault-brain lint`) — l'audit. Il mesure et propose des corrections, sans jamais en appliquer d'office.

## Si ça ne marche pas

Ne cherchez pas la panne vous-même : **une seule sortie suffit à la diagnostiquer**. Dans une session Claude Code, demandez « fais le point sur le coffre ». Le même tableau de bord se lance depuis un terminal — mais **avec la variable reposée devant** : la clé `env` de `settings.json` n'est lue que par Claude Code et ne suit pas jusqu'à votre terminal. L'oublier fait répondre `VAULT_BRAIN_PATH n'est pas definie` à une installation parfaitement saine.

```
VAULT_BRAIN_PATH="C:/Users/<vous>/Documents/Obsidian/<MonCoffre>" bash <chemin du lint> --status
```

Le chemin du lint dépend de l'installation ; si vous ne le connaissez pas, demandez-le à Claude, la skill sait le retrouver. **Envoyez cette sortie telle quelle** (elle nomme le script qui a répondu, sa version, le coffre trouvé et ses mesures) en disant ce que vous attendiez et ce qui s'est passé à la place. Si la commande n'affiche rien du tout, dites-le : c'est déjà une information.

## Pour aller plus loin

[`vault-brain/README.md`](vault-brain/README.md) détaille ce que font les quatre hooks, les principes de conception, les budgets mesurés et le contenu du fichier de conventions.

## Licence

Logiciel propriétaire. L'auteur conserve tous ses droits ; un droit d'usage **personnel, non exclusif et non transférable** est accordé aux personnes à qui il a communiqué ce dépôt — cloner, installer, exécuter, modifier pour ses propres besoins. Redistribution, republication et exploitation commerciale par un tiers restent soumises à son accord écrit. Aucune garantie — d'où l'avertissement de sauvegarde en tête de page.

Texte complet : [`LICENSE`](LICENSE).
