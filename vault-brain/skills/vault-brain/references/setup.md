# Établir les conventions du coffre — le geste `setup`

`setup` écrit le fichier dont tout le reste dépend : `Conventions/Conventions du coffre.md`. Tant qu'il n'existe pas, la skill fonctionne **en neutre** — aucun arbre de placement connu, contrôle du nommage éteint, granularité par défaut. Ce n'est pas une panne, c'est un silence : rien ne le signale à part une ligne du `status`. Le geste consiste donc à faire dire au coffre ce que la skill ne doit plus porter en dur.

Un seul code, **deux régimes**, choisis sur une mesure et non sur une question. Dans les deux cas : **aucune note existante n'est modifiée ni déplacée**, et aucun fichier existant n'est écrasé (§ 9).

> Deux choses peuvent bloquer la toute première commande, et aucune n'est de ta faute. `No such file or directory` : le script n'est pas là où tu crois — le § 1 le localise. `ERREUR : VAULT_BRAIN_PATH n'est pas definie` : va au § 8, pose la variable, reviens ici.

## 1. Choisir le régime — sur une mesure, pas sur une question

Le critère est le **nombre de notes de savoir** du coffre. Ne le compte pas à la main : le périmètre est déjà défini à un seul endroit (`lint.sh`, bloc « Perimetre » — hors `_meta/`, `_Inbox/`, `.trash/`, `.obsidian/`, livrables `Output-*/` comptés à part). Deux mesures séparées finissent toujours par diverger.

**D'abord, localise le script** — son chemin dépend de l'installation, et il n'est jamais dans le dossier courant de la session :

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

⚠️ **La boucle n'est pas une coquetterie non plus.** Le raccourci qu'on écrirait spontanément — `find … -printf '%T@ %p\n' | sort -rn` — est une **extension GNU** : sur macOS, `find` répond `-printf: unknown primary or operator`, `LINT` reste vide, et le message d'échec conclut « le plugin n'est pas installé » alors qu'il l'est. Un faux diagnostic sur la toute première commande du document. La comparaison deux à deux avec `-nt` que bash porte partout donne le même fichier sans rien demander au système. Et n'y substitue pas `-exec ls -1t {} +` : avec `+`, chaque lot est trié séparément et la première ligne n'est pas le maximum global.

⚠️ Le test `[ -n "$LINT" ]` n'est pas de la coquetterie : sans lui, un coffre où la recherche ne trouve rien affiche `INTROUVABLE` **puis** `bash: : No such file or directory` et un code de sortie 127 — deux messages contradictoires sur la toute première ligne qu'on demande de taper.

**La racine cherchée n'est pas supposée, elle est déduite.** `${CLAUDE_CONFIG_DIR:-$HOME/.claude}` suit une configuration déplacée si elle l'est, et retombe sur l'emplacement par défaut sinon. Elle est volontairement plus large que `~/.claude/plugins` : une seule racine qui couvre tout ce qui vit sous la configuration vaut mieux qu'une liste de chemins devinés, et elle ne coûte rien — mesuré le 2026-08-04 sur un plugin comparable et déjà installé, **0,6 s pour 10 copies trouvées**, sous `plugins/marketplaces/` comme sous `plugins/cache/`.

**Si la commande ne rend rien**, la recherche large que le message propose (`find ~ …`, une dizaine de secondes sur le poste de référence) tranche entre les trois seuls cas possibles :

- **elle trouve quelque chose hors de la racine cherchée** → prends ce chemin, et signale-le : l'installation est à un endroit inhabituel, les commandes suivantes de ce document marcheront quand même ;
- **elle ne trouve rien et tu travailles depuis un clone du dépôt** (développement, test avant installation) → le chemin est simplement `vault-brain/skills/vault-brain/scripts/lint.sh` à la racine du clone. Rien n'est cassé, le plugin n'est pas installé, c'est tout ;
- **elle ne trouve rien et tu n'as pas de clone** → la skill n'est pas installée. Selon la voie retenue : `claude plugin marketplace add …` puis `claude plugin install vault-brain@stellr` (marketplace), ou la pose du dossier décrite dans `INSTALLATION.md` (manuelle). Puis relance une session.

**Note ce chemin** : les trois autres commandes de ce document s'écrivent `bash <chemin du lint> …`. L'état d'un shell ne survit pas d'une commande à l'autre — la variable `LINT` ne vaut que pour cette ligne-là.

Deux pièges mesurés le 2026-08-04, chacun capable de faire échouer la première ligne qu'on demande de taper :

- **`$CLAUDE_PLUGIN_ROOT` n'est pas la solution.** La variable est **vide** dans un shell lancé depuis une session : elle n'est posée que pour les hooks, où `hooks.json` s'en sert quatre fois. Écrire `bash "$CLAUDE_PLUGIN_ROOT/…/lint.sh"` produit un chemin absolu faux (`/skills/…`) — donc une erreur qui ne dit pas sa cause, au lieu d'un `No such file` lisible. Re-mesure : `echo "[${CLAUDE_PLUGIN_ROOT:-vide}]"`.
- **Plusieurs copies peuvent coexister** — en marketplace, une par version installée plus le clone du marketplace : 8 sur le poste de référence ; en installation manuelle, une seule, sous `~/.claude/skills/`. La commande ci-dessus prend la **plus récente par date**, et la ligne `Script :` de la sortie nomme celle qui a réellement parlé. Vérifie-la : le même jour, la copie installée annonçait `v3.2` quand le repo était en `v3.3` — un correctif poussé mais non propagé est inactif, et rien d'autre ne le dit.

La ligne `Notes de savoir :` du bloc `=== MESURES ===` donne le compte :

```
Notes de savoir : 0 | livrables Output-*/ : 0 | perimetre linte : 0
```

