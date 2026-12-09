# Download the WHO ATC/DDD Index to Your Local Cache

Retrieves the current ATC/DDD Index from the WHO Collaborating Centre,
stores it in your local user-cache directory, and loads it into memory
for offline use. This is the **required first step** before using
[`search_drug()`](https://vanhungtran.github.io/atcddd/reference/search_drug.md),
[`fuzzy_match_drug()`](https://vanhungtran.github.io/atcddd/reference/fuzzy_match_drug.md),
[`resolve_atc()`](https://vanhungtran.github.io/atcddd/reference/resolve_atc.md),
or
[`compute_ddd()`](https://vanhungtran.github.io/atcddd/reference/compute_ddd.md)
— the package ships with no data; you must explicitly download it.

Downloaded data are stored as CSV files in the directory returned by
`rappdirs::user_cache_dir("atcddd")` and are reused across sessions.
Call `atc_download(refresh = TRUE)` to fetch a fresh copy when the WHO
site publishes an update (typically twice yearly).

**Existing ATC/DDD files are never deleted before a successful update.**
The crawl runs first; only after non-empty tables are validated are the
live cache files replaced (via temporary files). On failure the previous
cache remains unchanged. A `.previous.csv` backup of the last good cache
is kept beside the live files.

Local developer snapshots under `inst/extdata/WHO_ATC_*.csv` are never
modified or removed by this function.

## Usage

``` r
atc_download(
  roots = atc_roots_default(),
  rate = 0.5,
  refresh = FALSE,
  quiet = FALSE,
  ...
)
```

## Arguments

- roots:

  Character vector of root ATC codes to start crawling from. Default:
  all 14 main anatomical groups.

- rate:

  Numeric; minimum seconds between HTTP requests (default: 0.5).

- refresh:

  Logical; if `TRUE`, re-download even if cached data already exist.
  Default is `FALSE`.

- quiet:

  Logical; suppress progress messages (default: `FALSE`).

- ...:

  Additional arguments passed to
  [`atc_crawl()`](https://vanhungtran.github.io/atcddd/reference/atc_crawl.md).

## Value

Invisibly returns a list with `codes` and `ddd` tibbles. As a side
effect, CSV files are written to the user cache and the in-memory search
database is populated.

## Data Copyright

**Data source:** ATC/DDD Index, © WHO Collaborating Centre for Drug
Statistics Methodology. Available from <https://atcddd.fhi.no/> subject
to the provider's terms of use. Downloaded data retain the original
copyright and terms of the WHO Collaborating Centre. See
<https://atcddd.fhi.no/use_of_atc_ddd/> for details.

## Examples

``` r
if (FALSE) { # \dontrun{
# First-time setup — download the full WHO ATC/DDD Index
atc_download()

# Download a single anatomical group for quicker testing
atc_download(roots = "D")

# Refresh your local copy (e.g. after a WHO update)
atc_download(refresh = TRUE)
} # }
```
