# atcddd: WHO ATC/DDD Crawler and Parser
# Version 0.1.0
# Copyright (C) 2025 Lucas VHH TRAN
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the MIT License.

# Input/Output Functions

#' Write ATC Codes and DDD Tables to CSV Files
#'
#' @description
#' Exports the results from \code{\link{atc_crawl}} to two separate CSV files:
#' one for ATC codes and names, and one for DDD (Defined Daily Dose) data.
#' Files can optionally include a date stamp for version tracking.
#'
#' @param x List; output from \code{\link{atc_crawl}} containing \code{codes}
#'   and \code{ddd} tibbles.
#' @param dir Character; output directory path (default: current directory).
#'   Directory will be created if it doesn't exist.
#' @param stamp Logical; whether to include date stamp in filenames
#'   (default: TRUE). Format: \code{_YYYY-MM-DD}.
#'
#' @return Character vector of file paths (invisible). Use this for
#'   subsequent operations like manifest generation.
#'
#' @section Output Files:
#' \itemize{
#'   \item \code{WHO_ATC_codes[_YYYY-MM-DD].csv}: Contains atc_code and atc_name
#'   \item \code{WHO_ATC_DDD[_YYYY-MM-DD].csv}: Contains DDD specifications
#' }
#'
#' @examples
#' \dontrun{
#' # Basic usage
#' res <- atc_crawl(roots = "D", max_codes = 50)
#' paths <- atc_write_csv(res)
#'
#' # Custom directory without date stamp
#' atc_write_csv(res, dir = "output/atc_data", stamp = FALSE)
#'
#' # With manifest generation
#' paths <- atc_write_csv(res, dir = "data")
#' atc_write_manifest(paths)
#' }
#'
#' @seealso
#' \code{\link{atc_crawl}} for data collection,
#' \code{\link{atc_write_manifest}} for checksum generation
#'
#' @export
atc_write_csv <- function(x, dir = ".", stamp = TRUE) {
  # Input validation
  if (!is.list(x)) {
    stop("x must be a list (output from atc_crawl)", call. = FALSE)
  }
  if (!all(c("codes", "ddd") %in% names(x))) {
    stop("x must contain 'codes' and 'ddd' components", call. = FALSE)
  }
  if (!is.character(dir) || length(dir) != 1L) {
    stop("dir must be a single character string", call. = FALSE)
  }
  if (!is.logical(stamp) || length(stamp) != 1L) {
    stop("stamp must be a single logical value", call. = FALSE)
  }
  
  # Create directory if needed
  if (!dir.exists(dir)) {
    dir.create(dir, recursive = TRUE, showWarnings = FALSE)
    cli::cli_inform("Created directory: {.path {dir}}")
  }
  
  # Generate filenames
  date_suffix <- if (stamp) paste0("_", format(Sys.Date(), "%Y-%m-%d")) else ""
  f_codes <- file.path(dir, paste0("WHO_ATC_codes", date_suffix, ".csv"))
  f_ddd   <- file.path(dir, paste0("WHO_ATC_DDD", date_suffix, ".csv"))
  
  # Write files
  cli::cli_inform("Writing {.file {basename(f_codes)}} ({nrow(x$codes)} rows)")
  cli::cli_inform("Writing {.file {basename(f_ddd)}} ({nrow(x$ddd)} rows)")
  
  readr::write_csv(x$codes, f_codes)
  readr::write_csv(x$ddd, f_ddd)
  
  cli::cli_alert_success("Successfully wrote {length(c(f_codes, f_ddd))} files to {.path {dir}}")
  
  invisible(c(f_codes, f_ddd))
}

