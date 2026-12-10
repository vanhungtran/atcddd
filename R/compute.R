# atcddd: WHO ATC/DDD Crawler and Parser
# Version 0.2.0
# Copyright (C) 2025 Lucas VHH TRAN
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the MIT License.

# DDD Computation Functions

# ---- Internal helpers ----

#' Load cached WHO DDD data into memory
#'
#' @param data Optional pre-loaded DDD data frame. If \code{NULL}, loads
#'   from the in-memory cache (populated by \code{\link{atc_load_db}} or
#'   \code{\link{atc_download}}) or directly from the user-cache CSV.
#' @return A tibble of DDD definitions with a \code{ddd_numeric} column.
#' @keywords internal
.load_ddd_data <- function(data = NULL) {
  if (!is.null(data)) {
    # Ensure ddd_numeric exists on user-supplied data
    if (!"ddd_numeric" %in% names(data)) {
      data <- data |>
        dplyr::mutate(ddd_numeric = suppressWarnings(as.numeric(.data$ddd)))
    }
    return(data)
  }

  # Try in-memory cache first (populated by atc_load_db)
  if (!is.null(.atc_search_env$ddd)) {
    return(.atc_search_env$ddd)
  }

  # Try loading from user-cache CSVs
  ddd_path <- file.path(atc_cache_dir(), "WHO_ATC_DDD.csv")

  if (!file.exists(ddd_path)) {
    cli::cli_abort(c(
      "x" = "No cached ATC/DDD data found at {.path {ddd_path}}.",
      "i" = "The {.pkg atcddd} package does not ship with WHO data.",
      "i" = "Run {.fun atc_download} first to retrieve the current",
      "    WHO ATC/DDD Index to your local cache."
    ))
  }

  ddd <- readr::read_csv(ddd_path, show_col_types = FALSE, progress = FALSE) |>
    dplyr::mutate(ddd_numeric = suppressWarnings(as.numeric(.data$ddd)))

  # Cache for subsequent calls
  .atc_search_env$ddd <- ddd

  ddd
}

#' Load the ATC codes table from memory or the user cache
#'
#' @param data Optional data frame. If supplied, it must contain
#'   \code{atc_code}. If \code{NULL}, use the codes table already cached by
#'   \code{\link{atc_load_db}}, or read \code{WHO_ATC_codes.csv} from
#'   \code{\link{atc_cache_dir}} and cache it.
#' @return A data frame of ATC codes.
#' @keywords internal
.load_codes_data <- function(data = NULL) {
  if (!is.null(data)) {
    if (!is.data.frame(data) || !"atc_code" %in% names(data)) {
      cli::cli_abort(
        "{.arg data} must be a data frame with a column named {.field atc_code}."
      )
    }
    return(data)
  }

  if (!is.null(.atc_search_env$codes)) {
    return(.atc_search_env$codes)
  }

  codes_path <- file.path(atc_cache_dir(), "WHO_ATC_codes.csv")
  if (!file.exists(codes_path)) {
    cli::cli_abort(c(
      "x" = "No cached ATC code table found at {.path {codes_path}}.",
      "i" = "The {.pkg atcddd} package does not ship with WHO data.",
      "i" = "Run {.fun atc_download} first to retrieve the current",
      "    WHO ATC/DDD Index to your local cache."
    ))
  }

  codes <- readr::read_csv(codes_path, show_col_types = FALSE, progress = FALSE)
  if (!"atc_code" %in% names(codes)) {
    cli::cli_abort(
      "Cached file {.path {codes_path}} must contain a column named {.field atc_code}."
    )
  }
  # Same columns atc_load_db() stores, so a later search can reuse this cache.
  if ("atc_name" %in% names(codes)) {
    codes <- codes |>
      dplyr::mutate(
        atc_name_lower = tolower(.data$atc_name),
        atc_name_clean = stringr::str_squish(tolower(.data$atc_name)),
        level = atc_level(.data$atc_code)
      )
  }

  .atc_search_env$codes <- codes
  codes
}

#' Classify a unit into a conversion family
#'
#' @param unit Character vector of unit strings (e.g. \code{"mg"}, \code{"MU"}).
#' @return Character vector the same length as \code{unit}. Family names are
#'   \code{"mass"}, \code{"unit"}, \code{"volume"}, \code{"mmol"},
#'   \code{"lsu"}, or \code{"tablet"}. Unrecognised units, including
#'   \code{NA}, are \code{NA_character_}.
#' @keywords internal
.ddd_unit_family <- function(unit) {
  u <- tolower(unit)
  out <- rep(NA_character_, length(u))
  out[u %in% c("g", "mg", "mcg")] <- "mass"
  out[u %in% c("u", "tu", "mu")] <- "unit"
  known <- !is.na(u)
  out[known & u == "ml"] <- "volume"
  out[known & u == "mmol"] <- "mmol"
  out[known & u == "lsu"] <- "lsu"
  out[known & u == "tablet"] <- "tablet"
  out
}

