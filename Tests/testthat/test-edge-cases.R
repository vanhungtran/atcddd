# atcddd: WHO ATC/DDD Crawler and Parser
# Tests for edge cases, error handling, and ambiguous scenarios
#
# All tests use synthetic test fixtures. No real WHO data is distributed.

# ---------------------------------------------------------------------------
# Helper: load synthetic DDD data
# ---------------------------------------------------------------------------
.load_synthetic_ddd <- function() {
  ddd_path <- system.file("extdata", "synthetic_ddd.csv", package = "atcddd")
  codes_path <- system.file("extdata", "synthetic_codes.csv", package = "atcddd")

  if (!file.exists(ddd_path) || !file.exists(codes_path)) {
    skip("Synthetic test fixtures not found")
  }

  ddd <- readr::read_csv(ddd_path, show_col_types = FALSE, progress = FALSE) |>
    dplyr::mutate(ddd_numeric = suppressWarnings(as.numeric(.data$ddd)))

  codes <- readr::read_csv(codes_path, show_col_types = FALSE, progress = FALSE) |>
    dplyr::mutate(
      atc_name_lower = tolower(.data$atc_name),
      atc_name_clean = stringr::str_squish(tolower(.data$atc_name)),
      level          = atc_level(.data$atc_code)
    )

  search_env <- getFromNamespace(".atc_search_env", "atcddd")
  search_env$codes <- codes
  search_env$ddd   <- ddd

  invisible(list(codes = codes, ddd = ddd))
}

# ---------------------------------------------------------------------------
# Route ambiguity: multiple DDD routes for same drug
# ---------------------------------------------------------------------------

test_that("compute_ddd: route-specific DDD selected correctly for oral", {
  .load_synthetic_ddd()

  # testolone (X01AA01): Oral DDD = 1 g, Parenteral DDD = 0.5 g
  input <- tibble::tibble(
    atc_code = "X01AA01",
    strength = 500,
    quantity = 100
  )

  result <- compute_ddd(input, adm_r = "O")
  expect_equal(result$ddd_ratio[1], 50, tolerance = 1e-3)     # 50g / 1g
  expect_equal(result$ddd_value[1], 1)
})

test_that("compute_ddd: route-specific DDD selected correctly for parenteral", {
  .load_synthetic_ddd()

  input <- tibble::tibble(
    atc_code = "X01AA01",
    strength = 500,
    quantity = 100
  )

  result <- compute_ddd(input, adm_r = "P")
  expect_equal(result$ddd_ratio[1], 100, tolerance = 1e-3)    # 50g / 0.5g
  expect_equal(result$ddd_value[1], 0.5)
})

test_that("compute_ddd: per-row adm_r column overrides global adm_r", {
  .load_synthetic_ddd()

  input <- tibble::tibble(
    atc_code = c("X01AA01", "X01AA01"),
    strength = c(500, 500),
    quantity = c(100, 100),
    adm_r    = c("O", "P")
  )

  result <- compute_ddd(input)

  expect_equal(result$ddd_ratio, c(50, 100), tolerance = 1e-3)
})

test_that("compute_ddd: unmatched route falls back to first available DDD with warning", {
  .load_synthetic_ddd()

  # testolone has O and P routes; "R" (rectal) does not exist
  input <- tibble::tibble(
    atc_code = "X01AA01",
    strength = 500,
    quantity = 100
  )

  # Should fall back to first available DDD and warn about route change
  expect_warning(
    result <- compute_ddd(input, adm_r = "R"),
    regexp = "route"
  )

  expect_false(is.na(result$ddd_ratio[1]))
  expect_equal(result$status[1], "route_fallback")
})

# ---------------------------------------------------------------------------
# Unit incompatibility
# ---------------------------------------------------------------------------

test_that("compute_ddd: incompatible units produce NA with warning", {
  .load_synthetic_ddd()

  # testolone DDD is in g (mass), but if we specify strength in MU (million units)
  input <- tibble::tibble(
    atc_code      = "X01AA01",
    strength      = 500,
    quantity      = 100,
    strength_unit = "MU"   # incompatible with g (mass)
  )

  expect_warning(
    result <- compute_ddd(input),
    regexp = "unit"
  )

  expect_true(is.na(result$ddd_ratio[1]))
})

test_that("compute_ddd: compatible mass units convert correctly (mg to g)", {
  .load_synthetic_ddd()

  input <- tibble::tibble(
    atc_code      = "X01AA01",
    strength      = 500,
    quantity      = 100,
    strength_unit = "mg"
  )

  result <- compute_ddd(input)
  # 500 mg * 100 = 50 000 mg = 50 g -> DDD = 50 / 1 g = 50
  expect_equal(result$ddd_ratio[1], 50, tolerance = 1e-3)
})

test_that("compute_ddd: compatible mass units convert correctly (mcg to g)", {
  .load_synthetic_ddd()

  input <- tibble::tibble(
    atc_code      = "X01AA01",
    strength      = 500000,
    quantity      = 100,
    strength_unit = "mcg"
  )

  result <- compute_ddd(input)
  # 500 000 mcg * 100 = 50 000 000 mcg = 50 g -> DDD = 50 / 1 g = 50
  expect_equal(result$ddd_ratio[1], 50, tolerance = 1e-3)
})

