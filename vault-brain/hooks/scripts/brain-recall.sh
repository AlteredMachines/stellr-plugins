#!/bin/bash
# UserPromptSubmit — rappel borne : quand un message cite quelque chose que le coffre
# connait deja, poser les POINTEURS sur la table. Titres et chemins, jamais de contenu.
#
# Pourquoi ce hook existe : hot.md est injecte au demarrage, puis plus rien. Une entite
# citee au 40e message ne ramenait aucune note — c'etait le trou de la memoire perpetuelle.
#
# La methode est prise a l'envers de l'intuition. Plutot que de DEVINER les entites du
# message (heuristique a majuscules, generatrice de bruit), on teste les cibles REELLES du
# coffre — fichiers + aliases, 217 le jour de l'ecriture — contre le message. Un rappel ne
# se declenche donc que sur une note qui existe vraiment. Cout mesure : 0,08 s.
#
# Ce hook MESURE (correspondance litterale), il ne JUGE pas : il n'ouvre aucune note, ne
# resume rien, n'affirme rien du contenu. Lire ou ignorer reste la decision de Claude.
#
# Contraintes machine : bash pur (jq absent), fins de ligne LF, et JAMAIS grep -i avec -F
# (SIGABRT sous Git Bash) — le matching insensible a la casse passe par awk/tolower.

set -u

VAULT="${VAULT_BRAIN_PATH:-}"
if [ -z "$VAULT" ] || [ ! -d "$VAULT" ]; then
  exit 0
fi
MAX_HITS=4          # plafond dur : au-dela, ce n'est plus un rappel, c'est du bruit
MIN_TARGET_LEN=3    # en deca, une cible matche partout

[ -d "$VAULT" ] || exit 0

input=$(cat)

# --- Champ prompt. La cle est "prompt" (et "user_prompt" selon les versions) ; l'ERE
# ("([^"\\]|\\.)*") s'arrete au premier guillemet NON echappe, donc un message contenant
# des guillemets ne tronque pas l'extraction.
prompt=$(printf '%s' "$input" \
  | grep -oE '"(user_)?prompt"[[:space:]]*:[[:space:]]*"([^"\\]|\\.)*"' | head -1 \
  | sed -e 's/^"[a-z_]*"[[:space:]]*:[[:space:]]*"//' -e 's/"$//')
[ -n "$prompt" ] || exit 0

# Silences deliberes : commande explicite (la skill prend le relais), message trop court
# pour citer quoi que ce soit.
case "$prompt" in /*) exit 0 ;; esac
[ ${#prompt} -ge 12 ] || exit 0

WORK=$(mktemp -d "${TMPDIR:-/tmp}/vault-brain-recall.XXXXXX") || exit 0
trap 'rm -rf "$WORK"' EXIT

# Dechappement minimal : on ne cherche que des sous-chaines, pas besoin de plus.
printf '%s' "$prompt" | sed -e 's/\\n/ /g' -e 's/\\t/ /g' -e 's/\\"/"/g' -e 's/\\\\/\\/g' \
  > "$WORK/prompt.txt"

cd "$VAULT" || exit 0

# --- Cibles du coffre : basenames + aliases, avec leur chemin. Un seul passage awk.
find . -name '*.md' \
  -not -path './_meta/*' -not -path './.trash/*' -not -path './.obsidian/*' -print0 2>/dev/null \
  | xargs -0 awk '
      # Un titre du coffre s ecrit « Type — Sujet ». Cite dans une phrase, il apparait presque
      # toujours par SEGMENT (« la grille tarifaire »), jamais en entier — do nc chaque
      # segment du tiret cadratin devient une cible a son tour, des 6 caracteres.
      function segments(name, path,   k, m, parts, s) {
        m = split(name, parts, "—")
        if (m < 2) return
        for (k = 1; k <= m; k++) {
          s = parts[k]
          gsub(/^[[:space:]]+|[[:space:]]+$/, "", s)
          if (length(s) >= 6 && s != name) print s"\t"path
        }
      }
      FNR==1 { n=split(FILENAME,p,"/"); b=p[n]; sub(/\.md$/,"",b)
               print b"\t"FILENAME
               segments(b, FILENAME)
               fm=($0=="---")?1:0; inal=0; next }
      fm && $0=="---" { fm=0; inal=0; next }
      !fm { next }
      /^aliases:/ { inal=1; next }
      inal && /^[[:space:]]*-[[:space:]]/ { v=$0; sub(/^[[:space:]]*-[[:space:]]*/,"",v)
               gsub(/^["\047]|["\047]$/,"",v); gsub(/[[:space:]]+$/,"",v)
               if(v!="") print v"\t"FILENAME
               next }
      inal && /^[^[:space:]]/ { inal=0 }
    ' > "$WORK/targets.tsv" 2>/dev/null