#' Convert a numeric value between compatible units
#'
#' @param value Numeric value to convert.
#' @param from_unit Character; source unit.
#' @param to_unit Character; target unit.
#' @return Converted numeric value. Returns \code{NA} if the units are
#'   incompatible or unrecognised.
#' @keywords internal
.ddd_convert <- function(value, from_unit, to_unit) {
  from <- tolower(from_unit)
  to   <- tolower(to_unit)

  # Same unit — no conversion needed
  if (identical(from, to)) return(value)

  from_family <- .ddd_unit_family(from_unit)
  to_family   <- .ddd_unit_family(to_unit)

  if (is.na(from_family) || is.na(to_family) || !identical(from_family, to_family)) {
    return(NA_real_)
  }

  # Mass: g <-> mg <-> mcg, base unit = mg
  if (from_family == "mass") {
    value_mg <- switch(from,
      g   = value * 1000,
      mg  = value,
      mcg = value / 1000
    )
    result <- switch(to,
      g   = value_mg / 1000,
      mg  = value_mg,
      mcg = value_mg * 1000
    )
    return(result)
  }

  # Units: U <-> TU <-> MU, base unit = U
  if (from_family == "unit") {
    value_u <- switch(from,
      u  = value,
      tu = value * 1000,
      mu = value * 1e6
    )
    result <- switch(to,
      u  = value_u,
      tu = value_u / 1000,
      mu = value_u / 1e6
    )
    return(result)
  }

  # volume / mmol / lsu / tablet: no cross-family conversion needed
  # since the "same family" check above already passed and the
  # "same unit" check at the top ensures they match exactly.
  value
}

#' Anatomical group names lookup
#'
#' @return A named character vector: names are Level-1 letters, values are
#'   group descriptions.
#' @keywords internal
.anatomical_group_names <- function() {
  c(A = "Alimentary tract and metabolism",
    B = "Blood and blood forming organs",
    C = "Cardiovascular system",
    D = "Dermatologicals",
    G = "Genito-urinary system and sex hormones",
    H = "Systemic hormonal preparations",
    J = "Antiinfectives for systemic use",
    L = "Antineoplastic and immunomodulating agents",
    M = "Musculo-skeletal system",
    N = "Nervous system",
    P = "Antiparasitic products",
    R = "Respiratory system",
    S = "Sensory organs",
    V = "Various")
}

#' Labels for WHO administration-route codes
#'
#' @param adm_r Character vector of route codes.
#' @return Character vector the same length as \code{adm_r}. Known codes are
#'   \code{O} Oral, \code{P} Parenteral, \code{R} Rectal, \code{SL} Sublingual,
#'   \code{TD} Transdermal, \code{Inhal} Inhalation, \code{N} Nasal,
#'   \code{V} Vaginal, and \code{Implant} Implant. Any other non-missing code
#'   is returned unchanged. \code{NA} stays \code{NA}.
#' @keywords internal
.ddd_route_label <- function(adm_r) {
  labels <- c(
    O = "Oral",
    P = "Parenteral",
    R = "Rectal",
    SL = "Sublingual",
    TD = "Transdermal",
    Inhal = "Inhalation",
    N = "Nasal",
    V = "Vaginal",
    Implant = "Implant"
  )
  key <- as.character(adm_r)
  out <- unname(labels[key])
  unknown <- is.na(out) & !is.na(key)
  out[unknown] <- key[unknown]
  out
}

