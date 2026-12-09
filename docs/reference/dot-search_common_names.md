# Search the Common-Name Regex Lexicon

Matches a preprocessed drug name against the bundled common-name regex
lexicon. This is a fast, offline lookup that runs before WHO-name search
in the resolution pipeline.

## Usage

``` r
.search_common_names(query, data = NULL)
```

## Arguments

- query:

  Character scalar; preprocessed drug name to search.

- data:

  Optional lexicon data frame. If `NULL`, loads the bundled lexicon.

## Value

A tibble with columns `active_ingredient`, `atc_code`, `match_type`
(always `"common_name"`), and `category`. Returns a 0-row tibble if no
match is found.
