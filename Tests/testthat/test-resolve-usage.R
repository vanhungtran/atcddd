# Usage disambiguation for resolve_atc(indication=, adm_r=, dose=)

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

test_that("indication keywords map to Level-1 letters", {
  map_fn <- getFromNamespace(".map_indication_to_l1", "atcddd")
  expect_equal(map_fn("systemic"), "H")
  expect_equal(map_fn("skin"), "D")
  expect_equal(map_fn("eye"), "S")
  expect_equal(map_fn("nose"), "R")
  expect_equal(map_fn("H"), "H")
  expect_equal(map_fn(""), character(0))
})

test_that("adm_r aliases normalise to WHO route codes", {
  norm <- getFromNamespace(".normalize_adm_r", "atcddd")
  expect_equal(norm("oral"), "O")
  expect_equal(norm("IV"), "P")
  expect_equal(norm("topical"), "T")
  expect_equal(norm("per os"), "O")
  expect_equal(norm("O"), "O")
})

test_that("indication filter prefers matching Level-1 group", {
  filter_fn <- getFromNamespace(".filter_hits_by_usage", "atcddd")
  hits <- tibble::tibble(
    atc_code = c("H02AB02", "D07XB05", "S01BA01"),
    atc_name = c("dexamethasone", "dexamethasone", "dexamethasone"),
    l1 = c("H", "D", "S"),
    routes = c("O; P", NA_character_, "S"),
    adm_r = c("O", NA_character_, "S")
  )
  out <- filter_fn(hits, indication = "systemic")
  expect_equal(nrow(out), 1L)
  expect_equal(out$atc_code[1], "H02AB02")
  expect_true(grepl("indication", out$usage_match[1]))
})

test_that("eye indication prefers S01 over other sensory codes", {
  filter_fn <- getFromNamespace(".filter_hits_by_usage", "atcddd")
  hits <- tibble::tibble(
    query = "dexamethasone",
    atc_code = c("S01BA01", "S02BA06", "S03BA01", "S01CA01"),
    atc_name = c(
      "dexamethasone", "dexamethasone", "dexamethasone",
      "dexamethasone and antiinfectives"
    ),
    l1 = c("S", "S", "S", "S"),
    routes = NA_character_,
    adm_r = NA_character_
  )
  out <- filter_fn(hits, indication = "eye")
  expect_equal(nrow(out), 1L)
  expect_equal(out$atc_code[1], "S01BA01")
})

test_that("resolve_atc adm_r uniquely selects sharedolone route", {
  .load_synthetic_search_env()

  oral <- resolve_atc(
    "sharedolone",
    source = "local",
    adm_r = "O",
    dose = 1,
    dose_unit = "g"
  )
  expect_equal(nrow(oral), 1L)
  expect_equal(oral$atc_code[1], "X01AA03")
  expect_equal(oral$status[1], "resolved")
  expect_true(grepl("usage_unique", oral$reason[1]))
  expect_equal(oral$query_adm_r[1], "O")
  expect_equal(oral$query_dose[1], 1)
  expect_equal(oral$query_dose_unit[1], "g")

  topical <- resolve_atc(
    "sharedolone",
    source = "local",
    adm_r = "topical"
  )
  expect_equal(nrow(topical), 1L)
  expect_equal(topical$atc_code[1], "X02AA03")
})

test_that("resolve_atc without usage still returns multi-code set", {
  .load_synthetic_search_env()
  multi <- resolve_atc("sharedolone", source = "local", max_results = Inf)
  expect_gte(nrow(multi), 2L)
})
