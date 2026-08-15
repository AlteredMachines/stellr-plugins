#!/bin/bash
# Execute le jeu de mesure du rappel (tests/rappel-paraphrases.txt) contre brain-recall.sh
# et sort TROIS scores separes. Sans ce runner, chaque modification du rappel se juge
# a l'oeil — et le 15-08 l'oeil s'est trompe quatre fois de suite.
#
# Usage : bash tests/rappel-run.sh [chemin/vers/brain-recall.sh]
#         (defaut : celui du depot, a cote de ce fichier)
#
# Les trois scores ne se melangent pas :
#   RAPPEL     — la bonne note sort-elle, et en 1re position ?   (paraphrases + temoins)
#   REGRESSION — les temoins, qui marchaient AVANT, marchent-ils ENCORE ?
#   BRUIT      — les messages neutres sortent-ils quelque chose ? (0 attendu)
# La section « agregation » est HORS SCORE : ces questions ne visent aucune note.
#
# Contraintes machine du depot : bash pur (jq absent), LF, jamais grep -i avec -F.

set -u

HERE="$(cd "$(dirname "$0")" && pwd)"
HOOK="${1:-$HERE/../vault-brain/hooks/scripts/brain-recall.sh}"
JEU="$HERE/rappel-paraphrases.txt"
VAULT="${VAULT_BRAIN_PATH:-}"

[ -f "$HOOK" ] || { echo "ERREUR : hook introuvable : $HOOK" >&2; exit 2; }
[ -f "$JEU" ]  || { echo "ERREUR : jeu introuvable : $JEU" >&2; exit 2; }
[ -n "$VAULT" ] && [ -d "$VAULT" ] || { echo "ERREUR : VAULT_BRAIN_PATH absente ou invalide." >&2; exit 2; }

echo "Hook  : $HOOK"
echo "Jeu   : $JEU"
echo "Coffre: $VAULT"
echo ""

# Un message -> les pointeurs, un par ligne, dans l'ordre rendu.
pointeurs() {
  # Echappement JSON minimal : les messages du jeu ne portent ni " ni \.
  printf '{"prompt":"%s"}' "$1" \
    | VAULT_BRAIN_PATH="$VAULT" bash "$HOOK" 2>/dev/null \
    | sed -n 's/^  - \[\[\([^]]*\)\]\].*/\1/p'
}

# Desaccentuation identique a celle du hook, pour comparer une cible a un pointeur.
plat() { printf '%s' "$1" | sed -e 's/[éèêë]/e/g' -e 's/[àâä]/a/g' -e 's/[îï]/i/g' \
  -e 's/[ôö]/o/g' -e 's/[ùûü]/u/g' -e 's/ç/c/g' -e 's/[ÉÈÊË]/e/g' -e 's/[ÀÂÄ]/a/g' \
  | tr '[:upper:]' '[:lower:]'; }

section=""
r_ok=0; r_tot=0; r_second=0
t_ok=0; t_tot=0
b_sale=0; b_tot=0; b_pointeurs=0
declare -a ECHECS=()

while IFS= read -r ligne; do
  case "$ligne" in
    '## '*) section="${ligne#\#\# }"; continue ;;
    '#'*|'') continue ;;
  esac

  # « message :: cible attendue » — la cible est facultative
  msg="${ligne%% :: *}"
  cible=""
  case "$ligne" in *' :: '*) cible="${ligne#* :: }" ;; esac
  msg="$(printf '%s' "$msg" | sed -e 's/^[[:space:]]*//' -e 's/[[:space:]]*$//')"
  [ -n "$msg" ] || continue

  out="$(pointeurs "$msg")"
  premier="$(printf '%s' "$out" | head -1)"
  # ⚠️ pas de « || echo 0 » ici : grep -c ecrit deja « 0 » puis sort en 1, ce qui
  # produisait « 0\n0 » et cassait toutes les comparaisons entieres en aval.
  n="$(printf '%s' "$out" | grep -c '[^[:space:]]' 2>/dev/null)"
  n="${n:-0}"

  case "$section" in
    paraphrases|temoins)
      [ -n "$cible" ] || continue
      rang=0; i=0
      while IFS= read -r p; do
        [ -n "$p" ] || continue
        i=$((i+1))
        case "$(plat "$p")" in *"$(plat "$cible")"*) [ $rang -eq 0 ] && rang=$i ;; esac
      done <<< "$out"

      if [ "$section" = "temoins" ]; then
        t_tot=$((t_tot+1)); [ $rang -eq 1 ] && t_ok=$((t_ok+1))
      else
        r_tot=$((r_tot+1))
        if   [ $rang -eq 1 ]; then r_ok=$((r_ok+1))
        elif [ $rang -gt 1 ]; then r_second=$((r_second+1))
        fi
      fi
      if [ $rang -ne 1 ]; then
        ECHECS+=("$([ $rang -eq 0 ] && echo MUET || echo "rang $rang")	$section	${msg:0:52}	-> ${cible:0:34}")
      fi
      ;;
    neutres)
      b_tot=$((b_tot+1))
      if [ "$n" -gt 0 ]; then b_sale=$((b_sale+1)); b_pointeurs=$((b_pointeurs+n))
        ECHECS+=("$n pointeur(s)	bruit	${msg:0:52}	-> rien attendu"); fi
      ;;
    agregation)
      [ "$n" -gt 0 ] && echo "  (hors score) « ${msg:0:48} » sort $n pointeur(s) — vise une Base, pas une note"
      ;;
  esac
done < "$JEU"

echo ""
echo "  RAPPEL     : $r_ok / $r_tot en 1re position$([ $r_second -gt 0 ] && echo " (+$r_second trouvee(s) mais pas en tete)")"
echo "  REGRESSION : $t_ok / $t_tot temoins intacts$([ $t_ok -lt $t_tot ] && echo "   ⚠️ REGRESSION")"
echo "  BRUIT      : $b_sale / $b_tot messages neutres bavards ($b_pointeurs pointeur(s) parasites)"

if [ ${#ECHECS[@]} -gt 0 ]; then
  echo ""
  echo "  --- ce qui ne passe pas ---"
  printf '  %s\n' "${ECHECS[@]}" | column -t -s$'\t' 2>/dev/null || printf '  %s\n' "${ECHECS[@]}"
fi

# Sortie non nulle si une REGRESSION est constatee : c'est la seule condition d'echec dure.
[ $t_ok -eq $t_tot ]
