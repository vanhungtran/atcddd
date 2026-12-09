# Compact, coding-oriented views of [`resolve_atc()`](https://vanhungtran.github.io/atcddd/reference/resolve_atc.md) results

Multi-code substances such as dexamethasone return wide tibbles. Use
this helper (or just print the result) to keep the columns that matter
for choosing an ATC code from indication and route.

## Usage

``` r
atc_resolve_view(
  x,
  style = c("coding", "path", "full"),
  plain_only = FALSE,
  with_ddd_only = FALSE
)
```

## Arguments

- x:

  A data frame / tibble from
  [`resolve_atc()`](https://vanhungtran.github.io/atcddd/reference/resolve_atc.md)
  or
  [`resolve_batch()`](https://vanhungtran.github.io/atcddd/reference/resolve_batch.md).

- style:

  Character; one of:

  - `"coding"` — ATC code, body system, hierarchy path, routes/DDD,
    match type (default; best for disambiguation)

  - `"path"` — ATC code plus full named L1–L5 path

  - `"full"` — all columns unchanged

- plain_only:

  Logical; if `TRUE`, drop combination / “and …” product names (keeps
  plain substance rows such as `"dexamethasone"`).

- with_ddd_only:

  Logical; if `TRUE`, keep only rows that have a WHO DDD / route entry.

## Value

A tibble (still classed as `atc_resolve` when `style` is not `"full"`
column-subset only).

## See also

[`resolve_atc()`](https://vanhungtran.github.io/atcddd/reference/resolve_atc.md)

## Examples

``` r
# \donttest{
r <- resolve_atc("dexamethasone", source = "local", max_results = Inf)
atc_resolve_view(r)                 # coding table
#> ATC resolve result: 16 candidates (1 with DDD)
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
atc_resolve_view(r, "path")         # named hierarchy path
#> ATC resolve result: 16 candidates (1 with DDD)
#> # A tibble: 16 × 6
#>    atc_code atc_name                     level_path_name routes ddd   match_type
#>    <chr>    <chr>                        <chr>           <chr>  <chr> <chr>     
#>  1 H02AB02  dexamethasone                Systemic hormo… O; P   1.5 … synonym   
#>  2 A01AC02  dexamethasone                Alimentary tra… NA     NA    exact     
#>  3 C05AA09  dexamethasone                Cardiovascular… NA     NA    exact     
#>  4 D07AB19  dexamethasone                Dermatological… NA     NA    exact     
#>  5 D07XB05  dexamethasone                Dermatological… NA     NA    exact     
#>  6 D10AA03  dexamethasone                Dermatological… NA     NA    exact     
#>  7 R01AD03  dexamethasone                Respiratory sy… NA     NA    exact     
#>  8 S01BA01  dexamethasone                Sensory organs… NA     NA    exact     
#>  9 S01CB01  dexamethasone                Sensory organs… NA     NA    exact     
#> 10 S02BA06  dexamethasone                Sensory organs… NA     NA    exact     
#> 11 S03BA01  dexamethasone                Sensory organs… NA     NA    exact     
#> 12 D07CB04  dexamethasone and antibioti… Dermatological… NA     NA    starts_wi…
#> 13 R01AD53  dexamethasone, combinations  Respiratory sy… NA     NA    starts_wi…
#> 14 S01CA01  dexamethasone and antiinfec… Sensory organs… NA     NA    starts_wi…
#> 15 S02CA06  dexamethasone and antiinfec… Sensory organs… NA     NA    starts_wi…
#> 16 S03CA01  dexamethasone and antiinfec… Sensory organs… NA     NA    starts_wi…
atc_resolve_view(r, plain_only = TRUE)
#> ATC resolve result: 11 candidates (1 with DDD)
#> # A tibble: 11 × 9
#>    atc_code atc_name      body_system      l1    level_path routes ddd   has_ddd
#>    <chr>    <chr>         <chr>            <chr> <chr>      <chr>  <chr> <lgl>  
#>  1 H02AB02  dexamethasone Systemic hormon… H     H > H02 >… O; P   1.5 … TRUE   
#>  2 A01AC02  dexamethasone Alimentary trac… A     A > A01 >… NA     NA    FALSE  
#>  3 C05AA09  dexamethasone Cardiovascular … C     C > C05 >… NA     NA    FALSE  
#>  4 D07AB19  dexamethasone Dermatologicals  D     D > D07 >… NA     NA    FALSE  
#>  5 D07XB05  dexamethasone Dermatologicals  D     D > D07 >… NA     NA    FALSE  
#>  6 D10AA03  dexamethasone Dermatologicals  D     D > D10 >… NA     NA    FALSE  
#>  7 R01AD03  dexamethasone Respiratory sys… R     R > R01 >… NA     NA    FALSE  
#>  8 S01BA01  dexamethasone Sensory organs   S     S > S01 >… NA     NA    FALSE  
#>  9 S01CB01  dexamethasone Sensory organs   S     S > S01 >… NA     NA    FALSE  
#> 10 S02BA06  dexamethasone Sensory organs   S     S > S02 >… NA     NA    FALSE  
#> 11 S03BA01  dexamethasone Sensory organs   S     S > S03 >… NA     NA    FALSE  
#> # ℹ 1 more variable: match_type <chr>
# }
```
