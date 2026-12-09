# Preprocess a Drug Name for Matching

Strips dose, strength, route, and formulation information from drug name
strings, leaving only the active ingredient or brand name core. This
dramatically improves match rates against WHO nomenclature.

## Usage

``` r
preprocess_drug_name(x)
```

## Arguments

- x:

  Character vector of drug name strings.

## Value

Character vector of cleaned drug name cores.

## Examples

``` r
preprocess_drug_name("aspirin 500mg tablet")      # "aspirin"
#> [1] "aspirin"
preprocess_drug_name("metformin 1000mg")           # "metformin"
#> [1] "metformin"
preprocess_drug_name("betamethasone valerate 0.1% cream")  # "betamethasone valerate"
#> [1] "betamethasone valerate"
preprocess_drug_name("dupilumab 300mg/2mL injection")       # "dupilumab"
#> [1] "dupilumab"
```
