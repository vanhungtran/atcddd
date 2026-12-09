# Get direct children of an ATC code in the hierarchy

Returns all ATC codes that are immediate children of the given parent
code. This works offline using any data frame of ATC codes (such as the
cached WHO data) — no internet connection is required.

The parent-child relationship follows the natural ATC hierarchy:

- Children of Level 1 `"N"` are Level 2 codes starting with `N` (e.g.
  `"N01"`, `"N02"`, …)

- Children of Level 4 `"N02BE"` are Level 5 substances (e.g.
  `"N02BE01"`, `"N02BE51"`, …)

## Usage

``` r
atc_children(code, data)
```

## Arguments

- code:

  Character scalar; the ATC parent code.

- data:

  Data frame containing at least an `atc_code` column (e.g. from the
  output of
  [`atc_crawl()`](https://vanhungtran.github.io/atcddd/reference/atc_crawl.md)
  or the cached CSVs).

## Value

Character vector of child ATC codes, or `character(0)` if the code is a
leaf or not found.

## See also

[`atc_descendants()`](https://vanhungtran.github.io/atcddd/reference/atc_descendants.md),
[`atc_parent()`](https://vanhungtran.github.io/atcddd/reference/atc_parent.md),
[`atc_level()`](https://vanhungtran.github.io/atcddd/reference/atc_level.md)

## Examples

``` r
# \donttest{
# First download the WHO data, then load it
atc_download(roots = "N")
#> ℹ ATC/DDD data already cached in
#>   C:\Users\lucas\AppData\Local/atcddd/atcddd/Cache.
#> ℹ Use `atc_download(refresh = TRUE)` to re-download.
#> ℹ Existing cache files are kept until a new download succeeds.
db <- atc_load_db()

# Direct children of analgesics (N02)
atc_children("N02", db$codes)
#> [1] "N02A" "N02B" "N02C"

# Direct children of the nervous system group
atc_children("N", db$codes)
#> [1] "N01" "N02" "N03" "N04" "N05" "N06" "N07"
# }
```