#' Convert prescription data into Defined Daily Doses (DDDs)
#'
#' @description
#' Converts a data frame of prescription-level drug utilisation data into
#' Defined Daily Doses (DDDs) per drug per prescription. Each row represents
#' one prescription line (one drug for one patient). The function looks up
#' the WHO DDD for each ATC code, accounting for route of administration,
#' then computes the number of DDDs dispensed.
#'
#' @details
#' \strong{DDD Lookup Logic}
#' \enumerate{
#'   \item Try to match \code{atc_code + adm_r} (route-specific DDD).
#'   \item If no route-specific DDD exists, fall back to any non-NA DDD for
#'     that ATC code.
#'   \item If no DDD is found at all, the result is \code{NA} and a warning
#'     is issued listing the codes with missing DDDs.
#' }
#'
#' \strong{Unit Conversion}
#' The function automatically converts between compatible units when the
#' prescription \code{strength_unit} differs from the WHO DDD unit. Supported
#' conversions:
#' \itemize{
#'   \item \strong{Mass}: g, mg, mcg (grams)
#'   \item \strong{Units}: U, TU, MU (units, thousand units, million units)
#'   \item \strong{Volume}: ml (exact match only)
#' }
#' Incompatible unit pairs (e.g. mg vs MU) produce \code{NA} with a warning.
#'
#' @param x A data frame with the following columns:
#'   \describe{
#'     \item{\code{atc_code}}{Character vector of ATC codes (Level 5,
#'       e.g. \code{"N02BE01"}).}
#'     \item{\code{quantity}}{Numeric; the number of units administered
#'       (tablets, ml, etc.).}
#'     \item{\code{strength}}{Numeric; the amount per unit (mg per tablet,
#'       mg per ml, etc.).}
#'     \item{\code{strength_unit}}{Optional character; the unit of
#'       \code{strength}. Defaults to \code{"mg"} if not supplied.}
#'     \item{\code{adm_r}}{Optional character; the route of administration
#'       per row. If absent, the global \code{adm_r} parameter is used.}
#'   }
#'   Any additional columns (e.g. \code{patient_id}, \code{prescription_date})
#'   are preserved in the output.
#' @param adm_r Default administration route for rows without a per-row
#'   \code{adm_r} column. Default \code{"O"} (oral).
#' @param ... Reserved for future extensions. Currently unused.
#'
#' @return A \link[tibble]{tibble} inheriting all columns from \code{x} plus:
#'   \describe{
#'     \item{\code{ddd_value}}{The DDD value looked up from the WHO database,
#'       in the WHO unit (e.g. g, mg).}
#'     \item{\code{ddd_unit}}{The unit of the WHO DDD value.}
#'     \item{\code{total_amount}}{The total amount of drug:
#'       \code{quantity * strength}, expressed in \code{strength_unit}.}
#'     \item{\code{ddd_ratio}}{The number of DDDs:
#'       \code{total_amount / ddd_value}, properly unit-converted.}
#'   }
#'
#' @examples
#' \donttest{
#' prescriptions <- data.frame(
#'   patient_id    = c(1, 1, 2, 3),
#'   atc_code      = c("N02BA01", "C10AA05", "N02BA01", "A10BA02"),
#'   quantity      = c(100, 30, 60, 90),
#'   strength      = c(500, 20, 500, 500),
#'   strength_unit = c("mg", "mg", "mg", "mg"),
#'   adm_r         = c("O", "O", "O", "O")
#' )
#' compute_ddd(prescriptions)
#'
#' # Without strength_unit column (defaults to "mg")
#' df <- data.frame(
#'   atc_code = c("N02BA01", "C10AA05"),
#'   quantity = c(100, 30),
#'   strength = c(500, 20)
#' )
#' compute_ddd(df)
#' }
#'
#' @seealso \code{\link{compute_did}} for DDDs per 1000 inhabitants per day,
#'   \code{\link{ddd_availability}} for DDD coverage summaries,
#'   \code{\link{ddd_route_comparison}} for route-specific DDDs.
#' @export
compute_ddd <- function(x, adm_r = "O", ...) {
  # ---- Input validation ----
  if (!is.data.frame(x)) {
    cli::cli_abort("{.arg x} must be a data frame.")
  }

  required_cols <- c("atc_code", "quantity", "strength")
  missing_cols <- setdiff(required_cols, names(x))
  if (length(missing_cols) > 0) {
    cli::cli_abort(paste(
      "Input data must contain columns:",
      "{.val {required_cols}}."
    ))
  }

  if (!is.numeric(x[["quantity"]])) {
    cli::cli_abort("Column {.field quantity} must be numeric.")
  }
  if (!is.numeric(x[["strength"]])) {
    cli::cli_abort("Column {.field strength} must be numeric.")
  }

  dots <- rlang::list2(...)
  if (length(dots) > 0) {
    cli::cli_warn(paste(
      "Additional arguments to {.fun compute_ddd} are reserved for",
      "future use and will be ignored: {.val {names(dots)}}"
    ))
  }

  # ---- Normalise inputs ----
  x <- x |>
    dplyr::mutate(atc_code = normalize_atc_code(.data$atc_code))

  if (!"strength_unit" %in% names(x)) {
    x <- x |> dplyr::mutate(strength_unit = "mg")
  }

  if (!"adm_r" %in% names(x)) {
    x <- x |> dplyr::mutate(adm_r = adm_r)
  }

  # ---- Load DDD reference data ----
  ddd_data <- .load_ddd_data(NULL)

  # ---- Build DDD lookup tables ----
  # Route-specific DDDs: one row per (atc_code + adm_r)
  route_ddds <- ddd_data |>
    dplyr::filter(!is.na(.data$ddd_numeric), !is.na(.data$uom)) |>
    dplyr::transmute(
      atc_code  = .data$atc_code,
      adm_r_up  = toupper(.data$adm_r),
      ddd_value = .data$ddd_numeric,
      ddd_unit  = .data$uom
    ) |>
    dplyr::distinct(.data$atc_code, .data$adm_r_up, .keep_all = TRUE)

  # Fallback DDDs: first non-NA DDD per ATC code (any route)
  fallback_ddds <- ddd_data |>
    dplyr::filter(!is.na(.data$ddd_numeric), !is.na(.data$uom)) |>
    dplyr::group_by(.data$atc_code) |>
    dplyr::slice_head(n = 1) |>
    dplyr::ungroup() |>
    dplyr::transmute(
      atc_code  = .data$atc_code,
      ddd_value = .data$ddd_numeric,
      ddd_unit  = .data$uom
    )

  # ---- Route-specific DDD lookup (join) ----
  x <- x |> dplyr::mutate(adm_r_up = toupper(.data$adm_r))

  x <- x |>
    dplyr::left_join(route_ddds, by = c("atc_code", "adm_r_up"))

  # ---- Fallback for unmatched rows ----
  unmatched <- is.na(x[["ddd_value"]])
  route_fallback_codes <- character(0)  # track fallback usage for warning
  if (any(unmatched)) {
    # Build a named vector for fast fallback lookup
    fwd <- fallback_ddds[["ddd_value"]]
    names(fwd) <- fallback_ddds[["atc_code"]]
    fun <- fallback_ddds[["ddd_unit"]]
    names(fun) <- fallback_ddds[["atc_code"]]

    codes_missing <- x[["atc_code"]][unmatched]

    # Detect which codes needed fallback AND had a route-specific lookup failure
    # (i.e., they had a route specified but no matching DDD for that route)
    has_route <- !is.na(x[["adm_r_up"]][unmatched])
    fallback_hit <- !is.na(fwd[codes_missing])
    route_fallback_idx <- unmatched & has_route & fallback_hit
    if (any(route_fallback_idx)) {
      route_fallback_codes <- unique(x[["atc_code"]][route_fallback_idx])
    }

    x[["ddd_value"]][unmatched] <- fwd[codes_missing]
    x[["ddd_unit"]][unmatched]  <- fun[codes_missing]
  }

  # ---- Warn about fallback with different route ----
  if (length(route_fallback_codes) > 0) {
    cli::cli_warn(paste(
      "No route-specific DDD found for the requested route(s);",
      "using first available DDD (possibly different route) for:",
      "{.val {route_fallback_codes}}"
    ))
  }

  # ---- Warn about ATC codes with no DDD whatsoever ----
  still_missing <- is.na(x[["ddd_value"]])
  if (any(still_missing)) {
    missing_codes <- unique(x[["atc_code"]][still_missing])
    cli::cli_warn(paste(
      "No DDD found for the following ATC code(s):",
      "{.val {missing_codes}}"
    ))
  }

  # ---- Compute total amount ----
  x <- x |>
    dplyr::mutate(total_amount = .data$quantity * .data$strength)

  # ---- Unit conversion and DDD ratio ----
  # Initialise ddd_ratio as NA
  x <- x |> dplyr::mutate(ddd_ratio = NA_real_)

  # Process rows where ddd_value is known
  computable <- !is.na(x[["ddd_value"]]) & !is.na(x[["total_amount"]])
  if (any(computable)) {
    idx <- which(computable)
    ratios <- numeric(length(idx))
    incompat_codes <- character(0)

    for (i in seq_along(idx)) {
      row_idx <- idx[i]
      ta  <- x[["total_amount"]][row_idx]
      su  <- x[["strength_unit"]][row_idx]
      dv  <- x[["ddd_value"]][row_idx]
      du  <- x[["ddd_unit"]][row_idx]

      # Convert total_amount to the DDD unit, then divide
      converted <- .ddd_convert(ta, from_unit = su, to_unit = du)
      if (is.na(converted) && tolower(su) != tolower(du)) {
        incompat_codes <- c(incompat_codes, x[["atc_code"]][row_idx])
        ratios[i] <- NA_real_
      } else if (is.na(converted)) {
        # Both units are NA (or same unknown unit) — direct division
        ratios[i] <- ta / dv
      } else {
        ratios[i] <- converted / dv
      }
    }

    x[["ddd_ratio"]][idx] <- ratios

    if (length(incompat_codes) > 0) {
      cli::cli_warn(paste(
        "Incompatible units for the following ATC code(s);",
        "ddd_ratio set to NA: {.val {unique(incompat_codes)}}"
      ))
    }
  }

  # ---- Build status and reason columns ----
  x <- x |>
    dplyr::mutate(
      status = dplyr::case_when(
        is.na(.data$ddd_value)                             ~ "no_ddd",
        is.na(.data$ddd_ratio)                             ~ "unit_incompatible",
        .data$atc_code %in% route_fallback_codes           ~ "route_fallback",
        TRUE                                               ~ "ok"
      ),
      reason = dplyr::case_when(
        status == "no_ddd"                                 ~ "No DDD entry found in WHO index for this ATC code",
        status == "unit_incompatible"                      ~
          "Prescription unit is incompatible with WHO DDD unit",
        status == "route_fallback"                         ~
          "No DDD for requested route; used first available DDD",
        status == "ok"                                     ~ ""
      )
    )

  # ---- Clean up and return ----
  x <- x |> dplyr::select(-"adm_r_up")

  # Restore original column order: input columns first, then computed columns
  computed <- c("ddd_value", "ddd_unit", "total_amount", "ddd_ratio",
                "status", "reason")
  x <- x[, c(setdiff(names(x), computed), computed), drop = FALSE]

  tibble::as_tibble(x)
}


