# Getting Started with atcddd

🧬

atcddd

WHO ATC/DDD Drug Classification Toolkit · v0.2.0

[WHO ATC/DDD Index](https://atcddd.fhi.no/atc_ddd_index/)  
Pharmacoepidemiology · Drug Utilisation Research

↑

\+

−

⊙

×

‹

›

![Figure]()

100 %

Scroll to zoom · Drag to pan · ← → to navigate

## Introduction

The **atcddd** package provides comprehensive tools for working with the
World Health Organization’s **Anatomical Therapeutic Chemical (ATC)
Classification System** and **Defined Daily Dose (DDD)** values. Whether
you need to crawl the latest WHO data, validate ATC codes, navigate the
five-level drug hierarchy, or compute DDD metrics from prescription
records — `atcddd` gives you tidy, reproducible workflows in R.

### What is the ATC Classification System?

The ATC system divides drugs into five levels of increasing specificity:

| Level | Name | Example code | Example name |
|----|----|----|----|
| 1 | Anatomical main group | `N` | Nervous system |
| 2 | Therapeutic subgroup | `N02` | Analgesics |
| 3 | Pharmacological subgroup | `N02B` | Other analgesics and antipyretics |
| 4 | Chemical subgroup | `N02BE` | Anilides |
| 5 | Chemical substance | `N02BE01` | paracetamol |

### What is the Defined Daily Dose (DDD)?

The DDD is the assumed average maintenance dose per day for a drug used
for its main indication in adults. It is a unit of measurement, **not**
a recommended dose. DDDs enable researchers to compare drug utilisation
across populations, regions, and time periods — even when drugs come in
different strengths and package sizes.

------------------------------------------------------------------------

## Quick Start

### Loading the Package

``` r
library(atcddd)
library(dplyr)
library(ggplot2)
```

### The 14 Main Anatomical Groups

The ATC system starts with 14 single-letter groups. Use
[`atc_roots_default()`](https://vanhungtran.github.io/atcddd/reference/atc_roots_default.md)
to list them:

``` r
roots <- atc_roots_default()
roots
#>  [1] "A" "B" "C" "D" "G" "H" "J" "L" "M" "N" "P" "R" "S" "V"
```

### Validate Any ATC Code

[`is_valid_atc_code()`](https://vanhungtran.github.io/atcddd/reference/is_valid_atc_code.md)
checks whether a string conforms to the official ATC format:

``` r
# Valid codes at each level
is_valid_atc_code("N")          # Level 1 — TRUE
#> [1] TRUE
is_valid_atc_code("N02")        # Level 2 — TRUE
#> [1] TRUE
is_valid_atc_code("N02BE01")    # Level 5 — TRUE
#> [1] TRUE

# Invalid codes
is_valid_atc_code("n02be01")    # lowercase — FALSE
#> [1] FALSE
is_valid_atc_code("N02-BE01")   # hyphens  — FALSE
#> [1] FALSE
is_valid_atc_code("N02BE011")   # too long — FALSE
#> [1] FALSE
is_valid_atc_code("ZZZ")        # bad pattern — FALSE
#> [1] FALSE
```

------------------------------------------------------------------------

## Retrieving ATC Data

### High-Level API (Recommended)

The
[`get_atc_data()`](https://vanhungtran.github.io/atcddd/reference/get_atc_data.md)
function provides a clean interface to the WHO database:

``` r
# Get full data for aspirin
aspirin <- get_atc_data("N02BA01")
aspirin

# Get all analgesics with their sub-classifications
analgesics <- get_atc_data("N02", include_children = TRUE)
head(analgesics, 10)

# Get multiple groups at once
cns_cv <- get_atc_data(c("N", "C"))
cns_cv
```

### Low-Level Crawling (Advanced)

For more control, use
[`atc_crawl()`](https://vanhungtran.github.io/atcddd/reference/atc_crawl.md)
directly:

``` r
# Crawl dermatological drugs (ATC group D)
res <- atc_crawl(
  roots     = "D",
  rate      = 0.5,
  progress  = TRUE,
  max_codes = 100
)

# The result is a list with two tibbles
str(res, max.level = 1)

# Codes table: atc_code + atc_name
head(res$codes, 10)

# DDD table: source_code, atc_code, atc_name, ddd, uom, adm_r, note
head(res$ddd, 5)
```

------------------------------------------------------------------------

## Working with the Hierarchy

The
[`get_atc_hierarchy()`](https://vanhungtran.github.io/atcddd/reference/get_atc_hierarchy.md)
function returns the full parent-child tree:

``` r
# Get complete hierarchy under analgesics (N02)
tree <- get_atc_hierarchy("N02")

tree %>%
  select(atc_code, atc_name, level, parent_code, has_children) %>%
  head(10)
```

Column descriptions:

- **`parent_code`** — the code one level up in the hierarchy (NA for
  Level 1)
- **`has_children`** — TRUE if this node has sub-classifications below
  it
- **`level`** — hierarchy depth (1-5)

------------------------------------------------------------------------

## Understanding DDD Data Quality

**Not all drugs have DDD values — and this is expected.** The WHO does
not assign DDDs to several categories of medicines. Understanding *why*
prevents false conclusions when NA values appear in your data.

``` r
# Systemic antibiotics — most WILL have DDD values
abx <- atc_crawl(roots = "J01AA", rate = 0.5, max_codes = 30)
cat("Systemic antibiotics with DDD:",
    sum(!is.na(abx$ddd$ddd)), "/", nrow(abx$ddd))

# Topical dermatologicals — most WON'T have DDD values
derm <- atc_crawl(roots = "D01", rate = 0.5, max_codes = 50)
cat("Topical dermatologicals with DDD:",
    sum(!is.na(derm$ddd$ddd)), "/", nrow(derm$ddd))
```

#### Why NA Values Are Correct

| Drug Category | Reason for Missing DDD |
|----|----|
| **Topicals / dermatologicals** | Variable absorption; dosing depends on body surface area |
| **Fixed-dose combinations** | WHO policy: no DDD for combinations |
| **Ophthalmics, otics, nasal preps** | Local application with minimal systemic absorption |
| **Older / rarely used drugs** | Not prioritized for DDD assignment |

------------------------------------------------------------------------

## Exporting Results

### Save to CSV

``` r
res <- atc_crawl(roots = "D", max_codes = 50)
paths <- atc_write_csv(res, dir = "output", stamp = TRUE)
# Creates:
#   output/WHO_ATC_codes_2026-12-08.csv
#   output/WHO_ATC_DDD_2026-12-08.csv
```

### Generate Reproducibility Manifests

``` r
# Each manifest includes SHA256 checksums for every file
atc_write_manifest(paths)
# Creates: output/MANIFEST.csv
```

Use manifests to document exactly which version of WHO data your
analysis used — critical for reproducible pharmacoepidemiology.

------------------------------------------------------------------------

## Offline Data Access

Download the WHO ATC/DDD Index once, then load from cache for offline
use:

``` r
library(atcddd)

# Download data if not already cached
tryCatch(
  atc_load_db(),
  error = function(e) {
    message("Downloading WHO ATC/DDD Index (one-time setup)...")
    atc_download()
  }
)
db <- atc_load_db()
atc_codes <- db$codes
atc_ddd   <- db$ddd

# Quick look
cat(sprintf("ATC codes table: %d rows\n", nrow(atc_codes)))
#> ATC codes table: 6982 rows
cat(sprintf("ATC DDD table:   %d rows\n", nrow(atc_ddd)))
#> ATC DDD table:   6218 rows

head(atc_codes, 5)
#> # A tibble: 5 × 5
#>   atc_code atc_name                    atc_name_lower       atc_name_clean level
#>   <chr>    <chr>                       <chr>                <chr>          <int>
#> 1 A01      STOMATOLOGICAL PREPARATIONS stomatological prep… stomatologica…     2
#> 2 A01A     STOMATOLOGICAL PREPARATIONS stomatological prep… stomatologica…     3
#> 3 A01AA    Caries prophylactic agents  caries prophylactic… caries prophy…     4
#> 4 A01AA01  sodium fluoride             sodium fluoride      sodium fluori…     5
#> 5 A01AA02  sodium monofluorophosphate  sodium monofluoroph… sodium monofl…     5
```

### Search Drug Names Offline

``` r
# Find all codes containing "paracetamol"
atc_codes %>%
  filter(grepl("paracetamol", atc_name, ignore.case = TRUE))
#> # A tibble: 8 × 5
#>   atc_code atc_name                          atc_name_lower atc_name_clean level
#>   <chr>    <chr>                             <chr>          <chr>          <int>
#> 1 N02AJ01  dihydrocodeine and paracetamol    dihydrocodein… dihydrocodein…     5
#> 2 N02AJ06  codeine and paracetamol           codeine and p… codeine and p…     5
#> 3 N02AJ13  tramadol and paracetamol          tramadol and … tramadol and …     5
#> 4 N02AJ17  oxycodone and paracetamol         oxycodone and… oxycodone and…     5
#> 5 N02AJ22  hydrocodone and paracetamol       hydrocodone a… hydrocodone a…     5
#> 6 N02BE01  paracetamol                       paracetamol    paracetamol        5
#> 7 N02BE51  paracetamol, combinations excl. … paracetamol, … paracetamol, …     5
#> 8 N02BE71  paracetamol, combinations with p… paracetamol, … paracetamol, …     5

# Find all Level 2 therapeutic subgroups
atc_codes %>%
  filter(nchar(atc_code) == 3) %>%
  head(10)
#> # A tibble: 10 × 5
#>    atc_code atc_name                         atc_name_lower atc_name_clean level
#>    <chr>    <chr>                            <chr>          <chr>          <int>
#>  1 A01      STOMATOLOGICAL PREPARATIONS      stomatologica… stomatologica…     2
#>  2 A02      DRUGS FOR ACID RELATED DISORDERS drugs for aci… drugs for aci…     2
#>  3 A03      DRUGS FOR FUNCTIONAL GASTROINTE… drugs for fun… drugs for fun…     2
#>  4 A04      ANTIEMETICS AND ANTINAUSEANTS    antiemetics a… antiemetics a…     2
#>  5 A05      BILE AND LIVER THERAPY           bile and live… bile and live…     2
#>  6 A06      DRUGS FOR CONSTIPATION           drugs for con… drugs for con…     2
#>  7 A07      ANTIDIARRHEALS, INTESTINAL ANTI… antidiarrheal… antidiarrheal…     2
#>  8 A08      ANTIOBESITY PREPARATIONS, EXCL.… antiobesity p… antiobesity p…     2
#>  9 A09      DIGESTIVES, INCL. ENZYMES        digestives, i… digestives, i…     2
#> 10 A10      DRUGS USED IN DIABETES           drugs used in… drugs used in…     2
```

------------------------------------------------------------------------

## Analysis Example: DDD Availability by Route

``` r
# Analyse DDD patterns across administration routes
atc_ddd %>%
  filter(!is.na(adm_r) & adm_r != "NA" & adm_r != "") %>%
  count(adm_r, sort = TRUE) %>%
  mutate(pct = round(100 * n / sum(n), 1)) %>%
  head(10)
#> # A tibble: 10 × 3
#>    adm_r              n   pct
#>    <chr>          <int> <dbl>
#>  1 O               1670  60.5
#>  2 P                817  29.6
#>  3 R                 79   2.9
#>  4 N                 38   1.4
#>  5 V                 37   1.3
#>  6 Inhal.solution    25   0.9
#>  7 Inhal.aerosol     23   0.8
#>  8 Inhal.powder      23   0.8
#>  9 SL                16   0.6
#> 10 TD                14   0.5
```

------------------------------------------------------------------------

## Analysis Example: Hierarchy Distribution

``` r
# Classify codes by level
atc_codes %>%
  mutate(
    code_len = nchar(atc_code),
    level = case_when(
      code_len == 1 ~ "Level 1\n(Anatomical)",
      code_len == 3 ~ "Level 2\n(Therapeutic)",
      code_len == 4 ~ "Level 3\n(Pharmacological)",
      code_len == 5 ~ "Level 4\n(Chemical)",
      code_len == 7 ~ "Level 5\n(Substance)",
      TRUE         ~ "Other"
    )
  ) %>%
  filter(level != "Other") %>%
  count(level) %>%
  mutate(level = factor(level, levels = c(
    "Level 1\n(Anatomical)", "Level 2\n(Therapeutic)",
    "Level 3\n(Pharmacological)", "Level 4\n(Chemical)",
    "Level 5\n(Substance)"
  ))) %>%
  ggplot(aes(x = level, y = n, fill = level)) +
  geom_col(width = 0.7) +
  geom_text(aes(label = scales::comma(n)), vjust = -0.5, size = 3.5) +
  scale_fill_manual(values = c(
    "#00A087", "#4DBBD5", "#E64B35", "#F39B7F", "#3C5488"
  )) +
  labs(
    title    = "Distribution of ATC Codes by Hierarchy Level",
    subtitle = paste("Cached WHO data snapshot:", nrow(atc_codes), "total codes"),
    x        = NULL,
    y        = "Number of Codes",
    caption  = "Source: WHO ATC/DDD Index"
  ) +
  theme_bw(base_size = 12) +
  theme(
    legend.position = "none",
    panel.grid = element_blank(),
    panel.border = element_blank(),
    axis.line = element_line(colour = "#333333", linewidth = 0.4),
    plot.title      = element_text(face = "bold", hjust = 0.5),
    plot.subtitle   = element_text(hjust = 0.5, color = "grey40"),
    plot.background = element_rect(fill = "white", colour = NA)
  )
```

![](vignettes_files/figure-html/hierarchy_viz-1.png)

This pyramid shape is characteristic — one Level 1 root produces many
Level 5 substances, reflecting how drug classes branch into specific
chemical entities.

------------------------------------------------------------------------

## Best Practices

### Rate Limiting

Always use appropriate delays to respect WHO server resources:

``` r
# Conservative: 1 request per second
atc_crawl(rate = 1.0)

# Minimum delay for large crawls: 0.5 seconds
atc_crawl(rate = 0.5)
```

### Caching

The package caches HTTP responses automatically via **memoise**.
Repeated requests for the same URL return cached data instantly:

``` r
# First run: fetches from WHO (slow)
res1 <- atc_crawl(roots = "D", max_codes = 20)

# Second run: reads from cache (fast)
res2 <- atc_crawl(roots = "D", max_codes = 20)
```

Cache location (platform-dependent):
`rappdirs::user_cache_dir("atcddd")`

### Reproducibility

For any published analysis, generate a checksum manifest so reviewers
can verify your data:

``` r
res   <- atc_crawl(roots = c("C", "N"))
paths <- atc_write_csv(res, dir = "data", stamp = TRUE)
atc_write_manifest(paths)
```

------------------------------------------------------------------------

## Troubleshooting

| Symptom | Likely Cause | Solution |
|----|----|----|
| Many `NA` in DDD column | Expected for topicals, combinations, ophthalmics, otics | See *Understanding DDD Data Quality* above |
| Slow crawling | Server latency or low `rate` value | Increase `rate` to 0.5–1.0; use `max_codes` for testing |
| HTTP errors | WHO website down or network issue | Check <https://atcddd.fhi.no/atc_ddd_index/> |
| Out of memory | Full crawl too large | Crawl one group at a time with `max_codes` |

------------------------------------------------------------------------

## Next Steps

- **Navigating the ATC Hierarchy**:
  [`vignette("atc-hierarchy", package = "atcddd")`](https://vanhungtran.github.io/atcddd/articles/atc-hierarchy.md)
- **Working with Defined Daily Doses**:
  [`vignette("ddd-analysis", package = "atcddd")`](https://vanhungtran.github.io/atcddd/articles/ddd-analysis.md)

------------------------------------------------------------------------

## Session Information

``` r
sessionInfo()
#> R version 4.6.1 (2026-06-24 ucrt)
#> Platform: x86_64-w64-mingw32/x64
#> Running under: Windows 11 x64 (build 26300)
#> 
#> Matrix products: default
#>   LAPACK version 3.12.1
#> 
#> locale:
#> [1] LC_COLLATE=English_Switzerland.utf8  LC_CTYPE=English_Switzerland.utf8   
#> [3] LC_MONETARY=English_Switzerland.utf8 LC_NUMERIC=C                        
#> [5] LC_TIME=English_Switzerland.utf8    
#> 
#> time zone: Europe/Zurich
#> tzcode source: internal
#> 
#> attached base packages:
#> [1] stats     graphics  grDevices utils     datasets  methods   base     
#> 
#> other attached packages:
#> [1] ggplot2_4.0.3 dplyr_1.2.1   atcddd_0.2.0 
#> 
#> loaded via a namespace (and not attached):
#>  [1] utf8_1.2.6         rappdirs_0.3.4     sass_0.4.10        generics_0.1.4    
#>  [5] stringi_1.8.9      hms_1.1.4          digest_0.6.39      magrittr_2.0.5    
#>  [9] evaluate_1.0.5     grid_4.6.1         RColorBrewer_1.1-3 fastmap_1.2.0     
#> [13] jsonlite_2.0.0     scales_1.4.0       textshaping_1.0.5  jquerylib_0.1.4   
#> [17] cli_3.6.6          rlang_1.3.0        crayon_1.5.3       bit64_4.8.4       
#> [21] withr_3.0.3        cachem_1.1.0       yaml_2.3.12        otel_0.2.0        
#> [25] tools_4.6.1        parallel_4.6.1     tzdb_0.5.0         memoise_2.0.1     
#> [29] vctrs_0.7.3        R6_2.6.1           lifecycle_1.0.5    stringr_1.6.0     
#> [33] fs_2.1.0           htmlwidgets_1.6.4  bit_4.6.0          vroom_1.7.1       
#> [37] ragg_1.5.2         pkgconfig_2.0.3    desc_1.4.3         pkgdown_2.2.1     
#> [41] pillar_1.11.1      bslib_0.12.0       gtable_0.3.6       glue_1.8.1        
#> [45] systemfonts_1.3.2  xfun_0.60          tibble_3.3.1       tidyselect_1.2.1  
#> [49] knitr_1.51         farver_2.1.2       htmltools_0.5.9    labeling_0.4.3    
#> [53] rmarkdown_2.31     readr_2.2.0        compiler_4.6.1     S7_0.2.2
```