[ -s "$WORK/targets.tsv" ] || exit 0

# --- Correspondance litterale, insensible a la casse, sur frontiere de mot.
# La frontiere evite qu'une cible courte (« CRM », « n8n ») ne matche a l interieur d un
# autre mot. tolower + index : voir l en-tete, grep -iF est interdit sur cette machine.
awk -v pf="$WORK/prompt.txt" -v minlen="$MIN_TARGET_LEN" '
  # Les titres du coffre sont accentues, les messages rarement (« securite des acces »).
  # Sans ce repli, le rappel ratait justement les notes les mieux nommees.
  # Une substitution par caractere, jamais une classe [éèê] : sous MSYS, awk raisonne en
  # OCTETS et une classe de caracteres multi-octets y devient un ensemble d octets faux.
  function deacc(s) {
    gsub(/é/, "e", s); gsub(/è/, "e", s); gsub(/ê/, "e", s); gsub(/ë/, "e", s)
    gsub(/à/, "a", s); gsub(/â/, "a", s); gsub(/ä/, "a", s)
    gsub(/î/, "i", s); gsub(/ï/, "i", s)
    gsub(/ô/, "o", s); gsub(/ö/, "o", s)
    gsub(/ù/, "u", s); gsub(/û/, "u", s); gsub(/ü/, "u", s)
    gsub(/ç/, "c", s)
    gsub(/É/, "e", s); gsub(/È/, "e", s); gsub(/Ê/, "e", s); gsub(/Ë/, "e", s)
    gsub(/À/, "a", s); gsub(/Â/, "a", s); gsub(/Ä/, "a", s)
    gsub(/Î/, "i", s); gsub(/Ï/, "i", s)
    gsub(/Ô/, "o", s); gsub(/Ö/, "o", s)
    gsub(/Ù/, "u", s); gsub(/Û/, "u", s); gsub(/Ü/, "u", s)
    gsub(/Ç/, "c", s)
    return s
  }
  function wordmatch(hay, needle,   i, j, rest, before, after) {
    i = index(hay, needle)
    while (i > 0) {
      before = (i == 1) ? " " : substr(hay, i - 1, 1)
      after  = substr(hay, i + length(needle), 1)
      if (after == "") after = " "
      if (before !~ /[a-z0-9]/ && after !~ /[a-z0-9]/) return 1
      rest = substr(hay, i + 1)
      j = index(rest, needle)
      if (j == 0) return 0
      i = i + j
    }
    return 0
  }
  BEGIN {
    while ((getline line < pf) > 0) p = p " " line
    p = tolower(deacc(p))
  }
  {
    split($0, f, "\t")
    t = f[1]; path = f[2]
    if (length(t) < minlen) next
    if (wordmatch(p, tolower(deacc(t)))) print length(t) "\t" t "\t" path
  }
' "$WORK/targets.tsv" \
  | sort -rn -k1,1 \
  | awk -F'\t' '!seen[$3]++' \
  | head -n "$MAX_HITS" > "$WORK/hits.tsv"

[ -s "$WORK/hits.tsv" ] || exit 0

echo "[vault-brain] Le coffre porte deja des notes sur ce qui vient d'etre cite :"
# Le wikilink affiche est TOUJOURS le nom reel de la note, jamais la chaine qui a matche :
# celle-ci peut etre un alias ou un segment de titre (« Securite des acces » pour
# « Spec — Securite des acces »). Sortir la cible brute produirait des [[liens]] que le
# lint compterait ensuite comme casses — la skill se serait fabrique sa propre dette.
while IFS=$'\t' read -r _len matched path; do
  base="${path##*/}"; base="${base%.md}"
  if [ "$matched" = "$base" ]; then
    printf '  - [[%s]]  ->  %s\n' "$base" "${path#./}"
  else
    printf '  - [[%s]]  ->  %s  (cite : « %s »)\n' "$base" "${path#./}" "$matched"
  fi
done < "$WORK/hits.tsv"
echo "(pointeurs seuls, aucun contenu lu : ouvre-les si c'est utile, ignore sinon)"
exit 0
