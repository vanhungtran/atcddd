# Normalize an ATC code to canonical form

Trims whitespace, removes separators, and converts to uppercase.
`"X01-AA-01"` becomes `"X01AA01"`. This is the canonicalisation step
applied internally before level detection and parent derivation.

## Usage

``` r
normalize_atc_code(x)
```

## Arguments

- x:

  Character vector of ATC codes.

## Value

Character vector of uppercase codes with separators removed.

## See also

[`is_valid_atc_code()`](https://vanhungtran.github.io/atcddd/reference/is_valid_atc_code.md),
[`atc_level()`](https://vanhungtran.github.io/atcddd/reference/atc_level.md)

## Examples

``` r
normalize_atc_code(" n02be01 ")
#> [1] "N02BE01"
normalize_atc_code("X01-AA-01")
#> [1] "X01AA01"
normalize_atc_code(c("n02BE01", "C10aa05"))
#> [1] "N02BE01" "C10AA05"
```
