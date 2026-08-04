# Learning — vault-brain

Journal d'auto-amélioration de la skill, sur un modèle éprouvé : une entrée par leçon, promue en règle à la troisième occurrence. **Anonymiser tout détail client** — ce fichier est publié avec la skill ; le détail vit dans `_meta/log.md` du coffre.

**Pourquoi une entrée n'est rattachée à aucune exécution** : vault-brain ne se lance pas par lots, avec un début et une fin nets. Elle tourne en continu — à chaque session, par ses hooks, et au fil des gestes en langage naturel. Il n'existe donc aucune unité d'exécution à laquelle accrocher une leçon : les entrées sont **événementielles**. Consigner une leçon quand l'un de ces déclencheurs se produit :

- une **recherche a demandé plus de deux rebonds** (hot → MOC → note aurait dû suffire) ;
- une note a été **mal placée puis déplacée**, ou mal taggée puis corrigée ;
- le **lint a produit un faux positif ou un faux négatif** (le script mesure, mais mal) ;
- l'**utilisateur a corrigé une convention** ou un réflexe de la skill ;
- une **dérive de `_meta/`** a été découverte (mesure périmée, budget dépassé sans alerte).

`/vault-brain learn` fait deux choses :
1. **Promouvoir** une leçon vue **trois fois** dans le fichier concerné (SKILL.md, une référence, un script, un hook), puis la marquer `promue (fichier)`. Trois occurrences, pas deux — deux événements peuvent partager une cause locale.
2. **Élaguer** : une leçon restée unique pendant trois mois est probablement un cas isolé — la marquer `classée sans suite` plutôt que de la laisser suggérer un problème ouvert.

## Gabarit d'entrée

```
## <date> — <événement, en une ligne>
- **Déclencheur** : lequel des 5 ci-dessus, et le contexte concret.
- **Ce qui s'est passé** : le comportement fautif ou le manque, précisément.
- **Cause** : pourquoi la skill/le script/le hook a laissé faire.
- **Correctif candidat** : la règle ou le patch → fichier visé.
- **Statut** : candidate | promue (fichier) | classée sans suite.
```

---

## Entrées

## 2026-07-27 — Résolution des liens sans les aliases = faux positifs

