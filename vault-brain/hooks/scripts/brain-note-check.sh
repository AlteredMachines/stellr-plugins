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
LINT="${CLAUDE_PLUGIN_ROOT:-$HERE/../..}/skills/vault-brain/scripts/lint.sh"

[ -d "$VAULT" ] || exit 0
[ -f "$LINT" ] || exit 0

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
# present (les titres du coffre sont accentues — « Spec — Securite des acces » et consorts).
#
# ⚠️ LC_ALL=C.UTF-8 n'est PAS decoratif, et son absence est une panne muette.
# La conversion \uXXXX -> octets suit la LOCALE, et celle des hooks peut etre vide
# (mesure du 04-08, bash 5.2.37 sous MSYS) : sans elle, « é » rend l'octet
# latin-1 E9 au lieu de C3 A9, et « — » n'est PAS converti du tout. Le chemin
# obtenu n'existe pas, lint.sh --file ne le voit jamais, et le hook sort 0 en
# silence sur toute note au titre accentue — c'est-a-dire la plupart d'un coffre
# francophone. Les deux sed, eux, sont corrects : « \\\\ » matche bien DEUX
# antislashes et laisse « \uXXXX » intact. Re-mesure : bash tests/hook-escaped-path.sh
fp=$(printf '%s' "$fp" | sed -e 's|\\\\|/|g' -e 's|\\/|/|g')
case "$fp" in *'\u'*) fp=$(LC_ALL=C.UTF-8 printf '%b' "$fp") ;; esac

# lint.sh --file porte tous les filtres (hors coffre, hors .md, _meta/, _Inbox/, .trash/)
# et toutes les exemptions (une MOC n'a legitimement ni statut/, ni date, ni callout).
report=$(bash "$LINT" --file "$fp" 2>/dev/null)
[ -n "$report" ] || exit 0

printf '%s\n' "$report" >&2
exit 2
