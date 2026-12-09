# Load Cached WHO ATC/DDD Data into Memory

Loads locally cached WHO ATC/DDD data into memory, making subsequent
[`search_drug()`](https://vanhungtran.github.io/atcddd/reference/search_drug.md),
[`fuzzy_match_drug()`](https://vanhungtran.github.io/atcddd/reference/fuzzy_match_drug.md),
and
[`resolve_atc()`](https://vanhungtran.github.io/atcddd/reference/resolve_atc.md)
calls fast and offline-capable.

**The atcddd package does not ship with WHO data.** You must first
download it using
[`atc_download()`](https://vanhungtran.github.io/atcddd/reference/atc_download.md),
which retrieves the current ATC/DDD Index from the WHO Collaborating
Centre and stores it in your local user-cache directory. Once
downloaded, the data persist across R sessions.

Call `atc_load_db()` at the start of your session (or let search
functions call it automatically on first use).

## Usage

``` r
atc_load_db(refresh = FALSE)
```

## Arguments

- refresh:

  Logical; if `TRUE`, reloads the database from the cache directory even
  if already in memory. Default is `FALSE`.

## Value

Invisibly returns a list with `codes` and `ddd` tibbles.

## Data Copyright

**Data source:** ATC/DDD Index, © WHO Collaborating Centre for Drug
Statistics Methodology. Available from <https://atcddd.fhi.no/> subject
to the provider's terms of use. The data are not distributed with this
package. See <https://atcddd.fhi.no/use_of_atc_ddd/>.

## See also

[`atc_download()`](https://vanhungtran.github.io/atcddd/reference/atc_download.md)
to fetch the data from WHO,
[`search_drug()`](https://vanhungtran.github.io/atcddd/reference/search_drug.md),
[`fuzzy_match_drug()`](https://vanhungtran.github.io/atcddd/reference/fuzzy_match_drug.md),
[`resolve_atc()`](https://vanhungtran.github.io/atcddd/reference/resolve_atc.md)

## Examples

``` r
if (FALSE) { # \dontrun{
# First time: download the data
atc_download()

# Subsequent sessions: load from cache
atc_load_db()

search_drug("aspirin")
} # }
```