- **moins de 5** → régime **amorce** (§ 3). Il n'y a pas assez de matière pour inférer quoi que ce soit ; un arbre déduit de deux notes d'essai serait plus trompeur qu'utile.
- **5 ou plus** → régime **inférence** (§ 2).

Sous le seuil avec des notes présentes (1 à 4), **dis-le** : « j'ai laissé vos 3 notes en place, je ne m'en suis pas servi pour inférer — elles sont trop peu nombreuses pour dicter une convention. » Un utilisateur qui voit passer un setup silencieux sur ses notes croit qu'elles ont été traitées.

La ligne `Conventions du coffre :`, juste au-dessus, dit si le fichier existe déjà (`ABSENTES — …` sinon). S'il est présent, on ne rejoue pas `setup` : on le modifie à la main, ou on le rafraîchit (§ 9). Si cette ligne **manque entièrement**, ce n'est pas que le fichier est là : c'est que la copie qui a parlé est antérieure à celle qui accompagne ce document — relis la ligne `Script :` et le second piège ci-dessus.

## 2. Régime inférence — le coffre dicte, l'utilisateur valide

`setup` **lit** le coffre et **propose** un fichier ; il ne l'impose pas. Trois mesures, puis une seule question.

**a. Les dossiers de premier niveau et leur nombre de notes** — déjà imprimés par `lint.sh --status`, bloc « Repartition ». Ne les recompte pas.

**b. Les tags réellement présents, par axe :**

```bash
cd "$VAULT_BRAIN_PATH" && find . -name '*.md' \
  -not -path './_meta/*' -not -path './_Inbox/*' -not -path './.trash/*' -not -path './.obsidian/*' -print0 \
  | xargs -0 grep -hoE '^[[:space:]]*-[[:space:]]*[a-z]+/[a-z0-9-]+' \
  | sed 's|^[[:space:]]*-[[:space:]]*||' | sort | uniq -c | sort -rn
```

C'est une mesure brute : un tag cité en exemple dans une note de convention y figure aussi. Elle sert à voir les axes vivants et leurs valeurs, pas à être recopiée telle quelle.

**c. Le style de nommage dominant, mesuré sur les noms de fichiers :**

```bash
cd "$VAULT_BRAIN_PATH" && find . -name '*.md' \
  -not -path './_meta/*' -not -path './_Inbox/*' -not -path './.trash/*' -not -path './.obsidian/*' \
  | awk -F/ '{n=$NF; sub(/\.md$/,"",n); if (n ~ / /) esp++; else if (n ~ /-/) keb++; else uni++}
             END {printf "noms avec espaces : %d | kebab-case : %d | un seul mot : %d\n", esp+0, keb+0, uni+0}'
```

Ce qui se déduit de ces trois mesures, et ce qui ne se déduit pas :

| Clé | En inférence |
|---|---|
| `nommage` | le style dominant mesuré en **c** (`title-case-fr` / `title-case-en` selon la langue des titres, `libre` si les noms sont hétérogènes) |
| `nommage-controle` | `on` si un style domine nettement, `off` sinon — un contrôle qui se déclenche sur la moitié du coffre est du bruit, pas un garde-fou. Il se rallume d'un mot |
| `granularite` | `substantielle` (§ 7) |
| `arbitrage` | `expert` — quelqu'un dont le coffre porte déjà cinq notes a des habitudes, et un `setup` en inférence ne doit **rien changer** à la façon dont la skill se comportait jusque-là |
| `langue` | celle des titres observés |
| `brain-arbre` | une ligne par dossier du bloc « Repartition », dans son ordre (décroissant), **sauf `Output-<skill>/`** (voir juste après) |

**Quels dossiers prennent une ligne** — la liste se lit dans le bloc « Repartition » du `--status`, à un retrait près :

- **Une ligne pour chaque dossier où une note peut être rangée**, y compris `_MOC/` : l'utilisateur y écrit ses cartes, c'est une destination.
- **Aucune ligne pour `Output-<skill>/`.** Ce dossier est écrit par les skills, pas par un rangement ; le lint le traite déjà à part. Lui donner un critère reviendrait à inviter à y ranger une note de savoir.
- **Un dossier de premier niveau absent du bloc n'a aucune note** : il n'entre pas dans l'arbre. Les espaces techniques (`_meta/`, `_Inbox/`, `_Attachments/`, `_Bases/`) n'y apparaissent pas et n'ont rien à y faire — ce ne sont pas des destinations de rangement. Mesuré le 2026-08-04 sur le coffre de référence (77 notes de savoir **avant** l'écriture du fichier, 78 après) : 8 lignes au bloc, 7 lignes d'arbre.
- **La seule ligne qui ne vient pas du bloc** est celle d'un **sous-dossier** désigné à la question sur les données sensibles : le bloc ne montre que le premier niveau, un sous-dossier à protéger n'y apparaît donc jamais. Voir plus bas.

**Le critère d'un dossier ne se devine pas — mais il est souvent déjà écrit.** `find` voit `Clients/`, il ne sait pas ce qui y va. **Avant de poser le moindre placeholder, lis le fichier taxonomie s'il existe** : c'est le référentiel du coffre, et il porte très souvent une section qui décrit l'arborescence dossier par dossier. Mesuré le 2026-08-04 sur le même coffre de référence (77 notes de savoir) : les **sept** critères y étaient, rédigés par l'utilisateur. Les redemander l'aurait fait ressaisir ce qu'il avait déjà écrit ; les réinventer à côté aurait fabriqué une seconde version divergente du même fait.

Le fichier taxonomie est la **source** des critères ; `brain-arbre` n'en est que la transcription courte, à usage machine. Quand les deux divergent, **le fichier taxonomie fait foi** — c'est déjà la doctrine de la skill, elle s'applique ici comme ailleurs.

