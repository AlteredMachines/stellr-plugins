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
      # Un titre s ecrit souvent « Type — Sujet ». Cite dans une phrase, il apparait presque
      # toujours par SEGMENT (« la grille tarifaire »), jamais en entier — do nc chaque
      # segment du tiret cadratin devient une cible a son tour, des 6 caracteres.
      # LEVIER 5 — un segment qui n est qu un TYPE de note ne designe rien.
      # Le coffre nomme « Type — Sujet » : « Reference », « Decision », « Guide »... sont
      # portes par des notes qui n ont aucun rapport entre elles. Mesure du 15-08 : sur les
      # 3 seuls segments partages du coffre, « Reference » l est par 9 notes et « Decision »
      # par 2 — d ou « j ai un doute sur cette histoire de reference » qui saturait les 4
      # pointeurs avec des notes sans lien. Le 3e (« Fleuristes Montpellier (juillet 2026) »)
      # est un vrai sujet partage par 2 notes jumelles : il RESTE une cible legitime.
      # ⚠️⚠️ PAS DE tolower() ICI — mesure du 15-08 : sous MSYS, tolower("Reference" accentue)
      # rend « r?f?rence », les octets UTF-8 du e accentue sont mutiles et AUCUNE comparaison
      # ne tient. Le reste du fichier y echappe parce qu il appelle TOUJOURS deacc() AVANT
      # tolower() ; dans l ordre inverse, ca casse en silence. Ici deacc() n existe pas (autre
      # bloc awk), donc on compare des litteraux, avec une classe ASCII pour la seule initiale.
      # ⚠️ Aucune apostrophe dans ce bloc : il est delimite par des quotes simples en bash.
      function generique(s) {
        return (s ~ /^([Rr]éférence|[Rr]eference|[Dd]écision|[Dd]ecision|[Gg]uide|[Ss]pec|[Rr]unbook|[Bb]riefs?|[Aa]nalyse|[Pp]lan|[Nn]otes?|[Cc]ontexte|[Ii]dées?|[Ii]dees?|[Rr]éflexion|[Rr]eflexion|[Aa]udit|[Cc]atalogue|[Mm]essage|[Aa]ctions)$/)
      }
      # LEVIER 1 — le tiret cadratin n est pas le seul separateur.
      # « Reference — Pieges Vercel, Neon & Turbopack » n avait qu UN segment utile, la
      # chaine entiere : « Pieges Vercel » etait muet alors que « Securite Hermes » passait.
      # On recoupe donc chaque bloc sur , & : ( ) — et AUSSI le titre entier quand il n a
      # pas de tiret cadratin du tout, sinon les 26 titres du coffre dans ce cas (mesure du
      # 15-08) restent sans le moindre segment : « Forfait Suivi » etait muet.
      function sousseg(bloc, path,   j, n, q, t) {
        n = split(bloc, q, /[,&:()]/)
        if (n < 2) return
        for (j = 1; j <= n; j++) {
          t = q[j]
          gsub(/^[[:space:]]+|[[:space:]]+$/, "", t)
          if (length(t) >= 6 && t != bloc && !generique(t)) print "3\t" t "\t" path
        }
      }
      # ⛔ LEVIER « MOTS DISTINCTIFS DU TITRE » — ESSAYE PUIS RETIRE le 15-08.
      # L idee : faire de « Vercel », « Tailscale »... des cibles a part entiere, en rang 4.
      # Deux variantes mesurees contre tests/rappel-paraphrases.txt, les deux DEGRADENT :
      #   - sans filtre : « deploie chez Vercel » ramenait [[Credentials Vercel]] au lieu de
      #     la note Pieges, et « sans marque du plugin de memoire » ramenait la note Decision
      #     via le mot « memoire ». RAPPEL 7/8 -> 6/8.
      #   - variante « mot porte par une seule note » : « Vercel » disparait purement, le
      #     score reste a 6/8, et le code gagne une accumulation en memoire + un bloc END.
      # Cause commune : un mot isole assez frequent pour etre utile est deja partage par
      # plusieurs notes, donc il ne discrimine pas. C est le meme defaut que les tags.
      # ⚠️ Ne pas le re-tenter sans un signal de specificite REEL (frequence inverse,
      # position dans le titre, ou croisement avec un autre canal) — pas juste un seuil.
      function segments(name, path,   k, m, parts, s) {
        m = split(name, parts, "—")
        if (m < 2) { sousseg(name, path); return }
        for (k = 1; k <= m; k++) {
          s = parts[k]
          gsub(/^[[:space:]]+|[[:space:]]+$/, "", s)
          if (length(s) >= 6 && s != name && !generique(s)) print "3\t" s "\t" path
          sousseg(s, path)
        }
      }
      FNR==1 { n=split(FILENAME,p,"/"); b=p[n]; sub(/\.md$/,"",b)
               print "1\t" b "\t" FILENAME
               segments(b, FILENAME)
               fm=($0=="---")?1:0; inal=0; next }
      fm && $0=="---" { fm=0; inal=0; next }
      !fm { next }
      # YAML admet DEUX formes pour aliases, et le coffre les melange. lint.sh lit les deux
      # depuis le debut ; ce hook ne lisait que la liste a tirets. Consequence mesuree le
      # 08-08 : une note a « aliases: [Kryptos, moteur cryptographique] » voyait ses liens
      # resolus par le lint mais ne declenchait JAMAIS de rappel — la note la mieux nommee
      # du coffre restait invisible a la memoire. Meme parseur que lint.sh l.306-311 et
      # l.451-456 : premiere passe pour la forme inline, seconde pour les tirets.
      /^aliases:/ { inal=1
               if ($0 ~ /\[/) { line=$0; sub(/^aliases:[[:space:]]*\[/,"",line); sub(/\].*$/,"",line)
                 na=split(line,aa,",")
                 for(ia=1;ia<=na;ia++){ gsub(/^[[:space:]"\047]+|[[:space:]"\047]+$/,"",aa[ia])
                   if(aa[ia]!="") print "2\t" aa[ia] "\t" FILENAME }
                 inal=0 }
               next }
      inal && /^[[:space:]]*-[[:space:]]/ { v=$0; sub(/^[[:space:]]*-[[:space:]]*/,"",v)
               gsub(/^["\047]|["\047]$/,"",v); gsub(/[[:space:]]+$/,"",v)
               if(v!="") print "2\t" v "\t" FILENAME
               next }
      inal && /^[^[:space:]]/ { inal=0 }
    ' > "$WORK/targets.tsv" 2>/dev/null

[ -s "$WORK/targets.tsv" ] || exit 0

# --- Correspondance litterale, insensible a la casse, sur frontiere de mot.
# La frontiere evite qu'une cible courte (« CRM », « n8n ») ne matche a l interieur d un
# autre mot. tolower + index : voir l en-tete, grep -iF est interdit sur cette machine.
awk -v pf="$WORK/prompt.txt" -v minlen="$MIN_TARGET_LEN" '
  # Les titres du coffre sont accentues, les messages rarement (« securite Hermes »).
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
    # LEVIER 6 — le tiret et le underscore ne sont pas des separateurs de sens.
    # Mesure du 15-08 : « vault brain » trouvait sa note, « vault-brain » restait MUET, et
    # le tiret etait le seul facteur — verifie a l octet. Or une question ecrit le nom du
    # plugin comme le depot ou la commande, avec le tiret. On normalise donc des DEUX cotes,
    # message et cible : « claude-code » et « claude code » deviennent la meme chaine.
    # Applique ici, en fin de deacc(), pour que les deux cotes passent par la meme moulinette.
    gsub(/[-_]/, " ", s)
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
    rang = f[1]; t = f[2]; path = f[3]
    if (length(t) < minlen) next
    if (wordmatch(p, tolower(deacc(t)))) print rang "\t" length(t) "\t" t "\t" path
  }
