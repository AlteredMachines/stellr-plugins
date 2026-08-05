#!/bin/bash
# Lint du coffre — mesures brutes, zero jugement.
#
# Ce script MESURE ; Claude INTERPRETE. Il sort des sections de rapport brut que la
# skill vault-brain met en forme et arbitre (ex. : les MOC sans statut/ sont legitimes,
# une "trilogie" de notes voisines n'est pas un doublon — ce jugement n'est pas ici).
#
# Lecons codees en dur (apprises sur le coffre reel, 2026-07-27) :
#   1. Les [[liens]] se resolvent contre les FICHIERS + les ALIASES du frontmatter
#      (206 cibles pour 65 fichiers le jour de l'ecriture : sans les aliases, faux
#      positifs garantis) + les pieces jointes de _Attachments/.
#   2. Les spans `code inline` sont retires AVANT extraction des liens (un
#      `[[wikilink]]` cite en exemple dans une phrase n'est pas un lien).
#   3. Tout chiffre d'hygiene se RE-MESURE — ce script existe pour ca.
#   4. Un brouillon d'_Inbox/ et un livrable de skill ne sont pas des notes de savoir :
#      le PERIMETRE se decide en un seul endroit (bloc « Perimetre »), pas section par
#      section — sinon un traitement d'inbox reussi degrade le rapport (2026-07-28) et le
#      dénombrement compte des artefacts (82 annonces pour 77 notes, mesure du 2026-08-03).
#
# Contraintes machine : bash pur (jq absent), fins de ligne LF.
#
# Usage :
#   bash lint.sh                  rapport complet
#   bash lint.sh --status         mesures seules (pour /vault-brain status)
#   bash lint.sh --file <note>    validation d'UNE note (hook PostToolUse, a chaque ecriture)

set -u

# Identite du script — affichee par --status et en tete de chaque avertissement --file.
# Raison d'etre (2026-07-28, re-observe le 2026-08-03) : le hook execute la copie
# INSTALLEE, pas le repo de dev. Deux fichiers, meme nom, versions differentes ; sans
# cette ligne, un correctif ecrit le matin passe pour actif alors qu'il attend d'etre
# propage — « /plugin marketplace update » en marketplace (et NON un /reload-plugins, qui
# recharge l'installe sans aller chercher les commits), un remplacement de dossier en
# installation manuelle. La version se lit, le chemin dit lequel parle.
SCRIPT_VERSION="3.5 (2026-08-04)"

VAULT="${VAULT_BRAIN_PATH:-}"
HOT_BUDGET_WORDS=2000
LOG_MAX_KB=200
STALE_DAYS=30
STUB_BYTES=900
PURGE_DAYS=30

# --- days_civil <date> : jours depuis 1970-01-01, sans « date -d » ----------
# « date -d » est une extension GNU. Sur BSD (macOS) elle echoue, le repli « || echo "" »
# avale l'echec, et DEUX mesures disparaissent SANS UN MOT : les actifs perimes ne
# signalent plus aucune note datee, et la purge d'inbox ne se declenche plus pour un
# brouillon tamponne — c'est-a-dire pour tous. La panne muette est la classe de defaut
# la plus chere de ce depot ; elle ne doit pas venir d'un outil.
#
# L'arithmetique civile ci-dessous (formule days_from_civil de Howard Hinnant, awk
# POSIX) n'appelle rien : elle rend le meme nombre sur tout systeme. Elle est aussi
# plus juste que ce qu'elle remplace — « (maintenant - minuit local) / 86400 » derape
# d'un jour quand l'intervalle traverse un changement d'heure, la ou une difference de
# jours civils est exacte par construction.
#
# Rend VIDE sur tout ce qui n'est pas une date AAAA-MM-JJ (ou AAAA/MM/JJ) reellement
# existante — jour hors du mois refuse, annee bissextile comprise. Les deux appelants
# sautent alors la mesure, exactement comme ils sautaient un « date -d » en echec.
#
# « </dev/null » n'est pas decoratif : les deux appels vivent DANS une boucle
# « while read », et un awk qui lirait stdin lui mangerait ses lignes.
days_civil() {
  awk -v s="$1" 'BEGIN {
    if (split(s, a, "[-/]") != 3) exit
    if (a[1] !~ /^[0-9][0-9][0-9][0-9]$/ || a[2] !~ /^[0-9][0-9]?$/ || a[3] !~ /^[0-9][0-9]?$/) exit
    y = a[1] + 0; m = a[2] + 0; d = a[3] + 0
    if (m < 1 || m > 12) exit
    split("31 28 31 30 31 30 31 31 30 31 30 31", dim, " ")
    leap = ((y % 4 == 0 && y % 100 != 0) || y % 400 == 0)
    if (d < 1 || d > dim[m] + ((m == 2 && leap) ? 1 : 0)) exit
    if (m <= 2) { y--; m += 12 }
    era = int((y >= 0 ? y : y - 399) / 400); yoe = y - era * 400
    doy = int((153 * (m - 3) + 2) / 5) + d - 1
    doe = yoe * 365 + int(yoe / 4) - int(yoe / 100) + doy
    print era * 146097 + doe - 719468
  }' </dev/null
}

usage() {
  echo "Usage :"
  echo "  bash lint.sh                  rapport complet"
  echo "  bash lint.sh --status         mesures seules"
  echo "  bash lint.sh --file <note>    validation d'UNE note"
  echo "  bash lint.sh --conf           configuration effective du coffre"
}

MODE="${1:-full}"

