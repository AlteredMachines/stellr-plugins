# vault-brain

Perpetual memory for Claude Code, backed by an Obsidian vault. The vault *is* the
second brain — vault-brain reads and writes it directly, in the vault's own
conventions, and prefers writing nothing over adding clutter.

Install: `claude plugin marketplace add AlteredMachines/vault-brain`, then
`claude plugin install vault-brain@vault-brain`. The [root README](../README.md)
walks through the whole setup — Obsidian prerequisite, `VAULT_BRAIN_PATH`, first
command.

## What it does

- **Session start** — a `SessionStart` hook injects `_meta/hot.md` (recent-context
  cache, 2000-word budget) **plus a block of live measurements**: note count, hot
  cache size vs budget, log size vs rotation threshold, pending inbox drafts,
  purgeable archives. Measured numbers beat remembered ones — every drift observed
  on this vault was a stale hand-copied figure.
- **Setup** — `/vault-brain setup` writes `Conventions/Conventions du coffre.md`, the
  file everything else depends on: where notes go, how they are named, how coarsely
  they are cut, and who arbitrates structural choices. See *Configuration* below.
- **Ingest** — turn a file / URL / pasted text / the conversation into a well-placed,
  well-tagged note, cut at the granularity the vault declares.
- **Recall** — `hot.md` → the domain MOC → `scripts/find.sh` (frontmatter-first
  literal search), then synthesize with `[[wikilink]]` citations.
- **Save** — capture a decision / spec / idea as a clean, linked note.
- **Inbox** — process `_Inbox/` drafts into proper notes; originals are archived in
  `Traité/` with a `traite:` date stamp, then **auto-purged to the vault's
  `.trash/` after 30 days** (reversible, logged, standing authorization).
- **Lint** — `/vault-brain lint` runs the bundled `scripts/lint.sh` (broken links
  resolved against filenames + frontmatter **aliases** + attachments, tags vs
  taxonomy, stale statuses, orphans, stubs, secrets, `_meta` budgets), then Claude
  interprets: known false positives are filtered, fixes proposed, nothing
  destructive without confirmation.
- **Learn** — `/vault-brain learn`: event-driven self-improvement journal
  (`learning.md`). A lesson seen three times gets promoted into the skill, its
  references, or its scripts.
- **Mid-session** — two more hooks work while you talk. `UserPromptSubmit` matches your
  message against the vault's real link targets (filenames + aliases + title segments)
  and lays down **at most four pointers** — note name and path, never content, silence
  when nothing matches. `PostToolUse` runs `lint.sh --file` on every note just written
  and reports what it measured. Both **warn, never block**: the write already happened,
  and a hook that vetoed would be imposing conventions on the vault.
- **Session end** — a `Stop` hook fires **at most once per session** (deterministic
  anti-loop guard) and injects a reminder that includes the **measured hot-cache
  word count**, so budget drift is visible at the exact moment Claude decides
  whether to refresh. The hook never writes to the vault itself.

## Design principles

1. **Obey the vault's conventions, don't impose new ones.** Both convention files
   live in the vault and are read at write time: `Conventions/Taxonomie & Tags
   Obsidian.md` (the tags) and `Conventions/Conventions du coffre.md` (placement tree,
   naming, granularity, arbitration regime). The taxonomy evolves on two tiers:
   demonstrable leaf values (`tech/x`, `client/x`) are added autonomously and logged;
   structural changes (`domaine/`, `type/`, new axes) follow the vault's `arbitrage`
   key — `expert` proposes and never decides, `assiste` decides and writes the dated
   decision back into the conventions file.
2. **Prefer silence over clutter.** No empty notes, no placeholder files, no
   folders created "for later." Enrich an existing note before creating a new one.
3. **The MOCs are the index.** No competing auto-generated `index.md`.
4. **Scripts measure, Claude judges.** Counts, budgets and link resolution live in
   deterministic bash; interpretation and taste stay with the model.

## Layout

```
vault-brain/
├── .claude-plugin/plugin.json
├── skills/vault-brain/
│   ├── SKILL.md
│   ├── learning.md                # self-improvement journal (event-driven)
│   ├── references/{setup,conventions,ingest,inbox,lint}.md
│   └── scripts/
│       ├── lint.sh                # all vault health measurements (--status mode)
│       └── find.sh                # frontmatter-first literal search
└── hooks/
    ├── hooks.json                 # 4 command hooks: SessionStart, UserPromptSubmit,
    │                              #   PostToolUse (Write|Edit), Stop
    └── scripts/
        ├── brain-session-start.sh # injects hot.md + live vault measurements
        ├── brain-recall.sh        # UserPromptSubmit: ≤4 pointers to notes the message cites
        ├── brain-note-check.sh    # PostToolUse: runs lint.sh --file on the note just written
        └── brain-session-stop.sh  # one-shot reminder w/ measured hot size, anti-loop
```

