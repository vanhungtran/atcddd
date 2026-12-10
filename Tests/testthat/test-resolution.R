# atcddd: WHO ATC/DDD Crawler and Parser
# Tests for resolve_atc() and resolve_batch()
#
# All tests use synthetic test fixtures. No real WHO data is distributed.

# ---------------------------------------------------------------------------
# Helper: load synthetic data into search environment
# ---------------------------------------------------------------------------
.load_synthetic_search_env <- function() {
  ddd_path <- system.file("extdata", "synthetic_ddd.csv", package = "atcddd")
  codes_path <- system.file("extdata", "synthetic_codes.csv", package = "atcddd")

  if (!file.exists(ddd_path) || !file.exists(codes_path)) {
    skip("Synthetic test fixtures not found")
  }

  ddd <- readr::read_csv(ddd_path, show_col_types = FALSE, progress = FALSE) |>
    dplyr::mutate(
      ddd_numeric    = suppressWarnings(as.numeric(.data$ddd)),
      atc_name_lower = tolower(.data$atc_name)
    )

  codes <- readr::read_csv(codes_path, show_col_types = FALSE, progress = FALSE) |>
    dplyr::mutate(
      atc_name_lower = tolower(.data$atc_name),
      atc_name_clean = stringr::str_squish(tolower(.data$atc_name)),
      level          = atc_level(.data$atc_code)
    )

  syn <- tibble::tibble(
    synonym  = c("test drug", "ficti", "placebo med"),
    atc_code = c("X01AA01", "X01AA02", "X01AB01"),
    atc_name = c("testolone", "fictimab", "placebomab")
  )

  search_env <- getFromNamespace(".atc_search_env", "atcddd")
  search_env$codes    <- codes
  search_env$ddd      <- ddd
  search_env$synonyms <- syn

  invisible(list(codes = codes, ddd = ddd, synonyms = syn))
}

# ---------------------------------------------------------------------------
# resolve_atc()
# ---------------------------------------------------------------------------

test_that("resolve_atc: local source finds exact match", {
  .load_synthetic_search_env()

  result <- resolve_atc("testolone", source = "local")

  expect_s3_class(result, "tbl_df")
  expect_equal(nrow(result), 1L)
  expect_equal(result$query[1], "testolone")
  expect_equal(result$atc_code[1], "X01AA01")
  expect_equal(result$source[1], "local")
  expect_equal(result$match_type[1], "exact")
})

test_that("resolve_atc: local source finds synonym match", {
  .load_synthetic_search_env()

  result <- resolve_atc("test drug", source = "local")

  expect_equal(nrow(result), 1L)
  expect_equal(result$atc_code[1], "X01AA01")
  expect_equal(result$match_type[1], "synonym")
})

test_that("resolve_atc: local source returns unresolved audit row for unknown drug", {
  .load_synthetic_search_env()

  result <- resolve_atc("zzz_nonexistent_zzz", source = "local")

  expect_s3_class(result, "tbl_df")
  expect_equal(nrow(result), 1L)
  expect_true(is.na(result$atc_code[1]))
  expect_equal(result$status[1], "unresolved")
  expect_equal(result$reason[1], "no_match_local")
})

test_that("resolve_atc: local source with fuzzy finds near-match", {
  .load_synthetic_search_env()

  result <- resolve_atc("testolonee", source = "local", fuzzy = TRUE)

  expect_gt(nrow(result), 0)
  expect_equal(result$atc_code[1], "X01AA01")
  expect_equal(result$match_type[1], "fuzzy")
})

test_that("resolve_atc: local source with fuzzy disabled returns unresolved for typo", {
  .load_synthetic_search_env()

  result <- resolve_atc("testolonee", source = "local", fuzzy = FALSE)

  expect_equal(nrow(result), 1L)
  expect_equal(result$status[1], "unresolved")
  expect_true(is.na(result$atc_code[1]))
})

test_that("resolve_atc: returns columns query, atc_code, atc_name, ddd, uom, adm_r, source, match_type", {
  .load_synthetic_search_env()

  result <- resolve_atc("testolone", source = "local")

  expected_cols <- c("query", "atc_code", "atc_name", "ddd", "uom",
                     "adm_r", "source", "match_type", "status", "reason")
  expect_true(all(expected_cols %in% names(result)))
})

test_that("resolve_atc: DDD information is populated from search env", {
  .load_synthetic_search_env()

  result <- resolve_atc("testolone", source = "local")

  # testolone (X01AA01) has oral DDD = 1 g
  expect_false(is.na(result$ddd[1]))
  # DDD stored as character; "1.0" vs "1" depends on CSV representation
  expect_true(result$ddd[1] %in% c("1", "1.0"))
  expect_equal(result$uom[1], "g")
  expect_equal(result$adm_r[1], "O")
  # New status/reason columns
  expect_equal(result$status[1], "resolved")
  expect_equal(result$reason[1], "exact")
})

