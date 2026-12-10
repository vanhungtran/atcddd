# atcddd: WHO ATC/DDD Crawler and Parser
# Tests for DDD computation functions (compute_ddd, compute_did,
# ddd_availability, ddd_route_comparison, ddd_route_reference,
# ddd_route_counts, atc_code_counts, ddd_unit_counts)
#
# All tests use synthetic test fixtures (inst/extdata/synthetic_ddd.csv).
# No real WHO data is distributed with this package.

# ---------------------------------------------------------------------------
# Helper: load synthetic DDD data into the search environment
# ---------------------------------------------------------------------------
.load_synthetic_ddd <- function() {
  # Bypass atc_load_db (which requires cached WHO data) and load
  # synthetic fixtures directly into the in-memory environment.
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

  # Inject into the package's search environment. Namespace access cannot be
  # used directly on the left-hand side of an assignment.
  search_env <- getFromNamespace(".atc_search_env", "atcddd")
  search_env$codes <- codes
  search_env$ddd   <- ddd

  invisible(list(codes = codes, ddd = ddd))
}

# ---------------------------------------------------------------------------
# compute_ddd()
# ---------------------------------------------------------------------------

test_that("compute_ddd: basic computation for a single drug (synthetic data)", {
  .load_synthetic_ddd()

  # testolone (X01AA01, DDD = 1 g, Oral)
  # strength = 500 mg, quantity = 100
  # total = 500 * 100 = 50 000 mg = 50 g
  # DDDs = 50 / 1 = 50
  input <- tibble::tibble(
    atc_code = "X01AA01",
    strength = 500,
    quantity = 100
  )

  result <- compute_ddd(input)

  expect_s3_class(result, "tbl_df")
  expect_true(all(c("ddd_value", "ddd_unit", "ddd_ratio") %in% names(result)))
  expect_equal(nrow(result), 1L)
  expect_equal(result$ddd_ratio[1], 50, tolerance = 1e-3)
  expect_equal(result$ddd_value[1], 1)  # 1 g
})


test_that("compute_ddd: multiple drugs each computed correctly", {
  .load_synthetic_ddd()

  # testolone  (X01AA01) DDD = 1 g,   strength = 500 mg, qty = 100 -> 50
  # fictimab   (X01AA02) DDD = 10 mg, strength =  10 mg, qty =  30 -> 30
  # placebomab (X01AB01) DDD = 20 mg, strength =  20 mg, qty =  60 -> 60
  input <- tibble::tibble(
    atc_code = c("X01AA01", "X01AA02", "X01AB01"),
    strength = c(500, 10, 20),
    quantity = c(100, 30, 60)
  )

  result <- compute_ddd(input)

  expect_s3_class(result, "tbl_df")
  expect_equal(nrow(result), 3L)
  expect_true(all(c("ddd_value", "ddd_unit", "ddd_ratio") %in% names(result)))

  # testolone:  (500 * 100 / 1000) / 1  = 50
  # fictimab:   (10 * 30 / 1000) / (10 / 1000) = 0.3 / 0.01 = 30
  # placebomab: (20 * 60 / 1000) / (20 / 1000) = 1.2 / 0.02 = 60
  expected <- c(50, 30, 60)
  expect_equal(result$ddd_ratio, expected, tolerance = 1e-3)
})


test_that("compute_ddd: route preference picks correct DDD", {
  .load_synthetic_ddd()

  # testolone (X01AA01) has two routes:
  #   O (oral):      DDD = 1 g
  #   P (parenteral): DDD = 0.5 g
  # strength = 500 mg, quantity = 100 => total = 50 g
  # adm_r = "O" -> 50 / 1   = 50
  # adm_r = "P" -> 50 / 0.5 = 100
  input <- tibble::tibble(
    atc_code = c("X01AA01", "X01AA01"),
    strength = c(500, 500),
    quantity = c(100, 100)
  )

  result_oral <- compute_ddd(input[1, ], adm_r = "O")
  result_paren <- compute_ddd(input[2, ], adm_r = "P")

  expect_equal(result_oral$ddd_ratio[1],  50,  tolerance = 1e-3)
  expect_equal(result_paren$ddd_ratio[1], 100, tolerance = 1e-3)
  expect_equal(result_oral$ddd_value[1],  1)
  expect_equal(result_paren$ddd_value[1], 0.5)
})


