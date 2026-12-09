# atcddd: WHO ATC/DDD Crawler and Parser

Crawl, parse, search, and compute with the World Health Organization's
Anatomical Therapeutic Chemical (ATC) classification system and Defined
Daily Dose (DDD) Index. This package provides a complete toolkit for
pharmacoepidemiology, drug utilisation research, and clinical data
science.

**The package ships with no WHO data.** Use
[`atc_download()`](https://vanhungtran.github.io/atcddd/reference/atc_download.md)
to retrieve the current ATC/DDD Index from the WHO Collaborating Centre.
Data are cached locally for offline use across sessions.

## Main Features

- **Data Download**:
  [`atc_download()`](https://vanhungtran.github.io/atcddd/reference/atc_download.md)
  retrieves the WHO index to your local user-cache directory for
  persistent offline use.

- **Web Crawling**:
  [`atc_crawl()`](https://vanhungtran.github.io/atcddd/reference/atc_crawl.md)
  for low-level iterative traversal of the ATC hierarchy with
  configurable rate limiting.

- **Drug Name Search**:
  [`search_drug()`](https://vanhungtran.github.io/atcddd/reference/search_drug.md),
  [`fuzzy_match_drug()`](https://vanhungtran.github.io/atcddd/reference/fuzzy_match_drug.md),
  and
  [`resolve_atc()`](https://vanhungtran.github.io/atcddd/reference/resolve_atc.md)
  for offline drug-name-to-ATC-code resolution with brand-name synonyms
  and typo-tolerant matching.

- **Clinical Text Extraction**:
  [`atc_from_text()`](https://vanhungtran.github.io/atcddd/reference/atc_from_text.md)
  extracts drug names from free-text clinical notes.

- **DDD Computation**:
  [`compute_ddd()`](https://vanhungtran.github.io/atcddd/reference/compute_ddd.md)
  and
  [`compute_did()`](https://vanhungtran.github.io/atcddd/reference/compute_did.md)
  convert prescription data into Defined Daily Doses and DDDs per 1000
  inhabitants per day.

- **Hierarchy Navigation**:
  [`atc_children()`](https://vanhungtran.github.io/atcddd/reference/atc_children.md),
  [`atc_descendants()`](https://vanhungtran.github.io/atcddd/reference/atc_descendants.md),
  [`atc_parent()`](https://vanhungtran.github.io/atcddd/reference/atc_parent.md),
  and
  [`atc_level()`](https://vanhungtran.github.io/atcddd/reference/atc_level.md)
  for exploring the five-level ATC classification tree.

- **Reproducibility**:
  [`atc_manifest()`](https://vanhungtran.github.io/atcddd/reference/atc_manifest.md)
  generates SHA256 checksums for downloaded data files.

## Getting Started

    library(atcddd)

    # Step 1: Download the WHO ATC/DDD Index (required, one-time)
    atc_download()

    # Step 2: Search, resolve, compute — all offline from here
    resolve_atc("aspirin")
    search_drug("statin")
    atc_children("N02", atc_load_db()$codes)

## Data Copyright

**Data source:** ATC/DDD Index, © WHO Collaborating Centre for Drug
Statistics Methodology. Available from <https://atcddd.fhi.no/> subject
to the provider's terms of use. The data are not distributed with this
package. Downloaded data retain the original copyright. See
<https://atcddd.fhi.no/use_of_atc_ddd/> for details.

## See also

- WHO ATC/DDD Index: <https://atcddd.fhi.no/atc_ddd_index/>

- Package Repository: <https://github.com/vanhungtran/atcddd>

- [`atc_download`](https://vanhungtran.github.io/atcddd/reference/atc_download.md)
  to acquire the data

- [`atc_load_db`](https://vanhungtran.github.io/atcddd/reference/atc_load_db.md)
  to load cached data

## Author

Lucas VHH Tran <lucas.tran@ck-care.ch>
