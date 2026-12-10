# atcddd: WHO ATC/DDD Crawler and Parser
# Tests for utility functions: normalize_atc_code(), is_valid_atc_code(),
# is_valid_atc(), atc_roots_default()

# ---------------------------------------------------------------------------
# normalize_atc_code()
# ---------------------------------------------------------------------------

test_that("normalize_atc_code: trims whitespace", {
  expect_equal(normalize_atc_code("  X01AA01  "), "X01AA01")
  expect_equal(normalize_atc_code("\tX01AA01\n"), "X01AA01")
})

test_that("normalize_atc_code: converts to uppercase", {
  expect_equal(normalize_atc_code("x01aa01"), "X01AA01")
  expect_equal(normalize_atc_code("X01aa01"), "X01AA01")
})

test_that("normalize_atc_code: handles mixed case with whitespace", {
  expect_equal(normalize_atc_code("  x01aa01  "), "X01AA01")
})

test_that("normalize_atc_code: vectorised over multiple codes", {
  result <- normalize_atc_code(c(" x01aa01 ", "x02aa02"))

  expect_equal(result, c("X01AA01", "X02AA02"))
})

test_that("normalize_atc_code: strips separators", {
  expect_equal(normalize_atc_code("X01-AA-01"), "X01AA01")
  expect_equal(normalize_atc_code("x01-aa-01"), "X01AA01")
  expect_equal(normalize_atc_code("X01 AA 01"), "X01AA01")
  expect_equal(normalize_atc_code("X01.AA.01"), "X01AA01")
  expect_equal(normalize_atc_code("  x01-aa-01  "), "X01AA01")
})

test_that("normalize_atc_code: keeps missing values", {
  expect_equal(normalize_atc_code(NA_character_), NA_character_)
  expect_equal(
    normalize_atc_code(c("n02-be-01", NA_character_)),
    c("N02BE01", NA_character_)
  )
})

# ---------------------------------------------------------------------------
# is_valid_atc_code()
# ---------------------------------------------------------------------------

test_that("is_valid_atc_code: validates level 1 (single letter)", {
  expect_true(is_valid_atc_code("A"))
  expect_true(is_valid_atc_code("D"))
  expect_true(is_valid_atc_code("X"))
})

test_that("is_valid_atc_code: validates level 2 (letter + 2 digits)", {
  expect_true(is_valid_atc_code("X01"))
  expect_true(is_valid_atc_code("D10"))
})

test_that("is_valid_atc_code: validates level 3 (4 chars, letter + 2 digits + letter)", {
  expect_true(is_valid_atc_code("X01A"))
})

test_that("is_valid_atc_code: validates level 4 (5 chars)", {
  expect_true(is_valid_atc_code("X01AA"))
})

test_that("is_valid_atc_code: validates level 5 (7 chars)", {
  expect_true(is_valid_atc_code("X01AA01"))
})

test_that("is_valid_atc_code: rejects invalid codes", {
  expect_false(is_valid_atc_code(""))
  expect_false(is_valid_atc_code("123"))
  expect_false(is_valid_atc_code("XXX"))
  expect_false(is_valid_atc_code("X01AA011"))  # too long
  expect_false(is_valid_atc_code("X01AA0"))    # too short for level 5
})

test_that("is_valid_atc_code: validates regex structure, not real codes", {
  # Note: this function validates format, not whether the code exists in WHO data
  expect_true(is_valid_atc_code("Z99ZZ99"))   # valid format, doesn't exist
  expect_true(is_valid_atc_code("Q12AB34"))   # valid format, doesn't exist
})

test_that("is_valid_atc_code: vectorised", {
  result <- is_valid_atc_code(c("X01AA01", "INVALID", "D01"))

  expect_equal(result, c(TRUE, FALSE, TRUE))
})

# ---------------------------------------------------------------------------
# is_valid_atc()
# ---------------------------------------------------------------------------

test_that("is_valid_atc: alias for is_valid_atc_code", {
  expect_equal(is_valid_atc("X01AA01"), is_valid_atc_code("X01AA01"))
  expect_equal(is_valid_atc("INVALID"), is_valid_atc_code("INVALID"))
})

# ---------------------------------------------------------------------------
# atc_roots_default()
# ---------------------------------------------------------------------------

test_that("atc_roots_default: returns 14 anatomical main groups", {
  roots <- atc_roots_default()

  expect_type(roots, "character")
  expect_equal(length(roots), 14L)
  expect_setequal(roots, c("A", "B", "C", "D", "G", "H", "J",
                           "L", "M", "N", "P", "R", "S", "V"))
})

test_that("atc_roots_default: all values are valid level-1 codes", {
  roots <- atc_roots_default()

  expect_true(all(is_valid_atc_code(roots)))
  expect_true(all(atc_level(roots) == 1L))
})
