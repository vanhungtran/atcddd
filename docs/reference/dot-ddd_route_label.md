# Labels for WHO administration-route codes

Labels for WHO administration-route codes

## Usage

``` r
.ddd_route_label(adm_r)
```

## Arguments

- adm_r:

  Character vector of route codes.

## Value

Character vector the same length as `adm_r`. Known codes are `O` Oral,
`P` Parenteral, `R` Rectal, `SL` Sublingual, `TD` Transdermal, `Inhal`
Inhalation, `N` Nasal, `V` Vaginal, and `Implant` Implant. Any other
non-missing code is returned unchanged. `NA` stays `NA`.
