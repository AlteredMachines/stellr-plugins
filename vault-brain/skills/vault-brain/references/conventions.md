# Conventions d'écriture — se fondre dans le coffre

Comment ecrire une note qui a l'air d'avoir toujours ete la. Le principe : le coffre a deja un style tres coherent — ta tache est de t'y fondre, pas d'imposer le tien.

## Source de vérité : les conventions vivent dans le coffre

Avant d'écrire, lis **les deux fichiers de `Conventions/`** :

- **`Taxonomie & Tags Obsidian.md`** — le référentiel des tags, maintenu par l'utilisateur.
- **`Conventions du coffre.md`** — où ranger (`brain-arbre`), comment nommer, à quelle taille découper, qui tranche le structurant (`brain-conf`). Établi par `/vault-brain setup` ; protocole dans `setup.md`.

Les listes de valeurs et les exemples ci-dessous sont un rappel — en cas de divergence, **le fichier du coffre gagne**. Ne code jamais en dur ici ce que le coffre doit dire ; relis-le, il évolue. Si l'un des deux fichiers manque, ne suppose rien : propose `/vault-brain setup`.

## Gabarit d'une note

```markdown
---
title: "Type — Sujet (Qualificatif optionnel)"
aliases:
  - Alias court
  - Autre formulation
date: AAAA-MM-JJ
tags:
  - type/<nature>
  - domaine/<sujet>
  - tech/<techno>        # autant que pertinent
  - statut/<avancement>  # UN SEUL
  - client/<nom>         # si applicable
---

> [!info] <Une a deux phrases : pourquoi cette note existe et vers quoi elle relie.> Voir aussi [[Note voisine]].

# Type — Sujet

← [[MOC ou hub parent|Parent]]

## <Section>
Contenu dense, listes, tableaux, code si besoin.

## <Section>
…
```

`aliases` et `date` sont optionnels mais recommandes ; `title` et `tags` sont obligatoires.

## Nommage des fichiers

Le style vient du coffre : clé `nommage` de `brain-conf` (`title-case-fr`, `title-case-en`, `libre`). Le lint ne signale un écart que si `nommage-controle` vaut `on`.

- **`title-case-fr` / `title-case-en`** : titre lisible, **séparateur tiret cadratin `—`** entre le type et le sujet — `Spec — Securite des acces.md`. Parenthèses pour le contexte. **Jamais de slug kebab-case** (`guide-setup.md` est interdit) ; le kebab-case reste réservé aux tags.
- **`libre`** : aucune contrainte imposée. Suis ce que font les notes voisines.

Dans tous les cas, respecte les majuscules des noms propres tels que le coffre les écrit déjà.

### L'unique exception : les livrables de skills (`Output-<skill>/`)

Les skills qui produisent un rapport le deposent dans le coffre pour qu'il se lise dans Obsidian, sous `Output-<skill>/`, nommes `<sujet>-<date>-v<N>` — par exemple `Output-<skill>/rapport-mensuel-2026-08-04-v2.md`.

**Leur nom reste en kebab-case, et c'est voulu.** Ce n'est pas un titre, c'est un identifiant machine impose par la skill qui l'ecrit, et le suffixe **`-v{N}` est le mecanisme qui garantit qu'un nouveau run cree une version au lieu d'ecraser la precedente**. Renommer en Title Case casserait cette garantie de non-perte. Entre deux conventions, celle qui protege une donnee l'emporte sur celle qui la range.

Consequences pratiques :

- **Un livrable n'est pas une note de savoir.** Il photographie un etat a une date ; il ne se met pas a jour, il se re-produit en `v2`. Ne jamais le reecrire pour le « corriger » : produire la version suivante.
- **Le lint exempte ces notes de la regle de nommage, et d'elle seule.** Frontmatter (`title`, `tags`, `date`), callout d'ouverture, rattachement par wikilink, liens casses et secrets restent controles — un livrable qu'aucune carte n'atteint reste une note perdue. La detection se fait par le tag `type/livrable` **ou** par le dossier `Output-*/` (meme double mecanisme que les MOC).
- **Tag obligatoire** : `type/livrable` — il fait partie des valeurs universelles que `setup` ecrit, il n'a donc pas a etre ajoute a la main. Plus le `domaine/` concerne, pris dans ceux du coffre, et un `statut/`.
- **Ne pas confondre avec une note de synthese.** Si l'enseignement tire d'un run doit survivre au run, il devient une note normale, en Title Case, rangee selon l'arbre de placement — et le livrable n'en est que la piece jointe datee.

## Où ranger la note (arbre de placement)

