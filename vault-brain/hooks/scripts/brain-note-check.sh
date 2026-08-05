#!/bin/bash
# PostToolUse (Write|Edit) — controle d'hygiene d'UNE note du coffre, au moment de l'ecrire.
#
# Pourquoi ce hook existe : le lint complet est un audit A POSTERIORI, lance a la main.
# Une note mal taggee ou un lien mort restaient faux jusqu'au prochain /vault-brain lint.
# Ici la mesure arrive la ou la correction coute le moins cher — juste apres l'ecriture,
# quand la note est encore sous les yeux. C'est la regle « ce qui se mesure passe dans un
# hook » appliquee au seul moment ou elle ne s'appliquait pas encore.
#
# AVERTIR, JAMAIS INTERDIRE. En PostToolUse l'ecriture a deja eu lieu : rien n'est annule,
# le code de sortie 2 est seulement le canal qui fait remonter le constat a Claude. Le
# partage des roles ne bouge pas — le script mesure, Claude arbitre (references/lint.md).
# Un hook qui bloquerait une ecriture imposerait ses conventions au coffre : c'est
# exactement l'echec du systeme precedent, et c'est hors de question.
#
# Contraintes machine : bash pur (jq absent), fins de ligne LF.

set -u

VAULT="${VAULT_BRAIN_PATH:-}"
if [ -z "$VAULT" ] || [ ! -d "$VAULT" ]; then
  exit 0
fi
HERE=$(cd "$(dirname "$0")" 2>/dev/null && pwd)

# Trouver lint.sh sans SUPPOSER une arborescence. Le repli precedent
# (« ${CLAUDE_PLUGIN_ROOT:-$HERE/../..}/skills/... ») n'etait vrai que dans un plugin :
# pose a la main sous ~/.claude/skills/vault-brain/, il ne designait aucun fichier, et le
# hook sortait 0 EN SILENCE — le controle d'hygiene disparaissait sans un mot.
# On essaie donc des candidats et on retient le premier qui EXISTE :
#   1. installation marketplace — la variable n'est posee que la, et seulement pour les hooks
#   2. installation manuelle, hooks a plat  : <skill>/hooks/ a cote de <skill>/scripts/
#   3. installation manuelle, hooks/scripts/ : la meme, arborescence du depot conservee
#   4. depot de developpement                : <racine>/skills/vault-brain/scripts/
# Aucune collision : dans le depot, les candidats 2 et 3 ne designent aucun fichier.
# « ${VAR:+...} » rend une chaine vide quand VAR est absente — cette forme-la est
# exemptee de « set -u », contrairement a un « $VAR » nu.
LINT=""
for cand in \
  "${CLAUDE_PLUGIN_ROOT:+$CLAUDE_PLUGIN_ROOT/skills/vault-brain/scripts/lint.sh}" \
  "$HERE/../scripts/lint.sh" \
  "$HERE/../../scripts/lint.sh" \
  "$HERE/../../skills/vault-brain/scripts/lint.sh"
do
  [ -n "$cand" ] || continue
  if [ -f "$cand" ]; then LINT="$cand"; break; fi
done

[ -d "$VAULT" ] || exit 0
[ -n "$LINT" ] || exit 0

input=$(cat)

# --- Extraction en bash pur (jq absent de la machine).
# Les valeurs sont prises a la PREMIERE occurrence : dans tool_input, file_path precede
# toujours content / old_string. Si l'extraction se trompait malgre tout, la consequence
# est un silence, pas un faux positif — non plus parce que lint.sh se tairait toujours
# (depuis le 04-08 il ecrit sur stderr et sort en 1 sur un chemin relatif non resolu),
# mais parce que l'appel ci-dessous jette stderr et ne teste que stdout. Le silence est
# le mode de defaillance voulu pour un hook qui tourne a chaque ecriture, et il est tenu
# ICI, pas par le script appele.
tool=$(printf '%s' "$input" \
  | grep -o '"tool_name"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 \
  | sed 's/.*"\([^"]*\)"$/\1/')
case "$tool" in Write|Edit|MultiEdit|NotebookEdit) ;; *) exit 0 ;; esac

fp=$(printf '%s' "$input" \
  | grep -o '"file_path"[[:space:]]*:[[:space:]]*"[^"]*"' | head -1 \
  | sed 's/^"file_path"[[:space:]]*:[[:space:]]*"//; s/"$//')
[ -n "$fp" ] || exit 0

