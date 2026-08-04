# Boîte de dépôt — `_Inbox/`

Traitement des brouillons déposés par l'utilisateur, et cycle de vie complet : dépôt → mise au propre → archivage tamponné → purge automatique vers `.trash/`.

La boîte est décrite côté coffre dans `_Inbox/À propos — Boîte de dépôt.md` (note de l'utilisateur, à ne jamais traiter ni purger). Ce fichier-ci porte le protocole côté skill.

## Le geste — « traite ma boîte », « vide l'inbox »

1. **Lister** les brouillons : les `.md` à la racine de `_Inbox/`, en ignorant `À propos — Boîte de dépôt.md` et le sous-dossier `Traité/`. Le hook SessionStart compte déjà les brouillons en attente — s'il en a signalé, proposer le traitement ; ne jamais traiter d'office.
2. **Traiter chaque brouillon** comme une ingestion (`ingest.md`) : lire en entier, décider enrichir vs créer, découper selon la clé `granularite` du coffre, ranger selon les conventions (frontmatter, callout, uplink, wikilinks, MOC).
3. **Montrer le plan d'abord** si un brouillon est ambigu ou volumineux ; sinon écrire. Écriture dans un dossier dont la ligne de `brain-arbre` porte le drapeau `confirmer` : toujours confirmer.
4. **Archiver l'original** dans `_Inbox/Traité/` — jamais supprimé à ce stade. Au déplacement, **tamponner la date de traitement** dans le frontmatter du brouillon :
   - s'il a un frontmatter : ajouter `traite: AAAA-MM-JJ` ;
   - s'il n'en a pas (cas normal d'un brouillon) : en préfixer un minimal `---\ntraite: AAAA-MM-JJ\n---`.
   Ce tampon est ce qui rend la purge fiable — la date de fichier (mtime) ment dès qu'un outil de sync retouche les fichiers.
5. **Journaliser** dans `_meta/log.md` : brouillons traités, notes produites/enrichies, liens posés.

## Purge automatique — 30 jours après traitement

**Autorisation permanente, décidée par l'utilisateur le 2026-07-27** : un brouillon archivé dans `Traité/` depuis plus de 30 jours est déplacé vers le **`.trash/` du coffre** — pas de suppression définitive, Obsidian gère ce dossier et le geste reste réversible. C'est cette réversibilité qui permet l'automatisme sans re-confirmation.

- **Quand** : à chaque traitement d'inbox et à chaque `lint` (le script `scripts/lint.sh` liste les purgeables ; le hook SessionStart en signale le nombre).
- **Critère** : le tampon `traite:` fait foi ; mtime en repli si un fichier ancien n'a pas de tampon.
- **Jamais purgé** : `À propos — Boîte de dépôt.md`, et tout fichier hors de `Traité/`.
- **Trace** : chaque purge ajoute une ligne à `_meta/log.md` (fichiers déplacés, date de leur traitement). Une purge silencieuse est une purge qu'on ne peut pas auditer.

Le contenu utile n'est jamais dans ces fichiers-là : il a été absorbé dans le coffre au moment du traitement. La purge ne jette que l'échafaudage.

## Pièges connus

- Un brouillon peut mélanger plusieurs sujets : découper est légitime ici (contrairement à l'ingestion d'une source cohérente) — mais chaque morceau doit finir substantiel, pas atomique.
- Un brouillon peut doublonner une note existante : c'est le cas « enrichir » par excellence. Ne jamais créer une deuxième source de vérité parce que le brouillon avait un autre titre.
- Ne pas « corriger » le fond d'un brouillon : la mise au propre porte la forme (conventions, liens, rangement). Si le fond semble faux ou périmé, le signaler à l'utilisateur au lieu de réécrire en silence.
