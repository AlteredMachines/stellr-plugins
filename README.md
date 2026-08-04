# vault-brain

vault-brain fait d'un coffre Obsidian la mémoire permanente de Claude Code : ce que vous lui dites une fois part dans une note rangée, et vous revient tout seul aux sessions suivantes, sans que vous ayez à le recoller dans le chat. Il écrit selon les conventions de *votre* coffre — où va une note, comment elle se nomme, à quel grain elle se découpe : ce sont des propriétés du coffre, déclarées dans un fichier que le coffre porte lui-même, pas des opinions du plugin. Tout reste en Markdown sur votre disque : aucun service, aucune base de données, rien à synchroniser.

## Prérequis : un coffre Obsidian

[Obsidian](https://obsidian.md) est gratuit (Windows, macOS, Linux). Un « coffre » (*vault*) n'est rien d'autre qu'un dossier de fichiers `.md` : installez Obsidian, créez un coffre, et retenez son chemin sur le disque — c'est la seule chose que vault-brain vous demandera.

Un coffre **vide fait l'affaire**. À la première utilisation, `setup` compte les notes et choisit son régime tout seul : sous cinq notes de savoir, il pose trois questions et ne crée aucun dossier métier ; au-delà, il lit le coffre existant et vous propose ses conventions à valider. Obsidian n'a pas besoin d'être ouvert pour que le plugin travaille — il lit et écrit les fichiers directement.

## Installation

```
claude plugin marketplace add AlteredMachines/vault-brain
claude plugin install vault-brain@vault-brain
```

La première commande déclare ce dépôt comme source de plugins ; la seconde installe celui qu'il contient. **Redémarrez Claude Code ensuite** : les quatre hooks du plugin ne se chargent qu'au démarrage d'une session.

## Configuration : `VAULT_BRAIN_PATH`

Le plugin ne devine pas où se trouve votre coffre et **n'a aucun chemin de repli** : tant que la variable n'est pas posée, il se tait. C'est délibéré — un plugin qui irait écrire dans un dossier deviné serait pire qu'un plugin muet.

Ouvrez (ou créez) `~/.claude/settings.json` — sous Windows, `C:\Users\<vous>\.claude\settings.json` — et ajoutez-y la clé `env` :

```json
{
  "env": {
    "VAULT_BRAIN_PATH": "C:/Users/laurent/Documents/Obsidian/MonCoffre"
  }
}
```

Sur macOS ou Linux, même forme : `"/Users/marion/Documents/Obsidian/MonCoffre"`.

Trois règles sur ce chemin, chacune source d'une panne silencieuse :

- **des barres obliques `/`**, y compris sous Windows. Jamais d'antislash `\` : en JSON, c'est un caractère d'échappement, et le chemin arrive déformé.
- **pas de barre finale, pas de `~`** — le chemin s'écrit en entier, depuis la racine.
- si `settings.json` existe déjà, ajoutez `env` **à côté** des clés présentes au lieu de remplacer le fichier ; l'ensemble doit rester un JSON valide.

La clé est lue **au démarrage d'une session** : ouvrez une nouvelle session après l'avoir posée, sinon rien ne change.

## Premier geste

Dans cette nouvelle session :

```
/vault-brain setup
```

`setup` inspecte le coffre, vous pose le minimum de questions, et écrit `Conventions/Conventions du coffre.md` — le fichier dont tout le reste dépend. Ensuite, parlez normalement : « note ça », « qu'est-ce qu'on sait sur X », « ingère ce fichier », « traite ma boîte ».

`/vault-brain status` fait le point et vous dit, entre autres, si le coffre a bien été trouvé — c'est la commande à lancer si vous avez l'impression que rien ne se passe. `/vault-brain lint` mesure la santé du coffre et propose des corrections sans jamais en appliquer d'office.

## Pour aller plus loin

[`vault-brain/README.md`](vault-brain/README.md) détaille ce que font les quatre hooks, les principes de conception, les budgets mesurés et le contenu du fichier de conventions.

## Licence

Proprietary — All rights reserved.
