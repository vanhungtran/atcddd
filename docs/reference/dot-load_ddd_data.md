# Load cached WHO DDD data into memory

Load cached WHO DDD data into memory

## Usage

``` r
.load_ddd_data(data = NULL)
```

## Arguments

- data:

  Optional pre-loaded DDD data frame. If `NULL`, loads from the
  in-memory cache (populated by
  [`atc_load_db`](https://vanhungtran.github.io/atcddd/reference/atc_load_db.md)
  or
  [`atc_download`](https://vanhungtran.github.io/atcddd/reference/atc_download.md))
  or directly from the user-cache CSV.

## Value

A tibble of DDD definitions with a `ddd_numeric` column.
