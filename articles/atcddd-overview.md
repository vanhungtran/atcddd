# Overview of atcddd: ATC/DDD Retrieval, Name Resolution, and Utilisation

🧬

atcddd

WHO ATC/DDD Drug Classification Toolkit · v0.2.0

[WHO ATC/DDD Index](https://atcddd.fhi.no/atc_ddd_index/)  
Pharmacoepidemiology · Drug Utilisation Research

↑

\+

−

⊙

×

‹

›

![Figure]()

100 %

Scroll to zoom · Drag to pan · ← → to navigate

## Package architecture overview

`atcddd` provides a reproducible R workflow for the WHO Anatomical
Therapeutic Chemical (ATC) classification and Defined Daily Dose (DDD)
index: retrieve a versioned index into a local user cache, resolve
heterogeneous drug names, navigate the five-level hierarchy, and convert
prescription quantities to DDD and DID measures while retaining
provenance and unresolved cases.

WHO-derived snapshots are **not** redistributed with the package. Users
call
[`atc_download()`](https://vanhungtran.github.io/atcddd/reference/atc_download.md)
once; cached files remain under WHOCC copyright on the local machine.

![Architectural overview of the atcddd R package: inputs and provenance,
download and cache, multi-stage name resolution, core API, cached
objects, DDD/DID computation, and audit outputs.](atcddd_overview.png)

Architectural overview of the atcddd R package: inputs and provenance,
download and cache, multi-stage name resolution, core API, cached
objects, DDD/DID computation, and audit outputs.

The sections below follow that figure, **one function at a time**.
Runnable chunks use synthetic fixtures shipped with the package
(`inst/extdata/synthetic_*.csv`). Replace those tables with
[`atc_load_db()`](https://vanhungtran.github.io/atcddd/reference/atc_load_db.md)
output in real analyses.

------------------------------------------------------------------------

## 1. Download and cache

### `atc_download()`

One-time retrieval of the WHO ATC/DDD Index into the user cache
(rate-limited HTTP). Requires internet.

``` r
atc_download()
```

### `atc_load_db()`

Load the cached codes and DDD tables for offline work.

``` r
db <- atc_load_db()
db$codes   # atc_code, atc_name
db$ddd     # source_code, atc_code, atc_name, ddd, uom, adm_r, note
```

### `atc_load_common_names()`

Brand / synonym patterns used by the local resolver (packaged lookup
table).

``` r
head(atc_load_common_names(), 3)
#> # A tibble: 3 × 4
#>   pattern                                    atc_code active_ingredient category
#>   <chr>                                      <chr>    <chr>             <chr>   
#> 1 aspirin|ASA|acetylsalicylic acid|acetylsa… N02BA01  acetylsalicylic … analges…
#> 2 paracetamol|acetaminophen|APAP             N02BE01  paracetamol       analges…
#> 3 ibuprofen|advil|motrin|brufen|nurofen      M01AE01  ibuprofen         NSAID
```

### `atc_roots_default()`

The 14 Level-1 anatomical letters.

``` r
atc_roots_default()
#>  [1] "A" "B" "C" "D" "G" "H" "J" "L" "M" "N" "P" "R" "S" "V"
```

------------------------------------------------------------------------

## 2. Validate and normalise identifiers

### `is_valid_atc_code()` / `is_valid_atc()`

Check ATC string shape (levels 1–5).

``` r
is_valid_atc_code("X01AA01")
#> [1] TRUE
is_valid_atc_code("x01aa01")   # lowercase rejected
#> [1] FALSE
is_valid_atc("X01AA")
#> [1] TRUE
```

### `normalize_atc_code()`

Uppercase and strip separators.

``` r
normalize_atc_code("x01aa01")
#> [1] "X01AA01"
normalize_atc_code("X01-AA-01")
#> [1] "X01-AA-01"
```

### `preprocess_drug_name()`

Strip strength / salt noise before search.

``` r
preprocess_drug_name(" Testolone HCl 500 mg ")
#> [1] "testolone hcl"
```

------------------------------------------------------------------------

## 3. Search and resolve drug names

All examples below pass the synthetic `codes` table via `data =` (or the
seeded session cache) so they run without a WHO download.

### `search_drug()`

Return candidate ATC rows for a query string.

``` r
search_drug("testolone", data = codes, detail = FALSE)
#> # A tibble: 1 × 3
#>   match_type atc_code atc_name 
#>   <chr>      <chr>    <chr>    
#> 1 exact      X01AA01  testolone
```

### `fuzzy_match_drug()`

Levenshtein fallback when spelling is off.

``` r
fuzzy_match_drug("testolon", data = codes)
#> # A tibble: 1 × 3
#>   atc_code atc_name  distance
#>   <chr>    <chr>        <dbl>
#> 1 X01AA01  testolone        1
```

### `resolve_atc()`

Best ATC code(s) with audit columns (`status`, `reason`, `match_type`).
Use `indication`, `adm_r`, and `dose` to disambiguate multi-code
substances.

``` r
resolve_atc("testolone", source = "local", data = codes, detail = FALSE)
#> ATC resolve "testolone": 1 candidate (1 with DDD)
#> # A tibble: 1 × 10
#>   query     atc_code atc_name  ddd   uom   adm_r source match_type status reason
#>   <chr>     <chr>    <chr>     <chr> <chr> <chr> <chr>  <chr>      <chr>  <chr> 
#> 1 testolone X01AA01  testolone 1     g     O     local  exact      resol… exact

# Usage context (indication / route / dose)
resolve_atc(
  "sharedolone",
  source     = "local",
  data       = codes,
  indication = "systemic",
  adm_r      = "O",
  dose       = 500,
  dose_unit  = "mg",
  max_results = Inf,
  detail     = FALSE
)
#> ATC resolve "sharedolone": 1 candidate (1 with DDD) [indication=systemic; adm_r=O; dose=500 mg]
#> # A tibble: 1 × 10
#>   atc_code atc_name body_system l1    level_path routes ddd   has_ddd match_type
#>   <chr>    <chr>    <chr>       <chr> <chr>      <chr>  <chr> <lgl>   <chr>     
#> 1 X01AA03  sharedo… NA          NA    NA         NA     1 g   TRUE    exact     
#> # ℹ 1 more variable: usage_match <chr>
#> Tip: atc_resolve_view(x, "path") or print(x, view = "full"); atc_resolve_view(x, plain_only = TRUE) drops combinations.
```

### `resolve_batch()`

Vectorised resolution; pass a character vector or a data frame with
per-row `indication` / `adm_r` / `dose`.

``` r
resolve_batch(
  c("fictimab", "examplavir", "unknownium"),
  source = "local",
  data   = codes,
  detail = FALSE
)
#> ATC resolve 3 queries: 3 candidates (2 with DDD)
#> # A tibble: 3 × 10
#>   query      atc_code atc_name ddd   uom   adm_r source match_type status reason
#>   <chr>      <chr>    <chr>    <chr> <chr> <chr> <chr>  <chr>      <chr>  <chr> 
#> 1 fictimab   X01AA02  fictimab 10    mg    O     local  exact      resol… exact 
#> 2 examplavir X02AA01  exampla… 200   mg    O     local  exact      resol… exact 
#> 3 unknownium NA       NA       NA    NA    NA    local  NA         unres… no_ma…
```

### `atc_resolve_view()`

Compact coding / path views of a resolve result.

``` r
r <- resolve_atc(
  "sharedolone",
  source = "local",
  data = codes,
  max_results = Inf,
  detail = TRUE
)
atc_resolve_view(r, style = "coding")
#> ATC resolve result: 2 candidates (2 with DDD)
#> # A tibble: 2 × 9
#>   atc_code atc_name body_system l1    level_path routes ddd   has_ddd match_type
#>   <chr>    <chr>    <chr>       <chr> <chr>      <chr>  <chr> <lgl>   <chr>     
#> 1 X01AA03  sharedo… SYNTHETIC … X     X > X01 >… O; P   1 g   TRUE    exact     
#> 2 X02AA03  sharedo… SYNTHETIC … X     X > X02 >… T      2 mg  TRUE    exact
atc_resolve_view(r, style = "path")
#> ATC resolve result: 2 candidates (2 with DDD)
#> # A tibble: 2 × 6
#>   atc_code atc_name    level_path_name                   routes ddd   match_type
#>   <chr>    <chr>       <chr>                             <chr>  <chr> <chr>     
#> 1 X01AA03  sharedolone SYNTHETIC TEST DRUGS — NOT WHO D… O; P   1 g   exact     
#> 2 X02AA03  sharedolone SYNTHETIC TEST DRUGS — NOT WHO D… T      2 mg  exact
```

### `atc_add_synonym()`

Register a local brand → ATC mapping for the session.

``` r
atc_add_synonym("demo brand", "X01AA01", "testolone")
resolve_atc("demo brand", source = "local", data = codes, detail = FALSE)
#> ATC resolve "demo brand": 1 candidate (1 with DDD)
#> # A tibble: 1 × 10
#>   query      atc_code atc_name ddd   uom   adm_r source match_type status reason
#>   <chr>      <chr>    <chr>    <chr> <chr> <chr> <chr>  <chr>      <chr>  <chr> 
#> 1 demo brand X01AA01  testolo… 1     g     O     local  synonym    resol… synon…
```

### `atc_from_text()`

Pull drug mentions from free-text notes (uses the session ATC cache).

``` r
atc_from_text("Patient received testolone and fictimab today.")
#> # A tibble: 3 × 7
#>   drug_name                     atc_code match match_type confidence ddd   uom  
#>   <chr>                         <chr>    <chr> <chr>      <chr>      <chr> <chr>
#> 1 testolone                     X01AA01  test… exact      high       1     g    
#> 2 fictimab                      X01AA02  fict… exact      high       10    mg   
#> 3 SYNTHETIC TEST DRUGS — NOT W… X        today fuzzy      low        NA    NA
```

------------------------------------------------------------------------

## 4. Hierarchy navigation

Offline helpers take a codes table with `atc_code` (and usually
`atc_name`).

### `atc_level()` / `atc_parent()`

``` r
atc_level("X01AA01")
#> [1] 5
atc_parent("X01AA01")
#> [1] "X01AA"
```

### `atc_children()` / `atc_descendants()`

``` r
atc_children("X01AA", codes)
#> [1] "X01AA01" "X01AA02" "X01AA03"
atc_descendants("X01", codes)
#> [1] "X01A"    "X01AA"   "X01AA01" "X01AA02" "X01AA03" "X01AB"   "X01AB01"
```

### `get_atc_hierarchy()` / `get_atc_data()`

Live WHO lookups (internet required). Prefer these when you need
children and names directly from the index.

``` r
get_atc_data("N02BA01")
get_atc_data("N02", include_children = TRUE)
get_atc_hierarchy("N02")
```

### `atc_crawl()`

Breadth-first crawl of selected roots into `list(codes, ddd, failed)`.

``` r
res <- atc_crawl(roots = "D", rate = 0.5, max_codes = 50)
res$codes
res$ddd
res$failed
```

------------------------------------------------------------------------

## 5. DDD and DID computation

### `ddd_route_comparison()`

All WHO DDD rows for one ATC code (by route).

``` r
ddd_route_comparison("X01AA01", data = ddd)
#> # A tibble: 2 × 6
#>   atc_code atc_name    ddd uom   adm_r note 
#>   <chr>    <chr>     <dbl> <chr> <chr> <lgl>
#> 1 X01AA01  testolone   1   g     O     NA   
#> 2 X01AA01  testolone   0.5 g     P     NA
```

### `ddd_availability()`

Share of substances with a DDD, by Level-1 group.

``` r
ddd_availability(ddd)
#> # A tibble: 1 × 5
#>   anatomical_group group_name total_substances with_ddd pct_with_ddd
#>   <chr>            <chr>                 <int>    <int>        <dbl>
#> 1 X                NA                        7        7          100
```

### `ddd_route_counts()`

Distinct substances by anatomical group and administration route.

``` r
ddd_route_counts(ddd)
#> # A tibble: 3 × 5
#>   anatomical_group group_name adm_r route_label n_substances
#>   <chr>            <chr>      <chr> <chr>              <int>
#> 1 X                NA         O     Oral                   6
#> 2 X                NA         P     Parenteral             2
#> 3 X                NA         T     T                      1
```

### `ddd_unit_counts()`

DDD rows and substances by unit family (mass, unit, volume, mmol).

``` r
ddd_unit_counts(ddd)
#> # A tibble: 1 × 3
#>   family n_entries n_substances
#>   <chr>      <int>        <int>
#> 1 mass           9            7
```

### `atc_code_counts()`

Distinct codes at each hierarchy level.

``` r
atc_code_counts(codes)
#> # A tibble: 5 × 2
#>   level     n
#>   <int> <int>
#> 1     1     1
#> 2     2     2
#> 3     3     2
#> 4     4     3
#> 5     5     7
```

### `compute_ddd()`

Convert prescription lines to DDD ratios. Columns required: `atc_code`,
`quantity`, `strength` (optional `strength_unit`, `adm_r`).

``` r
rx <- data.frame(
  atc_code      = c("X01AA01", "X01AA02"),
  quantity      = c(30, 14),
  strength      = c(500, 10),
  strength_unit = c("mg", "mg"),
  adm_r         = c("O", "O")
)
ddd_result <- compute_ddd(rx)
ddd_result
#> # A tibble: 2 × 11
#>   atc_code quantity strength strength_unit adm_r ddd_value ddd_unit total_amount
#>   <chr>       <dbl>    <dbl> <chr>         <chr>     <dbl> <chr>           <dbl>
#> 1 X01AA01        30      500 mg            O             1 g               15000
#> 2 X01AA02        14       10 mg            O            10 mg                140
#> # ℹ 3 more variables: ddd_ratio <dbl>, status <chr>, reason <chr>
```

### `compute_did()`

Population-normalised utilisation from a
[`compute_ddd()`](https://vanhungtran.github.io/atcddd/reference/compute_ddd.md)
result.

``` r
compute_did(ddd_result, population = 10000, days = 30)
#> # A tibble: 1 × 4
#>   total_ddd    did population  days
#>       <dbl>  <dbl>      <dbl> <dbl>
#> 1        29 0.0967      10000    30
```

------------------------------------------------------------------------

## 6. Export and provenance

### `atc_write_csv()` / `atc_manifest()` / `atc_write_manifest()`

Write crawl output and a SHA256 manifest for replication.

``` r
res <- atc_crawl(roots = "D", max_codes = 50)
paths <- atc_write_csv(res, dir = "output", stamp = TRUE)
atc_write_manifest(paths)
atc_manifest(paths)   # tibble of paths + checksums
```

------------------------------------------------------------------------

## End-to-end sketch (real WHO cache)

``` r
library(atcddd)

atc_download()                 # once per machine / refresh
db <- atc_load_db()

hits <- resolve_batch(
  data.frame(
    query      = c("aspirin", "atorvastatin", "metformin"),
    indication = c("systemic", "systemic", "systemic"),
    adm_r      = c("O", "O", "O")
  ),
  source = "local"
)
atc_resolve_view(hits)

rx <- data.frame(
  atc_code      = hits$atc_code,
  quantity      = c(100, 30, 90),
  strength      = c(500, 20, 500),
  strength_unit = "mg",
  adm_r         = "O"
)
ddd_out <- compute_ddd(rx)
compute_did(ddd_out, population = 250000, days = 365)
```

To regenerate the architecture figure:

``` r
source("man/figures/make_atcddd_overview.R")
```
