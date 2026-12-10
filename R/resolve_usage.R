# Disambiguate multi-ATC substances by usage (route / indication).
# WHO assigns one Level-5 code per substance × therapeutic context;
# dose enters DDD arithmetic, not the ATC identity itself.

#' Map free-text indication / body-site usage to ATC Level-1 letter(s)
#' @noRd
.map_indication_to_l1 <- function(indication) {
  if (is.null(indication) || length(indication) == 0L) {
    return(character(0))
  }
  x <- tolower(stringr::str_squish(as.character(indication)[1]))
  if (!nzchar(x) || is.na(x)) return(character(0))

  # Direct Level-1 letter
  if (grepl("^[a-z]$", x)) return(toupper(x))

  rules <- list(
    H = c("systemic", "hormonal", "endocrine", "glucocorticoid systemic",
          "oral steroid", "iv steroid", "parenteral steroid"),
    D = c("skin", "dermal", "dermatolog", "topical skin", "cutaneous", "acne"),
    S = c("eye", "ocular", "ophthalm", "ear", "otic", "otolog",
          "sensor", "eye/ear"),
    R = c("nose", "nasal", "respirat", "inhal", "airway"),
    A = c("mouth", "oral cavity", "stomatolog", "dental", "gingiv"),
    C = c("hemorrhoid", "haemorrhoid", "anal fissure", "vasoprotect"),
    M = c("joint", "musculo", "rheumat", "intra-articular", "intraarticular"),
    N = c("nervous", "neuro", "cns", "brain"),
    J = c("antiinfect", "antibiotic systemic", "infection systemic"),
    L = c("oncolog", "antineoplast", "immuno"),
    G = c("genito", "urinat", "gynaec", "gynec", "urolog"),
    B = c("blood", "hematolog", "haematolog"),
    P = c("parasit"),
    V = c("various", "diagnostic", "allergen")
  )

  hit <- character(0)
  for (lett in names(rules)) {
    pats <- rules[[lett]]
    if (any(vapply(pats, function(p) grepl(p, x, fixed = TRUE), logical(1)))) {
      hit <- c(hit, lett)
    }
  }
  unique(hit)
}

#' Optional Level-2/3 prefix preference from more specific usage text
#' @noRd
.map_indication_to_prefix <- function(indication) {
  if (is.null(indication) || length(indication) == 0L) {
    return(character(0))
  }
  x <- tolower(stringr::str_squish(as.character(indication)[1]))
  if (!nzchar(x) || is.na(x)) return(character(0))

  # More specific anatomical / product-class cues inside a Level-1 group
  rules <- list(
    S01 = c("eye", "ocular", "ophthalm"),
    S02 = c("ear", "otic", "otolog"),
    S03 = c("eye/ear", "eye and ear", "ophthalmologic and otologic"),
    D07 = c("corticosteroid", "dermatolog corticosteroid"),
    D10 = c("acne"),
    R01 = c("nose", "nasal"),
    A01 = c("mouth", "oral cavity", "stomatolog", "dental"),
    C05 = c("hemorrhoid", "haemorrhoid", "anal"),
    H02 = c("systemic", "hormonal", "glucocorticoid systemic")
  )

  hit <- character(0)
  for (pref in names(rules)) {
    pats <- rules[[pref]]
    if (any(vapply(pats, function(p) grepl(p, x, fixed = TRUE), logical(1)))) {
      hit <- c(hit, pref)
    }
  }
  unique(hit)
}

#' Normalise administration-route tokens to WHO DDD adm_r codes
#' @noRd
.normalize_adm_r <- function(adm_r) {
  if (is.null(adm_r) || length(adm_r) == 0L) return(character(0))
  x <- toupper(stringr::str_squish(as.character(adm_r)[1]))
  if (!nzchar(x) || is.na(x)) return(character(0))
  key <- gsub("[[:space:][:punct:]]+", "", x)

  aliases <- c(
    O = "O", ORAL = "O", PO = "O", PEROS = "O",
    P = "P", PARENTERAL = "P", IV = "P", INTRAVENOUS = "P",
    IM = "P", INJECTION = "P", INJECT = "P",
    T = "T", TOPICAL = "T", CUTANEOUS = "T",
    N = "N", NASAL = "N",
    SL = "SL", SUBLINGUAL = "SL",
    R = "R", RECTAL = "R",
    V = "V", VAGINAL = "V",
    INHAL = "Inhal.aerosol", INHALATION = "Inhal.aerosol"
  )
  if (key %in% names(aliases)) return(unname(aliases[[key]]))
  if (x %in% names(aliases)) return(unname(aliases[[x]]))
  x
}

