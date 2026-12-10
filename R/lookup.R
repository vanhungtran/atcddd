# atcddd: WHO ATC/DDD Crawler and Parser
# Version 0.2.0
# Copyright (C) 2025 Lucas VHH TRAN
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the MIT License.

# Offline ATC Hierarchy Lookup Functions

#' Get direct children of an ATC code in the hierarchy
#'
#' @description
#' Returns all ATC codes that are immediate children of the given parent
#' code. This works offline using any data frame of ATC codes (such as the
#' cached WHO data) — no internet connection is required.
#'
#' The parent-child relationship follows the natural ATC hierarchy:
#' \itemize{
#'   \item Children of Level 1 `"N"` are Level 2 codes starting with `N`
#'     (e.g. `"N01"`, `"N02"`, …)
#'   \item Children of Level 4 `"N02BE"` are Level 5 substances
#'     (e.g. `"N02BE01"`, `"N02BE51"`, …)
#' }
#'
#' @param code Character scalar; the ATC parent code.
#' @param data Data frame containing at least an `atc_code` column
#'   (e.g. from the output of [atc_crawl()] or the cached CSVs).
#' @return Character vector of child ATC codes, or `character(0)` if
#'   the code is a leaf or not found.
#'
#' @examples
#' \donttest{
#' # First download the WHO data, then load it
#' atc_download(roots = "N")
#' db <- atc_load_db()
#'
#' # Direct children of analgesics (N02)
#' atc_children("N02", db$codes)
#'
#' # Direct children of the nervous system group
#' atc_children("N", db$codes)
#' }
#'
#' @seealso [atc_descendants()], [atc_parent()], [atc_level()]
#' @export
atc_children <- function(code, data) {
  code <- normalize_atc_code(code)
  stopifnot(
    is_scalar_character(code),
    is_valid_atc_code(code),
    is.data.frame(data),
    "atc_code" %in% names(data)
  )

  parent_level <- atc_level(code)
  if (is.na(parent_level)) return(character(0))

  # Level N children = codes that are (a) exactly one level deeper,
  # (b) whose parent equals `code`
  child_codes <- data[["atc_code"]]
  child_levels <- atc_level(child_codes)
  child_parents <- atc_parent(child_codes)

  unique(child_codes[
    child_levels == (parent_level + 1L) &
    child_parents == code &
    !is.na(child_parents)
  ])
}

#' Get all descendants of an ATC code through the hierarchy
#'
#' @description
#' Returns all ATC codes below the given code in the hierarchy — that is,
#' all children, grandchildren, great-grandchildren, and so on down to
#' Level 5 substances. This works offline against any data frame of ATC
#' codes.
#'
#' @param code Character scalar; the root ATC code.
#' @param data Data frame containing at least an `atc_code` column.
#' @param max_level Integer; maximum hierarchy depth to descend.
#'   Default is 5 (complete tree).
#' @return Character vector of all descendant ATC codes (excluding `code`
#'   itself), or `character(0)` if the code is a leaf or not found.
#'
#' @examples
#' \donttest{
#' # First download the WHO data, then load it
#' atc_download(roots = c("C", "N"))
#' db <- atc_load_db()
#'
#' # All codes under the cardiovascular group
#' atc_descendants("C", db$codes)
#'
#' # All codes under the nervous system group, stopping at Level 4
#' atc_descendants("N", db$codes, max_level = 4)
#' }
#'
#' @seealso [atc_children()], [atc_parent()]
#' @export
atc_descendants <- function(code, data, max_level = 5L) {
  code <- normalize_atc_code(code)
  stopifnot(
    is_scalar_character(code),
    is_valid_atc_code(code),
    is.data.frame(data),
    "atc_code" %in% names(data)
  )

  parent_level <- atc_level(code)
  if (is.na(parent_level)) return(character(0))

  all_codes  <- data[["atc_code"]]
  all_levels <- atc_level(all_codes)
  all_parents <- atc_parent(all_codes)

  # Collect all codes that (a) are deeper than `code`,
  # (b) have `code` somewhere in their ancestry chain
  deeper <- all_levels > parent_level & !is.na(all_levels)

  if (!any(deeper)) return(character(0))

  # For each candidate, walk up the parent chain; keep if `code` appears
  candidates <- all_codes[deeper]
  candidate_parents <- all_parents[deeper]

  keep <- logical(length(candidates))
  for (i in seq_along(candidates)) {
    cur <- candidate_parents[i]
    while (!is.na(cur) && cur != "") {
      if (cur == code) { keep[i] <- TRUE; break }
      # Find the parent of cur in the data
      idx <- match(cur, all_codes)
      if (is.na(idx)) break
      cur <- all_parents[idx]
    }
  }

  result <- unique(candidates[keep])

  # Apply max_level filter
  if (!is.infinite(max_level)) {
    result <- result[atc_level(result) <= max_level]
  }

  sort(result)
}