test_that("compute_ddd: drug with no DDD returns NA and warns", {
  .load_synthetic_ddd()

  # X99XX99 does not exist in synthetic fixtures
  input <- tibble::tibble(
    atc_code = "X99XX99",
    strength = 100,
    quantity = 1
  )

  expect_warning(
    result <- compute_ddd(input),
    regexp = "No DDD"
  )

  expect_s3_class(result, "tbl_df")
  expect_true(is.na(result$ddd_value[1]) || is.na(result$ddd_ratio[1]))
})


test_that("compute_ddd: extra columns are preserved in output", {
  .load_synthetic_ddd()

  input <- tibble::tibble(
    patient_id = c("P001", "P001", "P002"),
    visit_date = as.Date(c("2025-06-01", "2025-06-01", "2025-06-15")),
    atc_code   = c("X01AA01", "X01AA02", "X01AB01"),
    strength   = c(500, 10, 20),
    quantity   = c(100, 30, 60)
  )

  result <- compute_ddd(input)

  expect_true("patient_id" %in% names(result))
  expect_true("visit_date" %in% names(result))
  expect_equal(result$patient_id, input$patient_id)
  expect_equal(result$visit_date, input$visit_date)
  expect_true(all(c("ddd_value", "ddd_unit", "ddd_ratio") %in% names(result)))
  expect_equal(nrow(result), 3L)
})


test_that("compute_ddd: unit conversion with strength in mg and DDD in g", {
  .load_synthetic_ddd()

  # testolone (X01AA01) DDD = 1 g, strength = 500 mg, quantity = 60
  # total = 500 * 60 = 30 000 mg = 30 g
  # DDDs = 30 / 1 = 30
  input <- tibble::tibble(
    atc_code = "X01AA01",
    strength = 500,
    quantity = 60
  )

  result <- compute_ddd(input)

  expect_equal(result$ddd_ratio[1], 30, tolerance = 1e-3)
  expect_equal(result$ddd_value[1], 1)
})


# ---------------------------------------------------------------------------
# compute_did()
# ---------------------------------------------------------------------------

test_that("compute_did: basic DID formula", {
  ddd_data <- tibble::tibble(
    atc_code  = c("X01AA01", "X01AA02"),
    ddd_ratio = c(100, 50)
  )

  result <- compute_did(ddd_data, population = 1000, days = 30)

  expect_s3_class(result, "tbl_df")
  expect_true("did" %in% names(result))
  expect_equal(result$did[1], 5, tolerance = 1e-3)
})


test_that("compute_did: edge case with zero DDDs or single day", {
  ddd_zero <- tibble::tibble(
    atc_code  = "X01AA01",
    ddd_ratio = 0
  )
  result_zero <- compute_did(ddd_zero, population = 1000, days = 30)
  expect_equal(result_zero$did[1], 0, tolerance = 1e-3)

  ddd_one <- tibble::tibble(
    atc_code  = "X01AA01",
    ddd_ratio = 50
  )
  result_one <- compute_did(ddd_one, population = 1000, days = 1)
  expect_equal(result_one$did[1], 50, tolerance = 1e-3)
})


# ---------------------------------------------------------------------------
# ddd_availability()
# ---------------------------------------------------------------------------

test_that("ddd_availability: returns tibble with expected columns", {
  .load_synthetic_ddd()

  avail <- ddd_availability()

  expect_s3_class(avail, "tbl_df")
  expect_named(
    avail,
    c("anatomical_group", "group_name", "total_substances",
      "with_ddd", "without_ddd", "pct_with_ddd")
  )
  expect_type(avail$total_substances, "integer")
  expect_type(avail$with_ddd, "integer")
  expect_type(avail$without_ddd, "integer")
  expect_type(avail$pct_with_ddd, "double")
  expect_equal(avail$with_ddd + avail$without_ddd, avail$total_substances)
  expect_true(all(avail$pct_with_ddd >= 0 & avail$pct_with_ddd <= 100))
})


