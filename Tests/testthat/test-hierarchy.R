# atcddd: WHO ATC/DDD Crawler and Parser
# Tests for atc_children(), atc_descendants(), atc_branch_counts(),
# atc_level(), atc_parent()
#
# Uses synthetic ATC codes (X prefix) to avoid dependency on real WHO data.

# ---------------------------------------------------------------------------
# Test data: synthetic 5-level hierarchy
# ---------------------------------------------------------------------------
make_test_hierarchy <- function() {
  tibble::tibble(
    atc_code = c(
      "X", "X01", "X01A", "X01AA", "X01AA01", "X01AA02",
      "X01AB", "X01AB01",
      "X02", "X02A", "X02AA", "X02AA01", "X02AA02"
    ),
    atc_name = c(
      "Test Level 1", "Test Therapeutic", "Test Pharmacological",
      "Test Chemical", "testolone", "fictimab",
      "Other Test Chemical", "placebomab",
      "Another L1", "Group A", "Chemical Class X02",
      "examplavir", "trialzumab"
    )
  )
}

# ---------------------------------------------------------------------------
# atc_level()
# ---------------------------------------------------------------------------

test_that("atc_level: returns correct level for all 5 ATC levels", {
  expect_equal(atc_level("X"), 1L)
  expect_equal(atc_level("X01"), 2L)
  expect_equal(atc_level("X01A"), 3L)
  expect_equal(atc_level("X01AA"), 4L)
  expect_equal(atc_level("X01AA01"), 5L)
})

test_that("atc_level: handles lowercase, whitespace, and separators", {
  expect_equal(atc_level("x01aa01"), 5L)
  expect_equal(atc_level("  X01AA01  "), 5L)
  expect_equal(atc_level("X01-AA-01"), 5L)
  expect_equal(atc_parent("X01-AA-01"), "X01AA")
})

test_that("atc_level: returns NA for invalid codes", {
  expect_true(is.na(atc_level("INVALID")))
  expect_true(is.na(atc_level("")))
  expect_true(is.na(atc_level("X01AA011")))  # too long
})

test_that("atc_level: vectorised over multiple codes", {
  result <- atc_level(c("X", "X01", "X01AA01"))

  expect_equal(length(result), 3L)
  expect_equal(result, c(1L, 2L, 5L))
})

# ---------------------------------------------------------------------------
# atc_parent()
# ---------------------------------------------------------------------------

test_that("atc_parent: returns immediate parent for levels 2-5", {
  expect_equal(atc_parent("X01"), "X")
  expect_equal(atc_parent("X01A"), "X01")
  expect_equal(atc_parent("X01AA"), "X01A")
  expect_equal(atc_parent("X01AA01"), "X01AA")
})

test_that("atc_parent: level 1 has no parent", {
  expect_true(is.na(atc_parent("X")))
  expect_true(is.na(atc_parent("A")))
})

test_that("atc_parent: returns NA for invalid codes", {
  expect_true(is.na(atc_parent("INVALID")))
})

# ---------------------------------------------------------------------------
# atc_children()
# ---------------------------------------------------------------------------

test_that("atc_children: returns direct children of a parent code", {
  data <- make_test_hierarchy()

  children <- atc_children("X01AA", data)

  expect_type(children, "character")
  expect_setequal(children, c("X01AA01", "X01AA02"))
})

test_that("atc_children: level 1 returns level 2 children", {
  data <- make_test_hierarchy()

  children <- atc_children("X", data)

  expect_setequal(children, c("X01", "X02"))
})

test_that("atc_children: leaf code returns empty", {
  data <- make_test_hierarchy()

  children <- atc_children("X01AA01", data)

  expect_equal(length(children), 0L)
})

test_that("atc_children: non-existent code returns empty", {
  data <- make_test_hierarchy()

  children <- atc_children("Z99", data)

  expect_equal(length(children), 0L)
})

# ---------------------------------------------------------------------------
# atc_descendants()
# ---------------------------------------------------------------------------

test_that("atc_descendants: returns all descendants down to level 5", {
  data <- make_test_hierarchy()

  descendants <- atc_descendants("X01", data)

  expect_type(descendants, "character")
  expected <- c("X01A", "X01AA", "X01AA01", "X01AA02", "X01AB", "X01AB01")
  expect_setequal(descendants, expected)
})

test_that("atc_descendants: respects max_level", {
  data <- make_test_hierarchy()

  # "X01" is level 2; descendants must be deeper.
  # max_level = 3L allows level 3 codes (X01A) but filters level 4+
  descendants <- atc_descendants("X01", data, max_level = 3L)

  expect_true("X01A" %in% descendants)
  # Level 4+ codes should be filtered
  expect_false(any(atc_level(descendants) > 3L))
})

test_that("atc_descendants: level 1 returns full tree", {
  data <- make_test_hierarchy()

  descendants <- atc_descendants("X", data)

  expect_gt(length(descendants), 5L)
  expect_false("X" %in% descendants)  # self not included
})

test_that("atc_descendants: leaf code returns empty", {
  data <- make_test_hierarchy()

  descendants <- atc_descendants("X01AA01", data)

  expect_equal(length(descendants), 0L)
})

# ---------------------------------------------------------------------------
# atc_branch_counts()
# ---------------------------------------------------------------------------

test_that("atc_branch_counts: X01AA on a six-code table", {
  data <- data.frame(
    atc_code = c("X", "X01", "X01A", "X01AA", "X01AA01", "X01AA02"),
    atc_name = c(
      "Test group", "Test therapeutic", "Test pharmacological",
      "Test chemical", "testolone", "fictimab"
    ),
    stringsAsFactors = FALSE
  )

  # Default max_level is 4, so the Level 4 root is the only row.
  # Level 5 substances still count.
  shallow <- atc_branch_counts("X01AA", data)

  expect_named(
    shallow,
    c("atc_code", "atc_name", "parent_code", "level", "n_substances")
  )
  expect_equal(shallow$atc_code, "X01AA")
  expect_equal(shallow$atc_name, "Test chemical")
  expect_equal(shallow$n_substances, 2L)
  expect_equal(shallow$parent_code, "X01A")
  expect_equal(shallow$level, 4L)

  counts <- atc_branch_counts("X01AA", data, max_level = 5L)

  expect_equal(counts$atc_code, c("X01AA", "X01AA01", "X01AA02"))
  i <- match("X01AA", counts$atc_code)
  expect_equal(counts$n_substances[i], 2L)
  expect_equal(counts$parent_code[i], "X01A")
  expect_equal(counts$level[i], 4L)
  j <- match("X01AA01", counts$atc_code)
  expect_equal(counts$n_substances[j], 1L)
  expect_equal(counts$parent_code[j], "X01AA")
  expect_equal(counts$atc_name[j], "testolone")
  expect_equal(counts$level, c(4L, 5L, 5L))
})


test_that("atc_branch_counts: absent root is still one row", {
  data <- data.frame(
    atc_code = c("X01AA01", "X01AA02"),
    stringsAsFactors = FALSE
  )

  counts <- atc_branch_counts("X01AA", data, max_level = 5L)

  expect_equal(counts$atc_code, c("X01AA", "X01AA01", "X01AA02"))
  expect_equal(counts$n_substances, c(2L, 1L, 1L))
  expect_equal(counts$parent_code, c("X01A", "X01AA", "X01AA"))
  expect_true(all(is.na(counts$atc_name)))
  expect_error(atc_branch_counts("X01AA", data, max_level = 3L), "max_level")
  expect_error(atc_branch_counts("not-a-code", data))
})
