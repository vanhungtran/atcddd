# atcddd: WHO ATC/DDD Crawler and Parser
# Tests for search_drug(), fuzzy_match_drug(), and atc_add_synonym()
#
# All tests use synthetic test fixtures. No real WHO data is distributed.

# ---------------------------------------------------------------------------
# Helper: load synthetic data into search environment for search tests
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

  # Build minimal synonym table pointing at synthetic drugs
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
# search_drug()
# ---------------------------------------------------------------------------

test_that("search_drug: exact match finds a single drug", {
  .load_synthetic_search_env()

  result <- search_drug("testolone")

  expect_s3_class(result, "tbl_df")
  expect_gt(nrow(result), 0)
  expect_true("match_type" %in% names(result))
  expect_equal(result$atc_code[1], "X01AA01")
  expect_equal(result$atc_name[1], "testolone")
  expect_equal(result$match_type[1], "exact")
})

test_that("search_drug: case-insensitive matching", {
  .load_synthetic_search_env()

  result <- search_drug("TESTOLONE")

  expect_gt(nrow(result), 0)
  expect_equal(result$atc_code[1], "X01AA01")
})

test_that("search_drug: starts-with matching", {
  .load_synthetic_search_env()

  result <- search_drug("test")

  expect_gt(nrow(result), 0)
  # Starts-with matches appear first; contains matches also in results
  expect_true(any(stringr::str_starts(tolower(result$atc_name), "test")))
  expect_true("starts_with" %in% result$match_type)
})

test_that("search_drug: contains matching", {
  .load_synthetic_search_env()

  result <- search_drug("mab")

  expect_gt(nrow(result), 0)
  expect_true(all(c("X01AA02", "X01AB01", "X02AA02") %in% result$atc_code))
})

test_that("search_drug: synonym lookup resolves known alias", {
  .load_synthetic_search_env()

  result <- search_drug("test drug")

  expect_gt(nrow(result), 0)
  expect_equal(result$match_type[1], "synonym")
  expect_equal(result$atc_code[1], "X01AA01")
})

test_that("search_drug: no match returns empty tibble", {
  .load_synthetic_search_env()

  result <- search_drug("zzz_nonexistent_drug_zzz")

  expect_s3_class(result, "tbl_df")
  expect_equal(nrow(result), 0L)
})

test_that("search_drug: empty query returns empty tibble", {
  .load_synthetic_search_env()

  result <- search_drug("")

  expect_s3_class(result, "tbl_df")
  expect_equal(nrow(result), 0L)
})

test_that("search_drug: max_results caps output", {
  .load_synthetic_search_env()

  result <- search_drug("test", max_results = 2L)

  expect_lte(nrow(result), 2L)
})

test_that("search_drug: non-scalar query errors", {
  .load_synthetic_search_env()

  expect_error(search_drug(c("testolone", "fictimab")), "single character string")
})

test_that("search_drug: result includes match_type column with valid values", {
  .load_synthetic_search_env()

  result <- search_drug("testolone")

  valid_types <- c("exact", "synonym", "common_name", "starts_with", "contains", "word_match")
  expect_true(result$match_type[1] %in% valid_types)
})

test_that("search_drug: preprocessed query strips dose and matches base name", {
  .load_synthetic_search_env()

  # "testolone 500mg" should be preprocessed to "testolone"
  result <- search_drug("testolone 500mg")

  expect_gt(nrow(result), 0)
  expect_equal(result$atc_code[1], "X01AA01")
})

test_that("search_drug: detail adds hierarchy and route columns", {
  .load_synthetic_search_env()

  result <- search_drug("testolone", detail = TRUE)

  expect_true(all(c(
    "l1", "l2", "l3", "l4", "anatomical_group",
    "l1_name", "l2_name", "l3_name", "l4_name",
    "routes", "ddd", "uom", "adm_r"
  ) %in% names(result)))
  expect_equal(result$l1[1], "X")
  expect_equal(result$l2[1], "X01")
  expect_equal(result$l3[1], "X01A")
  expect_equal(result$l4[1], "X01AA")
  expect_equal(result$l2_name[1], "TEST THERAPEUTIC GROUP")
  expect_true("level_path" %in% names(result))
  expect_equal(result$level_path[1], "X > X01 > X01A > X01AA > X01AA01")
  expect_true(grepl("testolone", result$level_path_name[1], ignore.case = TRUE))
  # testolone has oral + parenteral DDDs
  expect_true(grepl("O", result$routes[1]))
  expect_true(grepl("P", result$routes[1]))
  expect_equal(result$adm_r[1], "O")
})

test_that("search_drug: detail = FALSE keeps slim columns", {
  .load_synthetic_search_env()

  result <- search_drug("testolone", detail = FALSE)

  expect_false("l1" %in% names(result))
  expect_false("routes" %in% names(result))
  expect_true(all(c("match_type", "atc_code", "atc_name") %in% names(result)))
})