**L'arbre de placement vit dans le coffre**, au bloc `brain-arbre` de `Conventions/Conventions du coffre.md` : une ligne par dossier, avec son critère et ses drapeaux. Lis-le avant de ranger — ne le devine pas, et ne le code jamais ici. Les lignes sont en général des dossiers de premier niveau, mais **un sous-dossier a la sienne quand il mérite un drapeau que son parent n'a pas** : `Projets/` sans drapeau, et `Projets/Entretiens/` avec `confirmer` parce que lui seul porte des données nominatives.

Décide dans cet ordre :

1. **Une ligne de `brain-arbre` correspond-elle ?** → ce dossier. Si **plusieurs** lignes couvrent le chemin, **la plus spécifique — la plus longue — gagne** : c'est elle qui donne le critère *et* les drapeaux. Si la ligne retenue porte `confirmer`, **demande avant d'écrire** (données sensibles).
2. **C'est une règle ou une convention durable ?** → `Conventions/`.
3. **C'est une carte de navigation ?** → `_MOC/`.
4. **Rien ne correspond ?** → ne crée pas un dossier pour l'occasion. Propose l'ajout à `brain-arbre` — c'est un choix structurant, il appartient à l'utilisateur (sauf en régime `arbitrage: assiste`, voir plus bas).

Si `brain-arbre` est vide — coffre fraîchement amorcé —, la première note substantielle est l'occasion de créer le premier dossier **et** sa ligne dans `brain-arbre`, dans le même geste. **Qui décide reste la règle du point 4**, car un arbre vide ne rend rien moins structurant — il rend *tout* structurant : en régime `assiste`, crée le dossier, écris sa ligne et consigne la décision datée ; en régime `expert`, propose la ligne (chemin, critère, drapeaux) et attends l'accord avant d'écrire. Un arbre vide n'est pas une autorisation.

Règle anti-perte inchangée : **pas de dossier « divers » ou « misc »**, et jamais de dossier créé « pour plus tard ». Si tu hésites entre deux dossiers déjà déclarés, choisis le plus spécifique et relie l'autre via wikilink.

⚠️ **Tout ce qui précède est pour toi, pas pour le lint.** `lint.sh` ne valide aucun placement : il lit `brain-arbre` et le restitue par `--conf`, rien de plus. Aucun script ne signalera une note rangée au mauvais endroit, ni une écriture faite sans demander dans un dossier `confirmer` — ça se joue à la lecture de ce fichier. Ne cherche pas cette règle dans le script, elle n'y est pas.

### Créer des (sous-)dossiers — au bon moment, jamais d'avance

Range dans la structure existante par défaut. Crée un **nouveau (sous-)dossier uniquement quand il y a déjà de la matière pour le remplir** — jamais « pour plus tard » (l'anti-pattern qui a encombré l'ancien coffre). Déclencheurs légitimes :

- **Une nouvelle entité concrète sous un dossier déjà déclaré** (un client, un système, un produit — selon ce que dit son critère dans `brain-arbre`) → son sous-dossier dès sa première note, avec le tag de feuille correspondant (`client/<nom-kebab>`, `tech/<techno>`) et une entrée dans la carte du domaine.
- **Un nouveau sous-thème** d'un dossier déjà déclaré → un sous-dossier quand un thème distinct émerge **et** a de la matière.
- **Cluster qui grossit** (≥ ~3-4 notes liées sur un même sujet dans un dossier) → promeus le sujet dans son propre sous-dossier + une **note-hub**, et **déplace** les notes concernées en mettant à jour leurs liens.
- **Un dossier de premier niveau absent de `brain-arbre`** n'est pas un déclencheur : c'est un choix structurant (point 4 ci-dessus), donc soumis au régime d'arbitrage — y compris, et surtout, quand l'arbre est encore vide. Le jour où il naît, il gagne sa ligne dans `brain-arbre` — chemin, critère, drapeaux — dans le même geste.

Quand tu crées un (sous-)dossier, crée **dans le même geste** la porte d'entrée qui y mène (lien dans le MOC ou la note-hub) : un dossier sans lien entrant est aussi perdu qu'une note orpheline. Toujours : **pas de dossier vide**, **pas de « divers »/« misc »**.

## Application des tags (5 axes)

Tags **minuscules, sans accent, kebab-case, `/` pour la hiérarchie**. Cinq axes — exactement ceux que `lint.sh` contrôle. **Les valeurs exactes vivent dans `Conventions/Taxonomie & Tags Obsidian.md`** ; ce qui suit dit d'où vient chaque axe et quelle forme prennent ses valeurs, jamais ce qu'il doit contenir.

