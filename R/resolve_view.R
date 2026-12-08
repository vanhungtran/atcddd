# Clean display helpers for resolve_atc() multi-match results

#' @keywords internal
.as_atc_resolve <- function(x) {
  if (!inherits(x, "tbl_df")) {
    x <- tibble::as_tibble(x)
  }
  class(x) <- unique(c("atc_resolve", class(x)))
  x
}

#' Compact, coding-oriented views of [resolve_atc()] results
#'
#' Multi-code substances such as dexamethasone return wide tibbles. Use this
#' helper (or just print the result) to keep the columns that matter for
#' choosing an ATC code from indication and route.
#'
#' @param x A data frame / tibble from [resolve_atc()] or [resolve_batch()].
#' @param style Character; one of:
#'   \itemize{
#'     \item `"coding"` — ATC code, body system, hierarchy path, routes/DDD,
#'       match type (default; best for disambiguation)
#'     \item `"path"` — ATC code plus full named L1–L5 path
#'     \item `"full"` — all columns unchanged
#'   }
#' @param plain_only Logical; if `TRUE`, drop combination / “and …” product
#'   names (keeps plain substance rows such as `"dexamethasone"`).
#' @param with_ddd_only Logical; if `TRUE`, keep only rows that have a WHO
#'   DDD / route entry.
#'
#' @return A tibble (still classed as `atc_resolve` when `style` is not
#'   `"full"` column-subset only).
#'
#' @examples
#' \donttest{
#' r <- resolve_atc("dexamethasone", source = "local", max_results = Inf)
#' atc_resolve_view(r)                 # coding table
#' atc_resolve_view(r, "path")         # named hierarchy path
#' atc_resolve_view(r, plain_only = TRUE)
#' }
#'
#' @seealso [resolve_atc()]
#' @export
atc_resolve_view <- function(x,
                             style = c("coding", "path", "full"),
                             plain_only = FALSE,
                             with_ddd_only = FALSE) {
  style <- match.arg(style)
  if (!is.data.frame(x)) {
    stop("x must be a data frame from resolve_atc()", call. = FALSE)
  }
  out <- tibble::as_tibble(x)

  if (isTRUE(plain_only) && "atc_name" %in% names(out)) {
    nm <- tolower(out$atc_name)
    keep <- !grepl("\\band\\b|,|combination", nm, perl = TRUE)
    out <- out[keep, , drop = FALSE]
  }
  if (isTRUE(with_ddd_only) && "ddd" %in% names(out)) {
    out <- out[!is.na(out$ddd) & out$ddd != "" & out$ddd != "NA", , drop = FALSE]
  }

  if (identical(style, "full")) {
    return(.as_atc_resolve(out))
  }

  body <- if ("l1_name" %in% names(out)) {
    out$l1_name
  } else if ("anatomical_group" %in% names(out)) {
    out$anatomical_group
  } else if ("l1" %in% names(out)) {
    out$l1
  } else {
    rep(NA_character_, nrow(out))
  }

  ddd_label <- rep(NA_character_, nrow(out))
  if (all(c("ddd", "uom") %in% names(out))) {
    ok <- !is.na(out$ddd) & out$ddd != "" & out$ddd != "NA"
    ddd_label[ok] <- paste(
      out$ddd[ok],
      ifelse(is.na(out$uom[ok]), "", out$uom[ok])
    )
    ddd_label[ok] <- trimws(ddd_label[ok])
  }

  has_ddd <- !is.na(ddd_label)

  if (identical(style, "path")) {
    view <- tibble::tibble(
      atc_code        = out$atc_code %||% NA_character_,
      atc_name        = out$atc_name %||% NA_character_,
      level_path_name = if ("level_path_name" %in% names(out)) {
        out$level_path_name
      } else {
        NA_character_
      },
      routes          = if ("routes" %in% names(out)) out$routes else NA_character_,
      ddd             = ddd_label,
      match_type      = out$match_type %||% NA_character_
    )
  } else {
    view <- tibble::tibble(
      atc_code     = out$atc_code %||% NA_character_,
      atc_name     = out$atc_name %||% NA_character_,
      body_system  = body,
      l1           = if ("l1" %in% names(out)) out$l1 else NA_character_,
      level_path   = if ("level_path" %in% names(out)) out$level_path else NA_character_,
      routes       = if ("routes" %in% names(out)) out$routes else NA_character_,
      ddd          = ddd_label,
      has_ddd      = has_ddd,
      match_type   = out$match_type %||% NA_character_
    )
    if ("usage_match" %in% names(out)) {
      view$usage_match <- out$usage_match
    }
  }

  .as_atc_resolve(view)
}

#' @export
print.atc_resolve <- function(x, ..., view = c("coding", "path", "full")) {
  view <- match.arg(view)
  n <- nrow(x)
  q <- if ("query" %in% names(x) && n > 0L) {
    unique(stats::na.omit(as.character(x$query)))
  } else {
    character(0)
  }
  q_lab <- if (length(q) == 1L) {
    paste0('"', q, '"')
  } else if (length(q) > 1L) {
    paste0(length(q), " queries")
  } else {
    "result"
  }

  n_ddd <- if ("ddd" %in% names(x)) {
    sum(!is.na(x$ddd) & x$ddd != "" & x$ddd != "NA")
  } else if ("has_ddd" %in% names(x)) {
    sum(x$has_ddd, na.rm = TRUE)
  } else {
    NA_integer_
  }

  usage_bits <- character(0)
  if ("query_indication" %in% names(x)) {
    ind <- unique(stats::na.omit(as.character(x$query_indication)))
    if (length(ind) == 1L) usage_bits <- c(usage_bits, paste0("indication=", ind))
  }
  if ("query_adm_r" %in% names(x)) {
    ar <- unique(stats::na.omit(as.character(x$query_adm_r)))
    if (length(ar) == 1L) usage_bits <- c(usage_bits, paste0("adm_r=", ar))
  }
  if ("query_dose" %in% names(x)) {
    ds <- unique(stats::na.omit(x$query_dose))
    du <- if ("query_dose_unit" %in% names(x)) {
      unique(stats::na.omit(as.character(x$query_dose_unit)))
    } else {
      character(0)
    }
    if (length(ds) == 1L) {
      usage_bits <- c(
        usage_bits,
        paste0("dose=", ds, if (length(du) == 1L) paste0(" ", du) else "")
      )
    }
  }

  hdr <- paste0(
    "ATC resolve ", q_lab, ": ", n,
    if (n == 1L) " candidate" else " candidates",
    if (!is.na(n_ddd)) paste0(" (", n_ddd, " with DDD)") else "",
    if (length(usage_bits)) paste0(" [", paste(usage_bits, collapse = "; "), "]") else ""
  )
  cat(hdr, "\n", sep = "")

  # If already a coding/path view, print as tibble; else compress first
  wide <- all(c("l2_name", "l3_name", "l4_name") %in% names(x)) ||
    ncol(x) > 12L
  to_print <- if (wide && !identical(view, "full")) {
    atc_resolve_view(x, style = view)
  } else if (identical(view, "full") && wide) {
    tibble::as_tibble(x)
  } else {
    x
  }

  # Drop class for nested print to avoid recursion
  class(to_print) <- setdiff(class(to_print), "atc_resolve")
  print(to_print, ...)

  if (wide && !identical(view, "full")) {
    cat(
      "Tip: atc_resolve_view(x, \"path\") or print(x, view = \"full\"); ",
      "atc_resolve_view(x, plain_only = TRUE) drops combinations.\n",
      sep = ""
    )
  }
  invisible(x)
}
