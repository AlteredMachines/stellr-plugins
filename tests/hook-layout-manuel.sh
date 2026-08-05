#!/bin/bash
# Verrou sur la RESOLUTION DU LINT par brain-note-check.sh.
#
# CE QUE CE TEST EMPECHE DE REVENIR : le hook construisait le chemin de lint.sh par
# « ${CLAUDE_PLUGIN_ROOT:-$HERE/../..}/skills/vault-brain/scripts/lint.sh » — un repli
# qui n'est vrai que dans l'arborescence d'un plugin. Pose a la main sous
# ~/.claude/skills/vault-brain/ (hooks/ et scripts/ voisins), ce chemin ne designe aucun
# fichier : le test « [ -f "$LINT" ] || exit 0 » sort alors 0 EN SILENCE, et le controle
# d'hygiene n'existe plus. Aucune alerte ne l'aurait signale.
#
# Le test compare le verdict rendu depuis l'arborescence du DEPOT et depuis une
# arborescence MANUELLE fabriquee ici : les deux doivent dire la meme chose.
#
# Usage : bash tests/hook-layout-manuel.sh

set -u

HERE=$(cd "$(dirname "$0")" && pwd)
SRC="$HERE/.."
HOOK_REPO="$SRC/vault-brain/hooks/scripts/brain-note-check.sh"
LINT_SRC="$SRC/vault-brain/skills/vault-brain/scripts/lint.sh"
VAR=VAULT_BRAIN_PATH

[ -f "$HOOK_REPO" ] || { echo "FAIL : hook introuvable a $HOOK_REPO"; exit 1; }
[ -f "$LINT_SRC" ]  || { echo "FAIL : lint introuvable a $LINT_SRC"; exit 1; }

TMP=$(mktemp -d "${TMPDIR:-/tmp}/hook-layout.XXXXXX") || exit 1
trap 'rm -rf "$TMP"' EXIT

# --- Un coffre minimal portant un defaut que lint.sh sait voir : un lien non resolu.
VAULT="$TMP/coffre"
mkdir -p "$VAULT/Conventions"
cat > "$VAULT/Note d essai.md" <<'FIN'
---
title: "Note d essai"
tags:
  - type/spec
  - statut/reference
date: 2026-08-05
---

> [!info] Note de test du hook, jetable.

# Note d essai

← [[Carte qui n existe pas]]
FIN

# --- L'arborescence MANUELLE : le dossier de skill, hooks a plat a cote de scripts/.
#     C'est exactement ce que INSTALLATION.md fait poser sous ~/.claude/skills/.
SKILLDIR="$TMP/manuel/vault-brain"
mkdir -p "$SKILLDIR/hooks" "$SKILLDIR/scripts"
cp "$HOOK_REPO" "$SKILLDIR/hooks/"
cp "$LINT_SRC"  "$SKILLDIR/scripts/"

# CLAUDE_PLUGIN_ROOT est mise a VIDE, pas laissee au hasard de l'environnement : c'est
# l'etat reel hors installation marketplace, et le candidat qui s'en sert doit etre saute.
run() {
  printf '{"tool_name":"Write","tool_input":{"file_path":"%s"}}' "$VAULT/Note d essai.md" \
    | env "$VAR=$VAULT" CLAUDE_PLUGIN_ROOT= bash "$1" 2>&1
}

fail=0

out_repo=$(run "$HOOK_REPO");                  rc_repo=$?
out_man=$(run "$SKILLDIR/hooks/brain-note-check.sh"); rc_man=$?

echo "-- arborescence du DEPOT (contre-epreuve) : exit=$rc_repo, $(printf '%s' "$out_repo" | wc -c) octets"
case "$out_repo" in
  *"LIEN CASSE"*) echo "   OK   le constat sort" ;;
  *) echo "   FAIL le constat ne sort pas — le test lui-meme est casse, corrige-le avant de conclure"; fail=1 ;;
esac

echo "-- arborescence MANUELLE (le cas du bug)  : exit=$rc_man, $(printf '%s' "$out_man" | wc -c) octets"
case "$out_man" in
  *"LIEN CASSE"*) echo "   OK   le constat sort aussi" ;;
  *) echo "   FAIL SILENCE sur l'arborescence manuelle — le hook n'a pas trouve son lint."
     echo "        Verifie la boucle de resolution de LINT dans brain-note-check.sh."
     fail=1 ;;
esac

if [ "$rc_repo" = "$rc_man" ]; then
  echo "-- les deux arborescences rendent le MEME code de sortie : OK"
else
  echo "-- codes de sortie divergents ($rc_repo vs $rc_man) : FAIL"
  fail=1
fi

echo
[ "$fail" -eq 0 ] && { echo "PASS"; exit 0; } || { echo "FAIL"; exit 1; }
