test_that("atc_write_csv writes outputs and manifest computes checksums", {
  tmp <- tempdir()
  res <- list(
    codes = tibble::tibble(
      atc_code = c("D01AA01","D01AA02"),
      atc_name = c("Nystatin","Levorin")
    ),
    ddd = tibble::tibble(
      source_code = c("D01AA01","D01AA01","D01AA02"),
      atc_code = c("D01AA01","D01AA01","D01AA02"),
      atc_name = c("Nystatin","Nystatin","Levorin"),
      ddd = c("1","0.5","2"), uom = c("g","g","g"),
      adm_r = c("O","P","O"), note = c(NA, "Alt route", NA)
    )
  )

  paths <- atc_write_csv(res, dir = tmp, stamp = FALSE)
  expect_true(all(file.exists(paths)))

  man <- atc_manifest(paths)
  expect_s3_class(man, "tbl_df")
  expect_equal(nrow(man), 2)
  expect_true(all(c("file","size","sha256") %in% names(man)))

  out <- atc_write_manifest(paths)
  expect_true(file.exists(out))
})

test_that(".replace_cache_csv keeps old file until new write succeeds", {
  tmp <- withr::local_tempdir()
  live <- file.path(tmp, "WHO_ATC_codes.csv")
  prev <- file.path(tmp, "WHO_ATC_codes.previous.csv")

  old <- tibble::tibble(atc_code = "X01AA01", atc_name = "old")
  new <- tibble::tibble(atc_code = "X01AA02", atc_name = "new")
  readr::write_csv(old, live)

  replace_fun <- getFromNamespace(".replace_cache_csv", "atcddd")
  replace_fun(new, live)

  expect_true(file.exists(live))
  expect_true(file.exists(prev))
  expect_equal(readr::read_csv(live, show_col_types = FALSE)$atc_name[1], "new")
  expect_equal(readr::read_csv(prev, show_col_types = FALSE)$atc_name[1], "old")
  expect_false(file.exists(paste0(live, ".new")))
})

test_that("atc_download abort leaves existing cache untouched on empty result", {
  tmp <- withr::local_tempdir()
  live_codes <- file.path(tmp, "WHO_ATC_codes.csv")
  live_ddd   <- file.path(tmp, "WHO_ATC_DDD.csv")
  readr::write_csv(
    tibble::tibble(atc_code = "X01AA01", atc_name = "keep_me"),
    live_codes
  )
  readr::write_csv(
    tibble::tibble(
      source_code = "X01AA", atc_code = "X01AA01", atc_name = "keep_me",
      ddd = "1", uom = "g", adm_r = "O", note = NA_character_
    ),
    live_ddd
  )

  local_mocked_bindings(
    atc_cache_dir = function() tmp,
    atc_crawl = function(...) list(
      codes = tibble::tibble(atc_code = character(), atc_name = character()),
      ddd = tibble::tibble()
    ),
    .package = "atcddd"
  )

  expect_error(
    atc_download(roots = "X", refresh = TRUE, quiet = TRUE),
    "empty|unchanged|refusing"
  )
  expect_true(file.exists(live_codes))
  expect_equal(
    readr::read_csv(live_codes, show_col_types = FALSE)$atc_name[1],
    "keep_me"
  )
})
