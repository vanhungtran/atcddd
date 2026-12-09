# Load the ATC codes table from memory or the user cache

Load the ATC codes table from memory or the user cache

## Usage

``` r
.load_codes_data(data = NULL)
```

## Arguments

- data:

  Optional data frame. If supplied, it must contain `atc_code`. If
  `NULL`, use the codes table already cached by
  [`atc_load_db`](https://vanhungtran.github.io/atcddd/reference/atc_load_db.md),
  or read `WHO_ATC_codes.csv` from
  [`atc_cache_dir`](https://vanhungtran.github.io/atcddd/reference/atc_cache_dir.md)
  and cache it.

## Value

A data frame of ATC codes.
