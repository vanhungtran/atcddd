# Count ATC codes by hierarchy level

Counts distinct ATC codes at each hierarchy level (1 to 5). Codes that
[`atc_level`](https://vanhungtran.github.io/atcddd/reference/atc_level.md)
does not recognise are dropped.

## Usage

``` r
atc_code_counts(data = NULL)
```

## Arguments

- data:

  Optional data frame with an `atc_code` column. If `NULL`, the codes
  table cached by
  [`atc_load_db`](https://vanhungtran.github.io/atcddd/reference/atc_load_db.md)
  is used, reading `WHO_ATC_codes.csv` from the user cache when that
  table is not already in memory.

## Value

A [tibble](https://tibble.tidyverse.org/reference/tibble.html) with
columns:

- `level`:

  Integer hierarchy level, 1 to 5.

- `n`:

  Number of distinct ATC codes at that level.

Levels with no codes are omitted. Ordered by `level`.

## See also

[`atc_level`](https://vanhungtran.github.io/atcddd/reference/atc_level.md),
[`atc_load_db`](https://vanhungtran.github.io/atcddd/reference/atc_load_db.md).

## Examples

``` r
atc_code_counts(data.frame(
  atc_code = c("X", "X01", "X01A", "X01AA", "X01AA01")
))
#> # A tibble: 5 × 2
#>   level     n
#>   <int> <int>
#> 1     1     1
#> 2     2     1
#> 3     3     1
#> 4     4     1
#> 5     5     1
```
