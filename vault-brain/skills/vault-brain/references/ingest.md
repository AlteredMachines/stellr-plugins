# Pipeline d'ingestion

Transformer une source en memoire bien rangee. C'est le geste central du second cerveau — et le plus facile a rater en produisant du bruit. La règle qui prime : **calibre-toi sur la granularité que le coffre déclare**.

## Granularité : elle vient du coffre

La clé `granularite` de `brain-conf` (`Conventions/Conventions du coffre.md`) dit comment découper. Lis-la avant d'ingérer.

**`substantielle`** (défaut) — le coffre n'est pas un Zettelkasten de micro-notes ; ses notes sont de taille moyenne, organisées par domaine.

- Par défaut, vise **UNE note bien placée** qui capture l'essentiel utile.
- Ne crée une 2e/3e note que si la source couvre des domaines franchement distincts.
- **Enrichir une note existante > en créer une nouvelle.**

**`atomique`** — une idée par note, reliées densément.

- Découpe la source en unités qui portent **chacune une seule idée nommable**.
- Chaque note reste reliée à ses voisines : l'atomicité sans liens produit de la poussière, pas de la mémoire.
- La règle « enrichir plutôt que dupliquer » tient toujours : deux notes ne disent jamais le même fait.

Dans les deux cas et en cas de doute sur le découpage, **propose le plan (quelles notes, où, quels tags) et demande validation** avant d'écrire.

## Types de source

- **Fichier** (chemin local) : lis-le.
- **URL** : recupere le contenu avec WebFetch.
- **Texte colle** : la source est le texte lui-meme.
- **Conversation en cours** (« sauvegarde ce qu'on vient de faire ») : la source est l'echange ; extrais decisions, specs, resultats concrets — pas le bavardage.

## Etapes

1. **Lis la source** en entier. Identifie : de quoi ça parle, à quelle ligne de `brain-arbre` ça se rattache, quel type de note (`spec`, `guide`, `projet`, `idee`, `reference`…).

2. **Lis les deux fichiers de `Conventions/`** — `Taxonomie & Tags Obsidian.md` (les tags) et `Conventions du coffre.md` (rangement, nommage, granularité, arbitrage) — puis **cherche l'existant** : grep sur le sujet, les tags, les titres. Décide **enrichir vs créer**.

3. **Détermine le rangement** d'après le bloc `brain-arbre` (arbre de placement, voir `conventions.md`) et les **tags** (un seul `statut/`).

4. **Ecris la note** avec le gabarit : frontmatter complet, callout `[!info]` qui dit pourquoi elle existe, uplink `← [[Parent]]`, corps dense et structure, **wikilinks vers les notes voisines reelles** du coffre.

5. **Relie** : ajoute la note a la carte `_MOC/` du domaine et/ou a la note-hub du cluster. Ajoute les liens retour pertinents dans les notes voisines.

6. **Journalise** : ajoute une ligne dans `_meta/log.md` (`## AAAA-MM-JJ HH:MM` + resume specifique + `[[note creee]]`).

7. **Rends compte** brievement : « 1 note créée : [[…]] dans `<dossier>/`, taggée `type/spec` · `domaine/<un domaine du coffre>` · `statut/cadrage`. Reliée à [[<hub du domaine>]] et [[<note voisine>]]. » Les valeurs citées ici sont un gabarit : les vraies se lisent dans `Conventions/Taxonomie & Tags Obsidian.md`, jamais dans ce document.

## Confirmations

- **Dossier portant le drapeau `confirmer`** dans `brain-arbre` : confirme toujours avant d'écrire.
- **Ingestion volumineuse** (source longue → plusieurs notes) : montre le plan d'abord.
- **Nouveau vocabulaire** : une feuille `tech/`/`client/` dont la réalité est démontrable s'ajoute directement au fichier taxonomie (+ ligne de log), dans les deux régimes. Un ajout **structurant** (`domaine/`, `type/`, `statut/`, nouvel axe, nouveau dossier de premier niveau) dépend de la clé `arbitrage` de `brain-conf` : en `expert` (défaut) il **se propose et se tranche par l'utilisateur** ; en `assiste`, tranche puis **consigne la décision datée** dans « Décisions de structure » de `Conventions/Conventions du coffre.md`. Detail : `conventions.md` § Le régime d'arbitrage.

## A ne jamais faire

- Creer une note pauvre « pour ne pas perdre » : mieux vaut une ligne `- [!] a sauvegarder : …` dans le log.
- Recopier la valeur d'un secret. Note seulement quoi et ou.
- Ignorer la granularité déclarée par le coffre — c'est elle qui décide du découpage, pas ton goût.
- Ecrire un `index.md` : les MOC sont l'index.