test_that("search_drug: multi-code substance returns one row per ATC", {
  .load_synthetic_search_env()

  result <- search_drug("sharedolone", detail = TRUE)

  expect_gte(nrow(result), 2L)
  expect_true(all(c("X01AA03", "X02AA03") %in% result$atc_code))
  expect_equal(unique(result$l1), "X")
  expect_setequal(result$l2[result$atc_code %in% c("X01AA03", "X02AA03")],
                  c("X01", "X02"))
})

# ---------------------------------------------------------------------------
# fuzzy_match_drug()
# ---------------------------------------------------------------------------

test_that("fuzzy_match_drug: finds close match for minor typo", {
  .load_synthetic_search_env()

  result <- fuzzy_match_drug("testolonee")  # extra letter

  expect_s3_class(result, "tbl_df")
  expect_gt(nrow(result), 0)
  expect_true("distance" %in% names(result))
  expect_lte(result$distance[1], 3L)
  expect_equal(result$atc_code[1], "X01AA01")
})

test_that("fuzzy_match_drug: no match for distant query", {
  .load_synthetic_search_env()

  result <- fuzzy_match_drug("zzz_completely_different_zzz", max_distance = 1L)

  expect_s3_class(result, "tbl_df")
  expect_equal(nrow(result), 0L)
})

test_that("fuzzy_match_drug: respects max_distance", {
  .load_synthetic_search_env()

  # "testolon" has distance 1 from "testolone" — should match at default distance 3
  result <- fuzzy_match_drug("testolon", max_distance = 1L)

  expect_gt(nrow(result), 0)
  expect_equal(result$distance[1], 1L)
})

test_that("fuzzy_match_drug: results sorted by distance ascending", {
  .load_synthetic_search_env()

  # Use a query with high max_distance to get multiple results
  result <- fuzzy_match_drug("test", max_distance = 10L, max_results = 10L)

  expect_gt(nrow(result), 0)
  if (nrow(result) > 1) {
    expect_true(all(diff(result$distance) >= 0))
  }
})

test_that("fuzzy_match_drug: empty query returns empty tibble", {
  .load_synthetic_search_env()

  result <- fuzzy_match_drug("")

  expect_s3_class(result, "tbl_df")
  expect_equal(nrow(result), 0L)
})

test_that("fuzzy_match_drug: non-scalar query errors", {
  .load_synthetic_search_env()

  expect_error(fuzzy_match_drug(c("test", "ficti")), "single character string")
})

test_that("fuzzy_match_drug: respects max_results", {
  .load_synthetic_search_env()

  result <- fuzzy_match_drug("test", max_distance = 10L, max_results = 2L)

  expect_lte(nrow(result), 2L)
})

test_that("fuzzy_match_drug: short query (< 3 chars) still produces result if close", {
  .load_synthetic_search_env()

  # Two-letter query; fuzzy should still work on name data
  result <- fuzzy_match_drug("te", max_distance = 15L, max_results = 5L)

  # May or may not match; just check it doesn't error
  expect_s3_class(result, "tbl_df")
})

# ---------------------------------------------------------------------------
# atc_add_synonym()
# ---------------------------------------------------------------------------

test_that("atc_add_synonym: adds a valid synonym and makes it findable", {
  .load_synthetic_search_env()

  atc_add_synonym("my_custom_alias", "X01AA01", "testolone")

  # The search env should now contain the new synonym
  search_env <- getFromNamespace(".atc_search_env", "atcddd")
  syns <- search_env$synonyms

  expect_true("my_custom_alias" %in% syns$synonym)

  # Search should find it
  result <- search_drug("my_custom_alias")
  expect_gt(nrow(result), 0)
  expect_equal(result$match_type[1], "synonym")
  expect_equal(result$atc_code[1], "X01AA01")
})

test_that("atc_add_synonym: overwrites existing synonym entry", {
  .load_synthetic_search_env()

  # First registration
  atc_add_synonym("duplicate_alias", "X01AA01", "testolone")

  # Second registration with different ATC — should overwrite
  atc_add_synonym("duplicate_alias", "X01AA02", "fictimab")

  search_env <- getFromNamespace(".atc_search_env", "atcddd")
  matches <- search_env$synonyms[search_env$synonyms$synonym == "duplicate_alias", ]
  expect_equal(nrow(matches), 1L)
  expect_equal(matches$atc_code[1], "X01AA02")
})

test_that("atc_add_synonym: rejects invalid ATC code", {
  expect_error(
    atc_add_synonym("bad_syn", "INVALID", "something"),
    "valid ATC code"
  )
})

test_that("atc_add_synonym: rejects non-scalar inputs", {
  expect_error(
    atc_add_synonym(c("a", "b"), "X01AA01", "testolone"),
    "single character string"
  )
})