1. Lis le fichier taxonomie **en entier** (il est court) et repère la section qui décrit les dossiers — souvent « Arborescence » ou « Structure ». Le format n'est pas garanti : c'est de la prose humaine, elle se lit, elle ne se parse pas.
2. Pour chaque dossier de ton arbre, reprends le critère qui y figure, **condensé en une ligne sans tabulation** (le champ TSV ne tolère ni l'une ni l'autre).
3. Ce qui reste sans critère — dossier absent de la section, ou section absente — **garde le placeholder**, et se dit explicitement à l'utilisateur. Un critère inventé serait la même faute que l'arbre codé en dur, avec l'air d'avoir été mesuré.

**Une seule question, la seule qui ne se mesure pas :** « lesquels de ces dossiers — **ou lesquels de leurs sous-dossiers** — contiennent des données sensibles ? » Leur ligne reçoit le drapeau `confirmer` : Claude demandera avant d'y écrire. C'est le remplacement exact de la règle jadis codée « confirme avant d'écrire dans `Clients/` » — elle devient une propriété du coffre, et non plus une opinion de la skill.

**Un sous-dossier peut avoir sa propre ligne** quand il mérite un drapeau que son parent n'a pas, et la question doit permettre de le désigner. Le cas est courant : `Projets/Entretiens/` porte des comptes rendus nominatifs et prend `confirmer`, quand le reste de `Projets/` n'en a aucun besoin. **La ligne la plus spécifique gagne** — deux lignes peuvent couvrir le même chemin, c'est la plus longue qui s'applique.

````markdown
```brain-arbre
Clients/	un client	confirmer
Projets/	un projet en cours
Projets/Entretiens/	entretiens nominatifs	confirmer
Références/	← à compléter : qu'est-ce qui va ici ?
```
````

⚠️ Cette règle de précédence s'adresse à **Claude, pas au code**. `lint.sh` ne valide aucun placement : il lit `brain-arbre` et le restitue par `--conf`, rien de plus. Ne la cherche pas dans le script, elle n'y est pas — elle est aussi écrite dans `references/conventions.md` § « Où ranger la note », l'endroit où on la relit au moment de ranger.

**Le fichier taxonomie**, en inférence : s'il existe, `setup` **n'y touche pas** (c'est le référentiel de l'utilisateur, et un coffre peuplé l'a souvent déjà). S'il manque, propose-le, rempli des axes et valeurs mesurés en **b** — sans lui, `lint.sh` imprime `TAXONOMIE INTROUVABLE` et **abandonne tout contrôle des tags**, en silence.

### Ce que `setup` écrit en régime inférence

Les **mêmes cinq fichiers** qu'en amorce, moins ceux qui existent déjà (§ 9) — et sur un coffre peuplé, la répartition est l'inverse de l'amorce : `_meta/` manque presque toujours, le fichier taxonomie est souvent là.

| Fichier | En inférence |
|---|---|
| `_meta/hot.md` | écrit s'il manque — **le cas courant**. Gabarit du § 4, ses **deux** sections substituées (tableau ci-dessous) |
| `_meta/log.md` | écrit s'il manque. Gabarit du § 4, entrée d'initialisation substituée (tableau ci-dessous) |
| `Conventions/Conventions du coffre.md` | le livrable central. Gabarit du § 4, trois sections de prose substituées, les deux blocs remplis d'après le tableau plus haut |
| `Conventions/Taxonomie & Tags Obsidian.md` | **intouché s'il existe.** S'il manque, gabarit du § 4 rempli des axes et valeurs **mesurés en b** — les cinq axes, pas les trois de l'amorce, et **aucune valeur universelle non employée ici** : importer un vocabulaire que ce coffre n'utilise pas, c'est y plaquer celui d'un autre |
| `_MOC/Accueil*.md` | seulement si aucun `_MOC/Accueil*.md` n'existe (c'est le glob exact du hook) : alors gabarit du § 4, ses éléments substitués (tableau ci-dessous). S'il en existe un, ajoute-lui les deux liens de conventions s'ils manquent, **et rien d'autre** : c'est la vitrine de l'utilisateur. Si le coffre n'a même pas de `_MOC/`, c'est un ajout de structure : propose-le, ne l'impose pas |

### La règle des substitutions — et pourquoi elle existe

**Les gabarits du § 4 sont écrits pour l'amorce, et plusieurs de leurs morceaux sont alimentés par les réponses aux trois questions. En inférence, ces questions ne sont pas posées.** Recopier un gabarit tel quel y produit donc soit un placeholder resté en place (`<sujet 1>`), soit une invention — les deux violent la règle du document.

La règle, sans troisième voie : **tout élément de gabarit alimenté par une réponse a, en inférence, soit une source de substitution mesurée depuis le coffre, soit une consigne explicite de l'omettre.** Le tableau ci-dessous est **exhaustif pour les éléments de prose et de structure** : ce qui n'y figure pas ne dépend d'aucune réponse et se recopie tel quel. Une exception, résolue en amont : les champs `nommage` et `langue` du bloc `brain-conf` dépendent aussi de la réponse 3 en amorce, et leur substitution est donnée par le **tableau des clés** du § 2 (mesure **c** pour le style, langue des titres observés) — pas par celui-ci.

