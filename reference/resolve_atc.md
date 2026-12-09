# Resolve a drug name to its ATC code with hybrid local/live lookup

The primary drug-name resolution function. Tries to find the ATC code
for a given drug name by searching the cached local database first, then
optionally falling back to a live WHO crawl if the drug is not found
locally.

Many substances have more than one Level-5 ATC code (different body
systems or formulations). An ATC code is unique for one substance name
**and** therapeutic usage (body system / indication and route). Dose
belongs to DDD arithmetic and is accepted as query context (`dose`,
`dose_unit`) but does not by itself select a different ATC code in the
WHO Index.

By default only the top-ranked hit is returned (`max_results = 1`). Pass
`indication` and/or `adm_r` to disambiguate multi-code substances to a
unique code. Set `max_results` higher (or `Inf`) to keep the one-to-many
relationship, including hierarchy and route columns when
`detail = TRUE`.

## Usage

``` r
resolve_atc(
  query,
  source = c("hybrid", "local", "live", "rxnorm"),
  data = NULL,
  fuzzy = TRUE,
  max_results = 1L,
  detail = TRUE,
  adm_r = NULL,
  indication = NULL,
  dose = NULL,
  dose_unit = NULL,
  rate_limit = 0.5
)
```

## Arguments

- query:

  Character scalar; the drug name to resolve. Case-insensitive.
  Examples: `"aspirin"`, `"atorvastatin"`.

- source:

  Character; resolution strategy:

  - `"local"` — cached database only (offline, fast)

  - `"live"` — WHO website only (always up-to-date, requires internet)

  - `"hybrid"` — try local first, fall back to live (default)

  - `"rxnorm"` — RxNorm REST API

- data:

  Optional data frame for local search. If `NULL`, auto-loads the cached
  database.

- fuzzy:

  Logical; if `TRUE` and the exact lookup fails, fall back to fuzzy
  matching before trying live resolution. Default is `TRUE`.

- max_results:

  Integer; maximum number of ATC codes to return for one query. Default
  is `1` (backward-compatible single best hit). Use a larger value or
  `Inf` for multi-code substances such as dexamethasone.