#' Download the WHO ATC/DDD Index to Your Local Cache
#'
#' @description
#' Retrieves the current ATC/DDD Index from the WHO Collaborating Centre,
#' stores it in your local user-cache directory, and loads it into memory
#' for offline use. This is the **required first step** before using
#' [search_drug()], [fuzzy_match_drug()], [resolve_atc()], or
#' [compute_ddd()] — the package ships with no data; you must explicitly
#' download it.
#'
#' Downloaded data are stored as CSV files in the directory returned by
#' \code{rappdirs::user_cache_dir("atcddd")} and are reused across
#' sessions. Call \code{atc_download(refresh = TRUE)} to fetch a fresh
#' copy when the WHO site publishes an update (typically twice yearly).
#'
#' **Existing ATC/DDD files are never deleted before a successful update.**
#' The crawl runs first; only after non-empty tables are validated are the
#' live cache files replaced (via temporary files). On failure the previous
#' cache remains unchanged. A `.previous.csv` backup of the last good cache
#' is kept beside the live files.
#'
#' Local developer snapshots under \code{inst/extdata/WHO_ATC_*.csv} are
#' never modified or removed by this function.
#'
#' @param roots Character vector of root ATC codes to start crawling from.
#'   Default: all 14 main anatomical groups.
#' @param rate Numeric; minimum seconds between HTTP requests (default: 0.5).
#' @param refresh Logical; if \code{TRUE}, re-download even if cached data
#'   already exist. Default is \code{FALSE}.
#' @param quiet Logical; suppress progress messages (default: \code{FALSE}).
#' @param ... Additional arguments passed to [atc_crawl()].
#'
#' @return Invisibly returns a list with \code{codes} and \code{ddd} tibbles.
#'   As a side effect, CSV files are written to the user cache and the
#'   in-memory search database is populated.
#'
#' @section Data Copyright:
#' **Data source:** ATC/DDD Index, © WHO Collaborating Centre for Drug
#' Statistics Methodology. Available from \url{https://atcddd.fhi.no/}
#' subject to the provider's terms of use. Downloaded data retain the
#' original copyright and terms of the WHO Collaborating Centre. See
#' \url{https://atcddd.fhi.no/use_of_atc_ddd/} for details.
#'
#' @examples
#' \dontrun{
#' # First-time setup — download the full WHO ATC/DDD Index
#' atc_download()
#'
#' # Download a single anatomical group for quicker testing
#' atc_download(roots = "D")
#'
#' # Refresh your local copy (e.g. after a WHO update)
#' atc_download(refresh = TRUE)
#' }
#'
#' @export
atc_download <- function(roots = atc_roots_default(),
                         rate = 0.5,
                         refresh = FALSE,
                         quiet = FALSE,
                         ...) {
  cache_dir <- atc_cache_dir()
  f_codes   <- file.path(cache_dir, "WHO_ATC_codes.csv")
  f_ddd     <- file.path(cache_dir, "WHO_ATC_DDD.csv")

  if (!isTRUE(refresh) && file.exists(f_codes) && file.exists(f_ddd)) {
    if (!quiet) {
      cli::cli_inform(c(
        "i" = "ATC/DDD data already cached in {.path {cache_dir}}.",
        "i" = "Use {.code atc_download(refresh = TRUE)} to re-download.",
        "i" = "Existing cache files are kept until a new download succeeds."
      ))
    }
    db <- atc_load_db()
    return(invisible(db))
  }

  if (!quiet) {
    cli::cli_inform(c(
      "v" = "Downloading WHO ATC/DDD Index to {.path {cache_dir}}.",
      "i" = "Existing ATC/DDD files stay in place until this update succeeds.",
      "i" = "This may take a few minutes for all 14 anatomical groups."
    ))
  }

  # Crawl first — never touch existing live files until validation passes
  res <- atc_crawl(roots = roots, rate = rate, quiet = quiet, ...)

  if (!is.list(res) || !all(c("codes", "ddd") %in% names(res))) {
    cli::cli_abort(c(
      "x" = "Download did not return ATC codes and DDD tables.",
      "i" = "Existing cache files were left unchanged."
    ))
  }
  if (!is.data.frame(res$codes) || nrow(res$codes) < 1L ||
      !is.data.frame(res$ddd) || nrow(res$ddd) < 1L) {
    cli::cli_abort(c(
      "x" = "Downloaded ATC/DDD tables are empty; refusing to replace cache.",
      "i" = "Existing cache files were left unchanged."
    ))
  }
  if (!all(c("atc_code", "atc_name") %in% names(res$codes))) {
    cli::cli_abort(c(
      "x" = "Downloaded codes table is missing required columns.",
      "i" = "Existing cache files were left unchanged."
    ))
  }

  # Atomic replace: write temp → backup live → move temp into place
  .replace_cache_csv(res$codes, f_codes)
  .replace_cache_csv(res$ddd,   f_ddd)

  # Load into in-memory search database
  ok <- .load_db_from_cache(cache_dir)
  if (!isTRUE(ok)) {
    cli::cli_abort(c(
      "x" = "New cache files were written but could not be loaded.",
      "i" = "Check {.path {cache_dir}} and any {.file *.previous.csv} backups."
    ))
  }

  if (!quiet) {
    cli::cli_alert_success(paste(
      "Downloaded {nrow(res$codes)} ATC codes and",
      "{nrow(res$ddd)} DDD entries."
    ))
  }

  invisible(res)
}

# Write a data frame to the live cache path without deleting the old file
# until the new write succeeds.
# Steps: write *.new.csv → move live to *.previous.csv → move *.new to live.
# On write failure the live file is untouched.
#' @noRd
.replace_cache_csv <- function(data, live_path) {
  stopifnot(is.data.frame(data), is_scalar_character(live_path))
  dir <- dirname(live_path)
  if (!dir.exists(dir)) {
    dir.create(dir, recursive = TRUE, showWarnings = FALSE)
  }

  new_path <- paste0(live_path, ".new")
  prev_path <- sub("\\.csv$", ".previous.csv", live_path)
  if (identical(prev_path, live_path)) {
    prev_path <- paste0(live_path, ".previous")
  }

  # Always write the new snapshot first; never unlink the live file yet
  readr::write_csv(data, new_path)
  if (!file.exists(new_path) || file.info(new_path)$size < 1) {
    if (file.exists(new_path)) file.remove(new_path)
    stop("Failed to write temporary cache file: ", new_path, call. = FALSE)
  }

  # Preserve the previous good file (overwrite prior .previous only now)
  if (file.exists(live_path)) {
    if (file.exists(prev_path)) {
      # Drop only the older backup, never the current live file first
      file.remove(prev_path)
    }
    ok_bak <- file.rename(live_path, prev_path)
    if (!ok_bak) {
      # Windows fallback: copy then remove live only after copy OK
      if (!file.copy(live_path, prev_path, overwrite = TRUE)) {
        file.remove(new_path)
        stop("Could not back up existing cache file: ", live_path, call. = FALSE)
      }
      file.remove(live_path)
    }
  }

  ok_mv <- file.rename(new_path, live_path)
  if (!ok_mv) {
    if (!file.copy(new_path, live_path, overwrite = TRUE)) {
      # Try to restore previous live file
      if (file.exists(prev_path) && !file.exists(live_path)) {
        file.rename(prev_path, live_path)
      }
      file.remove(new_path)
      stop("Could not install new cache file: ", live_path, call. = FALSE)
    }
    file.remove(new_path)
  }

  invisible(live_path)
}