' "$WORK/targets.tsv" \
  | sort -t$'\t' -k2,2nr -k1,1n -k4,4 \
  | awk -F'\t' '!seen[$4]++' \
  | head -n "$MAX_HITS" > "$WORK/hits.tsv"
# --- Ordre de tri : LONGUEUR d'abord, RANG de source ensuite, chemin en dernier.
#
# Le rang (1 titre · 2 alias · 3 segment) dit d'ou vient la cible ; la longueur dit a quel
# point elle est SPECIFIQUE. Mesure du 15-08 : faire dominer le rang DEGRADE le rappel sur
# 5 cas sur 90 — « Catalogue CRM — Produits & Services » ramenait alors le hub [[CRM]] en
# tete (titre exact, rang 1, 3 caracteres) devant la note reellement citee. Un titre court
# et generique bat un segment long et precis, ce qui est l'inverse du geste voulu.
# Donc : la longueur reste le signal principal, le rang ne DEPARTAGE que les egalites.
#
# Le 3e critere (chemin) ne change aucune 1re position — verifie sur 90 messages — mais
# rend l'ordre des pointeurs 2 a 4 DETERMINISTE la ou il dependait de l'ordre d'entree.
# Sans lui, deux notes a cible et longueur identiques (« Decision » pour deux notes
# « Decision — … ») sortaient dans un ordre que le moindre changement de code rebattait :
# un faux progres facile a prendre pour un gain de qualite.
#
# ⚠️ Ce tri est le PREALABLE des leviers « mots distinctifs » et « tags » : ils ajouteront
# des cibles courtes (« vps », 3 car.) et moyennes (« tailscale », 9 car.) qu'il faut
# pouvoir classer sans qu'elles doublent des titres. Verrou : tests/rappel-run.sh.

[ -s "$WORK/hits.tsv" ] || exit 0

echo "[vault-brain] Le coffre porte deja des notes sur ce qui vient d'etre cite :"
# Le wikilink affiche est TOUJOURS le nom reel de la note, jamais la chaine qui a matche :
# celle-ci peut etre un alias ou un segment de titre (« Securite Hermes » pour « Spec —
# Securite Hermes »). Sortir la cible brute produirait des [[liens]] que le lint compterait
# ensuite comme casses — la skill se serait fabrique sa propre dette.
while IFS=$'\t' read -r _rang _len matched path; do
  base="${path##*/}"; base="${base%.md}"
  if [ "$matched" = "$base" ]; then
    printf '  - [[%s]]  ->  %s\n' "$base" "${path#./}"
  else
    printf '  - [[%s]]  ->  %s  (cite : « %s »)\n' "$base" "${path#./}" "$matched"
  fi
done < "$WORK/hits.tsv"
echo "(pointeurs seuls, aucun contenu lu : ouvre-les si c'est utile, ignore sinon)"
exit 0