#' Compute DDDs per 1000 inhabitants per day (DID)
#'
#' @description
#' Computes the standard WHO drug utilisation metric: the number of Defined
#' Daily Doses per 1000 inhabitants per day. This normalises drug consumption
#' across different population sizes and observation periods, enabling fair
#' comparisons between populations or time periods.
#'
#' @details
#' The DID formula is:
#' \deqn{DID = \frac{\sum(ddd\_ratio)}{population \times days} \times 1000}
#'
#' @param ddd_data A data frame containing at least a \code{ddd_ratio}
#'   column, typically the output of \code{\link{compute_ddd}}.
#' @param population Integer; the study population size.
#' @param days Integer; the number of days in the study period.
#'
#' @return A \link[tibble]{tibble} with columns:
#'   \describe{
#'     \item{\code{total_ddd}}{Sum of all \code{ddd_ratio} values.}
#'     \item{\code{did}}{DDDs per 1000 inhabitants per day.}
#'     \item{\code{population}}{Study population size.}
#'     \item{\code{days}}{Number of days in the study period.}
#'   }
#'
#' @examples
#' \donttest{
#' prescriptions <- data.frame(
#'   atc_code      = c("N02BA01", "C10AA05", "A10BA02"),
#'   quantity      = c(100, 30, 90),
#'   strength      = c(500, 20, 500),
#'   strength_unit = c("mg", "mg", "mg")
#' )
#' ddd_result <- compute_ddd(prescriptions)
#' compute_did(ddd_result, population = 10000, days = 30)
#' }
#'
#' @seealso \code{\link{compute_ddd}} for computing DDD ratios,
#'   \code{\link{ddd_availability}} for DDD coverage summaries.
#' @export
compute_did <- function(ddd_data, population, days) {
  # ---- Input validation ----
  if (!is.data.frame(ddd_data)) {
    cli::cli_abort("{.arg ddd_data} must be a data frame.")
  }
  if (!"ddd_ratio" %in% names(ddd_data)) {
    cli::cli_abort("{.arg ddd_data} must contain a column named {.field ddd_ratio}.")
  }

  assert_positive_numeric(population, "population")
  assert_positive_numeric(days, "days")

  population <- as.numeric(population)
  days       <- as.numeric(days)

  # ---- Compute DID ----
  total_ddd <- sum(ddd_data[["ddd_ratio"]], na.rm = TRUE)
  did_value <- (total_ddd / (population * days)) * 1000

  tibble::tibble(
    total_ddd  = total_ddd,
    did        = did_value,
    population = population,
    days       = days
  )
}