- **type/** — nature de la note. Valeurs **universelles, fournies par la skill** et écrites par `setup` : `moc` `note` `projet` `spec` `guide` `reference` `idee` `convention` `livrable`. La nature d'une note ne dépend pas du métier de qui l'écrit ; un coffre peut en ajouter, c'est un choix structurant.
- **statut/** — avancement, **un seul par note**. Universelles également : `idee` `cadrage` `en-cours` `a-faire` `fait` `bloque` (une note de référence figée prend `reference`).
- **domaine/** — sujet métier. **Propre au coffre** : ses valeurs décrivent le travail de l'utilisateur, jamais un vocabulaire importé d'ailleurs. Forme : un sujet par valeur, en kebab-case (`comptes-clients`, pas `Comptes Clients`).
- **tech/** — technologie. **Feuille** : une valeur naît de la note qui la démontre — la techno est réellement dans le stack. Forme : le nom de l'outil en kebab-case, un outil par valeur.
- **client/** — **feuille** aussi, même règle (le client existe sur le disque ou en facture). Forme : un client par valeur, son nom en kebab-case (`<prenom-nom>` pour une personne, `<nom-enseigne>` pour une structure).

Les deux étages — feuille autonome contre choix structurant — sont détaillés juste en dessous.

### Évolution de la taxonomie — deux étages

La taxonomie doit pouvoir évoluer au fil de l'usage sans perdre sa maîtrise. La règle ci-dessous est codifiée d'après ce qui a fonctionné en exploitation : deux feuilles ajoutées directement — une valeur `tech/`, parce que la techno était dans le stack ; une valeur `client/`, parce que le client était en facture — et une valeur `domaine/` laissée en attente d'arbitrage. Les trois étaient les bons réflexes.

- **Feuilles autonomes** — une nouvelle valeur de `tech/` ou `client/` dont la réalité est **démontrable** (la techno est dans le stack, le client existe sur le disque ou en facture) : ajoute-la directement au fichier taxonomie, utilise-la, et consigne l'ajout dans `_meta/log.md`. Attendre une validation pour nommer ce qui existe déjà ne protège rien.
- **Structurant proposé** — une nouvelle valeur de `domaine/`, `type/` ou `statut/`, un nouvel axe, un nouveau dossier de premier niveau : **propose, ne tranche pas**. Ces choix engagent la lisibilité du coffre entier ; ils appartiennent à l'utilisateur. En attendant l'arbitrage, replie-toi sur les valeurs existantes les plus proches et note le candidat dans la section hygiène du hot. ⚠️ **C'est le comportement du régime `arbitrage: expert`** — le défaut. Sous `assiste`, il change : voir la sous-section suivante.

Dans les deux cas : jamais de valeur utilisée dans une note sans qu'elle figure au fichier taxonomie — c'est le fichier qui fait foi, pas l'usage.

### Le régime d'arbitrage — qui tranche le structurant

La clé `arbitrage` de `brain-conf` dit qui décide des choix structurants (`domaine/`, `type/`, `statut/`, nouvel axe, nouveau dossier de premier niveau) :

- **`expert`** — comportement décrit ci-dessus : **propose, ne tranche pas**.
- **`assiste`** — **tranche, puis consigne.** Écris la décision dans la section « Décisions de structure » de `Conventions/Conventions du coffre.md` : la date, ce qui a été ajouté, et pourquoi en une ligne. `/vault-brain status` les liste pour révision.

Le régime `assiste` existe parce qu'un utilisateur qui découvre la prise de notes structurée ne peut pas arbitrer une question qu'il n'a pas encore les moyens de comprendre : lui demander produit un « oui vas-y » qui n'arbitre rien, avec une friction en plus et une fausse impression de contrôle. Une trace datée qu'il pourra relire vaut mieux qu'un accord de façade.

L'étage « feuille autonome » (`tech/`, `client/` démontrables, ajoutés directement + ligne de log) est **identique dans les deux régimes**.

## Callouts (hierarchie de lecture)

Reprends le vocabulaire de callouts du coffre : `[!info]` (contexte factuel, en tete), `[!note]` (perspective perso), `[!warning]` (piege connu), `[!missing]` (il manque qqch), `[!success]` (decision prise). Les emojis de statut `🟡 🔴 🟢` servent surtout dans les MOC.

## Le partage MOC / Bases : le recit d'un cote, le denombrement de l'autre

Un coffre **peut** porter des vues **Obsidian Bases** dans `_Bases/`. `setup` n'en cree aucune et la plupart des coffres n'en ont pas : verifie que le dossier existe avant de raisonner dessus. Quand il y en a, ce ne sont pas des index concurrents des MOC — c'est le contraire, et la frontiere est nette :

- **Une Base est une requete.** Elle ne peut pas mentir : ce qui porte `statut/en-cours` y apparait, ce qui ne l'a plus en disparait, sans que personne n'y touche. Elle prend donc tout le **denombrement** : quels chantiers sont ouverts, qu'est-ce qui n'a pas de `statut/`, quelles sont les coquilles.
- **Un MOC est un jugement.** Il dit **pourquoi** une note compte, dans quel ordre lire, ce qui est en jeu. Il garde le recit et la hierarchie — ce qu'aucune requete ne sait produire.

C'est la meme regle que pour les scripts, appliquee au coffre : **ce qui se compte va dans une Base, ce qui se juge reste dans un MOC.** L'anti-pattern `index.md` visait une liste **recopiee a la main** qui devient fausse a la 2e note ; une Base n'a pas ce defaut, et une liste de denombrement laissee dans un MOC l'a toujours.

Deux consequences pratiques :

- **N'ecris jamais dans une note un decompte qu'une requete sait produire.** Si tu t'appretes a lister « les 6 notes en cours » : **si** une Base couvre la question, relie-la a la place ; **sinon, n'ecris pas le decompte du tout** — ne cree pas de Base pour l'occasion, et ne pose surtout pas un `[[lien]]` vers une Base qui n'existe pas, c'est le lien casse de la liste d'anti-patterns.
- **Si le coffre a des Bases : leurs filtres citent les valeurs de `statut/` en toutes lettres**, faute d'un comportement documente sur les tags imbriques. Quand la taxonomie gagne une valeur `statut/` — un changement structurant, donc arbitre par l'utilisateur — ces Bases se mettent a jour dans le meme geste.

## Un état vérifiable s'écrit daté, avec sa méthode de re-mesure

Une note mélange deux natures de phrases, et une seule des deux vieillit :

- **Ce qui est stable** — une décision et son motif, un piège, un ordre d'opérations, un raisonnement. C'est ce que le coffre existe pour garder.
- **Ce qui est un état** — un décompte, une version, « déployé en prod », « les tâches vivent dans tel fichier », une valeur de config. **Ça peut être faux demain sans que la note change d'un octet.**

Règle : un état vérifiable ne s'écrit jamais nu. Il porte **la date de la mesure** et **de quoi la refaire** — la commande, l'endroit, la requête. « 27 routes API (mesuré le 31-07 : `ls app/api/**/route.ts`) » vaut mieux que « 27 routes API », et infiniment mieux que « une vingtaine ».

Et symétriquement, à la lecture : **re-mesurer avant de conclure.** Trois faits faux ont été trouvés dans le coffre le même jour (2026-07-31) — un stockage de tâches localisé dans le mauvais fichier, un projet déclaré « jamais déployé en production » alors qu'il l'était depuis un mois, un décompte de routes faux de trois. Aucun n'était un mensonge à l'écriture : les trois étaient vrais le jour où ils ont été écrits. Ce qui a coûté, c'est d'avoir **bâti un raisonnement dessus sans les revalider**.

C'est la même règle que pour `_meta/` (« tout chiffre se re-mesure, jamais reconduit »), appliquée aux notes. Quand la re-mesure existe sous forme de requête, elle va dans une Base plutôt que dans la prose — voir la section précédente.

## Mise a jour des MOC et hubs

Une note non reliee est une note perdue. Apres creation :

- Ajoute la note dans la carte `_MOC/` du domaine concerne, et/ou dans la note-hub du cluster.
- Pour un chantier actif notable, l'utilisateur liste ça dans sa carte d'accueil (`_MOC/Accueil*.md`, le glob exact du hook) section « Chantiers en cours » avec un emoji d'etat. **Ne modifie l'Accueil que si l'utilisateur le demande ou valide** — c'est sa vitrine.
- Garde les liens bidirectionnels : la note pointe vers ses voisines, les voisines gagnent un lien retour quand c'est pertinent.

## Anti-patterns (ce qui a casse le coffre precedent)

- ❌ Notes de session auto-generees, vides, avec des `- ...` jamais remplis.
- ❌ Coquilles vides a la racine.
- ❌ Dossiers crees « pour plus tard » et jamais remplis.
- ❌ `index.md` maintenu a la main qui devient faux des la 2e note.
- ❌ Slugs kebab-case dans les noms de note.
- ❌ Liens `[[x]]` vers des notes inexistantes.

Si tu es sur le point de faire une de ces choses : arrete-toi et demande.