| Fichier · élément | Alimenté en amorce par | En inférence |
|---|---|---|
| `Conventions du coffre` · Arbre de placement | le régime | la liste des dossiers mesurés, un par ligne avec son critère, et la règle : un nouveau dossier gagne sa ligne ici le jour où il naît |
| `Conventions du coffre` · Nommage | le régime | suit `nommage-controle` : `on` → « le contrôle est actif : à chaque écriture, le lint signale un nom qui y déroge (le rapport complet, lui, ne contrôle pas le nommage) » ; `off` → « le contrôle est inactif : les noms sont trop hétérogènes pour qu'il soit autre chose que du bruit » |
| `Conventions du coffre` · Régime d'arbitrage | le régime | « `expert` : sur un ajout structurant, Claude **propose et ne tranche pas** — la décision reste à l'utilisateur » ; la section « Décisions de structure » reste, vide, pour le jour où le régime bascule |
| `hot.md` · « État du coffre » | le régime | ce que `setup` a établi : régime, conventions écrites ce jour, et que le coffre préexistant n'a **pas** été touché. **Sans décomptes** — un chiffre écrit dans le hot est faux à la note suivante, et c'est la dérive la plus documentée de ce coffre ; le nombre de notes se relit en direct (le hook `SessionStart` l'imprime à chaque démarrage), la répartition par dossier se **re-mesure** par `lint.sh --status`, qu'aucun hook n'imprime. La phrase « aucun dossier métier » saute : il y en a |
| `hot.md` · `## En ce moment` | **réponse 2** | **les notes portant `statut/en-cours`**, mesurées (commande ci-dessous) : une ligne `- [[Nom de note]]` chacune, rien de plus. L'action qui reste sur chacune **ne s'invente pas** — elle s'écrira à la première vraie session, quand l'utilisateur en parlera |
| `log.md` · entrée d'initialisation | le régime | « régime inférence (N notes de savoir mesurées) », la liste réelle des fichiers écrits, et ce qui n'a **pas** été touché |
| `Accueil` · phrase d'ouverture | **réponse 1** | **omise.** Personne n'a demandé son métier ; l'écrire à sa place, ce serait le deviner — la faute exacte que ce régime existe pour éviter |
| `Accueil` · `## En ce moment` | **réponse 2** | **remplacée** par une section `## Dossiers` : les dossiers du `brain-arbre` qu'on vient de faire valider, avec leur critère. **Sans les compter** — un décompte écrit dans une note est faux dès la note suivante. Un dossier qui a déjà une carte se relie ; les autres restent en texte simple (un lien vers une note inexistante est un lien cassé) |
| `Accueil` · 3ᵉ puce et ligne de fin | le régime | « les dossiers naissent de la matière, jamais d'avance » au présent, sans « le premier » ; la ligne de fin (« la suite s'écrit à la première vraie note ») saute — il y a déjà des notes |
| `Taxonomie` · valeurs des trois axes | **réponse 2** pour `domaine/` | **tous les axes de la mesure b**, `tech/` et `client/` compris — voir le point suivant, c'est le seul endroit du document où l'inférence contredit l'amorce |
| `Taxonomie` · « Deux axes non amorcés » | le régime | **section supprimée** : dans ce coffre, ces axes sont déjà semés et se lisent dans la mesure b |
| `Taxonomie` · callout d'ouverture | le régime | « Amorce à trois axes, faite pour grossir » devient un relevé : ce fichier consigne les axes **déjà en usage** dans ce coffre, et il continue de grossir à l'usage |
| `Taxonomie` et `Conventions du coffre` · uplink `← [[Accueil]]` | le régime | **le nom réel de la carte d'accueil** — celle que le glob `_MOC/Accueil*.md` a trouvée, ou celle qu'on vient d'écrire. Écrit littéralement, `[[Accueil]]` est un **lien cassé** dans un coffre dont la carte s'appelle « Accueil du coffre » sans porter l'alias, et le lint le signalera |
| Les trois notes · `tags:` du frontmatter | les valeurs universelles de l'amorce | les valeurs **mesurées** les plus proches (`type/convention`, `statut/reference`, `type/moc` si le coffre les emploie). Si aucune ne convient, la valeur retenue s'ajoute au fichier taxonomie **dans le même geste** — sans quoi le premier lint signalera les notes que `setup` vient d'écrire |

La commande qui alimente `## En ce moment` :

```bash
cd "$VAULT_BRAIN_PATH" && find . -name '*.md' \
  -not -path './_meta/*' -not -path './_Inbox/*' -not -path './.trash/*' -not -path './.obsidian/*' -print0 \
  | xargs -0 grep -lE '^[[:space:]]*-[[:space:]]*statut/en-cours$' 2>/dev/null | sed 's|^\./||'
```

Reprends ce qu'elle retourne, sans trier au jugé. Si la liste est longue (plus d'une quinzaine), ne la coupe pas : c'est une mesure à **signaler** à l'utilisateur — des `statut/en-cours` oubliés, que le rapport complet listera d'ailleurs en « Actifs perimes ».

### `tech/` et `client/` : semés en inférence, jamais en amorce

Le § 5 interdit d'amorcer une valeur `tech/` ou `client/`, et le gabarit du § 4 porte une section qui le dit. **En inférence, c'est l'inverse : elles s'écrivent toutes.** La contradiction n'est qu'apparente, et le motif est celui de la taxonomie à deux étages — une **feuille dont la réalité est démontrable** s'ajoute directement :

- En amorce, une valeur `tech/` serait une **devinette** sur le métier de quelqu'un qui n'a rien écrit.
- En inférence, la même valeur est **démontrée par les 21 notes qui la portent déjà**. Ce n'est plus une hypothèse, c'est un relevé.

Et le lint tranche de toute façon : un fichier taxonomie qui omet une valeur déjà en usage fait signaler **toutes** les notes qui la portent comme « ne figure pas au fichier taxonomie ». Vingt et un faux positifs au premier lint, dans un chantier dont le but est de supprimer ce bruit exactement. **Écris tous les axes mesurés**, en gardant à l'esprit que la mesure b est brute : les valeurs citées en exemple dans une note de convention y remontent aussi, et c'est à la validation de l'utilisateur — qui voit le fichier entier — de les écarter.