#' Summary of DDD coverage by anatomical group
#'
#' @description
#' Returns a summary table showing which ATC groups have DDD values assigned
#' in the WHO DDD Index. The report is grouped by anatomical main group
#' (Level 1 of the ATC hierarchy).
#'
#' @param data Optional pre-loaded DDD data frame (from
#'   \code{\link{atc_load_db}} or a custom source). If \code{NULL}, the
#'   cached database is loaded automatically.
#'
#' @return A \link[tibble]{tibble} with columns:
#'   \describe{
#'     \item{\code{anatomical_group}}{Level 1 letter (e.g. \code{"A"},
#'       \code{"B"}, ...).}
#'     \item{\code{group_name}}{The anatomical group description (e.g.
#'       \code{"Alimentary tract and metabolism"}).}
#'     \item{\code{total_substances}}{Number of unique ATC Level-5 substances
#'       in that group.}
#'     \item{\code{with_ddd}}{Number of substances with an assigned DDD
#'       (\code{ddd_numeric} is not missing). A substance with at least one
#'       such row counts once. Rows are not filtered on \code{adm_r}.}
#'     \item{\code{without_ddd}}{Number of substances with no assigned DDD
#'       (\code{total_substances - with_ddd}).}
#'     \item{\code{pct_with_ddd}}{Percentage of substances with an assigned
#'       DDD.}
#'   }
#'
#' @examples
#' \donttest{
#' ddd_availability()
#' }
#'
#' @seealso \code{\link{compute_ddd}} for DDD computation,
#'   \code{\link{compute_did}} for DID calculation,
#'   \code{\link{ddd_route_counts}} for substances by route,
#'   \code{\link{ddd_unit_counts}} for DDD unit families,
#'   \code{\link{atc_code_counts}} for codes by hierarchy level.
#' @export
ddd_availability <- function(data = NULL) {
  # ---- Load data ----
  ddd_data <- .load_ddd_data(data)

  # ---- Compute group-level summary ----
  # Extract anatomical group (Level 1) from the ATC code first character
  ddd_data <- ddd_data |>
    dplyr::mutate(
      anatomical_group = substr(.data$atc_code, 1, 1)
    )

  # Summarise per group
  summary <- ddd_data |>
    dplyr::group_by(.data$anatomical_group) |>
    dplyr::summarise(
      total_substances = dplyr::n_distinct(.data$atc_code),
      with_ddd = dplyr::n_distinct(
        .data$atc_code[!is.na(.data$ddd_numeric)]
      ),
      .groups = "drop"
    ) |>
    dplyr::mutate(
      without_ddd = .data$total_substances - .data$with_ddd,
      pct_with_ddd = round(
        .data$with_ddd / .data$total_substances * 100, 1
      )
    )

  # ---- Attach group names ----
  grp_names <- .anatomical_group_names()
  summary <- summary |>
    dplyr::mutate(
      group_name = grp_names[.data$anatomical_group]
    )

  # Reorder columns
  summary <- summary |>
    dplyr::select(
      "anatomical_group",
      "group_name",
      "total_substances",
      "with_ddd",
      "without_ddd",
      "pct_with_ddd"
    )

  summary
}


