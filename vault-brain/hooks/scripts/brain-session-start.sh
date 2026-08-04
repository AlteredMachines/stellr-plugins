#!/bin/bash
set -euo pipefail

# Le coffre Obsidian de l'utilisateur = second cerveau. Configurable via VAULT_BRAIN_PATH.
VAULT="${VAULT_BRAIN_PATH:-}"
if [ -z "$VAULT" ]; then
  echo "[vault-brain] VAULT_BRAIN_PATH n'est pas definie : la memoire du coffre est inactive."
  echo "[vault-brain] Ajoute-la dans la cle \"env\" de ~/.claude/settings.json, en barres obliques :"
  echo "[vault-brain]   \"env\": { \"VAULT_BRAIN_PATH\": \"C:/Users/<toi>/Obsidian/<MonCoffre>\" }"
  echo "[vault-brain] Puis relance une session et lance /vault-brain setup."
  exit 0
fi
if [ ! -d "$VAULT" ]; then
  echo "[vault-brain] VAULT_BRAIN_PATH pointe vers un dossier introuvable : $VAULT"
  echo "[vault-brain] Corrige le chemin dans ~/.claude/settings.json (barres obliques), puis relance une session."
  exit 0
fi

# Budgets (source de verite : SKILL.md de vault-brain — garder synchronise).
HOT_BUDGET_WORDS=2000
LOG_MAX_KB=200

HOT="$VAULT/_meta/hot.md"
LOG="$VAULT/_meta/log.md"

echo "=== VAULT BRAIN — Contexte de session ==="
echo ""

if [ -f "$HOT" ]; then
  # Le hot cache : contexte recent, lu en premier (memoire pas chere).
  cat "$HOT"
else
  echo "[vault-brain] Pas encore de hot cache (_meta/hot.md)."
  echo "[vault-brain] Lance /vault-brain setup pour initialiser la memoire du coffre."
fi

# --- Mesures deterministes du coffre (zero token LLM, zero jugement). ---
# Chaque chiffre ci-dessous est MESURE au demarrage : ne jamais le recopier de memoire
# dans hot.md — c'est precisement la classe de derive que ce bloc elimine.
# NB : cd + chemins RELATIFS obligatoires — sous Git Bash/MSYS, un -not -path avec
# chemin absolu style "E:/..." ne filtre pas (conversion de chemins silencieuse).

cd "$VAULT" || exit 0

# Meme perimetre que lint.sh (bloc « Perimetre ») — il en est la source de verite, et
# deux compteurs qui se definissent chacun de leur cote finissent toujours par diverger.
# Hors perimetre : espaces techniques et _Inbox/ (depots bruts, racine ET Traite/ — un
# brouillon archive n'est plus une note). Les livrables Output-<skill>/ sont des artefacts
# dates : comptes a part du savoir, jamais fondus dans le total.
notes_count=$(find . -name '*.md' \
  -not -path './_meta/*' \
  -not -path './.trash/*' \
  -not -path './.obsidian/*' \
  -not -path './_Inbox/*' 2>/dev/null | wc -l | tr -d ' ')

livrables_count=$(find . -path './Output-*' -name '*.md' 2>/dev/null | wc -l | tr -d ' ')
savoir_count=$(( notes_count - livrables_count ))

hot_words=0
[ -f "$HOT" ] && hot_words=$(wc -w < "$HOT" | tr -d ' ')

log_kb=0
[ -f "$LOG" ] && log_kb=$(( $(wc -c < "$LOG") / 1024 ))

# Brouillons en attente : racine de _Inbox/, hors "A propos*" et hors Traite/.
inbox_pending=0
if [ -d "_Inbox" ]; then
  inbox_pending=$(find _Inbox -maxdepth 1 -name '*.md' \
    ! -name 'À propos*' ! -name 'A propos*' 2>/dev/null | wc -l | tr -d ' ')
fi

# Brouillons traites purgeables : dans _Inbox/Traite/, plus vieux que 30 jours (signal
# rapide par mtime ; la purge reelle fait foi sur le tampon frontmatter "traite:").
purgeable=0
if [ -d "_Inbox" ]; then
  traite_dir=$(find _Inbox -maxdepth 1 -type d -name 'Trait*' 2>/dev/null | head -1)
  if [ -n "$traite_dir" ]; then
    purgeable=$(find "$traite_dir" -name '*.md' -mtime +30 2>/dev/null | wc -l | tr -d ' ')
  fi
fi

echo ""
echo "--- Mesures du coffre (calculees a l'instant par le hook — elles font foi) ---"
echo "Notes de savoir : $savoir_count (+ $livrables_count livrables) | hot.md : $hot_words mots (budget $HOT_BUDGET_WORDS) | log.md : $log_kb Ko (rotation a $LOG_MAX_KB) | _Inbox en attente : $inbox_pending | Traite purgeable >30 j : $purgeable"

if [ "$hot_words" -gt "$HOT_BUDGET_WORDS" ]; then
  echo "[!] hot.md depasse son budget : au prochain rafraichissement, degraisser (le recit part dans log.md, on garde action restante + piege + date)."
fi
if [ "$log_kb" -gt "$LOG_MAX_KB" ]; then
  echo "[!] log.md depasse $LOG_MAX_KB Ko : proposer la rotation vers _meta/log-archive/ (voir skill vault-brain, geste lint)."
fi
if [ "$inbox_pending" -gt 0 ]; then
  echo "[!] $inbox_pending brouillon(s) attendent dans _Inbox/ : le signaler a l'utilisateur et proposer de traiter la boite (ne pas traiter d'office)."
fi
if [ "$purgeable" -gt 0 ]; then
  echo "[!] $purgeable brouillon(s) traites depuis plus de 30 j : purge vers .trash/ au prochain traitement d'inbox ou lint (autorisation permanente, tracer dans log.md)."
fi

echo ""
ACCUEIL=$(find _MOC -maxdepth 1 -name 'Accueil*.md' 2>/dev/null | head -1) || true
if [ -n "$ACCUEIL" ]; then
  echo "=== Fin contexte — pour aller plus loin : lis $ACCUEIL ==="
else
  echo "=== Fin contexte ==="
fi