Puis rends la proposition **complète et lisible d'un coup** — le `Conventions du coffre.md` entier, prose substituée et deux blocs remplis, pas un résumé de ses valeurs. Demande validation, applique les corrections.

### Éprouver le candidat avant qu'il ne s'applique

Ce fichier n'est pas une note de plus : dès qu'il existe, il **change le comportement de la skill et du lint sur tout le coffre**. L'écrire pour voir ce qu'il fait, c'est faire l'essai sur la mémoire de travail de quelqu'un. Deux contrôles, dans cet ordre, **avant** d'écrire quoi que ce soit dans le coffre.

**1. Éprouver les blocs machine hors du coffre.** Écris le candidat dans un fichier temporaire, puis monte un coffre-sonde qui ne contient que lui :

```bash
PROBE=$(mktemp -d "${TMPDIR:-/tmp}/vault-brain-probe.XXXXXX") && mkdir -p "$PROBE/Conventions" \
  && cp "<le candidat, écrit hors du coffre>" "$PROBE/Conventions/Conventions du coffre.md" \
  && VAULT_BRAIN_PATH="$PROBE" bash "<chemin du lint>" --conf; rm -rf "$PROBE"
```

`--conf` y lit exactement ce que le vrai coffre lirait. Attendu : les cinq clés en `(coffre)`, et une ligne `arbre=` par dossier. Une clé en `(defaut)` ou une ligne d'arbre manquante, c'est une tabulation ou une clôture de bloc à corriger — **pendant que le fichier n'existe encore nulle part**. Instantané, aucun risque : la sonde est un dossier temporaire, le coffre n'est pas touché.

**2. Prendre la mesure d'avant.** Un coffre peuplé mérite un point de comparaison :

```bash
bash "<chemin du lint>" > /tmp/lint-avant.txt 2>&1
```

Écris ensuite le fichier, relance le même rapport dans `/tmp/lint-apres.txt`, et **diffe les deux**. Les seuls écarts attendus sont ceux qu'explique la note ajoutée : un fichier de plus au décompte, une cible de lien de plus. **Toute section de constat qui bouge** — liens cassés, tags hors taxonomie, orphelines, coquilles — est un effet du fichier, à comprendre avant de le laisser en place. Sur un coffre de 78 notes le rapport complet met environ une minute : c'est un aller-retour, une fois.

Et la règle du § 9 vaut d'abord ici : **aucun fichier existant n'est écrasé.** Si `Conventions du coffre.md` est déjà là, on ne rejoue pas `setup` — on le modifie, ou on le rafraîchit.

## 3. Régime amorce — trois questions

Trois questions qu'un débutant sait réellement traiter, dans cet ordre :

1. **Ton métier, en une phrase.**
2. **Trois choses sur lesquelles tu travailles en ce moment.**
3. **Tu écris tes notes en français ou en anglais ?**

C'est tout. Ne demande ni les axes de tags, ni l'arborescence, ni la granularité : quelqu'un qui découvre la gestion de notes répond par politesse, et une réponse de politesse produit une taxonomie fausse au jour 1 — donc les coquilles vides que ce coffre existe pour éviter.

La réponse 1 donne la phrase d'ouverture de l'`Accueil`. La réponse 2 donne les valeurs de `domaine/` (§ 6) et les trois lignes du hot. La réponse 3 donne `langue`, et avec elle `nommage` (`fr` → `title-case-fr`, `en` → `title-case-en`).

## 4. Ce que `setup` écrit en régime amorce

Cinq fichiers, aucun autre. Tous datés du jour du setup.

### `_meta/hot.md`

```markdown
# Contexte chaud

Dernière révision : AAAA-MM-JJ

## État du coffre

Coffre initialisé le AAAA-MM-JJ par `/vault-brain setup` (régime amorce).
Conventions établies : [[Taxonomie & Tags Obsidian]] · [[Conventions du coffre]].
Aucun dossier métier : le premier naîtra de la première note qui a de la matière.

## En ce moment

- <sujet 1> — pas encore de note
- <sujet 2> — pas encore de note
- <sujet 3> — pas encore de note
```

La ligne **`Dernière révision : AAAA-MM-JJ`** n'est pas décorative : `lint.sh` la cherche telle quelle. Sans elle, chaque `status` affiche « derniere revision : inconnue ».

### `_meta/log.md`

```markdown
# Journal Claude

Append-only, jamais réécrit. Rotation proposée au-delà de 200 Ko.

## AAAA-MM-JJ — Initialisation

- `/vault-brain setup`, régime amorce (0 note de savoir mesurée).
- Écrits : `_meta/hot.md`, `_meta/log.md`, `Conventions/Taxonomie & Tags Obsidian.md`, `Conventions/Conventions du coffre.md`, `_MOC/Accueil.md`.
- Aucun dossier métier créé, `brain-arbre` laissé vide.
```

### `Conventions/Taxonomie & Tags Obsidian.md`

**Le nom exact compte.** `lint.sh` cherche cette chaîne en dur, à deux endroits. Un fichier nommé autrement — `Taxonomie & Tags.md`, `Tags.md` — laisse le lint annoncer `TAXONOMIE INTROUVABLE` et abandonner tout le contrôle des tags : le coffre a l'air installé et n'a plus de garde-fou.