#' Compare DDD values for one or more drugs across administration routes
#'
#' @description
#' Returns the Defined Daily Dose (DDD) rows for one or more Level 4 or
#' Level 5 ATC codes. One code and several codes use the same columns.
#' Rows are ordered by \code{atc_code}, then \code{adm_r}, with missing
#' routes last.
#'
#' @param atc_code Character vector of ATC codes (Level 4 or 5), for example
#'   \code{"N02BE01"} or \code{c("N02BE01", "N02BE")}.
#' @param data Optional pre-loaded DDD data frame. If \code{NULL}, the
#'   cached database is loaded automatically.
#'
#' @return A \link[tibble]{tibble} with columns:
#'   \describe{
#'     \item{\code{atc_code}}{The ATC code.}
#'     \item{\code{atc_name}}{The drug name.}
#'     \item{\code{ddd}}{The DDD value.}
#'     \item{\code{uom}}{The unit of the DDD value.}
#'     \item{\code{adm_r}}{The administration route.}
#'     \item{\code{note}}{Additional notes.}
#'   }
#'   Codes that are not in the DDD table are omitted. A single code with no
#'   DDD entries emits a message and returns a 0-column tibble. A longer
#'   vector in which none of the codes have DDD entries returns a 0-row
#'   tibble with the columns above. If any code is not Level 4 or 5, the
#'   call stops.
#'
#' @examples
#' ddd_route_comparison(
#'   c("X01AA01", "X01AA02"),
#'   data = data.frame(
#'     atc_code = c("X01AA01", "X01AA01", "X01AA02"),
#'     atc_name = c("testolone", "testolone", "fictimab"),
#'     ddd = c(1, 0.5, 10),
#'     uom = c("g", "g", "mg"),
#'     adm_r = c("O", "P", "O"),
#'     note = ""
#'   )
#' )
#'
#' \donttest{
#' ddd_route_comparison("N02BE01")
#' ddd_route_comparison(c("N02BE01", "G03CA03"))
#' }
#'
#' @seealso \code{\link{compute_ddd}} for DDD computation,
#'   \code{\link{ddd_route_reference}} for ratios against one route,
#'   \code{\link{ddd_route_counts}} for substance counts by route.
#' @export
ddd_route_comparison <- function(atc_code, data = NULL) {
  # ---- Input validation ----
  if (!is.character(atc_code) || length(atc_code) == 0L) {
    cli::cli_abort(paste(
      "{.arg atc_code} must be a non-empty character vector of",
      "Level 4 or Level 5 ATC codes."
    ))
  }

  target_code <- normalize_atc_code(atc_code)
  lvls <- atc_level(target_code)
  bad <- !(lvls %in% c(4L, 5L))
  if (any(bad)) {
    cli::cli_abort(paste(
      "{.arg atc_code} must be a Level 4 or Level 5 ATC code.",
      "Got {.val {target_code[bad]}} (Level {.val {lvls[bad]}})."
    ))
  }

  # ---- Load data ----
  ddd_data <- .load_ddd_data(data)

  # ---- Filter for the requested codes ----
  result <- ddd_data |>
    dplyr::filter(.data$atc_code %in% target_code) |>
    dplyr::select(
      "atc_code",
      "atc_name",
      "ddd",
      "uom",
      "adm_r",
      "note"
    )

  if (nrow(result) == 0L) {
    # A single unknown code keeps the previous 0-column tibble.
    if (length(atc_code) == 1L) {
      cli::cli_inform("No DDD entries found for ATC code {.val {atc_code}}.")
      return(tibble::tibble())
    }
    return(tibble::as_tibble(result))
  }

  result <- result |>
    dplyr::arrange(.data$atc_code, is.na(.data$adm_r), .data$adm_r)

  tibble::as_tibble(result)
}

#' Express each route's DDD in one reference unit
#'
#' @description
#' Returns one row per administration route for a single Level 4 or Level 5
#' ATC code. Each DDD is converted into the unit of a reference route, and
#' \code{ratio} is that converted value divided by the reference DDD. The
#' reference route defaults to oral (\code{"O"}).
#'
#' @details
#' Rows with a missing numeric DDD or a missing route are dropped.
#' \code{reference} is matched to \code{adm_r} after trimming and ignoring
#' case. The \code{adm_r} value in the result is the code stored in
#' \code{data}. The reference row is first. The other rows follow in
#' \code{adm_r} order.
#'
#' \code{ddd_in_reference_unit} converts \code{ddd} into the reference row's
#' unit. \code{ratio} is that value divided by the reference DDD. Both are
#' \code{NA} when the reference route is absent, when the units cannot be
#' converted, or when the reference DDD is 0. If the code has no DDD rows,
#' the function sends a message and returns a 0-row tibble.
#'
#' @param atc_code One ATC code, Level 4 or Level 5.
#' @param data Optional pre-loaded DDD data frame. If \code{NULL}, the
#'   cached database is loaded automatically, as in
#'   \code{\link{ddd_route_comparison}}.
#' @param reference One route code. Default \code{"O"} (oral).
#'
#' @return A \link[tibble]{tibble} with columns:
#'   \describe{
#'     \item{\code{atc_code}}{The ATC code.}
#'     \item{\code{atc_name}}{The drug name, or \code{NA} when the source
#'       table has no \code{atc_name} column.}
#'     \item{\code{adm_r}}{Administration route, as stored in \code{data}.}
#'     \item{\code{route_label}}{Route name. Unknown codes stay as
#'       \code{adm_r}.}
#'     \item{\code{ddd}}{Numeric DDD (\code{ddd_numeric}).}
#'     \item{\code{uom}}{Unit of \code{ddd}.}
#'     \item{\code{is_reference}}{\code{TRUE} for the row whose route matches
#'       \code{reference}.}
#'     \item{\code{ddd_in_reference_unit}}{\code{ddd} in the reference
#'       route's unit.}
#'     \item{\code{ratio}}{\code{ddd_in_reference_unit} divided by the
#'       reference DDD.}
#'   }
#'
#' @examples
#' ddd_route_reference(
#'   "X01AA01",
#'   data = data.frame(
#'     atc_code = c("X01AA01", "X01AA01"),
#'     atc_name = c("testolone", "testolone"),
#'     ddd = c(1, 0.5),
#'     uom = c("g", "g"),
#'     adm_r = c("O", "P")
#'   )
#' )
#'
#' @seealso \code{\link{ddd_route_comparison}} for the route table,
#'   \code{\link{compute_ddd}} for prescription DDD ratios.
#' @export
ddd_route_reference <- function(atc_code, data = NULL, reference = "O") {
  if (!is.character(atc_code) || length(atc_code) != 1L || anyNA(atc_code)) {
    cli::cli_abort("{.arg atc_code} must be one Level 4 or Level 5 ATC code.")
  }

  code <- normalize_atc_code(atc_code)
  lvl <- atc_level(code)
  if (length(lvl) != 1L || is.na(lvl) || !(lvl %in% c(4L, 5L))) {
    cli::cli_abort(paste(
      "{.arg atc_code} must be one Level 4 or Level 5 ATC code.",
      "Got {.val {code}} (Level {.val {lvl}})."
    ))
  }

  if (!is.character(reference) || length(reference) != 1L ||
      anyNA(reference) || !nzchar(trimws(reference))) {
    cli::cli_abort("{.arg reference} must be one route code.")
  }
  ref_key <- tolower(trimws(reference))

  empty <- tibble::tibble(
    atc_code = character(),
    atc_name = character(),
    adm_r = character(),
    route_label = character(),
    ddd = numeric(),
    uom = character(),
    is_reference = logical(),
    ddd_in_reference_unit = numeric(),
    ratio = numeric()
  )

  ddd_data <- .load_ddd_data(data)
  required <- c("atc_code", "adm_r", "uom", "ddd_numeric")
  missing <- setdiff(required, names(ddd_data))
  if (length(missing) > 0L) {
    cli::cli_abort("DDD data must contain columns {.field {missing}}.")
  }

  ddd_data <- ddd_data |>
    dplyr::mutate(atc_code = normalize_atc_code(.data$atc_code))
  if (!"atc_name" %in% names(ddd_data)) {
    ddd_data$atc_name <- NA_character_
  }

  kept <- ddd_data |>
    dplyr::filter(
      .data$atc_code == code,
      !is.na(.data$ddd_numeric),
      !is.na(.data$adm_r)
    )

  if (nrow(kept) == 0L) {
    cli::cli_inform("No DDD entries found for ATC code {.val {code}}.")
    return(empty)
  }

  kept <- tibble::tibble(
    atc_code = rep(code, nrow(kept)),
    atc_name = as.character(kept$atc_name),
    adm_r = as.character(kept$adm_r),
    ddd = as.numeric(kept$ddd_numeric),
    uom = as.character(kept$uom),
    is_reference = tolower(trimws(as.character(kept$adm_r))) == ref_key
  )
  kept <- dplyr::arrange(kept, dplyr::desc(.data$is_reference), .data$adm_r)

  n <- nrow(kept)
  ddd_in_reference_unit <- rep(NA_real_, n)
  ratio <- rep(NA_real_, n)

  if (!any(kept$is_reference)) {
    cli::cli_inform(paste(
      "Reference route {.val {trimws(reference)}} is absent",
      "for ATC code {.val {code}}."
    ))
  } else {
    ref_i <- which(kept$is_reference)[[1L]]
    ref_uom <- kept$uom[[ref_i]]
    ref_ddd <- kept$ddd[[ref_i]]
    for (i in seq_len(n)) {
      converted <- .ddd_convert(
        kept$ddd[[i]],
        from_unit = kept$uom[[i]],
        to_unit = ref_uom
      )
      if (length(converted) != 1L) {
        converted <- NA_real_
      }
      ddd_in_reference_unit[[i]] <- converted
      if (is.na(converted) || is.na(ref_ddd) || ref_ddd == 0) {
        ratio[[i]] <- NA_real_
      } else {
        ratio[[i]] <- converted / ref_ddd
      }
    }
  }

  tibble::tibble(
    atc_code = kept$atc_code,
    atc_name = kept$atc_name,
    adm_r = kept$adm_r,
    route_label = .ddd_route_label(kept$adm_r),
    ddd = kept$ddd,
    uom = kept$uom,
    is_reference = kept$is_reference,
    ddd_in_reference_unit = ddd_in_reference_unit,
    ratio = ratio
  )
}