# ---------------------------------------------------------------------------
# Missing DDDs
# ---------------------------------------------------------------------------

test_that("compute_ddd: drug with no DDD returns NA and warns", {
  .load_synthetic_ddd()

  input <- tibble::tibble(
    atc_code = "X99XX99",
    strength = 100,
    quantity = 1
  )

  expect_warning(
    result <- compute_ddd(input),
    regexp = "No DDD"
  )

  expect_true(is.na(result$ddd_value[1]) || is.na(result$ddd_ratio[1]))
})

test_that("compute_ddd: mixed known and unknown codes", {
  .load_synthetic_ddd()

  input <- tibble::tibble(
    atc_code = c("X01AA01", "X99XX99"),
    strength = c(500, 100),
    quantity = c(100, 1)
  )

  expect_warning(
    result <- compute_ddd(input),
    regexp = "No DDD"
  )

  expect_equal(nrow(result), 2L)
  expect_false(is.na(result$ddd_ratio[1]))   # known
  expect_true(is.na(result$ddd_ratio[2]))    # unknown
})

# ---------------------------------------------------------------------------
# Duplicate rows
# ---------------------------------------------------------------------------

test_that("compute_ddd: duplicate prescription rows are preserved", {
  .load_synthetic_ddd()

  input <- tibble::tibble(
    atc_code = c("X01AA01", "X01AA01"),
    strength = c(500, 500),
    quantity = c(100, 100)
  )

  result <- compute_ddd(input)

  expect_equal(nrow(result), 2L)
  expect_equal(result$ddd_ratio[1], result$ddd_ratio[2])
})

# ---------------------------------------------------------------------------
# Malformed inputs
# ---------------------------------------------------------------------------

test_that("compute_ddd: missing required columns errors clearly", {
  .load_synthetic_ddd()

  expect_error(
    compute_ddd(tibble::tibble(x = 1)),
    "must contain"
  )
})

test_that("compute_ddd: non-data-frame input errors", {
  .load_synthetic_ddd()

  expect_error(compute_ddd("not a data frame"), "data frame")
})

test_that("compute_ddd: non-numeric strength errors", {
  .load_synthetic_ddd()

  input <- tibble::tibble(
    atc_code = "X01AA01",
    strength = "high",
    quantity = 100
  )

  expect_error(compute_ddd(input), "numeric")
})

test_that("compute_ddd: non-numeric quantity errors", {
  .load_synthetic_ddd()

  input <- tibble::tibble(
    atc_code = "X01AA01",
    strength = 500,
    quantity = "many"
  )

  expect_error(compute_ddd(input), "numeric")
})

# ---------------------------------------------------------------------------
# Error handling: extra arguments via ...
# ---------------------------------------------------------------------------

test_that("compute_ddd: unknown ... arguments produce warning", {
  .load_synthetic_ddd()

  input <- tibble::tibble(
    atc_code = "X01AA01",
    strength = 500,
    quantity = 100
  )

  expect_warning(
    compute_ddd(input, unknown_arg = TRUE),
    regexp = "unknown"
  )
})

# ---------------------------------------------------------------------------
# Malformed parsed pages (empty DDD extraction)
# ---------------------------------------------------------------------------

test_that("parse_ddd_table: handles table with no rows gracefully", {
  html <- xml2::read_html("<html><body><table></table></body></html>")

  result <- parse_ddd_table(html)

  expect_s3_class(result, "tbl_df")
  expect_equal(nrow(result), 0L)
})

# ---------------------------------------------------------------------------
# DID edge cases
# ---------------------------------------------------------------------------

test_that("compute_did: NA in ddd_ratio silently excluded from sum", {
  ddd_data <- tibble::tibble(
    atc_code  = c("X01AA01", "X01AA02"),
    ddd_ratio = c(100, NA_real_)
  )

  result <- compute_did(ddd_data, population = 1000, days = 30)

  # sum of 100 (NA excluded) = 100 / (1000 * 30) * 1000 = 3.333...
  expect_equal(result$did[1], 100 / 30000 * 1000, tolerance = 1e-3)
})

test_that("compute_did: zero population errors", {
  ddd_data <- tibble::tibble(atc_code = "X01AA01", ddd_ratio = 100)

  expect_error(compute_did(ddd_data, population = 0, days = 30))
})

test_that("compute_did: negative days errors", {
  ddd_data <- tibble::tibble(atc_code = "X01AA01", ddd_ratio = 100)

  expect_error(compute_did(ddd_data, population = 1000, days = -1))
})

# ---------------------------------------------------------------------------
# Combination products: DDD not in main table
# ---------------------------------------------------------------------------

test_that("compute_ddd: combination product without DDD warns and returns NA", {
  .load_synthetic_ddd()

  # Codes not in synthetic fixtures — simulate combination product
  input <- tibble::tibble(
    atc_code = "J01EE01",
    strength = 500,
    quantity = 30
  )

  expect_warning(
    result <- compute_ddd(input),
    regexp = "No DDD"
  )

  expect_true(is.na(result$ddd_ratio[1]))
})