## Configuration

*Install-time summary. The authoritative protocol — both regimes, the templates, the
verification commands — lives in `skills/vault-brain/references/setup.md`.*

### `VAULT_BRAIN_PATH` — required, no fallback

There is **no default vault path**. On a machine that is not the author's, a missing
variable must fail loudly rather than silently walk someone else's disk. Set it in the
`env` key of `~/.claude/settings.json`, **with forward slashes**, no trailing slash,
no `~`:

```json
{
  "env": {
    "VAULT_BRAIN_PATH": "C:/Users/<me>/Documents/Obsidian/<MyVault>"
  }
}
```

The key is read **at session start** — open a new session after editing it. The six
files that use the variable do not react alike: `lint.sh` and `find.sh` exit 1 naming
the variable, the `SessionStart` hook prints the settings line to copy, and the three
other hooks **disable themselves silently** (a hook that shouted on every message would
be worse than the problem). So a silence is not a green light — verify with
`bash <path>/lint.sh --status`: a `=== MESURES ===` block means the vault was found.

### `Conventions/Conventions du coffre.md` — the vault speaks for itself

The placement tree, the file-naming style, the note granularity and **who arbitrates
structural choices** are properties of *your* vault, not of this skill. They live in
`Conventions/Conventions du coffre.md`, written by **`/vault-brain setup`** — which
picks its regime on a measurement, not a question: under 5 knowledge notes, *amorce*
(three questions, no business folder created); at or above, *inférence* (the vault is
read, its conventions are proposed for validation).

Two fenced blocks in that file are parsed by `lint.sh` (**real tabs**, not spaces):

| Block | Lines | Keys / fields |
|---|---|---|
| `brain-conf` | `key<TAB>value` | `nommage` (`title-case-fr` · `title-case-en` · `libre`) · `nommage-controle` (`on` · `off`) · `granularite` (`substantielle` · `atomique`) · `arbitrage` (`expert` · `assiste`) · `langue` (`fr` · `en`) |
| `brain-arbre` | `path<TAB>criterion<TAB>flags` | usually one line per top-level folder, but **a sub-folder gets its own line when it deserves a flag its parent does not** (`Projets/` bare, `Projets/Entretiens/` with `confirmer`). When two lines cover the same path, **the most specific — the longest — wins**; `--conf` prints them longest-first so the first match is the right one. The only flag is `confirmer` (ask before writing there) |

Without the file the skill degrades to **neutral** — no placement tree, naming check
off, `granularite=substantielle`, `arbitrage=expert`, `langue=fr`. That is a silence,
not a failure: `/vault-brain status` is what reports it. Check the effective
configuration with `bash <path>/lint.sh --conf`; a key marked `(defaut)` means its
line was never read (missing tab, typo, or an unclosed fence).

Budgets (hard-checked by hooks and lint): `hot.md` ≤ 2000 words · `log.md` rotates
to `_meta/log-archive/` beyond 200 KB · inbox archives purge at 30 days.

## Usage

Mostly natural language — *"ingest this file"*, *"what do we know about X"*,
*"save this decision"*, *"traite ma boîte"*. Explicit commands:
`/vault-brain status`, `/vault-brain lint`, `/vault-brain learn`,
`/vault-brain setup`.

After installing or updating, **restart Claude Code** so the hooks load.

## Environment notes (hard-won)

- Bash scripts are pure bash: `jq` is absent from the target machine; line endings
  must be LF.
- Never combine `grep -i` with `-F` — Git Bash/MSYS grep SIGABRTs on that pair.
  Case-insensitive matching uses `awk index(tolower(...))` instead.
- `find -not -path` filters silently fail with absolute Windows-style paths under
  MSYS: always `cd` into the vault and use relative paths.

## Provenance

Dérivé de `AlteredMachines/altered-claude-skills` @ `ee4f12a` (2026-08-04). Les
correctifs de fond se portent des deux côtés — il n'y a pas de synchronisation
automatique.
