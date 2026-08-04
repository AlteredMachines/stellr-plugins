#!/bin/bash
# Verrou de non-regression sur brain-note-check.sh.
#
# CE QUE CE TEST EMPECHE DE REVENIR (mesure du 2026-08-04, bash 5.2.37 sous MSYS) :
# la conversion « \uXXXX » -> octets suit la LOCALE, et celle des hooks peut etre
# vide. Sans LC_ALL=C.UTF-8, printf '%b' rend « é » en latin-1 (E9 au lieu de
# C3 A9) et ne convertit « — » PAS DU TOUT. Le chemin obtenu n'existe pas,
# lint.sh --file ne le voit jamais, et le hook sort 0 EN SILENCE sur toute note
# au titre accentue — la plupart d'un coffre francophone.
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

# Un coffre minimal. La note porte un titre accentue ET un tiret cadratin — les
# deux classes que la conversion doit franchir — plus un defaut que lint.sh sait
# voir : un wikilink vers une note inexistante.
mkdir -p "$VAULT/Conventions"
cat > "$VAULT/Spec — Sécurité des accès.md" <<'FIN'
---
title: "Spec — Sécurité des accès"
tags:
  - type/spec
  - statut/reference
date: 2026-08-04
---

> [!info] Note de test du hook, jetable.

# Spec — Sécurité des accès

← [[Carte qui n existe pas]]
FIN

abs=$(cd "$VAULT" && pwd)
BS=$(printf '\134')

# Deux ecritures du MEME chemin : celle d'un client qui echappe (JSON Windows)
# et celle d'un client qui n'echappe pas. Les deux doivent donner le meme verdict.
esc="${abs}/Spec ${BS}u2014 S${BS}u00e9curit${BS}u00e9 des acc${BS}u00e8s.md"
plain="${abs}/Spec — Sécurité des accès.md"

run() {
  printf '{"tool_name":"Write","tool_input":{"file_path":"%s"}}' "$1" \
    | env "$VAR=$VAULT" bash "$HOOK" 2>&1
  return $?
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
     echo "        Verifie que le case \\u de brain-note-check.sh convertit sous LC_ALL=C.UTF-8."
     fail=1 ;;
esac

if [ "$out_plain" = "$out_esc" ] && [ "$rc_plain" = "$rc_esc" ]; then
  echo "-- les deux ecritures donnent le MEME verdict : OK"
else
  echo "-- les deux ecritures divergent : FAIL"
  fail=1
fi

echo
[ "$fail" -eq 0 ] && { echo "PASS"; exit 0; } || { echo "FAIL"; exit 1; }
