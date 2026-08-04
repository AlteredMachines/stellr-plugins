#!/bin/bash
# Hook Stop du coffre Stellr — rappel de consignation memoire, ANTI-BOUCLE deterministe.
#
# Pourquoi un command hook et pas un prompt hook :
#   Un hook Stop de type "prompt" ne fait qu'une evaluation oui/non ; pour declencher une
#   action il doit "block", ce qui relance l'agent, qui re-stop, qui re-block... -> boucle
#   (spam de lignes "(en veille)"). L'anti-boucle doit etre DETERMINISTE, pas confie a un LLM.
#
# Deux gardes, dans cet ordre :
#   1. stop_hook_active == true  -> on est deja dans une relance declenchee par un Stop hook : on sort.
#   2. sentinel de session deja pose -> rappel deja emis cette session : on sort.
# Resultat : au plus UNE injection par session, jamais de boucle.
#
# Ce hook n'ecrit rien lui-meme dans le coffre : il injecte un rappel que l'agent principal
# traite via la skill stellr-brain (il decide de consigner ou non).

set -u

input=$(cat)

# --- Garde 1 (officielle) : relance deja en cours a cause d'un Stop hook -> approuver l'arret. ---
if printf '%s' "$input" | tr '\n' ' ' | grep -Eq '"stop_hook_active"[[:space:]]*:[[:space:]]*true'; then
  exit 0
fi

# --- Sentinel par session (garantie deterministe, meme si stop_hook_active n'est pas fourni). ---
session_id=$(printf '%s' "$input" | tr '\n' ' ' \
  | sed -n 's/.*"session_id"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p')
[ -n "$session_id" ] || session_id="default"
SENTINEL_DIR="${TMPDIR:-/tmp}/stellr-brain"
SENTINEL="$SENTINEL_DIR/stop-$session_id"

# --- Garde 2 : rappel deja emis pour cette session -> stop net. ---
if [ -f "$SENTINEL" ]; then
  exit 0
fi

# --- Coffre absent -> rien a faire (et on ne pose pas de sentinel). ---
VAULT="${STELLR_VAULT_PATH:-}"
if [ -z "$VAULT" ] || [ ! -d "$VAULT" ]; then
  exit 0
fi
if [ ! -d "$VAULT/_meta" ]; then
  exit 0
fi

# --- Marque la session (+ purge d'hygiene des sentinels de plus de 7 jours). ---
mkdir -p "$SENTINEL_DIR" 2>/dev/null || true
find "$SENTINEL_DIR" -type f -mtime +7 -delete 2>/dev/null || true
: > "$SENTINEL" 2>/dev/null || true

# --- Mesure du hot cache : la derive de budget doit etre visible au moment exact ou ---
# --- l'agent decide de rafraichir ou non (budget synchronise avec SKILL.md).        ---
HOT_BUDGET_WORDS=2000
hot_words=0
[ -f "$VAULT/_meta/hot.md" ] && hot_words=$(wc -w < "$VAULT/_meta/hot.md" | tr -d ' ')
BUDGET_NOTE="hot.md fait actuellement $hot_words mots pour un budget de $HOT_BUDGET_WORDS."
if [ "$hot_words" -gt "$HOT_BUDGET_WORDS" ]; then
  BUDGET_NOTE="$BUDGET_NOTE DEPASSEMENT : degraisse en consignant le recit dans log.md — chaque chantier ne garde que action restante + piege + date log.md."
fi

# --- Injecte UN rappel discret, non bloquant. Pas de guillemets doubles dans le message. ---
MSG="[stellr-brain] Rappel de fin de session (emis une seule fois). Si cette session a produit un travail, une decision ou une info notable, mets a jour le hot cache du coffre Stellr via la skill stellr-brain : rafraichis _meta/hot.md et ajoute une ligne datee a _meta/log.md, sans jamais creer de note automatiquement. $BUDGET_NOTE Sinon, ne touche a rien et termine SANS commenter ce rappel ni ecrire de ligne de remplissage."
printf '{"hookSpecificOutput":{"hookEventName":"Stop","additionalContext":"%s"},"suppressOutput":true}\n' "$MSG"
exit 0
