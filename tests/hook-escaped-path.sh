#!/bin/bash
# Verrou de non-regression sur brain-note-check.sh.
#
# CE QUE CE TEST EMPECHE DE REVENIR (mesure du 2026-08-04, bash 5.2.37 sous MSYS) :
# la conversion « \uXXXX » -> octets par « printf %b » suit la LOCALE. Mesure a
# environnement vide, sur « Spec — Sécurité.md » :
#   LC_ALL=C.UTF-8 ..... e2 80 94 / c3 a9   OK
#   LC_ALL=en_US.UTF-8 . e2 80 94 / c3 a9   OK
#   LC_ALL=C, POSIX, vide, ou NOM INCONNU : 5c 75 32 30 31 34 (« — » intact)
#                                           et e9 (latin-1) au lieu de c3 a9
# Le chemin obtenu n'existe pas, lint.sh --file ne le voit jamais, et le hook sort
# 0 EN SILENCE sur toute note au titre accentue — la plupart d'un coffre
# francophone, le separateur « — » de la convention de nommage suffisant a lui seul.
#
# Ce tableau est la raison pour laquelle le dechappement ne passe plus par « %b \u » :
# « LC_ALL=C.UTF-8 », le premier correctif, N'EXISTE PAS SUR macOS — regle sur un nom
# inconnu, bash retombe en C, donc dans la case cassee. Et « \uXXXX » n'existe dans le
# printf de bash qu'a partir de la 4.2, quand macOS livre encore la 3.2. Le hook encode
# donc lui-meme en UTF-8, en awk, et rend des echappements OCTAUX que printf pose a
# l'octet pres sans consulter de locale.
#
# ⚠️ CE QUE LE TROISIEME CONTROLE NE PROUVE PAS. Il impose une locale inconnue par
# l'ENVIRONNEMENT ; il ne peut pas faire disparaitre C.UTF-8 de CETTE machine, ni y
# installer un bash 3.2. Mesure : l'ancienne forme, qui epinglait LC_ALL=C.UTF-8 juste
# devant printf, le PASSE — son prefixe ecrase la locale hostile. Ce controle verrouille
# donc une chose plus modeste, mais vraie et deja perdue une fois : le verdict du hook
# ne depend pas de la locale ambiante, et il n'est pas vide. Les deux defauts macOS
# ci-dessus restent, eux, non testables ici.
#
# Un silence, pas une erreur : aucune alerte ne l'aurait signale. C'est pour ca
# que ce test existe, et pourquoi il verifie la SORTIE, jamais le seul code.
#
# Usage : bash tests/hook-escaped-path.sh

set -u

HERE=$(cd "$(dirname "$0")" && pwd)
HOOK="$HERE/../vault-brain/hooks/scripts/brain-note-check.sh"
VAR=VAULT_BRAIN_PATH

[ -f "$HOOK" ] || { echo "FAIL : hook introuvable a $HOOK"; exit 1; }

VAULT=$(mktemp -d "${TMPDIR:-/tmp}/hook-escaped.XXXXXX") || exit 1
trap 'rm -rf "$VAULT"' EXIT

# Un coffre minimal, plus un defaut que lint.sh sait voir : un wikilink vers une
# note inexistante.
#
# ⚠️ LE NOM DE LA NOTE EST LA SONDE, et il exerce LES QUATRE longueurs d'encodage —
# c'est tout ce qui separe ce test d'un test qui ne prouve rien :
#   1 octet  « - »  (-)   2 octets « é » « è » (é è)
#   3 octets « — »  (—)   4 octets « 😀 » (😀, PAIRE de substitution)
# Mesure : sans le « - », muter oc(cp) en oc(cp+1) dans la branche ASCII de
# l'encodeur PASSAIT le test — aucune sequence sous U+0080 n'etait exercee. Sans
# l'emoji, la branche 4 octets et la recomposition de paire n'auraient aucune
# couverture. Si tu alleges ce nom, tu rouvres ces trous.
mkdir -p "$VAULT/Conventions"
cat > "$VAULT/Spec — Sécurité 😀 des accès - v2.md" <<'FIN'
---
title: "Spec — Sécurité 😀 des accès - v2"
tags:
  - type/spec
  - statut/reference
date: 2026-08-04
---

> [!info] Note de test du hook, jetable.

# Spec — Sécurité 😀 des accès - v2

← [[Carte qui n existe pas]]
FIN

abs=$(cd "$VAULT" && pwd)
BS=$(printf '\134')

# Deux ecritures du MEME chemin : celle d'un client qui echappe (JSON Windows)
# et celle d'un client qui n'echappe pas. Les deux doivent donner le meme verdict.
esc="${abs}/Spec ${BS}u2014 S${BS}u00e9curit${BS}u00e9 ${BS}ud83d${BS}ude00 des acc${BS}u00e8s ${BS}u002d v2.md"
plain="${abs}/Spec — Sécurité 😀 des accès - v2.md"

