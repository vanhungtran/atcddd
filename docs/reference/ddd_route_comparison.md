# Compare DDD values for one or more drugs across administration routes

Returns the Defined Daily Dose (DDD) rows for one or more Level 4 or
Level 5 ATC codes. One code and several codes use the same columns. Rows
are ordered by `atc_code`, then `adm_r`, with missing routes last.

## Usage

``` r
ddd_route_comparison(atc_code, data = NULL)
```

## Arguments

- atc_code:

  Character vector of ATC codes (Level 4 or 5), for example `"N02BE01"`
  or `c("N02BE01", "N02BE")`.

- data:

  Optional pre-loaded DDD data frame. If `NULL`, the cached database is
  loaded automatically.

## Value

A [tibble](https://tibble.tidyverse.org/reference/tibble.html) with
columns:

- `atc_code`:

  The ATC code.

- `atc_name`:

  The drug name.

- `ddd`:

  The DDD value.

- `uom`:

  The unit of the DDD value.

- `adm_r`:

  The administration route.

- `note`:

  Additional notes.

Codes that are not in the DDD table are omitted. A single code with no
DDD entries emits a message and returns a 0-column tibble. A longer
vector in which none of the codes have DDD entries returns a 0-row
tibble with the columns above. If any code is not Level 4 or 5, the call
stops.

## See also

[`compute_ddd`](https://vanhungtran.github.io/atcddd/reference/compute_ddd.md)
for DDD computation,
[`ddd_route_counts`](https://vanhungtran.github.io/atcddd/reference/ddd_route_counts.md)
for substance counts by route.

## Examples

``` r
ddd_route_comparison(
  c("X01AA01", "X01AA02"),
  data = data.frame(
    atc_code = c("X01AA01", "X01AA01", "X01AA02"),
    atc_name = c("testolone", "testolone", "fictimab"),
    ddd = c(1, 0.5, 10),
    uom = c("g", "g", "mg"),
    adm_r = c("O", "P", "O"),
    note = ""
  )
)
#> # A tibble: 3 × 6
#>   atc_code atc_name    ddd uom   adm_r note 
#>   <chr>    <chr>     <dbl> <chr> <chr> <chr>
#> 1 X01AA01  testolone   1   g     O     ""   
#> 2 X01AA01  testolone   0.5 g     P     ""   
#> 3 X01AA02  fictimab   10   mg    O     ""   

# \donttest{
ddd_route_comparison("N02BE01")
#> # A tibble: 3 × 6
#>   atc_code atc_name      ddd uom   adm_r note 
#>   <chr>    <chr>       <dbl> <chr> <chr> <chr>
#> 1 N02BE01  paracetamol     3 g     O     NA   
#> 2 N02BE01  paracetamol     3 g     P     NA   
#> 3 N02BE01  paracetamol     3 g     R     NA   
ddd_route_comparison(c("N02BE01", "G03CA03"))
#> # A tibble: 13 × 6
#>    atc_code atc_name      ddd uom   adm_r note                                  
#>    <chr>    <chr>       <dbl> <chr> <chr> <chr>                                 
#>  1 G03CA03  estradiol    0.3  mg    N     NA                                    
#>  2 G03CA03  estradiol    2    mg    O     NA                                    
#>  3 G03CA03  estradiol    1    mg    P     depot short duration                  
#>  4 G03CA03  estradiol    0.3  mg    P     depot long duration                   
#>  5 G03CA03  estradiol    5    mg    R     NA                                    
#>  6 G03CA03  estradiol   50    mcg   TD    patch, refer to amount delivered per …
#>  7 G03CA03  estradiol    1    mg    TD    gel                                   
#>  8 G03CA03  estradiol    1.53 mg    TD    spray                                 
#>  9 G03CA03  estradiol   25    mcg   V     NA                                    
#> 10 G03CA03  estradiol    7.5  mcg   V     vaginal ring, refers to amount delive…
#> 11 N02BE01  paracetamol  3    g     O     NA                                    
#> 12 N02BE01  paracetamol  3    g     P     NA                                    
#> 13 N02BE01  paracetamol  3    g     R     NA                                    
# }
```