test_that("ddd_availability: without_ddd is the complement of with_ddd", {
  # X01AA02 has a DDD and a missing route. It still counts as with_ddd.
  # X01AA03 has no numeric DDD.
  avail <- ddd_availability(data.frame(
    atc_code = c("X01AA01", "X01AA01", "X01AA02", "X01AA03"),
    atc_name = c("testolone", "testolone", "fictimab", "nodddol"),
    ddd = c(1, NA, 0.5, NA),
    uom = "g",
    adm_r = c("O", "P", NA, "O"),
    stringsAsFactors = FALSE
  ))

  expect_equal(avail$anatomical_group, "X")
  expect_equal(avail$total_substances, 3L)
  expect_equal(avail$with_ddd, 2L)
  expect_equal(avail$without_ddd, 1L)
  expect_equal(avail$with_ddd + avail$without_ddd, avail$total_substances)
})


test_that("ddd_availability: synthetic data covers expected groups", {
  .load_synthetic_ddd()

  avail <- ddd_availability()

  # Synthetic fixture uses X prefix; expect at least group X
  expect_true("X" %in% avail$anatomical_group)
})


# ---------------------------------------------------------------------------
# ddd_route_comparison()
# ---------------------------------------------------------------------------

test_that("ddd_route_comparison: known multi-route drug returns all routes", {
  .load_synthetic_ddd()

  # testolone (X01AA01) has O (1 g) and P (0.5 g)
  routes <- ddd_route_comparison("X01AA01")

  expect_s3_class(routes, "tbl_df")
  expect_true(nrow(routes) >= 2)
  expect_true(all(c("atc_code", "atc_name", "ddd", "uom", "adm_r")
                  %in% names(routes)))
  expect_true(all(c("O", "P") %in% routes$adm_r))
  expect_true(all(routes$atc_code == "X01AA01"))
})


test_that("ddd_route_comparison: unknown code returns empty result", {
  .load_synthetic_ddd()

  routes <- ddd_route_comparison("X99XX99")

  expect_s3_class(routes, "tbl_df")
  expect_equal(nrow(routes), 0L)
  expect_equal(ncol(routes), 0L)
})


test_that("ddd_route_comparison: vector of codes returns one ordered table", {
  .load_synthetic_ddd()

  # Input order is reversed; X99XX99 is a valid Level 5 code with no rows.
  routes <- ddd_route_comparison(c("X01AA02", "X99XX99", "X01AA01"))

  expect_s3_class(routes, "tbl_df")
  expect_named(
    routes,
    c("atc_code", "atc_name", "ddd", "uom", "adm_r", "note")
  )
  expect_equal(routes$atc_code, c("X01AA01", "X01AA01", "X01AA02"))
  expect_equal(routes$adm_r, c("O", "P", "O"))
})


test_that("ddd_route_comparison: missing routes sort last", {
  routes <- ddd_route_comparison(
    "X01AA01",
    data = data.frame(
      atc_code = "X01AA01",
      atc_name = "testolone",
      ddd = c(1, 0.5, 2),
      uom = "g",
      adm_r = c(NA, "P", "O"),
      note = "",
      stringsAsFactors = FALSE
    )
  )

  expect_equal(routes$adm_r, c("O", "P", NA_character_))
  expect_named(
    routes,
    c("atc_code", "atc_name", "ddd", "uom", "adm_r", "note")
  )
})


test_that("ddd_route_comparison: unknown vector keeps the standard columns", {
  .load_synthetic_ddd()

  routes <- ddd_route_comparison(c("X99XX99", "X98XX98"))

  expect_s3_class(routes, "tbl_df")
  expect_equal(nrow(routes), 0L)
  expect_named(
    routes,
    c("atc_code", "atc_name", "ddd", "uom", "adm_r", "note")
  )
})


test_that("ddd_route_comparison: a code below Level 4 is an error", {
  expect_error(ddd_route_comparison("X01"), "Level 4")
  expect_error(ddd_route_comparison(c("X01AA01", "X01")), "Level 4")
  expect_error(ddd_route_comparison(character()), "character")
})