#' Count substances with a DDD by anatomical group and route
#'
#' @description
#' Counts distinct ATC codes that have a non-missing administration route
#' and a non-missing numeric DDD. Groups with fewer than \code{min_n}
#' substances are dropped.
#'
#' @param data Optional pre-loaded DDD data frame. If \code{NULL}, the
#'   cached database is loaded the same way as \code{\link{ddd_availability}}.
#' @param min_n Positive integer. Drop group-route rows with fewer than
#'   this many substances. Default \code{1}.
#'
#' @return A \link[tibble]{tibble} with columns:
#'   \describe{
#'     \item{\code{anatomical_group}}{Level 1 letter.}
#'     \item{\code{group_name}}{Name from the anatomical-group lookup.
#'       \code{NA} when the letter is not in that lookup.}
#'     \item{\code{adm_r}}{Administration route code.}
#'     \item{\code{route_label}}{Route name. Unknown codes stay as
#'       \code{adm_r}.}
#'     \item{\code{n_substances}}{Number of distinct \code{atc_code} values.}
#'   }
#'   Ordered by \code{anatomical_group}, then \code{adm_r}.
#'
#' @examples
#' ddd_route_counts(data.frame(
#'   atc_code = c("N02BE01", "N02BE01", "A10BA02"),
#'   ddd = c(3, 1, 2),
#'   adm_r = c("O", "P", "O")
#' ))
#'
#' @seealso \code{\link{ddd_availability}}, \code{\link{ddd_route_comparison}}.
#' @export
ddd_route_counts <- function(data = NULL, min_n = 1L) {
  if (!is.numeric(min_n) || length(min_n) != 1L || anyNA(min_n)) {
    cli::cli_abort("{.arg min_n} must be a positive integer.")
  }
  min_int <- suppressWarnings(as.integer(round(min_n)))
  if (is.na(min_int) || min_n != min_int || min_int < 1L) {
    cli::cli_abort("{.arg min_n} must be a positive integer.")
  }
  min_n <- min_int

  ddd_data <- .load_ddd_data(data)
  required <- c("atc_code", "adm_r", "ddd_numeric")
  missing <- setdiff(required, names(ddd_data))
  if (length(missing) > 0L) {
    cli::cli_abort("DDD data must contain columns {.field {missing}}.")
  }

  empty <- tibble::tibble(
    anatomical_group = character(),
    group_name = character(),
    adm_r = character(),
    route_label = character(),
    n_substances = integer()
  )

  kept <- ddd_data |>
    dplyr::filter(!is.na(.data$adm_r), !is.na(.data$ddd_numeric)) |>
    dplyr::mutate(anatomical_group = substr(.data$atc_code, 1L, 1L)) |>
    dplyr::group_by(.data$anatomical_group, .data$adm_r) |>
    dplyr::summarise(
      n_substances = dplyr::n_distinct(.data$atc_code),
      .groups = "drop"
    ) |>
    dplyr::filter(.data$n_substances >= min_n)

  if (nrow(kept) == 0L) {
    return(empty)
  }

  kept$route_label <- .ddd_route_label(kept$adm_r)
  kept$group_name <- unname(.anatomical_group_names()[kept$anatomical_group])
  kept <- kept[, c(
    "anatomical_group", "group_name", "adm_r", "route_label", "n_substances"
  )]
  kept <- dplyr::arrange(kept, .data$anatomical_group, .data$adm_r)
  tibble::as_tibble(kept)
}