- **Déclencheur** : faux positif de lint. En vérifiant les liens à la main, `[[Audit SEO — Site vitrine]]` a été déclaré cassé alors que c'est un **alias déclaré** d'une note existante.
- **Ce qui s'est passé** : la vérification comparait les wikilinks aux seuls noms de fichiers. Or le coffre comptait ce jour-là **206 cibles valides pour 65 fichiers** — les aliases représentent plus de la moitié des cibles légitimes.
- **Cause** : aucun outillage — le lint était réécrit à la main à chaque passage, et la version du jour avait oublié les aliases.
- **Correctif candidat** : un script de lint fourni avec la skill, résolvant fichiers + aliases + pièces jointes, et retirant les spans de code inline avant extraction (un `[[wikilink]]` cité en exemple n'est pas un lien).
- **Statut** : **promue** (`scripts/lint.sh`, 2026-07-27 — codée le jour même, le script est né de cette leçon).

## 2026-07-27 — Une liste d'hygiène non re-mesurée devient elle-même de la dette

- **Déclencheur** : dérive de `_meta/`. La section hygiène du hot cache signalait un drift `statut/actif` **déjà résorbé** (zéro occurrence dans le coffre) et listait 3 stubs sur les 6 réels. Le compteur de notes disait 56 ; il y en avait 65.
- **Ce qui s'est passé** : les chiffres d'hygiène étaient recopiés de révision en révision au lieu d'être recomptés.
- **Cause** : aucune mesure automatique — tout chiffre écrit de mémoire dérive, sans exception observée.
- **Correctif candidat** : les hooks et le lint **mesurent** (compteur de notes, répartition, budget hot, taille log, inbox) ; règle d'écriture « tout chiffre d'hygiène se re-mesure, jamais reconduit ».
- **Statut** : **promue** (`hooks/brain-session-start.sh` + `scripts/lint.sh` + règle dans `lint.md`, 2026-07-27).

## 2026-07-27 — Un budget sans instrument de mesure est une fiction

- **Déclencheur** : dérive de `_meta/`. Le hot cache spécifié « ~500 mots » pesait **4 498 mots** (29,4 Ko injectés à chaque démarrage de session), sans qu'aucune alerte n'existe nulle part.
- **Ce qui s'est passé** : le récit complet des chantiers résolus s'accumulait dans le hot au lieu de partir dans `log.md` ; la consigne existait, le compteur non.
- **Cause** : budget déclaré dans la prose de la skill, jamais confronté à `wc -w`. Et budget irréaliste : même dégraissé au format « action + piège », le hot pèse ~2 000 mots.
- **Correctif candidat** : budget honnête (2 000 mots, arbitré par l'utilisateur), mesuré par les deux hooks — au démarrage (constat) et au Stop (au moment exact de la décision de rafraîchir) ; format codifié « action restante + piège + date log.md ».
- **Statut** : **promue** (les deux hooks + SKILL.md, 2026-07-27).

## 2026-07-27 — grep -i + -F fait un SIGABRT sous Git Bash

- **Déclencheur** : faux négatif d'outillage. Le premier `find.sh` retournait « aucun résultat » sur des termes présents partout : chaque `grep -qiF` mourait en SIGABRT (« Aborted »), quel que soit `LC_ALL`.
- **Ce qui s'est passé** : la combinaison `-i` + `-F` du grep MSYS plante sur cette machine ; `-qF` seul passe, `-ril` sans `-F` passe.
- **Cause** : bug du grep Git Bash/MSYS, invisible tant qu'on ne teste pas contre le coffre réel.
- **Correctif candidat** : matching en `awk index(tolower(...))` pour toute recherche insensible à la casse ; interdiction de `grep -iF` dans les scripts de la skill.
- **Statut** : **promue** (`scripts/find.sh`, 2026-07-27) — à surveiller si le piège réapparaît ailleurs, il rejoindrait la note d'environnement du repo.

## 2026-07-28 — Un budget de hot qu'aucun dégraissage honnête ne tient mesure autre chose

- **Déclencheur** : dérive de `_meta/`. Le hook `Stop` a signalé 2 169 mots pour un budget de 2 000. Le dégraissage a bien retiré ~90 mots de récit pur (résolutions déjà consignées au log, listes d'hygiène remplacées par le renvoi à `lint.sh`), mais l'ajout du chantier de la session a ramené le total à 2 181 : **le budget reste dépassé après un dégraissage complet**.
- **Ce qui s'est passé** : chaque bloc restant est déjà au format cible (action restante + piège + date `log.md`). Tenir 2 000 mots aurait demandé de supprimer des clauses opérationnelles — celles dont l'oubli coûte un incident (un ordre d'opérations DNS, une garde d'idempotence).
- **Cause** : le budget est un plafond de coût par session, mais le hot est proportionnel au **nombre de chantiers ouverts** (12 ce jour-là, ~180 mots chacun). Un dépassement de moins de 10 % après dégraissage ne signale plus de la verbosité : il signale qu'il y a plus de chantiers actifs que le format n'en absorbe.
- **Correctif candidat** : distinguer les deux régimes dans le hook et dans la skill — au-delà du budget, mesurer aussi le **nombre de chantiers** et le **poids moyen par chantier** ; si le poids moyen est conforme, dire « trop de chantiers ouverts, en clore ou en archiver » plutôt que « dégraisser ». Et ne jamais sacrifier une clause opérationnelle pour tenir un nombre — c'est du jugement, donc ça reste à l'agent.
- **Statut** : **classée sans suite** (2026-08-03) — **réfutée par la mesure**, pas par l'ancienneté. Le test attendu (« re-tester au 13ᵉ chantier ») a eu lieu de lui-même : le hot porte **18 chantiers pour 1 996 mots** (mesuré le 2026-08-03 à 07:20 — `bash scripts/lint.sh --status`), soit **111 mots par chantier** contre ~180 le 28-07. Cinquante pour cent de chantiers en plus, et le budget tenu — sous le plafond, cette fois. La prémisse — « le hot est proportionnel au nombre de chantiers, donc le budget devient mécaniquement intenable » — est fausse : le format s'est densifié plus vite que la file ne s'est allongée. Aucun instrument à ajouter. ⚠️ Nuance honnête, qui interdit d'en faire une règle générale : une partie de la densification vient du **pont vers la file du hub**, qui a sorti les listes d'actions du hot. Sur un poste sans hub — et `vault-brain` est installée chez des tiers — la question reste ouverte ; elle se rouvrira sur une mesure, pas sur une intuition.

## 2026-07-28 — Un brouillon archivé est compté comme une note du coffre

- **Déclencheur** : faux positif de lint. Après traitement de la boîte, `leads-…-v1` (archivé dans `_Inbox/Traité/` avec son tampon `traite:`) remonte en **orpheline**, **sans `type/`** et **sans frontmatter** — trois constats sur un fichier qui n'est plus une note.
- **Ce qui s'est passé** : le compteur « en attente » exclut correctement `Traité/`, mais le dénombrement des notes et toutes les sections d'hygiène l'incluent. Un traitement d'inbox réussi **dégrade donc mécaniquement le rapport de lint** — l'inverse de ce qu'il devrait faire.
- **Cause** : `_meta/` et `.trash/` sont exclus du périmètre linté, `_Inbox/Traité/` ne l'est pas. L'oubli est logique : la purge à 30 j a été pensée après le lint, et jusqu'ici le dossier était vide.
- **Correctif candidat** : exclure `_Inbox/Traité/` du périmètre de `lint.sh` (mode complet **et** `--file`), au même titre que `_meta/`. Les brouillons de la racine de `_Inbox/`, eux, restent hors périmètre par nature — ce sont des dépôts bruts, pas des notes.
- **Statut** : **promue** (`scripts/lint.sh` + `references/lint.md`, 2026-08-03) — 3ᵉ occurrence de la même famille, voir l'entrée « Le périmètre du lint ne distingue pas une note d'un artefact » du 2026-08-03, qui généralise le correctif au lieu de rustiner ce seul dossier.

## 2026-07-28 — Un mode inconnu retombe en silence sur le mode complet

- **Déclencheur** : dérive d'outillage. `lint.sh --file <note>` lancé trois fois a rendu **trois rapports complets** et pris plus de 2 minutes, sans le moindre message d'erreur.
- **Ce qui s'est passé** : le script invoqué était celui du **plugin installé (v2, 276 lignes, sans mode `--file`)**, pas celui du repo de dev (v3, 419 lignes). `MODE="${1:-full}"` accepte n'importe quelle valeur ; un `--file` inconnu ne déclenche donc aucune branche et le script exécute le mode complet par défaut. Le coût était masqué par la note de 163 Ko qui venait d'être écrite.
- **Cause** : deux causes empilées. Le script **ne rejette pas un mode inconnu** — un `case` sans branche par défaut aurait échoué franchement. Et rien, côté agent, ne distingue le chemin de la skill chargée du chemin du repo de dev : ce sont deux fichiers différents avec le même nom.
- **Correctif candidat** : (a) valider `$1` dans `lint.sh` et `find.sh` — tout argument non reconnu sort en erreur avec l'usage, jamais en silence ; (b) faire afficher au mode `--status` la **version ou le nombre de lignes du script**, pour que l'écart installé ↔ repo se voie au premier coup d'œil.
- **Statut** : **promue** (`scripts/lint.sh`, `scripts/find.sh`, `SKILL.md`, `references/lint.md` — 2026-08-03), sur 3 occurrences : le mode `--file` avalé par la v2 (28-07), les hooks v3 inexistants en session avant push (28-07), et le correctif « livrables » écrit, commité et **inactif** le matin du 03-08 parce que le hook exécute `CLAUDE_PLUGIN_ROOT`. Appliqué : (a) tel quel, plus le refus d'un `-*` inattendu dans `find.sh` ; (b) une constante `SCRIPT_VERSION` affichée **avec le chemin du script** en `--status` *et* en tête de chaque avertissement du hook — le chemin est ce qui désigne le coupable, la version seule ne l'aurait pas fait. La règle « un correctif de skill n'existe pas avant push + rechargement » monte de ce journal dans `SKILL.md`.
- **Suite le jour même — 4ᵉ occurrence, et la première en ÉCRITURE.** Deux constats de plus, tous deux payés dans l'heure qui a suivi la promotion. (1) **`/reload-plugins` ne va pas chercher les nouveaux commits** : le correctif poussé est resté inactif, le dépôt marketplace local étant toujours sur l'ancien SHA — c'est `/plugin marketplace update` qui re-fetche. Un reload qui ne recharge rien ne le dit pas. (2) En allant vérifier, on a trouvé **un passage `learn` entier d'une autre skill — 7 fichiers, 164 lignes — écrit dans le dossier d'installation** et nulle part ailleurs : ni commité, ni poussé, et destiné à disparaître au prochain update. La règle jusqu'ici ne parlait que de **lire** la mauvaise version ; il manquait l'interdiction d'**écrire** dans le dossier d'installation. Les deux sont dans `SKILL.md` (2026-08-03).

## 2026-07-31 — Le coffre portait trois faits faux, tous vrais le jour de leur écriture

- **Déclencheur** : recherche laborieuse — trois fois, une note a servi de base à un raisonnement qu'elle a fait dérailler.
- **Ce qui s'est passé** : (1) la note du hub de tâches situait les tâches dans `data/tasks.json`, gitignoré et par machine — elles vivent en base Neon depuis, le JSON est un vestige figé au 24-04 ; une recommandation entière (« le hub est volatil, le coffre est durable ») était bâtie dessus. (2) Une note client affirmait « jamais déployé en production » alors que chaque `push` sur `main` y déclenchait un déploiement depuis un mois : ce qui manquait était **le domaine**, pas le déploiement. (3) Une note comptait 24 routes API là où la mesure en donnait 27.
- **Cause** : aucun des trois n'était faux à l'écriture. Une note mélange sans le marquer ce qui est **stable** (une décision, un piège, un ordre d'opérations) et ce qui est un **état vérifiable** (un décompte, une version, « déployé »), et seul le second vieillit. Rien, à la relecture, ne dit lequel on est en train de lire.
- **Correctif candidat** : règle d'écriture — un état vérifiable ne s'écrit jamais nu, il porte sa **date de mesure** et **de quoi la refaire** ; à la lecture, re-mesurer avant de conclure. C'est la règle déjà promue pour `_meta/` (« tout chiffre se re-mesure ») étendue aux notes. Ce qui se compte par une requête va dans une Base plutôt que dans la prose.
- **Statut** : **promue** (`references/conventions.md`, 2026-08-03). Trois occurrences le même jour, mais sur trois notes écrites à trois dates différentes par trois sessions différentes : la cause est structurelle, pas locale.

## 2026-08-03 — Le périmètre du lint ne distingue pas une note d'un artefact

- **Déclencheur** : faux positif du lint, 3ᵉ de la même famille — et le seul qui ait faussé un **compteur**.
- **Ce qui s'est passé** : trois manifestations. (a) Un brouillon archivé dans `_Inbox/Traité/` remontait en orpheline, sans `type/` et sans frontmatter — un traitement d'inbox réussi **dégradait** donc le rapport (28-07). (b) Le contrôle à l'écriture refusait le nom kebab-case d'un livrable de skill, alors que ce nommage porte le `-v{N}` qui interdit l'écrasement d'un run par le suivant (03-08, corrigé le matin même — mais en mode `--file` seulement). (c) Mesuré aujourd'hui : `Notes : 82` en comptait **77 de savoir, 2 livrables et 3 brouillons**. Un quatrième défaut de la même nature dormait dans `--status` : le filtre `grep -rh … | grep -v _meta` ne filtrait **rien**, `-h` supprimant le chemin sur lequel il portait — la répartition des `statut/` comptait ceux cités dans le hot et dans le log.
- **Cause** : le périmètre était décidé **section par section** — sept `find` et `grep` indépendants, chacun avec sa propre liste d'exclusions, écrits à des dates différentes. Un périmètre éparpillé dérive par morceaux, et le total est ce qui ment en premier.
- **Correctif candidat** : un bloc « Perimetre » unique, trois familles nommées — `all.txt` (cibles de liens, périmètre large : un brouillon reste une cible de wikilink légitime), `notes.txt` (hygiène et dénombrement, `_Inbox/` retiré), `livrables.txt` (comptés à part, exemptés du nommage **et** de la péremption : un livrable ne se met pas à jour, il se re-produit en `v{N+1}`). Tout le reste leur reste appliqué — un livrable qu'aucune carte n'atteint est une note perdue, et le rapport doit le dire. La répartition par dossier se **déduit** du périmètre au lieu d'être recalculée à côté.
- **Statut** : **promue** (`scripts/lint.sh` + `references/lint.md`, 2026-08-03). Non-régression vérifiée sur un coffre de test isolé : une note ordinaire en kebab-case est toujours signalée, le livrable est silencieux, l'archive purgeable reste détectée par la purge à 30 j — sortir du périmètre d'hygiène n'est pas sortir du coffre.

## 2026-07-31 — Une matière opérationnelle qui ne vit que dans `hot.md` n'existe pas dans le coffre

- **Déclencheur** : dérive de `_meta/`, découverte deux fois en semant des chantiers vers la file du hub.
- **Ce qui s'est passé** : deux chantiers réels — une rotation de secret (31-07) et un diagnostic de lenteur (03-08) — n'avaient **aucune note**. Tout leur raisonnement (l'ordre d'opérations, ce que la rotation casse, les deux causes à ne pas corriger ensemble) vivait dans le bloc de `hot.md`. Les semer tels quels aurait produit un lien retour vers une note-carte qui n'en dit pas un mot : **vivant, mais vide de sens — pire qu'absent, parce qu'il a l'air de marcher**. La note a dû être écrite d'abord, dans les deux cas.
- **Cause** : le hot est présenté comme un cache, mais rien n'empêche qu'il devienne le **stockage primaire** d'un raisonnement — c'est même la pente naturelle, puisqu'on y écrit à chaud. Le jour où le bloc est dégraissé, le raisonnement disparaît : le hot est le seul fichier de la skill dont le contenu est *fait* pour être supprimé.
- **Correctif candidat** : au rafraîchissement du hot, tout bloc qui porte du raisonnement qu'aucune note ne détient déclenche d'abord l'écriture de la note ; le bloc n'en garde que l'action, le piège et le pointeur. Reformulable en règle courte pour `SKILL.md` : **on ne dégraisse pas un chantier dont la matière n'existe nulle part ailleurs — on l'écrit, puis on dégraisse.**
- **Statut** : candidate (2 occurrences). À promouvoir à la 3ᵉ.

## 2026-08-03 — Une doctrine qui suppose un outil tiers ne peut pas être la règle par défaut d'une skill distribuée

- **Déclencheur** : l'utilisateur a corrigé un réflexe de conception, en tranchant l'architecture du pont coffre ↔ hub.
- **Ce qui s'est passé** : la décision « `hot.md` lâche ses listes d'actions » allait être écrite dans `vault-brain`. Or elle n'a de sens **qu'avec une file de tâches en face** ; `vault-brain` est installée chez des tiers, où ce serait une perte sèche — on retire les actions sans rien mettre à la place. Arbitrage : `vault-brain` ne bouge pas et garde sa règle par défaut, un plugin séparé — propre au poste qui possède la file — la surcharge là où elle a un sens.
- **Cause** : réflexe d'écrire dans la skill ce qui est vrai **de ce poste**. La skill est distribuée ; son SKILL.md est le seul fichier que ses utilisateurs lisent, et il n'a aucun moyen de dire « sauf chez vous ».
- **Correctif candidat** : avant d'inscrire une règle dans `SKILL.md`, se demander ce qu'elle donne **sans** l'outil qui la motive. Si la réponse est « une perte », la règle appartient à une surcharge, pas au socle. Ne pas coder de règle dépendante d'un hub, d'un chemin de machine ou d'un service local.
- **Statut** : candidate (1 occurrence).

## 2026-08-04 — `$CLAUDE_PLUGIN_ROOT` est vide hors hook : un chemin faux au lieu d'une erreur lisible

- **Déclencheur** : dérive d'outillage — en écrivant `references/setup.md`, la première commande exécutable du document devait localiser `lint.sh` chez quelqu'un d'autre.
- **Ce qui s'est passé** : le réflexe était d'écrire `bash "$CLAUDE_PLUGIN_ROOT/skills/vault-brain/scripts/lint.sh"`. Mesuré avant de l'écrire : la variable est **vide** dans un shell lancé depuis une session ordinaire — elle n'est posée que pour les hooks, où `hooks.json` s'en sert quatre fois. La commande aurait produit le chemin absolu `/skills/vault-brain/scripts/lint.sh`, donc une erreur qui **ne dit pas sa cause**, au lieu d'un `No such file or directory` sur un chemin lisible.
- **Cause** : une variable posée par l'hôte pour **un** contexte d'exécution a l'air d'être posée pour tous. Rien ne la distingue d'une variable d'environnement ordinaire, et son absence ne fait pas échouer la commande — elle la fait réussir sur autre chose. Même famille que le mode inconnu de `lint.sh` : le mode de défaillance est un résultat plausible, pas une erreur.
- **Correctif candidat** : dans tout document destiné à être **tapé par un humain**, localiser le script par une recherche (`find ~/.claude/plugins -name lint.sh -path '*vault-brain*'`, la plus récente par date) et non par une variable d'environnement ; réserver `$CLAUDE_PLUGIN_ROOT` aux hooks, seul endroit où l'hôte la garantit. Re-mesure en une ligne : `echo "[${CLAUDE_PLUGIN_ROOT:-vide}]"`.
- **Statut** : **promue** (`references/setup.md` § 1 + `SKILL.md` § « Scripts fournis », 2026-08-04). Promue sur une seule occurrence, contrairement à la règle des trois : le constat n'est pas un jugement mais une **mesure** de l'environnement, et il rendait inexécutable la première ligne que trois utilisateurs vont taper.

## 2026-08-04 — Une vérification qui ne peut pas échouer

- **Déclencheur** : faux négatif d'outillage, deux fois dans le même plan d'implémentation.
- **Ce qui s'est passé** : deux gates de vérification rendaient un **silence indiscernable d'un succès**. (1) Quatre étapes lançaient `lint.sh --file <chemin relatif au dossier courant>` ; le script normalise vers la racine du coffre, n'y trouvait rien, et sortait **vide en exit 0** — les quatre étapes ont « passé » sans jamais rien contrôler. (2) Un test du régime d'arbitrage tournait sur un fixture **dépourvu de fichier taxonomie** : tout le bloc qui porte le message à vérifier est sous `if [ -f "$TAXO" ]`, il était sauté en entier, et l'absence du message attendu ressemblait à un succès silencieux.
- **Cause** : c'est exactement le mode de défaillance que `lint.sh` documente pour son mode inconnu (« un silence trompeur coûte plus cher qu'une erreur »), appliqué cette fois **au harnais de vérification** au lieu du code vérifié. Et la cause commune des deux : les commandes de vérification du plan ont été **écrites sans être exécutées**, donc jamais confrontées à leur propre sortie.
- **Correctif candidat** : deux règles. (a) **Une gate doit pouvoir échouer** — avant de croire une vérification qui passe, la faire échouer une fois exprès (chemin bidon, valeur inverse) ; si elle passe aussi, elle ne mesure rien. (b) Tout silence d'un script lancé à la main est traité comme un défaut du script : `lint.sh --file` dit désormais sur `stderr` qu'un chemin ne désigne aucun fichier du coffre, au lieu de sortir muet en 0.
- **Statut** : **promue** (`scripts/lint.sh`, 2026-08-04) pour le versant code ; la règle (a), qui vise la façon d'écrire un plan et non la skill, reste **candidate** — c'est la 3ᵉ occurrence de la famille « silence trompeur » dans `lint.sh` (mode inconnu 28-07, option de `find.sh` 03-08, chemin relatif 04-08), mais la première hors du code.

## 2026-08-04 — `grep -r -i` avec plusieurs `-e` rend zéro résultat sans erreur

- **Déclencheur** : faux négatif d'outillage. Un balayage de contrôle sur un dossier de copie a conclu « propre » ; `git grep` y trouvait des occurrences.
- **Ce qui s'est passé** : un `grep -r -i -e motif1 -e motif2 …` lancé sur un dossier gitignoré (un worktree figé) est **sorti sans résultat et sans message**, là où `git grep` sur le même repo trouvait les chaînes cherchées. Un balayage qui rend zéro est indistinguable d'un dossier réellement propre — et c'est précisément la conclusion qu'on en tire.
- **Cause** : cousin du piège déjà documenté (`grep -i` + `-F` = SIGABRT sous Git Bash/MSYS), en pire : celui-ci ne plante pas, il **répond faux**. Le grep MSYS est fragile sur les combinaisons de drapeaux, et rien dans son code de sortie ne distingue « rien trouvé » de « je n'ai pas cherché ».
- **Correctif candidat** : pour tout balayage de contrôle à l'échelle d'un repo — recherche de noms propres, de valeurs périmées, de chaînes à supprimer — utiliser **`git grep`**, qui a son propre moteur et n'hérite pas du bug ; garder `grep -r` pour les fichiers non suivis, et alors le **calibrer sur un motif dont on sait qu'il existe** avant de croire un résultat vide. Corollaire pour les scripts de la skill : la règle « jamais `-i` + `-F` » s'élargit en « jamais de combinaison de drapeaux `grep` non éprouvée sur cette machine ».
- **Statut** : candidate (2 occurrences avec le SIGABRT du 27-07 — même famille, même machine, deux manifestations opposées : l'une plante, l'autre ment).