#' Count Level-5 substances on each code in an ATC branch
#'
#' @description
#' Returns the requested code and every descendant that is present in
#' `data`, down to `max_level`, with the number of distinct Level-5
#' substances under each code. Codes that are not in `data` are not
#' invented. The requested code is always one row, even when `data` does
#' not contain it.
#'
#' @param code Character scalar. An ATC code. Normalised before use.
#' @param data Data frame with an `atc_code` column. When `atc_name` is
#'   present, that name is copied onto codes that have one.
#' @param max_level Integer from 1 to 5, and at least the level of
#'   `code`. Codes deeper than `max_level` are left out of the table.
#'   Default is 4.
#'
#' @details
#' A descendant is a code in `data` that, after normalisation, starts
#' with `code` and sits at a deeper [atc_level()]. `parent_code` is the
#' immediate parent from [atc_parent()]; it is `NA` for a Level-1 code.
#' `n_substances` counts distinct Level-5 codes in the whole of `data`
#' that equal the node or start with it, including Level-5 codes that
#' `max_level` leaves out of the table. A Level-5 node has
#' `n_substances` 1 when that code is in `data`, and 0 when it is not.
#'
#' @return A [tibble][tibble::tibble] with columns:
#'   \describe{
#'     \item{`atc_code`}{Code in the branch.}
#'     \item{`atc_name`}{Name from `data`, or `NA`.}
#'     \item{`parent_code`}{Immediate ATC parent. `NA` for a Level-1 code.}
#'     \item{`level`}{Hierarchy level, 1 to 5.}
#'     \item{`n_substances`}{Distinct Level-5 substances under the code.}
#'   }
#'   Ordered by `level`, then `atc_code`.
#'
#' @examples
#' codes <- data.frame(
#'   atc_code = c("X", "X01", "X01A", "X01AA", "X01AA01", "X01AA02"),
#'   atc_name = c(
#'     "Test group", "Test therapeutic", "Test pharmacological",
#'     "Test chemical", "testolone", "fictimab"
#'   )
#' )
#' atc_branch_counts("X01AA", codes, max_level = 5)
#'
#' @seealso [atc_children()], [atc_descendants()], [atc_parent()]
#' @export
atc_branch_counts <- function(code, data, max_level = 4L) {
  code <- normalize_atc_code(code)
  stopifnot(
    is_scalar_character(code),
    is_valid_atc_code(code),
    is.data.frame(data),
    "atc_code" %in% names(data)
  )

  root_level <- atc_level(code)
  if (length(max_level) != 1L || is.na(max_level) || !is.numeric(max_level)) {
    cli::cli_abort(paste(
      "{.arg max_level} must be an integer from 1 to 5,",
      "and at least the level of {.arg code} ({root_level})."
    ))
  }
  max_int <- suppressWarnings(as.integer(max_level))
  whole <- !is.na(max_int) && max_level == max_int
  if (!whole || max_int < 1L || max_int > 5L || max_int < root_level) {
    cli::cli_abort(paste(
      "{.arg max_level} must be an integer from 1 to 5,",
      "and at least the level of {.arg code} ({root_level})."
    ))
  }
  max_level <- max_int

  codes_norm <- normalize_atc_code(data[["atc_code"]])
  levels <- atc_level(codes_norm)
  valid <- !is.na(codes_norm) & nzchar(codes_norm) & !is.na(levels)
  codes_for_prefix <- codes_norm
  codes_for_prefix[is.na(codes_for_prefix)] <- ""
  deeper <- valid & levels > root_level & levels <= max_level &
    startsWith(codes_for_prefix, code)
  same <- valid & codes_norm == code
  keep <- deeper | same
  keep[is.na(keep)] <- FALSE

  branch_codes <- unique(codes_norm[keep])
  if (!code %in% branch_codes) {
    branch_codes <- c(code, branch_codes)
  }

  substances <- unique(codes_norm[valid & levels == 5L])
  n_sub <- vapply(branch_codes, function(node) {
    as.integer(sum(startsWith(substances, node)))
  }, integer(1L), USE.NAMES = FALSE)

  atc_name <- rep(NA_character_, length(branch_codes))
  if ("atc_name" %in% names(data)) {
    stored <- as.character(data[["atc_name"]])
    for (i in seq_along(branch_codes)) {
      hit <- which(valid & codes_norm == branch_codes[[i]])
      if (length(hit) == 0L) next
      vals <- stored[hit]
      vals <- vals[!is.na(vals)]
      if (length(vals) > 0L) atc_name[[i]] <- vals[[1L]]
    }
  }

  out <- tibble::tibble(
    atc_code = branch_codes,
    atc_name = atc_name,
    parent_code = atc_parent(branch_codes),
    level = atc_level(branch_codes),
    n_substances = n_sub
  )
  dplyr::arrange(out, .data$level, .data$atc_code)
}