- detail:

  Logical; if `TRUE` (default), attach ATC hierarchy and route
  enrichment columns (same as
  [`search_drug()`](https://vanhungtran.github.io/atcddd/reference/search_drug.md)).

- adm_r:

  Optional administration route used to disambiguate multi-code
  substances (WHO DDD codes or aliases: `"O"`/`"oral"`,
  `"P"`/`"parenteral"`/`"IV"`, `"T"`/`"topical"`, `"N"`/`"nasal"`, …).

- indication:

  Optional usage / body-site text used to prefer the matching ATC
  Level-1 group (examples: `"systemic"`, `"skin"`, `"eye"`, `"nose"`,
  `"oral cavity"`, or a Level-1 letter `"H"`).

- dose:

  Optional numeric dose strength. Stored on the result as query context
  for DDD work; not used to pick among ATC codes.

- dose_unit:

  Optional unit for `dose` (for example `"mg"`).

- rate_limit:

  Numeric; delay between live WHO requests (seconds). Only used when
  `source` is `"live"` or `"hybrid"`. Default is 0.5.

## Value

A tibble with one row per retained ATC code:

- `query` — the original query

- `atc_code` — the resolved ATC code

- `atc_name` — the drug name from the database

- `ddd`, `uom`, `adm_r` — preferred DDD (oral when available)

- `source` — `"local"`, `"live"`, or `"rxnorm"`

- `match_type` — how the match was found

- `status`, `reason` — structured audit fields

With `detail = TRUE`, hierarchy (`l1`–`l4`, names, anatomical group) and
`routes` (all DDD administration routes) are also included. When
`indication` / `adm_r` / `dose` are supplied, matching rows gain
`usage_match` and `query_*` columns. Unresolved queries return one audit
row with `status = "unresolved"` and `atc_code = NA` (reason records
local/live/RxNorm failure detail).

## Resolution Order (hybrid mode)

1.  Exact / synonym / common-name match in local database

2.  Fuzzy match in local database (if `fuzzy = TRUE`)

3.  RxNorm / live WHO crawl as last resort

4.  Optional usage filter (`indication`, `adm_r`) to unique ATC

## See also

[`resolve_batch()`](https://vanhungtran.github.io/atcddd/reference/resolve_batch.md)
for vectorised resolution,
[`search_drug()`](https://vanhungtran.github.io/atcddd/reference/search_drug.md)
for exploratory search,
[`atc_resolve_view()`](https://vanhungtran.github.io/atcddd/reference/atc_resolve_view.md)
for a compact coding table.

## Examples

``` r
# \donttest{
# Offline — fast, no internet needed
resolve_atc("aspirin", source = "local")
#> ATC resolve "aspirin": 1 candidate (1 with DDD)
#> # A tibble: 1 × 9
#>   atc_code atc_name body_system l1    level_path routes ddd   has_ddd match_type
#>   <chr>    <chr>    <chr>       <chr> <chr>      <chr>  <chr> <lgl>   <chr>     
#> 1 N02BA01  acetyls… Nervous sy… N     N > N02 >… O; P;… 3 g   TRUE    synonym   
#> Tip: atc_resolve_view(x, "path") or print(x, view = "full"); atc_resolve_view(x, plain_only = TRUE) drops combinations.

# Keep every local ATC code for a multi-route substance
resolve_atc("dexamethasone", source = "local", max_results = Inf)
#> ATC resolve "dexamethasone": 16 candidates (1 with DDD)
#> # A tibble: 16 × 9
#>    atc_code atc_name           body_system l1    level_path routes ddd   has_ddd
#>    <chr>    <chr>              <chr>       <chr> <chr>      <chr>  <chr> <lgl>  
#>  1 H02AB02  dexamethasone      Systemic h… H     H > H02 >… O; P   1.5 … TRUE   
#>  2 A01AC02  dexamethasone      Alimentary… A     A > A01 >… NA     NA    FALSE  
#>  3 C05AA09  dexamethasone      Cardiovasc… C     C > C05 >… NA     NA    FALSE  
#>  4 D07AB19  dexamethasone      Dermatolog… D     D > D07 >… NA     NA    FALSE  
#>  5 D07XB05  dexamethasone      Dermatolog… D     D > D07 >… NA     NA    FALSE  
#>  6 D10AA03  dexamethasone      Dermatolog… D     D > D10 >… NA     NA    FALSE  
#>  7 R01AD03  dexamethasone      Respirator… R     R > R01 >… NA     NA    FALSE  
#>  8 S01BA01  dexamethasone      Sensory or… S     S > S01 >… NA     NA    FALSE  
#>  9 S01CB01  dexamethasone      Sensory or… S     S > S01 >… NA     NA    FALSE  
#> 10 S02BA06  dexamethasone      Sensory or… S     S > S02 >… NA     NA    FALSE  
#> 11 S03BA01  dexamethasone      Sensory or… S     S > S03 >… NA     NA    FALSE  
#> 12 D07CB04  dexamethasone and… Dermatolog… D     D > D07 >… NA     NA    FALSE  
#> 13 R01AD53  dexamethasone, co… Respirator… R     R > R01 >… NA     NA    FALSE  
#> 14 S01CA01  dexamethasone and… Sensory or… S     S > S01 >… NA     NA    FALSE  
#> 15 S02CA06  dexamethasone and… Sensory or… S     S > S02 >… NA     NA    FALSE  
#> 16 S03CA01  dexamethasone and… Sensory or… S     S > S03 >… NA     NA    FALSE  
#> # ℹ 1 more variable: match_type <chr>
#> Tip: atc_resolve_view(x, "path") or print(x, view = "full"); atc_resolve_view(x, plain_only = TRUE) drops combinations.

# Unique code from name + usage (systemic oral glucocorticoid)
resolve_atc(
  "dexamethasone",
  source = "local",
  indication = "systemic",
  adm_r = "O",
  dose = 1.5,
  dose_unit = "mg"
)
#> ATC resolve "dexamethasone": 1 candidate (1 with DDD) [indication=systemic; adm_r=O; dose=1.5 mg]
#> # A tibble: 1 × 10
#>   atc_code atc_name body_system l1    level_path routes ddd   has_ddd match_type
#>   <chr>    <chr>    <chr>       <chr> <chr>      <chr>  <chr> <lgl>   <chr>     
#> 1 H02AB02  dexamet… Systemic h… H     H > H02 >… O; P   1.5 … TRUE    synonym   
#> # ℹ 1 more variable: usage_match <chr>
#> Tip: atc_resolve_view(x, "path") or print(x, view = "full"); atc_resolve_view(x, plain_only = TRUE) drops combinations.

# Live — always current
resolve_atc("aspirin", source = "live")
#> Invalid ATC code format: ASPIRIN. Expect patterns like 'N', 'N02', 'N02B', 'N02BE', 'N02BE01'.
#> ATC resolve "aspirin": 1 candidate (0 with DDD)
#> # A tibble: 1 × 9
#>   atc_code atc_name body_system l1    level_path routes ddd   has_ddd match_type
#>   <chr>    <chr>    <chr>       <chr> <chr>      <chr>  <chr> <lgl>   <chr>     
#> 1 NA       NA       NA          NA    ""         NA     NA    FALSE   NA        
#> Tip: atc_resolve_view(x, "path") or print(x, view = "full"); atc_resolve_view(x, plain_only = TRUE) drops combinations.

# Hybrid (default) — local first, live fallback
resolve_atc("atorvastatin")
#> ATC resolve "atorvastatin": 1 candidate (1 with DDD)
#> # A tibble: 1 × 9
#>   atc_code atc_name body_system l1    level_path routes ddd   has_ddd match_type
#>   <chr>    <chr>    <chr>       <chr> <chr>      <chr>  <chr> <lgl>   <chr>     
#> 1 C10AA05  atorvas… Cardiovasc… C     C > C10 >… O      20 mg TRUE    synonym   
#> Tip: atc_resolve_view(x, "path") or print(x, view = "full"); atc_resolve_view(x, plain_only = TRUE) drops combinations.

# Batch resolution
meds <- c("aspirin", "metformin", "atorvastatin")
resolve_batch(meds)
#> ATC resolve 3 queries: 3 candidates (3 with DDD)
#> # A tibble: 3 × 9
#>   atc_code atc_name body_system l1    level_path routes ddd   has_ddd match_type
#>   <chr>    <chr>    <chr>       <chr> <chr>      <chr>  <chr> <lgl>   <chr>     
#> 1 N02BA01  acetyls… Nervous sy… N     N > N02 >… O; P;… 3 g   TRUE    synonym   
#> 2 A10BA02  metform… Alimentary… A     A > A10 >… O      2 g   TRUE    synonym   
#> 3 C10AA05  atorvas… Cardiovasc… C     C > C10 >… O      20 mg TRUE    synonym   
#> Tip: atc_resolve_view(x, "path") or print(x, view = "full"); atc_resolve_view(x, plain_only = TRUE) drops combinations.
# }
```