# ---------------------------------------------------------------------------
# ddd_route_reference()
# ---------------------------------------------------------------------------

test_that("ddd_route_reference: oral 1 g is the reference for parenteral 0.5 g", {
  ref <- ddd_route_reference(
    "X01AA01",
    data = data.frame(
      atc_code = c("X01AA01", "X01AA01", "X01AA01"),
      atc_name = "testolone",
      ddd = c(0.5, NA, 1),
      uom = "g",
      adm_r = c("P", "R", "O"),
      stringsAsFactors = FALSE
    )
  )

  expect_s3_class(ref, "tbl_df")
  expect_named(
    ref,
    c("atc_code", "atc_name", "adm_r", "route_label", "ddd", "uom",
      "is_reference", "ddd_in_reference_unit", "ratio")
  )
  # The missing DDD on route R is dropped. Oral is first.
  expect_equal(ref$adm_r, c("O", "P"))
  expect_equal(ref$route_label, c("Oral", "Parenteral"))
  expect_equal(ref$is_reference, c(TRUE, FALSE))
  expect_equal(ref$ddd, c(1, 0.5))
  expect_equal(ref$ddd_in_reference_unit, c(1, 0.5))
  expect_equal(ref$ratio, c(1, 0.5))
})


test_that("ddd_route_reference: mg converts into a reference in g", {
  ref <- ddd_route_reference(
    "x01aa01",
    data = data.frame(
      atc_code = "X01AA01",
      atc_name = "testolone",
      ddd = c(10, 1),
      uom = c("mg", "g"),
      adm_r = c("P", "O"),
      stringsAsFactors = FALSE
    ),
    reference = " o "
  )

  expect_equal(ref$atc_code, c("X01AA01", "X01AA01"))
  expect_equal(ref$adm_r, c("O", "P"))
  expect_equal(ref$is_reference, c(TRUE, FALSE))
  expect_equal(ref$ddd_in_reference_unit, c(1, 0.01))
  expect_equal(ref$ratio, c(1, 0.01))
})


test_that("ddd_route_reference: a missing reference route leaves ratio NA", {
  raw <- data.frame(
    atc_code = "X01AA01",
    atc_name = "testolone",
    ddd = c(1, 0.5),
    uom = "g",
    adm_r = c("O", "P"),
    stringsAsFactors = FALSE
  )

  expect_message(
    ref <- ddd_route_reference("X01AA01", data = raw, reference = "R"),
    "absent"
  )

  expect_equal(ref$adm_r, c("O", "P"))
  expect_equal(ref$is_reference, c(FALSE, FALSE))
  expect_true(all(is.na(ref$ddd_in_reference_unit)))
  expect_true(all(is.na(ref$ratio)))

  expect_message(
    empty <- ddd_route_reference(
      "X01AA01",
      data = data.frame(
        atc_code = "X01AA02",
        atc_name = "fictimab",
        ddd = 1,
        uom = "g",
        adm_r = "O",
        stringsAsFactors = FALSE
      )
    ),
    "No DDD entries"
  )
  expect_equal(nrow(empty), 0L)
  expect_named(
    empty,
    c("atc_code", "atc_name", "adm_r", "route_label", "ddd", "uom",
      "is_reference", "ddd_in_reference_unit", "ratio")
  )

  expect_error(ddd_route_reference("X01"), "Level 4")
  expect_error(ddd_route_reference(c("X01AA01", "X01AA02")), "one")
})


# ---------------------------------------------------------------------------
# ddd_route_counts()
# ---------------------------------------------------------------------------