test_that("resolve_atc: .lookup_ddd falls back to search env when custom data lacks DDD columns", {
  # Fixed behaviour: .lookup_ddd() now checks whether user-supplied data
  # has DDD columns.  If not, it falls back to .atc_search_env$ddd.
  .load_synthetic_search_env()

  # Create a custom data frame without DDD columns (typical user workflow)
  custom_data <- tibble::tibble(
    atc_code = "X01AA01",
    atc_name = "testolone",
    atc_name_lower = "testolone",
    atc_name_clean = "testolone",
    level = 5L
  )

  result <- resolve_atc("testolone", source = "local", data = custom_data)

  # ATC code resolved correctly from custom data
  expect_equal(result$atc_code[1], "X01AA01")

  # DDD now correctly falls back to search env when custom data lacks DDD columns
  expect_false(is.na(result$ddd[1]))
  expect_true(result$ddd[1] %in% c("1", "1.0"))
  expect_equal(result$status[1], "resolved")
})

test_that("resolve_atc: non-scalar query errors", {
  expect_error(resolve_atc(c("a", "b")), "single character string")
})

test_that("resolve_atc: invalid source errors", {
  expect_error(resolve_atc("aspirin", source = "invalid"))
})

test_that("resolve_atc: default still returns a single best hit", {
  .load_synthetic_search_env()

  result <- resolve_atc("sharedolone", source = "local")

  expect_equal(nrow(result), 1L)
  expect_true(result$atc_code[1] %in% c("X01AA03", "X02AA03"))
})

test_that("resolve_atc: max_results returns one-to-many ATC codes", {
  .load_synthetic_search_env()

  result <- resolve_atc("sharedolone", source = "local", max_results = Inf)

  expect_gte(nrow(result), 2L)
  expect_true(all(c("X01AA03", "X02AA03") %in% result$atc_code))
  expect_true(all(result$query == "sharedolone"))
  expect_true(all(c("l1", "l2", "routes", "anatomical_group") %in% names(result)))
  # X01AA03 has O and P; X02AA03 has T
  x01 <- result[result$atc_code == "X01AA03", , drop = FALSE]
  expect_true(grepl("O", x01$routes[1]))
  expect_true(grepl("P", x01$routes[1]))
  x02 <- result[result$atc_code == "X02AA03", , drop = FALSE]
  expect_true(grepl("T", x02$routes[1]))
})

test_that("resolve_atc: max_results = 1 with detail keeps hierarchy columns", {
  .load_synthetic_search_env()

  result <- resolve_atc("testolone", source = "local", detail = TRUE)

  expect_equal(nrow(result), 1L)
  expect_equal(result$l4[1], "X01AA")
  expect_equal(result$adm_r[1], "O")
})

# ---------------------------------------------------------------------------
# resolve_batch()
# ---------------------------------------------------------------------------

test_that("resolve_batch: resolves multiple queries", {
  .load_synthetic_search_env()

  queries <- c("testolone", "fictimab", "placebomab")
  result <- resolve_batch(queries, source = "local")

  expect_s3_class(result, "tbl_df")
  expect_equal(nrow(result), 3L)
  expect_setequal(result$query, queries)
  expect_setequal(result$atc_code, c("X01AA01", "X01AA02", "X01AB01"))
})

test_that("resolve_batch: mixed known and unknown queries keep audit rows", {
  .load_synthetic_search_env()

  queries <- c("testolone", "zzz_nonexistent_zzz")
  result <- resolve_batch(queries, source = "local")

  expect_equal(nrow(result), 2L)
  expect_equal(result$query[1], "testolone")
  expect_equal(result$status[1], "resolved")
  expect_equal(result$status[2], "unresolved")
  expect_true(is.na(result$atc_code[2]))
})

test_that("resolve_batch: all-unknown returns unresolved audit rows", {
  .load_synthetic_search_env()

  result <- resolve_batch("zzz_nonexistent_zzz", source = "local")

  expect_s3_class(result, "tbl_df")
  expect_equal(nrow(result), 1L)
  expect_equal(result$status[1], "unresolved")
})

test_that("resolve_batch: data frame passes per-row usage", {
  .load_synthetic_search_env()

  rx <- data.frame(
    query = c("sharedolone", "sharedolone"),
    adm_r = c("O", "T"),
    stringsAsFactors = FALSE
  )
  result <- resolve_batch(rx, source = "local")

  expect_equal(nrow(result), 2L)
  expect_equal(result$atc_code[1], "X01AA03")
  expect_equal(result$atc_code[2], "X02AA03")
  expect_true(all(grepl("usage_unique", result$reason)))
})

test_that("resolve_batch: empty input errors", {
  expect_error(resolve_batch(character(0)), "character vector or a data frame")
})

test_that("resolve_batch: non-character input errors", {
  expect_error(resolve_batch(1:5), "character vector or a data frame")
})