```markdown
---
title: "Taxonomie & Tags Obsidian"
aliases:
  - Taxonomie
  - Tags
date: AAAA-MM-JJ
tags:
  - type/convention
  - statut/reference
---

> [!info] Le référentiel des tags de ce coffre : c'est lui qui fait foi, pas l'usage. Amorce à trois axes, faite pour grossir. Voir aussi [[Conventions du coffre]].

# Taxonomie & Tags

← [[Accueil]]

## Système de tags

Tags **en minuscules, sans accent, en kebab-case**, avec `/` pour la hiérarchie. Un seul tag `statut/` par note.

- **type/** — nature de la note : `moc` `note` `projet` `spec` `guide` `reference` `idee` `convention` `livrable`
- **domaine/** — sujet : `<valeur 1>` `<valeur 2>` `<valeur 3>`
- **statut/** — avancement, un seul par note : `idee` `cadrage` `en-cours` `a-faire` `fait` `bloque` `reference`

## Deux axes non amorcés

Les technologies et les clients ne s'inventent pas d'avance : ce sont des **feuilles**, elles naissent de la note qui les démontre. Le jour où une note parle vraiment d'une techno ou d'un client, la ligne correspondante s'ajoute ici, et l'ajout part au log.

## Comment ce fichier évolue

Une valeur utilisée dans une note sans figurer ici est une valeur invisible : le lint la signalera. La règle est donc simple — **on ajoute ici d'abord, on tague ensuite**.
```

⚠️ Les trois lignes d'axes ont une **forme lue par le script** : elles commencent par `- **<axe>/**` en début de ligne, et **chaque valeur est entre backticks**. Toute autre mise en forme (un tableau, une liste imbriquée, des valeurs en gras) rend l'axe invisible au lint, qui déclarera alors inconnus tous les tags de cet axe. Ne mets rien d'autre entre backticks sur ces trois lignes : tout ce qui y est backtické devient une valeur admise.

### `Conventions/Conventions du coffre.md`

`brain-conf` **renseigné**, `brain-arbre` **vide** — il n'y a aucun dossier métier à décrire (§ 5).

`````markdown
---
title: "Conventions du coffre"
aliases:
  - Conventions
date: AAAA-MM-JJ
tags:
  - type/convention
  - statut/reference
---

> [!info] Ce que Claude doit savoir pour écrire ici sans plaquer les conventions d'un autre coffre : où ranger, comment nommer, à quelle taille découper, qui tranche. Les deux blocs de fin sont lus par le lint. Voir aussi [[Taxonomie & Tags Obsidian]].

# Conventions du coffre

← [[Accueil]]

## Arbre de placement

Aucun dossier métier n'existe encore, et c'est voulu : le premier naîtra de la première note qui a de la matière pour le remplir. Le bloc `brain-arbre` est vide et gagne **une ligne à chaque dossier créé** — chemin, critère, drapeaux.

## Nommage

Les notes se nomment en **Title Case**, dans la langue du coffre, séparateur tiret cadratin : `Guide — Sujet`. Pas de slug en kebab-case. Le contrôle est actif : à chaque écriture, le lint signale un nom qui y déroge (le rapport complet, lui, ne contrôle pas le nommage).

## Granularité

`substantielle` : une note bien placée qui dit tout du sujet, plutôt que quinze fragments à relier. Révisable à l'usage.

## Régime d'arbitrage

`assiste` : sur un ajout structurant, Claude tranche et **consigne sa décision datée** ci-dessous plutôt que de renvoyer la question. Une feuille démontrable (`tech/`, `client/`) s'ajoute directement à la taxonomie, dans les deux régimes.

## Décisions de structure

*(une ligne datée par décision structurante — vide au jour de l'installation)*

## Blocs machine

```brain-conf
nommage	title-case-fr
nommage-controle	on
granularite	substantielle
arbitrage	assiste
langue	fr
```

```brain-arbre
```
`````

Trois pièges de ces blocs, chacun silencieux :

- **Les séparateurs sont de vraies tabulations**, pas des espaces. Le parseur ne retient que les lignes au bon nombre de champs tabulés (2 pour `brain-conf` ; 2 ou 3 pour `brain-arbre`) et **ignore les autres sans rien dire**. Vérification : `cat -A` doit montrer `^I` entre les colonnes.
- **Chaque bloc se referme** par une ligne ne contenant que ```` ``` ````. Un bloc laissé ouvert avale tout le texte qui suit ; le lint l'écrit sur `stderr`, mais seulement là.
- **Les valeurs admises sont closes** : `nommage` ∈ {`title-case-fr`, `title-case-en`, `libre`} · `nommage-controle` ∈ {`on`, `off`} · `granularite` ∈ {`substantielle`, `atomique`} · `arbitrage` ∈ {`expert`, `assiste`} · `langue` ∈ {`fr`, `en`}. Une valeur hors liste n'est pas rejetée, elle est **prise telle quelle** et ne correspond à rien.

Contrôle immédiat, à faire avant de passer à la suite :

```bash
bash "<chemin du lint>" --conf
```

Attendu, ligne à ligne : chaque clé suivie de sa valeur et de la mention `(coffre)`. Une clé marquée `(defaut)` signifie que sa ligne n'a pas été lue — tabulation manquante, faute de frappe dans la clé, ou bloc mal fermé.

### `_MOC/Accueil.md`

```markdown
---
title: "Accueil"
aliases:
  - Home
  - Index
date: AAAA-MM-JJ
tags:
  - type/moc
---

# Accueil

<la phrase de métier, réponse 1 — ses mots tels qu'ils ont été donnés, capitale initiale et point final ajoutés>

## Conventions

- [[Taxonomie & Tags Obsidian]] — les tags de ce coffre et leur signification
- [[Conventions du coffre]] — où ranger, comment nommer, qui tranche

## En ce moment

- <sujet 1>
- <sujet 2>
- <sujet 3>

Ces trois sujets sont en texte simple, sans lien : aucune note ne les porte encore.

## Comment ce coffre fonctionne

