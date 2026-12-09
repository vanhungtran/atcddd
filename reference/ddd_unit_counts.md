# Count DDD entries and substances by unit family

Classifies the DDD unit of measurement into a family and counts entries
and substances. Rows with a missing numeric DDD or a missing unit are
dropped. Unrecognised units are kept, with `family` equal to `NA`.

## Usage

``` r
ddd_unit_counts(data = NULL)
```

## Arguments

- data:

  Optional pre-loaded DDD data frame. If `NULL`, the cached database is
  loaded the same way as
  [`ddd_availability`](https://vanhungtran.github.io/atcddd/reference/ddd_availability.md).

## Value

A [tibble](https://tibble.tidyverse.org/reference/tibble.html) with
columns:

- `family`:

  Unit family: `"mass"`, `"unit"`, `"volume"`, `"mmol"`, `"lsu"`,
  `"tablet"`, or `NA`.

- `n_entries`:

  Number of DDD rows in that family.

- `n_substances`:

  Number of distinct `atc_code` values.

Ordered by `family`, with `NA` last.

## See also

[`ddd_availability`](https://vanhungtran.github.io/atcddd/reference/ddd_availability.md),
[`compute_ddd`](https://vanhungtran.github.io/atcddd/reference/compute_ddd.md).

## Examples

``` r
ddd_unit_counts(data.frame(
  atc_code = c("X01AA01", "X01AA01", "X01AA02"),
  ddd = c(1, 10, 5),
  uom = c("g", "mg", "ml")
))
#> # A tibble: 2 × 3
#>   family n_entries n_substances
#>   <chr>      <int>        <int>
#> 1 mass           2            1
#> 2 volume         1            1
```