run() {
  printf '{"tool_name":"Write","tool_input":{"file_path":"%s"}}' "$1" \
    | env "$VAR=$VAULT" bash "$HOOK" 2>&1
  return $?
}

# Le meme appel, mais sous une locale qui N'EXISTE PAS — ce que « C.UTF-8 » vaut
# sur macOS. bash retombe alors en C, la case ou l'ancienne conversion cassait.
#
# Le rapport du hook sort sur STDERR (c'est son canal) : on garde donc 2>&1, et on
# retire la seule ligne que bash y ajoute de son propre chef, l'avertissement
# setlocale. Un « 2>/dev/null » jetterait le rapport avec l'avertissement et ferait
# passer le test pour un echec — verifie, il l'a fait.
run_locale_absente() {
  printf '{"tool_name":"Write","tool_input":{"file_path":"%s"}}' "$1" \
    | env "$VAR=$VAULT" LC_ALL=pas_une_locale.UTF-8 LC_CTYPE=pas_une_locale.UTF-8 LANG= \
      bash "$HOOK" 2>&1
  rc=$?
  return $rc
}

fail=0

out_plain=$(run "$plain"); rc_plain=$?
out_esc=$(run "$esc");     rc_esc=$?

echo "-- chemin NON echappe (contre-epreuve) : exit=$rc_plain, $(printf '%s' "$out_plain" | wc -c) octets"
case "$out_plain" in
  *"LIEN CASSE"*) echo "   OK   le constat sort" ;;
  *) echo "   FAIL le constat ne sort pas — le test lui-meme est casse, corrige-le avant de conclure"; fail=1 ;;
esac

echo "-- chemin ECHAPPE (le cas du bug)      : exit=$rc_esc, $(printf '%s' "$out_esc" | wc -c) octets"
case "$out_esc" in
  *"LIEN CASSE"*) echo "   OK   le constat sort aussi" ;;
  *) echo "   FAIL SILENCE sur un chemin echappe — c'est exactement le bug du 04-08."
     echo "        Verifie que le case \\u de brain-note-check.sh convertit bien en octets."
     fail=1 ;;
esac

if [ "$out_plain" = "$out_esc" ] && [ "$rc_plain" = "$rc_esc" ]; then
  echo "-- les deux ecritures donnent le MEME verdict : OK"
else
  echo "-- les deux ecritures divergent : FAIL"
  fail=1
fi

# Le code 2 n'est pas un detail de forme : en PostToolUse, c'est LUI qui fait remonter
# stderr a Claude. A 0, le hook peut ecrire LIEN CASSE sur stderr et n'etre lu par
# personne : le constat existe, il est adresse a personne. C'est le silence meme que ce
# fichier existe pour empecher. La comparaison ci-dessus ne l'attrape pas, elle est
# satisfaite par DEUX ZEROS ; l'egalite des codes ne dit rien de leur valeur. On l'affirme.
if [ "$rc_esc" = "2" ]; then
  echo "-- chemin ECHAPPE : exit 2, le constat remonte a Claude : OK"
else
  echo "-- chemin ECHAPPE : exit $rc_esc au lieu de 2 : FAIL"
  echo "        A ce code, stderr n'est pas remonte : le constat est ecrit pour personne."
  fail=1
fi

# Le filtrage se fait APRES la capture, jamais dans un tube : « $? » derriere un tube
# est celui de grep, pas celui du hook, et la comparaison des codes ne dirait plus rien.
raw_loc=$(run_locale_absente "$esc"); rc_loc=$?
out_loc=$(printf '%s\n' "$raw_loc" | grep -v 'setlocale')
echo "-- chemin ECHAPPE, LOCALE HOSTILE      : exit=$rc_loc, $(printf '%s' "$out_loc" | wc -c) octets"
# Deux conditions, et la premiere n'est pas superflue : « meme verdict » seul est
# satisfait par DEUX SILENCES. Mesure faite : sans le controle du contenu, ce bloc
# annoncait OK sur une version deliberement cassee. Un controle qui ne peut pas
# echouer ne prouve rien, c'est la lecon la plus chere de ce depot.
#
# Et le controle du contenu se fait en « case », pas en « ${var##motif} » : sur une
# chaine VIDE, le retrait de motif rend vide lui aussi, donc « -z » repondait vrai —
# la meme fausse reussite, deplacee d'un cran.
loc_ok=0
case "$out_loc" in *"LIEN CASSE"*) loc_ok=1 ;; esac
if [ "$loc_ok" -eq 1 ] && [ "$out_loc" = "$out_esc" ] && [ "$rc_loc" = "$rc_esc" ]; then
  echo "   OK   meme verdict qu'avec une locale valide, et non vide"
else
  echo "   FAIL verdict vide ou different sous locale hostile — c'est la panne du 04-08."
  fail=1
fi

echo
[ "$fail" -eq 0 ] && { echo "PASS"; exit 0; } || { echo "FAIL"; exit 1; }
