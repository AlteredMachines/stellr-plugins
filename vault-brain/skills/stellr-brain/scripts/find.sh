#!/bin/bash
# Recherche dans le coffre Stellr — frontmatter d'abord, contenu ensuite.
#
# Pourquoi ce script : les titres du coffre portent accents et tirets cadratins, ce qui
# rend les incantations grep penibles a reinventer a chaque session (quoting Windows).
# Ici : insensible a la casse, chaine litterale (pas de regex), deux passes classees.
#   Passe 1 — frontmatter (title, aliases, tags) : la ou une note bien nommee se trouve.
#   Passe 2 — contenu integral, moins les hits de la passe 1.
#
# PIEGE MACHINE (diagnostique le 2026-07-27) : le grep de Git Bash/MSYS fait un SIGABRT
# sur la combinaison -i + -F ("Aborted"), quel que soit LC_ALL. Le matching passe donc
# par awk index(tolower(...)) : chaine litterale, insensible a la casse, aucun grep -iF.
#
# Usage : bash find.sh <terme> [terme2 ...]     (plusieurs termes = ET logique)

set -u

VAULT="${STELLR_VAULT_PATH:-}"
if [ -z "$VAULT" ]; then
  echo "ERREUR : STELLR_VAULT_PATH n'est pas definie. Ajoute-la dans la cle \"env\" de ~/.claude/settings.json (chemin en barres obliques), puis relance une session." >&2
  exit 1
fi
cd "$VAULT" || { echo "ERREUR : coffre introuvable a $VAULT (verifie STELLR_VAULT_PATH dans ~/.claude/settings.json)." >&2; exit 1; }

if [ $# -lt 1 ]; then
  echo "Usage : find.sh <terme> [terme2 ...]"
  exit 1
fi

# Une option est toujours une meprise d'invocation ici (find.sh n'en prend aucune) : la
# chercher litteralement rendrait « aucun resultat » sur une faute de frappe, et un
# silence trompeur coute plus cher qu'une erreur (lecon du mode inconnu de lint.sh).
case "$1" in
  -h|--help) echo "Usage : find.sh <terme> [terme2 ...]   (plusieurs termes = ET logique)"; exit 0 ;;
  --) shift ;;
  -*) echo "ERREUR : « $1 » ressemble a une option ; find.sh n'en prend aucune." >&2
      echo "Usage : find.sh <terme> [terme2 ...]   (« -- » force la recherche litterale)" >&2
      exit 2 ;;
esac
# « -- » seul laisserait zero terme, et zero terme fait matcher TOUT le coffre.
[ $# -ge 1 ] || { echo "Usage : find.sh <terme> [terme2 ...]"; exit 1; }

WORK=$(mktemp -d "${TMPDIR:-/tmp}/stellr-find.XXXXXX")
trap 'rm -rf "$WORK"' EXIT

find . -name '*.md' \
  -not -path './_meta/*' -not -path './.trash/*' -not -path './.obsidian/*' \
  | sort > "$WORK/notes.txt"

# Teste si TOUS les termes sont presents dans un fichier.
# awk : chaine litterale via index(), casse pliee via tolower() — fiable sur ce systeme.
# Les termes arrivent apres le fichier dans ARGV et sont neutralises (ARGV[i]="") pour
# qu'awk ne les prenne pas pour des noms de fichiers.
contains_all() { # $1 = fichier, reste = termes
  awk '
    BEGIN { nt=0; for(i=2;i<ARGC;i++){ nt++; n[nt]=tolower(ARGV[i]); ARGV[i]="" } }
    { low=tolower($0); for(i=1;i<=nt;i++) if(!f[i] && index(low, n[i])) f[i]=1 }
    END { for(i=1;i<=nt;i++) if(!f[i]) exit 1; exit 0 }
  ' "$@" 2>/dev/null
}

# Passe 1 : frontmatter uniquement (jusqu'au 2e ---).
: > "$WORK/fm_hits.txt"
while IFS= read -r f; do
  awk 'NR==1&&$0!="---"{exit} {print} NR>1&&$0=="---"{exit}' "$f" > "$WORK/fm.txt"
  contains_all "$WORK/fm.txt" "$@" && echo "$f" >> "$WORK/fm_hits.txt"
done < "$WORK/notes.txt"

# Passe 2 : contenu integral, moins les hits de la passe 1.
: > "$WORK/body_hits.txt"
while IFS= read -r f; do
  grep -qxF -- "$f" "$WORK/fm_hits.txt" && continue
  contains_all "$f" "$@" && echo "$f" >> "$WORK/body_hits.txt"
done < "$WORK/notes.txt"

echo "=== Frontmatter (title/aliases/tags) — les plus probables ==="
if [ -s "$WORK/fm_hits.txt" ]; then sed 's/^\.\///' "$WORK/fm_hits.txt"; else echo "(aucun)"; fi
echo ""
echo "=== Contenu ==="
if [ -s "$WORK/body_hits.txt" ]; then sed 's/^\.\///' "$WORK/body_hits.txt"; else echo "(aucun)"; fi
