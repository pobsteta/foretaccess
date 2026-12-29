# CLAUDE.md — ForêtAccess Development Reference

## Identité du projet

ForêtAccess cartographie automatiquement l’**accessibilité des forêts**
selon le mode d’exploitation (skidder, porteur, câble-mât, camion DFCI).
C’est une réimplémentation moderne, découplée et testable du modèle
**Sylvaccess** (INRAE — S. Dupire), sous forme de **package R** avec un
**noyau câble en Rust** (via `extendr`/`rextendr`), et des sorties en
**base spatiale** (PostGIS / GeoPackage). Travail personnel de Pascal
Obstetar, cohérent avec l’écosystème Nemeton (utilitaires et base
spatiale potentiellement partagés).

Statut : **amorçage**. Développement *spec-driven* / agile par lots
(`specs/0XX-*.md` + ADR + tests de non-régression), piloté via Claude
Code. La feuille de route vit dans le brief
(`docs/foretaccess-brief.md`, §10 Lotissement).

## Stack technique

- **R (\>= 4.1.0)** : orchestration, I/O SIG (`terra`, `sf`),
  prétraitement, plus court chemin (`leastcostpath`/`gdistance`),
  moteurs terrestres, pipeline (`targets`).
- **Rust** : noyau câble (mécanique CableHelp), exposé via
  **`extendr`/`rextendr`**, parallélisme **`rayon`**.
- **Stockage** : PostGIS (défaut, `DBI`/`RPostgres`) ou GeoPackage
  (`sf`) derrière une interface commune ; rasters en GeoTIFF/COG
  (`terra`).
- **Tests** : `testthat` (edition 3) côté R ; tests Rust (`cargo test`)
  côté crate.

## Commandes de référence

``` bash
# Compiler le crate Rust + regénérer les bindings extendr
Rscript -e 'rextendr::document()'

# Regénérer la documentation R
Rscript -e 'devtools::document()'

# Lancer tous les tests R
Rscript -e 'devtools::test()'

# Tests du crate Rust
cargo test --manifest-path src/rust/Cargo.toml

# Vérifier le package
Rscript -e 'devtools::check()'

# Couverture de code
Rscript -e 'cat(covr::percent_coverage(covr::package_coverage(quiet=TRUE)))'
```

## Conventions de code

### Fonctions R

- Nouvelles fonctions : snake_case français sans accent
  (translittération é→e, è→e, à→a, ô→o, ç→c ; codes courts en
  majuscules).
- Documentation roxygen : en anglais (cohérence avec l’écosystème).
- Commentaires inline : en français.
- Chaque nouvelle fonction exportée a un test dans `tests/testthat/`.

### Rust (noyau câble)

- Frontière R↔︎Rust minimale et typée ; la logique métier vit dans le
  crate, R orchestre et convertit les données SIG.
- Toute fonction exposée via `#[extendr]` a un test `cargo test` et un
  test d’intégration R qui l’appelle.

### Tests

- Framework R : testthat edition 3, nommage `test-{module}.R`.
- [`withr::with_tempdir()`](https://withr.r-lib.org/reference/with_tempfile.html)
  pour les fichiers temporaires.
- Ne jamais versionner de rasters/SIG volumineux (cf. `.gitignore`) ;
  garder les fixtures légères sous `inst/extdata/` explicitement
  dé-ignorées.

# Consignes de commit

Format **Conventional Commits** (`feat:`, `fix:`, `docs:`, `chore:`,
`refactor:`, `test:`, `BREAKING CHANGE:`). Le type ne détermine pas le
numéro de version (voir Consignes de release).

Chaque commit doit se terminer par la ligne de co-auteur Claude quand le
changement a été produit en session Claude Code.

# Consignes de release

Même règle que `nemeton`.

À chaque push qui modifie le code fonctionnel (hors doc pure, hors CI),
mettre à jour `PLAN.md` (journal daté ; table d’avancement si l’état
change). Source unique de vérité du walking skeleton.

1.  Numéro **`AAAA.M.N`** : mois sans zéro, `N` repart à 1 chaque mois
    (dernier tag du mois + 1).
2.  **Une seule source de vérité** : le champ `Version` de
    `DESCRIPTION`. La version du commit tagué est la même que le tag
    (`vAAAA.M.N`).
3.  Entre deux versions, `DESCRIPTION` porte **`AAAA.M.N.9000`** (`N` =
    dernière version publiée), jamais `.9001`. `NEWS.md` et
    `CITATION.cff` restent sur la dernière release. **Transition** :
    `DESCRIPTION` reste `2.6.4.9000` jusqu’à la première version
    calendaire.
4.  **Une fusion ne publie rien** tant que la version porte `.9000`. La
    publication est décidée par Pascal : ne pas poser de version stable
    sans sa demande.
5.  La CI (`version-consistency`) échoue si une version stable diffère
    de l’entrée en tête de `NEWS.md` ou de `CITATION.cff`.

## Publier

1.  PR qui pose `AAAA.M.N` dans `DESCRIPTION`, l’entrée
    `# foretaccess AAAA.M.N (YYYY-MM-DD)` en tête de `NEWS.md`,
    `version:` et `date-released:` dans `CITATION.cff` ; mettre à jour
    `PLAN.md`.
2.  La fusionner : `release.yml` pose le tag et la release **après un
    R-CMD-check vert sur `main`**, une seule fois. **Ne pas faire
    `git tag` / `gh release create` à la main.**
3.  PR suivante : `DESCRIPTION` → `AAAA.M.N.9000`.

La décision est prise par `.github/scripts/version-release.sh` (testé
par `test-version-release.sh`).

## Règles strictes

1.  La logique métier (accessibilité, moteurs terrestres, mécanique
    câble) vit dans le package `foretaccess` (R + crate Rust), jamais
    dans un dépôt frère.
2.  Les rasters et données SIG volumineuses ne sont JAMAIS commités ni
    stockés dans PostgreSQL ; PostGIS/GeoPackage pour le vectoriel,
    GeoTIFF/COG pour le raster.
3.  La frontière R↔︎Rust reste minimale et typée ; pas de logique SIG
    dans le crate au-delà du calcul câble pur.
4.  Travail dérivé de Sylvaccess (GPL v3) → ForêtAccess est distribué
    sous **GPL v3** ; citer Sylvaccess (cf. README, section
    attribution).
5.  Pour une tâche longue, maintenir `PLAN.md` à la racine (état
    courant, décisions, prochaine étape) et le mettre à jour à chaque
    étape terminée.
6.  **Ne JAMAIS modifier le répertoire de travail d’un repo frère**
    (`nemeton`, `nemetonshiny`, etc.) depuis une session ForêtAccess.
    Lecture seule permise ; toute opération git mutante y est interdite
    (risque d’écraser un WIP d’une session parallèle).
