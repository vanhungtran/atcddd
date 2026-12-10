# Tests for atc_resolve_view() and print.atc_resolve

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
  invisible(list(codes = codes, ddd = ddd))
}

test_that("resolve_atc returns atc_resolve class", {
  .load_synthetic_search_env()
  r <- resolve_atc("sharedolone", source = "local", max_results = Inf)
  expect_s3_class(r, "atc_resolve")
  expect_s3_class(r, "tbl_df")
})

test_that("atc_resolve_view coding keeps disambiguation columns", {
  .load_synthetic_search_env()
  r <- resolve_atc("sharedolone", source = "local", max_results = Inf)
  v <- atc_resolve_view(r, style = "coding")
  expect_true(all(c(
    "atc_code", "atc_name", "body_system", "l1", "level_path",
    "routes", "ddd", "has_ddd", "match_type"
  ) %in% names(v)))
  expect_gte(nrow(v), 2L)
  expect_lt(ncol(v), ncol(r))
})

test_that("atc_resolve_view plain_only drops combination-like names", {
  .load_synthetic_search_env()
  fake <- tibble::tibble(
    query = "dex",
    atc_code = c("H02AB02", "D07CB04"),
    atc_name = c("dexamethasone", "dexamethasone and antibiotics"),
    l1 = c("H", "D"),
    l1_name = c("Systemic hormonal preparations", "Dermatologicals"),
    level_path = c("H > H02", "D > D07"),
    routes = c("O; P", NA_character_),
    ddd = c("1.5", NA_character_),
    uom = c("mg", NA_character_),
    match_type = c("synonym", "starts_with")
  )
  v <- atc_resolve_view(fake, plain_only = TRUE)
  expect_equal(nrow(v), 1L)
  expect_equal(v$atc_code[1], "H02AB02")
})

test_that("print.atc_resolve does not error", {
  .load_synthetic_search_env()
  r <- resolve_atc("testolone", source = "local")
  expect_output(print(r), "ATC resolve")
})
