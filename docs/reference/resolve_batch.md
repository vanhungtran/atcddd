# Resolve multiple drug names at once

Vectorised version of
[`resolve_atc()`](https://vanhungtran.github.io/atcddd/reference/resolve_atc.md)
— resolves a character vector of drug names, or a data frame of
prescription rows, to ATC codes.

When `queries` is a data frame, each row may carry usage context in
columns `indication`, `adm_r`, `dose`, and/or `dose_unit` (aliases
`query` / `drug` / `drug_name` for the name column). Unresolved rows are
kept with `status = "unresolved"` so batch audits stay complete.

## Usage

``` r
resolve_batch(queries, source = c("hybrid", "local", "live"), ...)
```

## Arguments

- queries:

  Character vector of drug names, or a data frame with a name column
  (`query`, `drug`, or `drug_name`) and optional `indication`, `adm_r`,
  `dose`, `dose_unit` columns.

- source:

  Character; `"hybrid"`, `"local"`, or `"live"`. Passed to
  [`resolve_atc()`](https://vanhungtran.github.io/atcddd/reference/resolve_atc.md).
  Default is `"hybrid"`.

- ...:

  Additional arguments passed to
  [`resolve_atc()`](https://vanhungtran.github.io/atcddd/reference/resolve_atc.md)
  (used as defaults when `queries` is a character vector, or when a
  data-frame row leaves a usage field blank).

## Value

A tibble stacking the results from each query, with the same columns as
[`resolve_atc()`](https://vanhungtran.github.io/atcddd/reference/resolve_atc.md).

## See also

[`resolve_atc()`](https://vanhungtran.github.io/atcddd/reference/resolve_atc.md)
for single-name resolution.

## Examples

``` r
# \donttest{
meds <- c("aspirin", "paracetamol", "ibuprofen", "metformin")
resolve_batch(meds)
#> ATC resolve 4 queries: 4 candidates (4 with DDD)
#> # A tibble: 4 × 9
#>   atc_code atc_name body_system l1    level_path routes ddd   has_ddd match_type
#>   <chr>    <chr>    <chr>       <chr> <chr>      <chr>  <chr> <lgl>   <chr>     
#> 1 N02BA01  acetyls… Nervous sy… N     N > N02 >… O; P;… 3 g   TRUE    synonym   
#> 2 N02BE01  paracet… Nervous sy… N     N > N02 >… O; P;… 3 g   TRUE    common_na…
#> 3 M01AE01  ibuprof… Musculo-sk… M     M > M01 >… O; P;… 1.2 g TRUE    synonym   
#> 4 A10BA02  metform… Alimentary… A     A > A10 >… O      2 g   TRUE    synonym   
#> Tip: atc_resolve_view(x, "path") or print(x, view = "full"); atc_resolve_view(x, plain_only = TRUE) drops combinations.

# Offline only
resolve_batch(meds, source = "local")
#> ATC resolve 4 queries: 4 candidates (4 with DDD)
#> # A tibble: 4 × 9
#>   atc_code atc_name body_system l1    level_path routes ddd   has_ddd match_type
#>   <chr>    <chr>    <chr>       <chr> <chr>      <chr>  <chr> <lgl>   <chr>     
#> 1 N02BA01  acetyls… Nervous sy… N     N > N02 >… O; P;… 3 g   TRUE    synonym   
#> 2 N02BE01  paracet… Nervous sy… N     N > N02 >… O; P;… 3 g   TRUE    common_na…
#> 3 M01AE01  ibuprof… Musculo-sk… M     M > M01 >… O; P;… 1.2 g TRUE    synonym   
#> 4 A10BA02  metform… Alimentary… A     A > A10 >… O      2 g   TRUE    synonym   
#> Tip: atc_resolve_view(x, "path") or print(x, view = "full"); atc_resolve_view(x, plain_only = TRUE) drops combinations.

# Per-row usage (name + indication + route)
rx <- data.frame(
  query = c("dexamethasone", "dexamethasone"),
  indication = c("systemic", "eye"),
  adm_r = c("O", NA_character_)
)
resolve_batch(rx, source = "local")
#> ATC resolve "dexamethasone": 2 candidates (1 with DDD) [adm_r=O]
#> # A tibble: 2 × 10
#>   atc_code atc_name body_system l1    level_path routes ddd   has_ddd match_type
#>   <chr>    <chr>    <chr>       <chr> <chr>      <chr>  <chr> <lgl>   <chr>     
#> 1 H02AB02  dexamet… Systemic h… H     H > H02 >… O; P   1.5 … TRUE    synonym   
#> 2 S01BA01  dexamet… Sensory or… S     S > S01 >… NA     NA    FALSE   exact     
#> # ℹ 1 more variable: usage_match <chr>
#> Tip: atc_resolve_view(x, "path") or print(x, view = "full"); atc_resolve_view(x, plain_only = TRUE) drops combinations.
# }
```
