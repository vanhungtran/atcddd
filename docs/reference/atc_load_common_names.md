# Load the Common-Name Regex Lexicon

Loads a curated table of regex patterns mapping common drug names, brand
names, and abbreviations to ATC codes. This lexicon is bundled with the
package and provides immediate matching for ~100 commonly prescribed
drugs without requiring WHO name alignment.

## Usage

``` r
atc_load_common_names(refresh = FALSE)
```

## Arguments

- refresh:

  Logical; if `TRUE`, reloads the lexicon even if already cached.
  Default is `FALSE`.

## Value

Invisibly returns a tibble with columns `pattern`, `atc_code`,
`active_ingredient`, and `category`.

## Details

The lexicon is shipped as `inst/extdata/atc_common_names.csv`. Users can
extend it via
[`atc_add_synonym()`](https://vanhungtran.github.io/atcddd/reference/atc_add_synonym.md)
for session-level additions or by contributing new patterns.

## Data Copyright

The common-name patterns are hand-curated from public-domain drug
databases and are covered by the package's MIT License. ATC codes
referenced are factual data points, not distributed WHO datasets.

## See also

[`atc_load_db()`](https://vanhungtran.github.io/atcddd/reference/atc_load_db.md),
[`search_drug()`](https://vanhungtran.github.io/atcddd/reference/search_drug.md),
[`resolve_atc()`](https://vanhungtran.github.io/atcddd/reference/resolve_atc.md)

## Examples

``` r
atc_load_common_names()
```