#' Filter / rank resolve hits by usage (indication + route)
#' @noRd
.filter_hits_by_usage <- function(hits,
                                  adm_r = NULL,
                                  indication = NULL,
                                  dose = NULL,
                                  dose_unit = NULL) {
  if (is.null(hits) || nrow(hits) == 0L) return(hits)

  l1_want <- .map_indication_to_l1(indication)
  prefix_want <- .map_indication_to_prefix(indication)
  route_want <- .normalize_adm_r(adm_r)

  score <- rep(0, nrow(hits))
  usage_note <- rep(NA_character_, nrow(hits))

  if (length(l1_want) > 0L && "l1" %in% names(hits)) {
    ok_l1 <- hits$l1 %in% l1_want
    score <- score + ifelse(ok_l1, 10L, -100L)
    usage_note <- ifelse(
      ok_l1,
      paste0("indication→", hits$l1),
      paste0("indication≠", hits$l1)
    )
  }

  if (length(prefix_want) > 0L && "atc_code" %in% names(hits)) {
    ok_pref <- vapply(hits$atc_code, function(code) {
      if (is.na(code) || !nzchar(code)) return(FALSE)
      any(vapply(prefix_want, function(p) startsWith(code, p), logical(1)))
    }, logical(1))
    score <- score + ifelse(ok_pref, 8L, -2L)
    usage_note <- paste(
      ifelse(is.na(usage_note), "", paste0(usage_note, ";")),
      ifelse(ok_pref, paste0("site→", prefix_want[1]), "site?"),
      sep = ""
    )
    usage_note <- sub("^;", "", usage_note)
  }

  if (length(route_want) > 0L) {
    routes_col <- if ("routes" %in% names(hits)) hits$routes else rep(NA_character_, nrow(hits))
    adm_col <- if ("adm_r" %in% names(hits)) hits$adm_r else rep(NA_character_, nrow(hits))
    ok_route <- vapply(seq_len(nrow(hits)), function(i) {
      toks <- unique(stats::na.omit(c(
        adm_col[i],
        if (!is.na(routes_col[i])) strsplit(routes_col[i], ";\\s*")[[1]] else NULL
      )))
      toks <- toupper(toks)
      want <- toupper(route_want)
      # Parenteral family: P covers IV/IM style codes in WHO DDD
      any(toks %in% want) ||
        (want == "P" && any(toks %in% c("P", "IV", "IM"))) ||
        (want == "T" && any(grepl("TOPICAL|^T$", toks)))
    }, logical(1))

    # Codes with no DDD route still allowed if indication matched;
    # route match adds score, route mismatch soft-penalises when routes known
    has_routes <- !is.na(routes_col) & routes_col != ""
    score <- score + ifelse(ok_route, 5L, ifelse(has_routes, -5L, 0L))
    usage_note <- paste(
      ifelse(is.na(usage_note), "", paste0(usage_note, ";")),
      ifelse(ok_route, paste0("route→", route_want), paste0("route?", route_want)),
      sep = ""
    )
    usage_note <- sub("^;", "", usage_note)
  }

  # Prefer plain substance names over combinations when usage is specified
  if ((length(l1_want) + length(prefix_want) + length(route_want)) > 0L &&
      "atc_name" %in% names(hits)) {
    nm <- tolower(stringr::str_squish(hits$atc_name))
    combo <- grepl("\\band\\b|,|combination", nm, perl = TRUE)
    score <- score + ifelse(combo, -2L, 1L)

    # Prefer the plain single-substance row when query is available
    if ("query" %in% names(hits)) {
      q <- tolower(stringr::str_squish(as.character(hits$query[1])))
      if (nzchar(q) && !is.na(q)) {
        exact_name <- nm == q
        score <- score + ifelse(exact_name, 3L, 0L)
      }
    }

    # WHO combination subgroups often use Level-3 codes ending in C
    # (e.g. S01C vs S01B). Prefer non-combination groups for plain names.
    l3 <- if ("l3" %in% names(hits)) {
      hits$l3
    } else if ("atc_code" %in% names(hits)) {
      substr(hits$atc_code, 1L, 4L)
    } else {
      NULL
    }
    if (!is.null(l3)) {
      combo_group <- grepl("C$", l3) & !combo
      score <- score + ifelse(combo_group, -1L, ifelse(combo, 0L, 1L))
    }
  }

  hits$.usage_score <- score
  hits$usage_match <- usage_note

  # Usage filters select the best-scoring tier only (unique when one wins)
  hard_ok <- score > -50L
  if (!any(hard_ok)) {
    hard_ok <- rep(TRUE, length(score))
  }
  best <- max(score[hard_ok])
  keep <- hard_ok & (score == best)
  hits <- hits[keep, , drop = FALSE]
  hits <- hits[order(-hits$.usage_score, seq_len(nrow(hits))), , drop = FALSE]
  hits$.usage_score <- NULL

  # Attach query usage metadata
  if (!is.null(dose) && length(dose) == 1L && !is.na(dose)) {
    hits$query_dose <- dose
  }
  if (!is.null(dose_unit) && length(dose_unit) == 1L &&
      !is.na(dose_unit) && nzchar(dose_unit)) {
    hits$query_dose_unit <- as.character(dose_unit)
  }
  if (length(route_want) > 0L) hits$query_adm_r <- route_want
  if (!is.null(indication) && length(indication) == 1L &&
      !is.na(indication) && nzchar(indication)) {
    hits$query_indication <- as.character(indication)
  }

  hits
}
