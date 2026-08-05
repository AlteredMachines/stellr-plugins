#!/bin/bash
set -euo pipefail

# Le coffre Obsidian de l'utilisateur = second cerveau. Configurable via VAULT_BRAIN_PATH.
VAULT="${VAULT_BRAIN_PATH:-}"
if [ -z "$VAULT" ]; then
  echo "[vault-brain] VAULT_BRAIN_PATH n'est pas definie : la memoire du coffre est inactive."
  echo "[vault-brain] Ajoute-la dans la cle \"env\" de ~/.claude/settings.json, en barres obliques :"
  # L'exemple ne suppose aucun systeme : c'est le message que voit un lecteur en difficulte,
  # et INSTALLATION.md l'y envoie explicitement. Un seul exemple Windows y egarait macOS/Linux.
  echo "[vault-brain]   macOS/Linux : \"env\": { \"VAULT_BRAIN_PATH\": \"/Users/<toi>/Obsidian/<MonCoffre>\" }"
  echo "[vault-brain]   Windows     : \"env\": { \"VAULT_BRAIN_PATH\": \"C:/Users/<toi>/Obsidian/<MonCoffre>\" }"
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
PURGE_DAYS=30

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

# Brouillons traites purgeables : le tampon frontmatter « traite: » fait foi, comme
# pour la purge elle-meme ; repli sur le mtime quand il manque ou qu'il est illisible.
#
# ⚠️ Ce comptage se faisait au MTIME SEUL, sous une banniere qui annonce que ces
# chiffres font foi. Les deux mesures divergent des qu'un brouillon est touche apres
# son traitement (sync, copie, edition tardive) ou restaure avec ses dates d'origine.
# Reproduit le 05-08 sur quatre brouillons fabriques : le hook comptait « tampon
# recent / mtime vieux » et ratait « tampon vieux / mtime recent ». Les TOTAUX
# coincidaient — deux erreurs qui s'annulent — et un controle qui compare des nombres
# ne l'aurait jamais vu. C'est la comparaison des ENSEMBLES qui l'a sorti.
#
# UNE passe awk sur tous les brouillons (le cout d'un spawn domine sous MSYS), et
# l'age se calcule en jours civils, en arithmetique pure : « date -d » n'existe pas
# sur BSD, et l'y appeler rendrait ce compteur muet plutot que faux — c'est la meme
# formule que days_civil() du lint, pour que les deux ne puissent pas diverger.
purgeable=0
traite_dir=""
[ -d "_Inbox" ] && traite_dir=$(find _Inbox -maxdepth 1 -type d -name 'Trait*' 2>/dev/null | head -1)
if [ -n "$traite_dir" ]; then
  old_by_mtime=$(find "$traite_dir" -name '*.md' -mtime +$PURGE_DAYS 2>/dev/null)
  verdicts=$(find "$traite_dir" -name '*.md' 2>/dev/null | tr '\n' '\0' \
    | xargs -0 awk -v today="$(date +%Y-%m-%d)" -v limit="$PURGE_DAYS" '
      function civil(s,   p, y, m, d, era, yoe, doy, doe) {
        if (split(s, p, "-") != 3) return ""
        y = p[1] + 0; m = p[2] + 0; d = p[3] + 0
        if (y < 1 || m < 1 || m > 12 || d < 1 || d > 31) return ""
        if (m <= 2) { y--; m += 12 }
        era = int(y / 400); yoe = y - era * 400
        doy = int((153 * (m - 3) + 2) / 5) + d - 1
        doe = yoe * 365 + int(yoe / 4) - int(yoe / 100) + doy
        return era * 146097 + doe - 719468
      }
      function emit(   snum) {
        done = 1
        if (stamp == "") { print FILENAME "\tNOSTAMP"; return }
        snum = civil(stamp)
        if (snum == "" || tnum == "") { print FILENAME "\tNOSTAMP"; return }
        print FILENAME "\t" ((tnum - snum) > limit ? "OLD" : "FRESH")
      }
      BEGIN { tnum = civil(today) }
      FNR == 1 { infm = ($0 == "---") ? 1 : 0; stamp = ""; done = 0; next }
      done { next }
      infm == 1 && $0 == "---" { infm = 0; emit(); next }
      infm == 1 && /^traite:/ { stamp = $2; sub(/[ \t\r]+$/, "", stamp) }' 2>/dev/null)
  while IFS="$(printf '\t')" read -r f v; do
    [ -n "$f" ] || continue
    case "$v" in
      OLD) purgeable=$((purgeable + 1)) ;;
      NOSTAMP) case "$old_by_mtime" in *"$f"*) purgeable=$((purgeable + 1)) ;; esac ;;
    esac
  done <<EOF
$verdicts
EOF
fi

echo ""
echo "--- Mesures du coffre (calculees a l'instant par le hook — elles font foi) ---"
echo "Notes de savoir : $savoir_count (+ $livrables_count livrables) | hot.md : $hot_words mots (budget $HOT_BUDGET_WORDS) | log.md : $log_kb Ko (rotation a $LOG_MAX_KB) | _Inbox en attente : $inbox_pending | Traite purgeable >$PURGE_DAYS j : $purgeable"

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
  echo "[!] $purgeable brouillon(s) traites depuis plus de $PURGE_DAYS j : purge vers .trash/ au prochain traitement d'inbox ou lint (autorisation permanente, tracer dans log.md)."
fi

echo ""
ACCUEIL=$(find _MOC -maxdepth 1 -name 'Accueil*.md' 2>/dev/null | head -1) || true
if [ -n "$ACCUEIL" ]; then
  echo "=== Fin contexte — pour aller plus loin : lis $ACCUEIL ==="
else
  echo "=== Fin contexte ==="
fi