test_that("ddd_route_counts: columns and min_n filter", {
  .load_synthetic_ddd()

  counts <- ddd_route_counts()

  expect_s3_class(counts, "tbl_df")
  expect_named(
    counts,
    c("anatomical_group", "group_name", "adm_r", "route_label", "n_substances")
  )
  expect_equal(counts$anatomical_group, c("X", "X", "X"))
  expect_true(all(is.na(counts$group_name)))
  expect_equal(counts$adm_r, c("O", "P", "T"))
  expect_equal(counts$route_label, c("Oral", "Parenteral", "T"))
  expect_equal(counts$n_substances, c(6L, 2L, 1L))

  filtered <- ddd_route_counts(min_n = 2L)
  expect_equal(filtered$adm_r, c("O", "P"))
  expect_true(all(filtered$n_substances >= 2L))

  dropped <- ddd_route_counts(min_n = 3)
  expect_equal(dropped$adm_r, "O")
  expect_equal(dropped$n_substances, 6L)

  expect_error(ddd_route_counts(min_n = 0), "positive integer")
  expect_error(ddd_route_counts(min_n = 1.5), "positive integer")
  expect_error(ddd_route_counts(min_n = -1L), "positive integer")

  named <- ddd_route_counts(data.frame(
    atc_code = c("N02BE01", "R03AC02"),
    ddd = c(3, 0.8),
    adm_r = c("O", "Inhal"),
    stringsAsFactors = FALSE
  ))
  expect_equal(named$group_name, c(
    "Nervous system",
    "Respiratory system"
  ))
  expect_equal(named$route_label, c("Oral", "Inhalation"))
})


# ---------------------------------------------------------------------------
# atc_code_counts()
# ---------------------------------------------------------------------------

test_that("atc_code_counts: levels in a small X-prefix table", {
  codes <- data.frame(
    atc_code = c(
      "X", "X01", "X02", "X01A", "X01AA", "X01AA01", "X01AA01", "not-a-code"
    ),
    stringsAsFactors = FALSE
  )

  counts <- atc_code_counts(codes)

  expect_s3_class(counts, "tbl_df")
  expect_named(counts, c("level", "n"))
  expect_type(counts$level, "integer")
  expect_equal(counts$level, 1:5)
  # X01 and X02 are level 2. The repeated X01AA01 counts once.
  expect_equal(counts$n, c(1L, 2L, 1L, 1L, 1L))

  empty <- atc_code_counts(data.frame(atc_code = "not-a-code", stringsAsFactors = FALSE))
  expect_equal(nrow(empty), 0L)
  expect_named(empty, c("level", "n"))
  expect_type(empty$level, "integer")
  expect_type(empty$n, "integer")

  expect_error(atc_code_counts(data.frame(x = 1)), "atc_code")
})


test_that("atc_code_counts: NULL data uses the cached codes table", {
  .load_synthetic_ddd()

  counts <- atc_code_counts()

  expect_equal(counts$level, 1:5)
  expect_equal(counts$n, c(1L, 2L, 2L, 3L, 7L))
})


# ---------------------------------------------------------------------------
# ddd_unit_counts()
# ---------------------------------------------------------------------------

test_that("ddd_unit_counts: mass on the synthetic fixture, ml on a small table", {
  .load_synthetic_ddd()

  syn <- ddd_unit_counts()
  expect_named(syn, c("family", "n_entries", "n_substances"))
  expect_equal(syn$family, "mass")
  expect_equal(syn$n_entries, 9L)
  expect_equal(syn$n_substances, 7L)

  # The fixture has g and mg, not ml.
  tiny <- data.frame(
    atc_code = c("X01AA01", "X01AA01", "X01AA02", "X01AA03"),
    ddd = c(1, 10, 5, NA),
    uom = c("g", "mg", "ml", "ml"),
    stringsAsFactors = FALSE
  )
  counts <- ddd_unit_counts(tiny)

  expect_equal(counts$family, c("mass", "volume"))
  mass <- counts[counts$family == "mass", ]
  vol <- counts[counts$family == "volume", ]
  expect_equal(mass$n_entries, 2L)
  expect_equal(mass$n_substances, 1L)
  expect_equal(vol$n_entries, 1L)
  expect_equal(vol$n_substances, 1L)

  family <- getFromNamespace(".ddd_unit_family", "atcddd")
  expect_equal(
    family(c("mg", "G", "mcg", "U", "TU", "MU", "ml", "mmol", "lsu", "tablet", "foo", NA)),
    c("mass", "mass", "mass", "unit", "unit", "unit", "volume", "mmol", "lsu", "tablet", NA, NA)
  )
})