# Dechappement JSON : antislashes Windows doubles, slashes echappes, puis \uXXXX si
# present (les titres du coffre sont accentues — « Spec — Securite des acces » et consorts,
# et le separateur « — » de la convention de nommage en met un dans PRESQUE TOUS les noms).
#
# ⚠️ Ce dechappement est le point le plus fragile du hook, et chacune de ses pannes est
# MUETTE : un chemin mal converti n'existe pas, lint.sh --file ne le voit jamais, le hook
# sort 0 sans un mot. Trois choses l'ont deja casse ou le casseraient :
#   1. la LOCALE. « printf '%b' » convertit \uXXXX selon elle, et celle des hooks peut
#      etre vide : mesure du 04-08 sous MSYS, « é » rendait l'octet latin-1 E9 au lieu de
#      C3 A9 et « — » n'etait pas converti du tout.
#   2. « LC_ALL=C.UTF-8 », le correctif d'alors, n'existe PAS sur macOS : reglee sur un
#      nom de locale inconnu, la variable retombe en C — donc au defaut 1.
#   3. « \uXXXX » n'existe dans le printf de bash qu'a partir de la 4.2, et macOS livre
#      encore la 3.2 : la sequence y ressortirait telle quelle.
# D'ou la forme ci-dessous : awk encode lui-meme en UTF-8, en arithmetique pure, et rend
# des echappements OCTAUX — que « printf %b » pose a l'octet pres, partout et sans jamais
# consulter de locale. Les deux sed, eux, sont corrects : « \\\\ » matche bien DEUX
# antislashes et laisse « \uXXXX » intact. Re-mesure : bash tests/hook-escaped-path.sh
#
# ⚠️ PAIRES DE SUBSTITUTION. Un caractere hors du plan multilingue de base (emoji, CJK
# etendu) s'ecrit en JSON par DEUX \uXXXX. Les traiter separement rend six octets de
# CESU-8 la ou UTF-8 en veut quatre : « 😀 » sortait « ed a0 bd ed b8 80 » au lieu de
# « f0 9f 98 80 ». Sous Windows ca resolvait PAR ACCIDENT — le systeme de fichiers est
# en UTF-16 et recompose les deux moities — mais sur macOS et Linux, ou le nom de
# fichier est une suite d'octets, six ne valent pas quatre : fichier introuvable, hook
# muet. Le substitut haut est donc lu avec celui qui le suit, et recompose.
#
# Un substitut ISOLE (haut sans bas, ou bas sans haut) n'est representable en UTF-8 par
# rien : il prend la meme sortie qu'une sequence mal formee, c'est-a-dire qu'il passe
# tel quel. La boucle avance de toute facon au-dela du « \u », donc elle termine.
#
# ⚠️ Ce « passe tel quel » vaut pour CET awk, pas pour le pipeline : sur bash >= 4.2, le
# « printf %b » en aval interprete encore a sa facon ce qu'il reconnait — « \u12g » y
# devient l'octet 0x12 suivi de « g », « \ub » une tabulation verticale. Inchange par
# rapport a avant, et sans consequence : un chemin mal echappe n'existe pas, quelle que
# soit la facon dont il est mal echappe.
fp=$(printf '%s' "$fp" | sed -e 's|\\\\|/|g' -e 's|\\/|/|g')
case "$fp" in *'\u'*)
  fp=$(printf '%b' "$(printf '%s' "$fp" | awk -v bs='\\' '
    function hexval(h,   i, c, n, v) {
      if (length(h) != 4) return -1
      v = 0
      for (i = 1; i <= 4; i++) {
        c = tolower(substr(h, i, 1)); n = index("0123456789abcdef", c) - 1
        if (n < 0) return -1
        v = v * 16 + n
      }
      return v
    }
    function oc(b) { return bs "0" sprintf("%03o", b) }
    function utf8(c) {
      if (c < 128)   return oc(c)
      if (c < 2048)  return oc(192 + int(c / 64)) oc(128 + c % 64)
      if (c < 65536) return oc(224 + int(c / 4096)) oc(128 + int(c / 64) % 64) oc(128 + c % 64)
      return oc(240 + int(c / 262144)) oc(128 + int(c / 4096) % 64) oc(128 + int(c / 64) % 64) oc(128 + c % 64)
    }
    {
      s = $0; out = ""
      while ((i = index(s, bs "u")) > 0) {
        n = 6
        cp = hexval(substr(s, i + 2, 4))
        if (cp >= 55296 && cp <= 56319) {
          lo = (substr(s, i + 6, 2) == bs "u") ? hexval(substr(s, i + 8, 4)) : -1
          if (lo >= 56320 && lo <= 57343) { cp = 65536 + (cp - 55296) * 1024 + (lo - 56320); n = 12 }
          else cp = -1
        } else if (cp >= 56320 && cp <= 57343) cp = -1
        if (cp < 0) { out = out substr(s, 1, i + 1); s = substr(s, i + 2); continue }
        out = out substr(s, 1, i - 1) utf8(cp)
        s = substr(s, i + n)
      }
      printf "%s", out s
    }')") ;;
esac

# lint.sh --file porte tous les filtres (hors coffre, hors .md, _meta/, _Inbox/, .trash/)
# et toutes les exemptions (une MOC n'a legitimement ni statut/, ni date, ni callout).
report=$(bash "$LINT" --file "$fp" 2>/dev/null)
[ -n "$report" ] || exit 0

printf '%s\n' "$report" >&2
exit 2
