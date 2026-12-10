# atcddd 0.2.0

## Changes

- `ddd_availability()` adds `without_ddd` (`total_substances - with_ddd`).
  `ddd_route_reference()` puts each route's DDD in a reference route's unit
  and reports the ratio to that route. `atc_branch_counts()` counts Level-5
  substances on each code in a branch.
- `normalize_atc_code()` removes separators, so `"X01-AA-01"` becomes
  `"X01AA01"`.
- `ddd_route_comparison()` accepts several Level 4 or 5 codes and returns
  one table, ordered by code and route. `ddd_route_counts()`,
  `atc_code_counts()`, and `ddd_unit_counts()` summarise administration
  routes, hierarchy levels, and DDD unit families.
- README and vignette figures use the NPG palette (teal, coral, sky, peach,
  navy), with white panels and L-shaped axes. Plot generators read
  `SCIFIG_SKILL` / `SCIFIG_PYTHON` from the environment.
- Overview vignette (`vignettes/atcddd-overview.Rmd`) walks through each
  exported function with runnable synthetic-data examples, following the
  architecture figure stages (download, validate, resolve, hierarchy, DDD/DID,
  export).
- `search_drug(..., detail = TRUE)` adds ATC hierarchy columns (`l1`--`l4`,
  parent names, anatomical group) and DDD route fields (`routes`, preferred
  `ddd`/`uom`/`adm_r`) so multi-code substances can be linked to body system
  and administration route.
- `resolve_atc(..., max_results = 1)` gains `max_results` and `detail`. Use
  `max_results = Inf` to keep one-to-many ATC mappings (for example
  dexamethasone across anatomical groups).
- `resolve_atc()` gains `indication`, `adm_r`, `dose`, and `dose_unit` to
  disambiguate multi-code substances. An ATC Level-5 code is unique for one
  substance name and therapeutic usage (body system / route); dose is kept as
  query context for DDD arithmetic.
- `resolve_batch()` accepts a prescription data frame with per-row
  `indication` / `adm_r` / `dose` / `dose_unit`. Unresolved queries return an
  audit row (`status = "unresolved"`) instead of being dropped.
- `resolve_atc()` records live/RxNorm error messages in `reason` when network
  lookup fails. `.lookup_ddd()` honours a preferred route and tags
  `ddd_route_fallback` when another route is used.
- `atc_crawl()` returns `failed` (code + error message) for fetch failures.
- Replaced deprecated `dplyr::case_match()` usage in `atc_from_text()`.
- `atc_download()` no longer overwrites live cache files until a website
  crawl returns non-empty validated tables. Previous good files are kept as
  `*.previous.csv`. Local `inst/extdata/WHO_ATC_*.csv` snapshots are never
  deleted by the package.
- Local developer WHO snapshot refreshed to 2026-12-08 (6,982 ATC codes,
  6,218 DDD entries) from `atc_download(refresh = TRUE)`.
- `atc_resolve_view()` and a compact `print()` for `resolve_atc()` results:
  coding / path views, optional `plain_only` and `with_ddd_only` filters.

## New features

- `atc_download()`: one-step download, cache, and load of the WHO ATC/DDD Index using
  `httr2` for robust HTTP retrieval with retries and configurable timeout (#1).
- `search_drug()`: multi-stage drug-name search with exact, prefix, contains, and
  word-boundary strategies, plus synonym and common-name regex lexicon tiers.
- `fuzzy_match_drug()`: Levenshtein-distance fuzzy matching with configurable
  maximum distance and constrained-search optimisation.
- `resolve_atc()` and `resolve_batch()`: unified drug-name resolution supporting
  `"local"`, `"live"`, `"hybrid"`, and `"rxnorm"` sources.
- `atc_from_text()`: free-text clinical note extraction with bigram/unigram pipeline,
  confidence labels, and duplicate suppression.
- `atc_add_synonym()`: register custom brand/generic name synonyms at runtime.
- `preprocess_drug_name()` and `atc_load_common_names()`: support for a bundled
  common-name regex lexicon (~100 commonly prescribed drugs).
- `ddd_availability()`: DDD coverage summary by anatomical group (Level 1).
- `ddd_route_comparison()`: compare DDD values across administration routes.
- `atc_manifest()` and `atc_write_manifest()`: SHA256-based file manifest for
  reproducibility verification.
- `atc_children()` and `atc_descendants()`: offline ATC hierarchy navigation.
- `normalize_atc_code()`, `atc_level()`, `atc_parent()`: ATC code utilities.
- `get_atc_data()` and `get_atc_hierarchy()`: high-level API convenience wrappers.
- Comprehensive vignettes for ATC hierarchy navigation, DDD analysis, and computation.

## Package structure

- 34 exported functions across 16 R source files.
- Three-layer architecture: HTTP retrieval (httr2) → parsing (rvest) → offline
  search, resolution, and computation (dplyr/tidyr).
- Two-layer caching: filesystem cache for raw HTTP responses (memoise), in-memory
  search database from cached CSV files.
- Test suite with synthetic test fixtures (no WHO data distributed with tests).

# atcddd 0.1.0

- Initial CRAN submission (not yet on CRAN).
- Core functions: `atc_crawl()`, `atc_write_csv()`, `is_valid_atc_code()`.
- Offline data loading from cached WHO ATC/DDD Index.