- **Les cartes de `_MOC/` sont l'index.** Pas d'`index.md` tenu à la main : il devient faux dès la deuxième note.
- **Chaque note porte des tags** (`type/`, `domaine/`, un seul `statut/`) et se relie à ses voisines par des `[[wikilinks]]`.
- **Les dossiers naissent de la matière**, jamais d'avance : le premier dossier apparaîtra avec la première note qui le remplit.
- **`_meta/` est l'espace de Claude** : `hot.md`, qu'il relit au démarrage de chaque session, et `log.md`, où il consigne ce qu'il a fait. Ces deux fichiers ne sont pas des notes ; ils ne se rangent pas et ne se citent pas.

La suite ne s'écrit pas ici, elle s'écrit à la première vraie note : dis à Claude ce que tu veux garder, il le rangera selon [[Conventions du coffre]].
```

**La phrase de métier se reprend, elle ne se réécrit pas — mais elle se met en forme.** Ce sont les mots de l'utilisateur : ne reformule pas, ne résume pas, n'ajoute aucun adjectif. Ajoute en revanche la **capitale initiale** et le **point final**, qu'une réponse parlée n'a presque jamais. Mesuré le 2026-08-04 : « data scientist, je travaille sur des jeux de données et des modèles » recopiée au caractère près ouvre la page d'accueil sur une minuscule, sans ponctuation. La consigne interdit la réécriture du fond, pas la typographie.

Deux points non négociables sur ce fichier :

- **Il s'appelle `Accueil…`**, même pour un coffre en anglais : le hook `SessionStart` cherche `_MOC/Accueil*.md` pour poser le pointeur de fin de contexte. `Home.md` ne serait jamais trouvé — sans erreur, sans message. L'alias `Home` du frontmatter suffit à le rendre citable en anglais.
- **Aucun `[[lien]]` vers une note qui n'existe pas.** Les trois sujets restent du texte. Un lien vers une note à venir est un lien cassé, et le lint le compte comme tel.

### Ce que le lint attend des trois notes du coffre

Des cinq fichiers, seuls les trois notes comptent pour le lint — `_meta/` est hors de son périmètre. Le rapport complet doit sortir vierge sur un coffre neuf ; trois exigences en découlent, faciles à rater :

- **`title`, `tags` et `date` dans le frontmatter des trois**, `_MOC/Accueil.md` compris. Le mode `--file` exempte les MOC de la date ; le rapport complet, non.
- **Chaque note reçoit au moins un lien entrant.** L'`Accueil` cite les deux notes de conventions, chacune d'elles porte l'uplink `← [[Accueil]]` : le triangle se referme et il n'y a aucune orpheline. Enlève un seul de ces liens et le lint signale une note perdue.
- **Aucune des trois ne descend sous 900 octets**, seuil de la coquille. Celle qui frôle le seuil est l'`Accueil` : c'est la plus courte, et sa longueur dépend de réponses qu'on ne maîtrise pas — trois sujets d'un mot et une phrase de métier brève, et elle passe dessous. **La marge vient de sa partie fixe, pas des réponses** : mesuré le 2026-08-04 sur le coffre d'essai (`wc -c` sur les trois notes), le gabarit amputé de sa quatrième puce et de sa ligne de fin sortait à 882 octets et **était signalé comme coquille**. Ces deux ajouts ne sont pas du remplissage, ce sont eux la marge — ne les coupe pas pour faire court.

## 5. Ce que `setup` n'écrit pas, et pourquoi

- **Aucun dossier métier.** Ni `Clients/`, ni `Projets/`, ni `Notes/`. Le premier dossier naît de la première vraie note, par la règle déjà en vigueur : on ne crée un dossier que quand il y a de la matière pour le remplir. Un dossier vide créé d'avance ne se remplit jamais — c'est l'anti-pattern qui a encombré le coffre précédent, et il coûte double ici : il oriente un débutant vers un rangement qu'il n'a pas choisi.
- **Pas de `_Inbox/`.** `lint.sh` gère déjà son absence, et les hooks aussi. La boîte de dépôt se crée le jour où quelqu'un veut y déposer quelque chose.
- **Aucune valeur `tech/` ni `client/`.** Ce sont des feuilles : elles naissent de la note qui les démontre. Amorcer une valeur `tech/` chez quelqu'un qui n'a pas encore écrit une ligne à ce sujet, c'est deviner son métier à sa place.
- **Aucun `domaine/` sur les notes que `setup` écrit lui-même.** Les trois valeurs de `domaine/` viennent des réponses et décrivent le travail de l'utilisateur ; une note de convention n'entre dans aucune. Inventer un `domaine/meta` pour la circonstance contredirait la ligne précédente. `type/` + `statut/` suffisent, et le lint ne réclame rien de plus.
- **Rien dans `brain-arbre`.** Un arbre pré-rempli « au cas où » est la version machine du dossier vide.

## 6. Le peuplement des trois axes

Les trois axes de l'amorce ne se peuplent pas de la même façon, et c'est la distinction qui rend l'amorce honnête :

- **`type/` et `statut/`** — valeurs **universelles, fournies par la skill**, indépendantes du métier : les listes du gabarit du § 4, à inscrire **telles quelles**. La nature d'une note (carte, spec, guide, idée…) et son avancement (idée, en cours, fait, bloqué…) ne dépendent pas de ce que fait la personne. Les lui faire inventer serait lui faire perdre du temps sur la seule partie qu'on connaît déjà.
- **`domaine/`** — le **seul** axe peuplé depuis les réponses : une valeur par sujet cité en réponse 2, dérivée **sans réinterprétation**. C'est le seul axe dont les valeurs dépendent du métier ; c'est aussi le seul que l'utilisateur reconnaîtra immédiatement comme le sien.

**La forme de la valeur ne se juge pas, elle se calcule** — trois gestes mécaniques, dans cet ordre, et rien d'autre :

1. **Accents dépliés** : `é` `è` `ê` → `e`, `à` `â` → `a`, `ô` → `o`, `ù` `û` → `u`, `ç` → `c`. Un tag accentué se tape mal et se cherche mal.
2. **Tout en minuscules.**
3. **Mots liés par des tirets** — **tous** les mots, mots-outils compris. On ne supprime rien, on ne résume pas : « de », « et », « des » restent.

« Préparation de données » donne donc `preparation-de-donnees` — jamais `preparation-donnees` (un mot supprimé, c'est déjà une réinterprétation), jamais `préparation-de-données` (accents conservés). Ce n'est pas de la coquetterie : c'est l'axe le plus employé du coffre, et la valeur écrite ici est celle que le lint exigera sur chaque note. Deux formes possibles, c'est un « tag hors taxonomie » à la première note tapée de mémoire.

## 7. La granularité n'est jamais demandée

Défaut `substantielle`, révisable à l'usage. Le motif : **un débutant n'en a pas d'opinion informée, et moins de notes vaut mieux que plus pour qui découvre.**

C'est une valeur de départ, pas un verdict : elle bascule en `atomique` d'un mot dans `brain-conf` le jour où l'usage le réclame — et ce jour-là, ce sera un choix éclairé.

## 8. La variable d'environnement, et sa vérification

`VAULT_BRAIN_PATH` est **obligatoire** : il n'existe plus aucun chemin de repli. Chez un tiers, une variable non définie doit produire une erreur immédiate, pas une recherche silencieuse dans l'arborescence de quelqu'un d'autre.

Mais les six fichiers concernés ne réagissent pas de la même façon, et il faut le savoir avant d'interpréter ce qu'on voit :

- **`lint.sh` et `find.sh`** s'arrêtent en erreur (`exit 1`) en nommant la variable et le geste à faire.
- **Le hook `SessionStart`** l'écrit au démarrage de la session, en clair, avec la ligne de `settings.json` à recopier.
- **Les trois autres hooks** — rappel de contexte, contrôle après écriture, rappel de fin de session — **se désactivent en silence** (`exit 0`, aucun message). C'est le bon design : un hook qui crierait à chaque message serait pire que le mal. Mais la conséquence est qu'**un silence n'est pas un feu vert** — rien ne distingue « le rappel n'a rien trouvé » de « le rappel ne tourne pas ». C'est exactement pour ça que la vérification ci-dessous n'est pas optionnelle.

Elle se pose dans la clé `env` de `~/.claude/settings.json` :

```json
{
  "env": {
    "VAULT_BRAIN_PATH": "/Users/<moi>/Documents/Obsidian/<MonCoffre>"
  }
}
```

- **La forme du chemin dépend du système** : `/Users/<moi>/…` sous macOS, `/home/<moi>/…` sous Linux, `C:/Users/<moi>/…` sous Windows. L'exemple ci-dessus n'en privilégie aucun — recopiez celui de votre machine, pas celui du bloc.
- **En barres obliques**, y compris sous Windows. Les contre-obliques fonctionnent mais doivent être doublées en JSON (`C:\\Users\\…`) et restent fragiles sous MSYS : inutile de propager ce format.
- **Pas de barre oblique finale**, pas de guillemets dans la valeur, pas de `~`.
- La clé `env` est lue **au démarrage de la session** : après modification, il faut en ouvrir une nouvelle.

**Vérifie qu'elle est vue avant de déclarer l'installation bonne.** Un `settings.json` correct qui n'a pas été rechargé se comporte exactement comme une variable absente.

```bash
bash "<chemin du lint>" --status
```

- Le script **répond** un bloc `=== MESURES ===` → la variable est vue, le coffre est trouvé. C'est le feu vert.
- `ERREUR : VAULT_BRAIN_PATH n'est pas definie` → la session n'a pas la variable : `settings.json` mal formé, ou session non relancée.
- `ERREUR : coffre introuvable a …` → la variable est vue, mais le chemin ne pointe pas sur un dossier. Le message affiche la valeur reçue : c'est elle qu'il faut corriger, pas le code.

