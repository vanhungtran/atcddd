# Classify a unit into a conversion family

Classify a unit into a conversion family

## Usage

``` r
.ddd_unit_family(unit)
```

## Arguments

- unit:

  Character vector of unit strings (e.g. `"mg"`, `"MU"`).

## Value

Character vector the same length as `unit`. Family names are `"mass"`,
`"unit"`, `"volume"`, `"mmol"`, `"lsu"`, or `"tablet"`. Unrecognised
units, including `NA`, are `NA_character_`.