# Un mode inconnu SORT EN ERREUR. Il retombait en silence sur le rapport complet : trois
# « lint.sh --file » lances contre un script trop ancien ont rendu trois rapports complets
# et deux minutes, sans un message (2026-07-28).
case "$MODE" in
  full|--status|--file|--conf) ;;
  -h|--help) usage; exit 0 ;;
  *) echo "ERREUR : mode inconnu « $MODE »." >&2; usage >&2; exit 2 ;;
esac

if [ -z "$VAULT" ]; then
  echo "ERREUR : VAULT_BRAIN_PATH n'est pas definie. Ajoute-la dans la cle \"env\" de ~/.claude/settings.json (chemin en barres obliques), puis relance une session." >&2
  exit 1
fi
if [ ! -d "$VAULT" ]; then
  echo "ERREUR : coffre introuvable a $VAULT (verifie VAULT_BRAIN_PATH dans ~/.claude/settings.json)." >&2
  exit 1
fi

WORK=$(mktemp -d "${TMPDIR:-/tmp}/vault-brain-lint.XXXXXX")
trap 'rm -rf "$WORK"' EXIT

cd "$VAULT" || exit 1

# --- Conventions du coffre (optionnel) -------------------------------------
# Le fichier fait autorite s'il existe ; absent, on degrade en NEUTRE : aucun
# arbre impose, aucun controle de nommage. Ne jamais retomber sur les conventions
# d'un autre coffre — ce serait garder le hardcode sous un autre nom.
CONF_FILE="Conventions/Conventions du coffre.md"
CONF_RAW=""
if [ -f "$CONF_FILE" ]; then
  # Chaque ligne retenue doit avoir le bon nombre de champs tabules : 2 pour
  # brain-conf (cle, valeur), 2 ou 3 pour brain-arbre (chemin, critere, drapeaux
  # facultatifs). Toute autre ligne est ignoree, jamais reemise — sinon du texte
  # libre suivant une fence oubliee ressort comme de fausses entrees.
  # Un bloc jamais referme avant la fin du fichier est signale sur stderr : le
  # lint avertit, il ne bloque pas (meme doctrine que le mode inconnu plus haut).
  CONF_RAW=$(awk -v f="$CONF_FILE" '
    BEGIN { FS="\t" }
    /^```brain-conf$/  { mode="conf";  fence="brain-conf";  next }
    /^```brain-arbre$/ { mode="arbre"; fence="brain-arbre"; next }
    /^```/              { mode="";      fence="";            next }
    mode=="conf"  && NF==2            { print "conf\t" $0;  next }
    mode=="arbre" && (NF==2 || NF==3) { print "arbre\t" $0; next }
    END {
      if (mode != "") {
        printf "AVERTISSEMENT lint.sh : le bloc %s de %s reste ouvert (aucune ligne de fermeture ``` avant la fin du fichier) — tout le texte suivant a ete ignore. Ajoute une ligne contenant seulement ``` juste apres la derniere entree du bloc.\n", fence, f > "/dev/stderr"
      }
    }
  ' "$CONF_FILE")
fi

# --- Les cinq cles, lues UNE fois ------------------------------------------
# L'ancien conf_get spawnait un awk PAR CLE : 3 a chaque ecriture (mode --file), 4 en
# --status, 10 en --conf. Sous MSYS le cout d'un spawn domine tout le reste, et le mode
# --file — qui tourne a chaque ecriture et doit rester court — y perdait
# 16 %. CONF_RAW est deja en memoire : il se parcourt ici UNE fois et les points d'appel
# lisent des variables. Meme semantique qu'avant : la PREMIERE occurrence d'une cle gagne,
# une ligne absente laisse la variable non definie.
#
# ⚠️ TAB est calcule AVANT la boucle, jamais dans la condition du while. Un prefixe
# d'affectation y est reevalue A CHAQUE ITERATION : « while IFS="$(printf '\t')" read »
# forke une fois PAR LIGNE, soit N+1 substitutions la ou une seule suffit. Mesure du
# 04-08 sur les 13 lignes du coffre reel, 10 repetitions : 211 ms dans la condition,
# 16 ms hoiste. Le fork n'avait pas ete supprime, il avait ete deplace « par cle » vers
# « par ligne » — et le commentaire qui disait « sans fork » etait faux.
TAB=$(printf '\t')
while IFS="$TAB" read -r kind key val; do
  [ "$kind" = "conf" ] || continue
  case "$key" in ''|*[!a-z0-9-]*) continue ;; esac   # nom de cle sain = nom de variable sain
  var="CONF_${key//-/_}"
  [ -n "${!var+x}" ] && continue
  printf -v "$var" '%s' "$val"
done <<EOF
$CONF_RAW
EOF

# Les cinq defauts sont NEUTRES et vivent ICI, a un seul endroit (ils etaient dupliques
# entre --conf et --status). Jamais les conventions d'un autre coffre : ce serait garder
# le hardcode sous un autre nom. Une cle presente mais vide retombe sur le defaut ;
# sa SOURCE reste « coffre », la ligne ayant bien ete lue.
NOMMAGE="${CONF_nommage:-libre}"
NOMMAGE_CONTROLE="${CONF_nommage_controle:-off}"
GRANULARITE="${CONF_granularite:-substantielle}"
ARBITRAGE="${CONF_arbitrage:-expert}"
LANGUE="${CONF_langue:-fr}"

# conf_line <cle> <valeur effective> — la ligne de --conf, avec sa provenance. Facade
# sans fork : elle imprime elle-meme au lieu d'etre appelee en substitution de commande
# (une substitution est un fork, c'est justement ce qu'on vient de supprimer).
conf_line() {
  var="CONF_${1//-/_}"
  if [ -n "${!var+x}" ]; then echo "$1=$2 (coffre)"; else echo "$1=$2 (defaut)"; fi
}

if [ "$MODE" = "--conf" ]; then
  conf_line nommage          "$NOMMAGE"
  conf_line nommage-controle "$NOMMAGE_CONTROLE"
  conf_line granularite      "$GRANULARITE"
  conf_line arbitrage        "$ARBITRAGE"
  conf_line langue           "$LANGUE"
  # Les lignes d'arbre sortent TRIEES par longueur de chemin decroissante. La regle
  # « la ligne la plus specifique gagne » (references/conventions.md, references/setup.md)
  # etait purement doctrinale ; ce tri la rend mecanique — la premiere correspondance est
  # desormais la bonne, au lieu de dependre de l'ordre de saisie d'un fichier edite a la
  # main. Cas type : Projets/ et Projets/Entretiens/ cohabitent, et seul le second porte
  # « confirmer ». Tri STABLE (-s) : a longueur egale, l'ordre du fichier est conserve.
  printf '%s\n' "$CONF_RAW" \
    | awk -F'\t' '$1=="arbre" { print length($2) "\t" "arbre=" $2 "|" $3 "|" $4 }' \
    | sort -k1,1nr -s | cut -f2-
  exit 0
fi

# ---------- Mode --file : validation d'UNE note (hook PostToolUse) ----------
# Tourne a CHAQUE ecriture dans le coffre : il doit rester court — mesure le 04-08 sur un
# coffre de 78 notes, ~1 s, domine par la construction des cibles de liens et non par la
# lecture des conventions. D'ou le seul
# ecart avec le rapport complet — les cibles de liens sont construites par UN SEUL passage
# awk (un fork) la ou le mode complet en fait un par note : sous MSYS, 68 forks coutent
# des secondes, un seul en coute une fraction. Meme resolution (fichiers + aliases +
# pieces jointes), meme lecon codee en dur : sans les aliases, faux positifs garantis.
#
# Ce mode AVERTIT, il n'interdit rien : le jugement (une MOC n'a pas de statut/, une note
# de doc peut n'avoir pas de date) reste a Claude, comme pour le rapport complet.
if [ "$MODE" = "--file" ]; then
  RAW="${2:-}"
  [ -n "$RAW" ] || { echo "usage : lint.sh --file <chemin de la note>" >&2; exit 1; }

  # Normalisation : antislashes Windows -> slashes, chemin absolu -> relatif au coffre.
  # TOUJOURS normaliser d'abord : tester l'existence avant le retrait du prefixe laissait
  # passer les chemins absolus (ils existent aussi tels quels), et les filtres _meta/,
  # _Inbox/ etc. qui suivent sont ecrits en relatif — ils ne matchaient plus.
  REL=$(printf '%s' "$RAW" | tr '\\' '/')
  VSLASH=$(printf '%s' "$VAULT" | tr '\\' '/'); VSLASH="${VSLASH%/}"
  cand="${REL#"$VSLASH"/}"
  if [ "$cand" = "$REL" ]; then
    # repli : lettre de lecteur en casse differente (E: vs e:) sous Windows
    lv=$(printf '%s' "$VSLASH" | tr 'A-Z' 'a-z')
    lr=$(printf '%s' "$REL" | tr 'A-Z' 'a-z')
    case "$lr" in "$lv"/*) cand="${REL:$(( ${#VSLASH} + 1 ))}" ;; esac
  fi
  REL="${cand#./}"

  # Silences deliberes : hors coffre, hors .md, espaces techniques — et _Inbox/, qui
  # accueille des BROUILLONS bruts par destination : les linter serait du bruit pur.
  case "$REL" in /*|[A-Za-z]:/*) exit 0 ;; esac   # absolu non resolu = hors coffre
  # Ici le chemin est relatif AU COFFRE. S'il n'y designe rien, c'est une meprise
  # d'invocation — typiquement un chemin relatif au dossier courant de la session. Le
  # taire rendait la commande INERTE : sortie vide, exit 0, indiscernable d'un succes.
  # Le hook n'en souffrait pas (il passe toujours l'absolu), mais quatre verifications
  # de plan ont ainsi couru sur un silence pris pour un feu vert (2026-08-04).
  if [ ! -f "$REL" ]; then
    echo "ERREUR : « $RAW » n'est pas un fichier du coffre ($VAULT). Donne le chemin absolu, ou un chemin relatif A LA RACINE DU COFFRE." >&2
    exit 1
  fi
  case "$REL" in *.md) ;; *) exit 0 ;; esac
  case "$REL" in
    _meta/*|.trash/*|.obsidian/*|_Inbox/*) exit 0 ;;
  esac

  NOTE=$(basename "$REL" .md)
  : > "$WORK/out.txt"

  # Tags extraits d'abord : ils decident des exemptions. Une carte de navigation n'a
  # legitimement ni statut/, ni date, ni callout d'ouverture — c'est le faux positif
  # connu n°1 du lint complet ; le repeter a chaque ecriture de MOC serait du bruit.
  awk '
    NR==1 && $0!="---" { exit }
    NR>1  && $0=="---" { exit }
    /^tags:/ { intag=1
      if ($0 ~ /\[/) { line=$0; sub(/^tags:[[:space:]]*\[/,"",line); sub(/\].*$/,"",line)
        m=split(line,a,","); for(i=1;i<=m;i++){gsub(/^[[:space:]]+|[[:space:]]+$/,"",a[i]); if(a[i]!="") print a[i]} intag=0 }
      next }
    intag && /^[[:space:]]*-[[:space:]]/ { v=$0; sub(/^[[:space:]]*-[[:space:]]*/,"",v); gsub(/[[:space:]]+$/,"",v); if(v!="") print v; next }
    intag && /^[^[:space:]-]/ { intag=0 }
  ' "$REL" > "$WORK/note_tags.txt"

  IS_MOC=0
  grep -q '^type/moc$' "$WORK/note_tags.txt" && IS_MOC=1
  case "$REL" in _MOC/*) IS_MOC=1 ;; esac

  # Meme logique d'exemption que les MOC, pour les LIVRABLES de skills deposes dans
  # Output-<skill>/ : ce sont des notes du coffre par commodite de lecture dans
  # Obsidian, pas des notes de savoir.
  # Leur nom est un IDENTIFIANT MACHINE impose par la skill qui les ecrit
  # (« <sujet>-<date>-v<N> »), et le suffixe -v{N} est precisement ce qui
  # garantit qu'un re-run cree une version au lieu d'ecraser la precedente. Imposer
  # le Title Case casserait ce versionnage : c'est la convention du coffre qui cede
  # ici, parce que l'autre porte une garantie de non-perte.
  # SEUL le nommage est exempte. Frontmatter, rattachement, liens casses et secrets
  # restent controles — un livrable mal relie reste une note perdue.
  IS_LIVRABLE=0
  grep -q '^type/livrable$' "$WORK/note_tags.txt" && IS_LIVRABLE=1
  case "$REL" in Output-*/*) IS_LIVRABLE=1 ;; esac

  # 1. Nommage — controle et style pilotes par les conventions du coffre.
  #    « nommage-controle: off » eteint la regle ; le style ne change que le message.
  if [ "$IS_LIVRABLE" -eq 0 ] && [ "$NOMMAGE_CONTROLE" = "on" ]; then
    case "$NOMMAGE" in
      title-case-en) EXEMPLE="« Guide — Subject »" ;;
      *)             EXEMPLE="« Guide — Sujet »" ;;
    esac
    case "$NOTE" in
      *\ *) ;;
      *-*) echo "NOMMAGE : « $NOTE » ressemble a un slug kebab-case. Les notes se nomment en Title Case avec tiret cadratin ($EXEMPLE)." >> "$WORK/out.txt" ;;
    esac
  fi

  # 2. Frontmatter — title et tags obligatoires, date recommandee.
  if [ "$(head -1 "$REL")" != "---" ]; then
    echo "FRONTMATTER : absent. title et tags sont obligatoires (gabarit : references/conventions.md)." >> "$WORK/out.txt"
  else
    fm=$(awk 'NR>1 && $0=="---"{exit} NR>1{print}' "$REL")
    printf '%s\n' "$fm" | grep -q '^title:' || echo "FRONTMATTER : « title » manquant (obligatoire)." >> "$WORK/out.txt"
    printf '%s\n' "$fm" | grep -q '^tags:'  || echo "FRONTMATTER : « tags » manquant (obligatoire)." >> "$WORK/out.txt"
    [ "$IS_MOC" -eq 1 ] || printf '%s\n' "$fm" | grep -q '^date:' \
      || echo "FRONTMATTER : « date » manquante (recommandee, AAAA-MM-JJ)." >> "$WORK/out.txt"
  fi

  # 3. Tags — un seul statut/, un type/, valeurs presentes au fichier taxonomie.
  n_statut=$(grep -c '^statut/' "$WORK/note_tags.txt" || true)
  [ "${n_statut:-0}" -gt 1 ] && echo "TAGS : $n_statut tags statut/ sur cette note — il en faut UN SEUL." >> "$WORK/out.txt"
  grep -q '^type/' "$WORK/note_tags.txt" || echo "TAGS : aucun type/ — la nature de la note doit etre taggee." >> "$WORK/out.txt"

  TAXO="Conventions/Taxonomie & Tags Obsidian.md"
  if [ -f "$TAXO" ]; then
    : > "$WORK/valid_tags.txt"
    for axis in type domaine tech statut client; do
      grep -E "^\- \*\*$axis/\*\*" "$TAXO" | grep -o '`[^`]*`' | tr -d '`' \
        | while IFS= read -r v; do echo "$axis/$v"; done >> "$WORK/valid_tags.txt"
    done
    # Le sort de l'etage STRUCTURANT depend du regime declare par le coffre. Sans ce
    # test, un coffre en « arbitrage: assiste » se verrait imprimer l'inverse de sa
    # propre configuration a chaque tag inconnu — la cle ne serait qu'un affichage.
    if [ "$ARBITRAGE" = "assiste" ]; then
      ARBITRAGE_MSG="Axe ou valeur structurante : tranche, puis consigne la decision datee dans « Decisions de structure » de $CONF_FILE."
    else
      ARBITRAGE_MSG="Axe ou valeur structurante : propose, ne tranche pas."
    fi
    while IFS= read -r t; do
      [ -n "$t" ] || continue
      grep -Fxq "$t" "$WORK/valid_tags.txt" \
        || echo "TAXONOMIE : « $t » ne figure pas au fichier taxonomie. Feuille tech/ ou client/ demontrable : ajoute-la au fichier + une ligne de log. $ARBITRAGE_MSG" >> "$WORK/out.txt"
    done < "$WORK/note_tags.txt"
  fi

  # 4. Liens sortants — resolus contre fichiers + aliases + pieces jointes, code inline retire.
  find . -name '*.md' -not -path './_meta/*' -not -path './.trash/*' -not -path './.obsidian/*' -print0 2>/dev/null \
    | xargs -0 awk '
        FNR==1 { n=split(FILENAME,p,"/"); b=p[n]; sub(/\.md$/,"",b); print b
                 fm=($0=="---")?1:0; inal=0; next }
        fm && $0=="---" { fm=0; inal=0; next }
        !fm { next }
        /^aliases:/ { inal=1
          if ($0 ~ /\[/) { line=$0; sub(/^aliases:[[:space:]]*\[/,"",line); sub(/\].*$/,"",line)
            m=split(line,a,","); for(i=1;i<=m;i++){gsub(/^[[:space:]"\047]+|[[:space:]"\047]+$/,"",a[i]); if(a[i]!="") print a[i]} inal=0 }
          next }
        inal && /^[[:space:]]*-[[:space:]]/ { v=$0; sub(/^[[:space:]]*-[[:space:]]*/,"",v); gsub(/^["\047]|["\047]$/,"",v); gsub(/[[:space:]]+$/,"",v); if(v!="") print v; next }
        inal && /^[^[:space:]]/ { inal=0 }
      ' > "$WORK/targets.txt" 2>/dev/null
  [ -d "_Attachments" ] && find _Attachments -type f -exec basename {} \; >> "$WORK/targets.txt"
  sort -u "$WORK/targets.txt" -o "$WORK/targets.txt"

  sed 's/`[^`]*`//g' "$REL" | grep -o '\[\[[^]]*\]\]' | while IFS= read -r l; do
    t="${l#[[}"; t="${t%]]}"; t="${t%%|*}"; t="${t%%#*}"
    t="${t%"${t##*[![:space:]]}"}"
    [ -n "$t" ] || continue
    grep -Fxq "$t" "$WORK/targets.txt" \
      || echo "LIEN CASSE : [[$t]] ne resout ni vers une note, ni vers un alias, ni vers une piece jointe." >> "$WORK/out.txt"
  done

  # 5. Rattachement et gabarit — une note qu'aucune carte n'atteint est une note perdue.
  sed 's/`[^`]*`//g' "$REL" | grep -q '\[\[' \
    || echo "RATTACHEMENT : aucun wikilink sortant. Pose l'uplink « ← [[Parent]] », relie les notes voisines, et ajoute la note a son MOC ou a son hub." >> "$WORK/out.txt"
  [ "$IS_MOC" -eq 1 ] || grep -q '^> \[!' "$REL" \
    || echo "GABARIT : pas de callout en tete. Le gabarit ouvre par « > [!info] » qui dit pourquoi la note existe et vers quoi elle relie." >> "$WORK/out.txt"

  # 6. Secrets — jamais la valeur, seulement quoi et ou.
  if grep -InE '(sk-[A-Za-z0-9]{16,}|ghp_[A-Za-z0-9]{20,}|xox[baprs]-|AKIA[0-9A-Z]{16}|password[[:space:]]*[:=][[:space:]]*[^ <]{6,}|api[_-]?key[[:space:]]*[:=][[:space:]]*[A-Za-z0-9_-]{12,}|postgres(ql)?://[^ )]*:[^ )@]*@)' \
       "$REL" > "$WORK/sec.txt" 2>/dev/null; then
    while IFS= read -r s; do
      [ -n "$s" ] || continue
      echo "SECRET EN CLAIR : ligne ${s%%:*}. Ne jamais ecrire la valeur d'un secret — seulement quoi et ou (un gestionnaire de mots de passe, un hebergeur...)." >> "$WORK/out.txt"
    done < "$WORK/sec.txt"
  fi

  if [ -s "$WORK/out.txt" ]; then
    echo "vault-brain [lint.sh v$SCRIPT_VERSION] — controle de « $NOTE » ($REL) :"
    sed 's/^/  - /' "$WORK/out.txt"
    echo "Corrige ce qui est fautif. Ce qui est legitime se dit et se passe : une MOC ou une note-hub n'a pas de statut/, une note de doc peut n'avoir pas de date."
  fi
  exit 0
fi

# ---------- Perimetre ----------
# LE seul endroit ou se decide ce qu'est une note du coffre. Trois familles :
#
#   all.txt        tout le .md hors espaces techniques. Sert UNIQUEMENT a construire les
#                  CIBLES de liens : un brouillon ou un livrable reste une cible de
#                  wikilink parfaitement legitime — l'exclure fabriquerait des liens
#                  casses imaginaires.
#   notes.txt      le perimetre d'hygiene et de denombrement. _Inbox/ en est retire
#                  (racine ET Traite/) : ce sont des depots bruts par destination, le mode
#                  --file les ignore deja. Les y laisser faisait DEGRADER le rapport par un
#                  traitement d'inbox reussi — l'archive tamponnee remontait en orpheline,
#                  sans type/ et sans frontmatter (2026-07-28).
#   livrables.txt  les notes de Output-<skill>/ : notes par commodite de lecture, artefacts
#                  DATES. Comptees a part du savoir, et exemptees de la peremption — un
#                  livrable ne se met jamais a jour, il se re-produit en v{N+1} ; le
#                  signaler « actif perime » a 30 jours est un faux positif garanti.
#                  Tout le reste leur reste applique : un livrable qu'aucune carte
#                  n'atteint est une note perdue.
find . -name '*.md' \
  -not -path './_meta/*' -not -path './.trash/*' -not -path './.obsidian/*' \
  | sort > "$WORK/all.txt"
grep -v '^\./_Inbox/' "$WORK/all.txt" > "$WORK/notes.txt" || true
grep '^\./Output-' "$WORK/notes.txt" > "$WORK/livrables.txt" || true
NOTES_COUNT=$(wc -l < "$WORK/notes.txt" | tr -d ' ')
LIVRABLES_COUNT=$(wc -l < "$WORK/livrables.txt" | tr -d ' ')
SAVOIR_COUNT=$(( NOTES_COUNT - LIVRABLES_COUNT ))

is_livrable() { grep -Fxq "$1" "$WORK/livrables.txt"; }

HOT="_meta/hot.md"; LOG="_meta/log.md"
hot_words=0; [ -f "$HOT" ] && hot_words=$(wc -w < "$HOT" | tr -d ' ')
log_kb=0;    [ -f "$LOG" ] && log_kb=$(( $(wc -c < "$LOG") / 1024 ))
hot_rev=""
[ -f "$HOT" ] && hot_rev=$(grep -o 'Dernière révision : [0-9-]*' "$HOT" | head -1 | grep -o '[0-9-]*$' || true)

inbox_pending=0
[ -d "_Inbox" ] && inbox_pending=$(find _Inbox -maxdepth 1 -name '*.md' \
  ! -name 'À propos*' ! -name 'A propos*' 2>/dev/null | wc -l | tr -d ' ')

# Purgeables : tampon frontmatter "traite:" fait foi, repli mtime si absent.
: > "$WORK/purgeable.txt"
traite_dir=$(find _Inbox -maxdepth 1 -type d -name 'Trait*' 2>/dev/null | head -1)
# Le jour courant passe par la MEME formule que les dates lues : « date +%Y-%m-%d » est
# POSIX, et melanger deux sources reviendrait a comparer deux unites differentes.
TODAY_DAYS=$(days_civil "$(date +%Y-%m-%d)")
[ -n "$TODAY_DAYS" ] || { echo "ERREUR : date du jour illisible (date +%Y-%m-%d)." >&2; exit 1; }
if [ -n "$traite_dir" ]; then
  while IFS= read -r f; do
    [ -n "$f" ] || continue
    stamp=$(awk 'NR==1&&$0!="---"{exit} NR>1&&$0=="---"{exit} /^traite:/{print $2; exit}' "$f")
    age_ok=""
    # Le repli mtime couvre le tampon ABSENT *et* le tampon ILLISIBLE. Mesure du
    # 05-08 : la forme precedente ne repliait que sur l'absence, donc un « traite:
    # pas-une-date » faisait disparaitre le brouillon de la purge — sans message,
    # sans repli, definitivement. Un tampon abime ne doit pas valoir un laissez-passer.
    stamp_days=""
    [ -n "$stamp" ] && stamp_days=$(days_civil "$stamp")
    if [ -n "$stamp_days" ]; then
      [ $(( TODAY_DAYS - stamp_days )) -gt "$PURGE_DAYS" ] && age_ok=1
    else
      [ -n "$(find "$f" -mtime +$PURGE_DAYS 2>/dev/null)" ] && age_ok=1
    fi
    [ -n "$age_ok" ] && echo "$f" >> "$WORK/purgeable.txt"
  done < <(find "$traite_dir" -name '*.md' 2>/dev/null)
fi
purgeable=$(wc -l < "$WORK/purgeable.txt" | tr -d ' ')

echo "=== MESURES ==="
echo "Script : lint.sh v$SCRIPT_VERSION — $0"
if [ -f "$CONF_FILE" ]; then
  echo "Conventions du coffre : $CONF_FILE (nommage=$NOMMAGE, controle=$NOMMAGE_CONTROLE, granularite=$GRANULARITE, arbitrage=$ARBITRAGE)"
else
  echo "Conventions du coffre : ABSENTES — lance /vault-brain setup pour les etablir. Controle du nommage inactif, aucun arbre de placement connu."
fi
echo "Notes de savoir : $SAVOIR_COUNT | livrables Output-*/ : $LIVRABLES_COUNT | perimetre linte : $NOTES_COUNT"
echo "Repartition (perimetre linte — _Inbox/ compte a part, plus bas) :"
# Calculee SUR le perimetre, jamais par un find independant : deux mesures separees
# finissent toujours par diverger, et c'est le total qui ment en premier.
sed 's|^\./||' "$WORK/notes.txt" | awk -F/ '{ print (NF>1 ? $1 : "(racine)") }' \
  | sort | uniq -c | sort -rn | while read -r n d; do echo "  $d : $n"; done
echo "hot.md : $hot_words mots (budget $HOT_BUDGET_WORDS)$( [ "$hot_words" -gt "$HOT_BUDGET_WORDS" ] && echo ' [DEPASSEMENT]' ) — derniere revision : ${hot_rev:-inconnue}"
echo "log.md : $log_kb Ko (rotation a $LOG_MAX_KB)$( [ "$log_kb" -gt "$LOG_MAX_KB" ] && echo ' [ROTATION A PROPOSER]' )"
echo "_Inbox : $inbox_pending en attente | Traite purgeable >$PURGE_DAYS j : $purgeable"
if [ "$purgeable" -gt 0 ]; then sed 's/^/  purge -> .trash : /' "$WORK/purgeable.txt"; fi

if [ "$MODE" = "--status" ]; then
  echo ""
  echo "=== STATUTS (frontmatter) ==="
  # Sur le perimetre linte, jamais sur un grep -r du coffre entier : avec -h le chemin
  # n'est plus imprime, donc le « grep -v _meta » qui suivait ne filtrait rien — la
  # repartition comptait les statuts cites dans le hot et dans le log.
  tr '\n' '\0' < "$WORK/notes.txt" \
    | xargs -0 grep -hoE '^[[:space:]]*-[[:space:]]*statut/[a-z-]+' 2>/dev/null \
    | sed 's/.*statut/statut/' | sort | uniq -c | sort -rn
  exit 0
fi

# ---------- Cibles valides : basenames + aliases + pieces jointes ----------
# Construites sur all.txt (perimetre large) et non sur notes.txt : un lien vers un
# brouillon d'_Inbox/ ou vers un livrable resout, meme si ces fichiers ne sont pas lintes.
: > "$WORK/targets.txt"
while IFS= read -r f; do
  basename "$f" .md >> "$WORK/targets.txt"
  awk '
    NR==1 && $0!="---" { exit }
    NR>1  && $0=="---" { exit }
    /^aliases:/ {
      inal=1
      if ($0 ~ /\[/) {
        line=$0; sub(/^aliases:[[:space:]]*\[/,"",line); sub(/\].*$/,"",line)
        n=split(line, arr, ",")
        for(i=1;i<=n;i++){ gsub(/^[[:space:]"'"'"']+|[[:space:]"'"'"']+$/,"",arr[i]); if(arr[i]!="") print arr[i] }
        inal=0
      }
      next
    }
    inal && /^[[:space:]]*-[[:space:]]/ { v=$0; sub(/^[[:space:]]*-[[:space:]]*/,"",v); gsub(/^["'"'"']|["'"'"']$/,"",v); print v; next }
    inal && /^[^[:space:]]/ { inal=0 }
  ' "$f" >> "$WORK/targets.txt"
done < "$WORK/all.txt"
[ -d "_Attachments" ] && find _Attachments -type f -exec basename {} \; >> "$WORK/targets.txt"
sort -u "$WORK/targets.txt" -o "$WORK/targets.txt"
TARGETS_COUNT=$(wc -l < "$WORK/targets.txt" | tr -d ' ')

# ---------- Liens : extraction (hors code inline) puis resolution ----------
: > "$WORK/links.txt"
while IFS= read -r f; do
  # retire les spans `...` avant d'extraire — un [[lien]] cite en exemple n'est pas un lien
  sed 's/`[^`]*`//g' "$f" 2>/dev/null | grep -o '\[\[[^]]*\]\]' | while IFS= read -r l; do
    t="${l#[[}"; t="${t%]]}"; t="${t%%|*}"; t="${t%%#*}"
    t="${t%"${t##*[![:space:]]}"}"
    [ -n "$t" ] && printf '%s|%s\n' "$(basename "$f" .md)" "$t" >> "$WORK/links.txt"
  done
done < "$WORK/notes.txt"
LINKS_COUNT=$(wc -l < "$WORK/links.txt" | tr -d ' ')

echo ""
echo "=== LIENS ($LINKS_COUNT liens, $TARGETS_COUNT cibles valides fichiers+aliases+attachments) ==="
echo "-- Casses --"
broken=0
while IFS='|' read -r src tgt; do
  if ! grep -Fxq "$tgt" "$WORK/targets.txt"; then
    printf '%s  ->  [[%s]]\n' "$src" "$tgt"; broken=1
  fi
done < "$WORK/links.txt" | sort | uniq -c | sort -rn
[ "$broken" -eq 0 ] && echo "(aucun)"

# ---------- Frontmatter ----------
echo ""
echo "=== FRONTMATTER (title/tags obligatoires, date recommandee) ==="
fm_issue=0
while IFS= read -r f; do
  n=$(basename "$f" .md)
  if [ "$(head -1 "$f")" != "---" ]; then echo "PAS DE FRONTMATTER : $n"; fm_issue=1; continue; fi
  fm=$(awk 'NR>1 && $0=="---"{exit} NR>1{print}' "$f")
  miss=""
  echo "$fm" | grep -q '^title:' || miss="$miss title"
  echo "$fm" | grep -q '^tags:'  || miss="$miss tags"
  echo "$fm" | grep -q '^date:'  || miss="$miss date"
  [ -n "$miss" ] && { echo "MANQUE[$miss ] : $n"; fm_issue=1; }
done < "$WORK/notes.txt"
[ "$fm_issue" -eq 0 ] && echo "(rien a signaler)"

# ---------- Tags : extraction note|tag ----------
: > "$WORK/tags.txt"
while IFS= read -r f; do
  n=$(basename "$f" .md)
  awk -v note="$n" '
    NR==1 && $0!="---" { exit }
    NR>1  && $0=="---" { exit }
    /^tags:/ { intag=1
      if ($0 ~ /\[/) { line=$0; sub(/^tags:[[:space:]]*\[/,"",line); sub(/\].*$/,"",line)
        m=split(line,a,","); for(i=1;i<=m;i++){gsub(/^[[:space:]]+|[[:space:]]+$/,"",a[i]); if(a[i]!="") print note"|"a[i]} intag=0 }
      next }
    intag && /^[[:space:]]*-[[:space:]]/ { v=$0; sub(/^[[:space:]]*-[[:space:]]*/,"",v); gsub(/[[:space:]]+$/,"",v); print note"|"v; next }
    intag && /^[^[:space:]-]/ { intag=0 }
  ' "$f" >> "$WORK/tags.txt"
done < "$WORK/notes.txt"

# ---------- Tags vs taxonomie ----------
echo ""
echo "=== TAGS HORS TAXONOMIE ==="
TAXO="Conventions/Taxonomie & Tags Obsidian.md"
if [ -f "$TAXO" ]; then
  : > "$WORK/valid_tags.txt"
  for axis in type domaine tech statut client; do
    grep -E "^\- \*\*$axis/\*\*" "$TAXO" | grep -o '`[^`]*`' | tr -d '`' \
      | while IFS= read -r v; do echo "$axis/$v"; done >> "$WORK/valid_tags.txt"
  done
  sort -u "$WORK/valid_tags.txt" -o "$WORK/valid_tags.txt"
  unknown=0
  cut -d'|' -f2 "$WORK/tags.txt" | sort -u | while IFS= read -r t; do
    if ! grep -Fxq "$t" "$WORK/valid_tags.txt"; then
      who=$(grep -F "|$t" "$WORK/tags.txt" | cut -d'|' -f1 | head -3 | paste -sd ', ' -)
      echo "INCONNU : $t  (dans : $who)"
    fi
  done
else
  echo "TAXONOMIE INTROUVABLE : $TAXO"
fi

# ---------- Statuts ----------
echo ""
echo "=== STATUTS ==="
echo "-- Plusieurs statut/ sur une meme note --"
multi=$(cut -d'|' -f1,2 "$WORK/tags.txt" | grep '|statut/' | cut -d'|' -f1 | sort | uniq -c | awk '$1>1{print "  "$0}')
[ -n "$multi" ] && echo "$multi" || echo "(aucune)"
echo "-- Sans type/ --"
no_type=0
while IFS= read -r f; do
  n=$(basename "$f" .md)
  grep -q "^$n|type/" "$WORK/tags.txt" || { echo "  $n"; no_type=1; }
done < "$WORK/notes.txt"
[ "$no_type" -eq 0 ] && echo "(aucune)"
echo "-- Sans statut/ (les MOC et hubs sont legitimes — jugement Claude) --"
while IFS= read -r f; do
  n=$(basename "$f" .md)
  grep -q "^$n|statut/" "$WORK/tags.txt" || echo "  $n"
done < "$WORK/notes.txt"
echo "-- Actifs perimes (> $STALE_DAYS j — livrables Output-*/ exclus : ils ne vieillissent pas, ils se re-produisent) --"
stale=0
while IFS= read -r f; do
  n=$(basename "$f" .md)
  is_livrable "$f" && continue
  if grep -qE "^$n\|statut/(en-cours|a-faire|bloque|cadrage)$" "$WORK/tags.txt"; then
    d=$(awk 'NR>1 && $0=="---"{exit} /^date:/{print $2; exit}' "$f")
    s=$(grep "^$n|statut/" "$WORK/tags.txt" | cut -d'|' -f2 | head -1)
    if [ -z "$d" ]; then
      echo "  [$s] date=AUCUNE — $n"; stale=1
    else
      d_days=$(days_civil "$d")
      if [ -n "$d_days" ] && [ $(( TODAY_DAYS - d_days )) -gt "$STALE_DAYS" ]; then
        echo "  [$s] date=$d — $n"; stale=1
      fi
    fi
  fi
done < "$WORK/notes.txt"
[ "$stale" -eq 0 ] && echo "(aucun)"

# ---------- Orphelines ----------
echo ""
echo "=== ORPHELINES (jamais citees par une autre note, ni par nom ni par alias) ==="
orph=0
while IFS= read -r f; do
  n=$(basename "$f" .md)
  if awk -F'|' -v t="$n" '$1!=t && $2==t{found=1} END{exit !found}' "$WORK/links.txt"; then continue; fi
  hit=0
  while IFS= read -r al; do
    [ -n "$al" ] || continue
    awk -F'|' -v t="$al" -v s="$n" '$1!=s && $2==t{found=1} END{exit !found}' "$WORK/links.txt" && { hit=1; break; }
  done < <(awk 'NR==1&&$0!="---"{exit} NR>1&&$0=="---"{exit} /^aliases:/{a=1;next} a&&/^[[:space:]]*-/{v=$0;sub(/^[[:space:]]*-[[:space:]]*/,"",v);gsub(/^["'"'"']|["'"'"']$/,"",v);print v;next} a&&/^[^[:space:]]/{a=0}' "$f")
  [ "$hit" -eq 0 ] && { echo "  $n"; orph=1; }
done < "$WORK/notes.txt"
[ "$orph" -eq 0 ] && echo "(aucune)"

# ---------- Coquilles ----------
echo ""
echo "=== COQUILLES (< $STUB_BYTES octets) ==="
stub=0
while IFS= read -r f; do
  sz=$(wc -c < "$f")
  [ "$sz" -lt "$STUB_BYTES" ] && { echo "  ${sz}o — $(basename "$f" .md)"; stub=1; }
done < "$WORK/notes.txt"
[ "$stub" -eq 0 ] && echo "(aucune)"

# ---------- Secrets ----------
echo ""
echo "=== SECRETS POTENTIELS ==="
if grep -rInE '(sk-[A-Za-z0-9]{16,}|ghp_[A-Za-z0-9]{20,}|xox[baprs]-|AKIA[0-9A-Z]{16}|password[[:space:]]*[:=][[:space:]]*[^ <]{6,}|api[_-]?key[[:space:]]*[:=][[:space:]]*[A-Za-z0-9_-]{12,}|postgres(ql)?://[^ )]*:[^ )@]*@)' \
  --include='*.md' . 2>/dev/null | grep -v '^\./_meta/' | grep -v '^\./\.trash/'; then
  :
else
  echo "(aucun motif)"
fi

echo ""
echo "=== FIN DU RAPPORT BRUT — interpretation et propositions : skill vault-brain (references/lint.md) ==="
