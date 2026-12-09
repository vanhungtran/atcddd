# Count substances with a DDD by anatomical group and route

Counts distinct ATC codes that have a non-missing administration route
and a non-missing numeric DDD. Groups with fewer than `min_n` substances
are dropped.

## Usage

``` r
ddd_route_counts(data = NULL, min_n = 1L)
```

## Arguments

- data:

  Optional pre-loaded DDD data frame. If `NULL`, the cached database is
  loaded the same way as
  [`ddd_availability`](https://vanhungtran.github.io/atcddd/reference/ddd_availability.md).

- min_n:

  Positive integer. Drop group-route rows with fewer than this many
  substances. Default `1`.

## Value

A [tibble](https://tibble.tidyverse.org/reference/tibble.html) with
columns:

- `anatomical_group`:

  Level 1 letter.

- `group_name`:

  Name from the anatomical-group lookup. `NA` when the letter is not in
  that lookup.

- `adm_r`:

  Administration route code.

- `route_label`:

  Route name. Unknown codes stay as `adm_r`.

- `n_substances`:

  Number of distinct `atc_code` values.

Ordered by `anatomical_group`, then `adm_r`.

## See also

[`ddd_availability`](https://vanhungtran.github.io/atcddd/reference/ddd_availability.md),
[`ddd_route_comparison`](https://vanhungtran.github.io/atcddd/reference/ddd_route_comparison.md).

## Examples

``` r
ddd_route_counts(data.frame(
  atc_code = c("N02BE01", "N02BE01", "A10BA02"),
  ddd = c(3, 1, 2),
  adm_r = c("O", "P", "O")
))
#> # A tibble: 3 × 5
#>   anatomical_group group_name                     adm_r route_label n_substances
#>   <chr>            <chr>                          <chr> <chr>              <int>
#> 1 A                Alimentary tract and metaboli… O     Oral                   1
#> 2 N                Nervous system                 O     Oral                   1
#> 3 N                Nervous system                 P     Parenteral             1
```