#' Count ATC codes by hierarchy level
#'
#' @description
#' Counts distinct ATC codes at each hierarchy level (1 to 5). Codes that
#' \code{\link{atc_level}} does not recognise are dropped.
#'
#' @param data Optional data frame with an \code{atc_code} column. If
#'   \code{NULL}, the codes table cached by \code{\link{atc_load_db}} is
#'   used, reading \code{WHO_ATC_codes.csv} from the user cache when that
#'   table is not already in memory.
#'
#' @return A \link[tibble]{tibble} with columns:
#'   \describe{
#'     \item{\code{level}}{Integer hierarchy level, 1 to 5.}
#'     \item{\code{n}}{Number of distinct ATC codes at that level.}
#'   }
#'   Levels with no codes are omitted. Ordered by \code{level}.
#'
#' @examples
#' atc_code_counts(data.frame(
#'   atc_code = c("X", "X01", "X01A", "X01AA", "X01AA01")
#' ))
#'
#' @seealso \code{\link{atc_level}}, \code{\link{atc_load_db}}.
#' @export
atc_code_counts <- function(data = NULL) {
  codes <- .load_codes_data(data)
  empty <- tibble::tibble(level = integer(), n = integer())
  if (!"atc_code" %in% names(codes)) {
    cli::cli_abort("ATC codes must contain a column named {.field atc_code}.")
  }

  lvl <- atc_level(codes[["atc_code"]])
  keep <- !is.na(lvl)
  if (!any(keep)) {
    return(empty)
  }

  tibble::tibble(
    atc_code = codes[["atc_code"]][keep],
    level = lvl[keep]
  ) |>
    dplyr::group_by(.data$level) |>
    dplyr::summarise(n = dplyr::n_distinct(.data$atc_code), .groups = "drop") |>
    dplyr::arrange(.data$level)
}

#' Count DDD entries and substances by unit family
#'
#' @description
#' Classifies the DDD unit of measurement into a family and counts entries
#' and substances. Rows with a missing numeric DDD or a missing unit are
#' dropped. Unrecognised units are kept, with \code{family} equal to
#' \code{NA}.
#'
#' @param data Optional pre-loaded DDD data frame. If \code{NULL}, the
#'   cached database is loaded the same way as \code{\link{ddd_availability}}.
#'
#' @return A \link[tibble]{tibble} with columns:
#'   \describe{
#'     \item{\code{family}}{Unit family: \code{"mass"}, \code{"unit"},
#'       \code{"volume"}, \code{"mmol"}, \code{"lsu"}, \code{"tablet"},
#'       or \code{NA}.}
#'     \item{\code{n_entries}}{Number of DDD rows in that family.}
#'     \item{\code{n_substances}}{Number of distinct \code{atc_code} values.}
#'   }
#'   Ordered by \code{family}, with \code{NA} last.
#'
#' @examples
#' ddd_unit_counts(data.frame(
#'   atc_code = c("X01AA01", "X01AA01", "X01AA02"),
#'   ddd = c(1, 10, 5),
#'   uom = c("g", "mg", "ml")
#' ))
#'
#' @seealso \code{\link{ddd_availability}}, \code{\link{compute_ddd}}.
#' @export
ddd_unit_counts <- function(data = NULL) {
  ddd_data <- .load_ddd_data(data)
  required <- c("atc_code", "uom", "ddd_numeric")
  missing <- setdiff(required, names(ddd_data))
  if (length(missing) > 0L) {
    cli::cli_abort("DDD data must contain columns {.field {missing}}.")
  }

  empty <- tibble::tibble(
    family = character(),
    n_entries = integer(),
    n_substances = integer()
  )

  kept <- ddd_data |>
    dplyr::filter(!is.na(.data$ddd_numeric), !is.na(.data$uom)) |>
    dplyr::mutate(family = .ddd_unit_family(.data$uom))

  if (nrow(kept) == 0L) {
    return(empty)
  }

  kept |>
    dplyr::group_by(.data$family) |>
    dplyr::summarise(
      n_entries = dplyr::n(),
      n_substances = dplyr::n_distinct(.data$atc_code),
      .groups = "drop"
    ) |>
    dplyr::arrange(.data$family)
}