- `No such file or directory` → ce n'est pas la variable, c'est le chemin du script : reprends la commande de localisation du § 1.

Une précision de terrain, payée une fois : la première ligne de la sortie, `Script : lint.sh v… — <chemin>`, dit **quel fichier a parlé** — telle copie installée, ou celle d'un repo de dev. En cas de comportement inattendu après une mise à jour, c'est la première ligne à lire, avant toute autre hypothèse.

Puis, en dernier contrôle, le rapport complet :

```bash
bash "<chemin du lint>"
```

Sur un coffre fraîchement amorcé il doit être vierge : aucun lien cassé, aucun frontmatter incomplet, aucun tag hors taxonomie, aucune orpheline, aucune coquille. Une seule ligne attendue et légitime — `Accueil` sous « Sans statut/ » : une carte de navigation n'a pas d'avancement, le lint le dit lui-même dans son intitulé. Et le bloc « Repartition » ne doit montrer que `Conventions` et `_MOC` : tout autre dossier signifie qu'un dossier métier a été créé, contre le § 5.

## 9. Ne jamais écraser un `_meta/` existant

Si `_meta/hot.md` ou `_meta/log.md` sont déjà là, **ils ne sont pas réécrits** : `hot.md` porte la mémoire de travail en cours, `log.md` est append-only par nature — écraser l'un ou l'autre efface ce que la skill existe pour garder. Propose de les **rafraîchir** : compléter le hot avec l'état du jour, ajouter une entrée au log.

La même règle vaut pour tout ce que `setup` écrit. `Conventions du coffre.md`, le fichier taxonomie et l'`Accueil` déjà présents ne sont pas remplacés : montre ce que tu ajouterais, demande, applique. Un `setup` rejoué ne doit jamais être un geste destructeur — c'est précisément la situation où il sera rejoué, par quelqu'un qui n'est pas sûr de l'avoir déjà fait.
