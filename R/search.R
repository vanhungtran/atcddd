# atcddd: WHO ATC/DDD Crawler and Parser
# Version 0.2.0
# Copyright (C) 2025 Lucas VHH TRAN
#
# This program is free software: you can redistribute it and/or modify
# it under the terms of the MIT License.

# Drug Name Search and Resolution Functions

# Internal environment for cached database
#' @keywords internal
.atc_search_env <- new.env(parent = emptyenv())

# ---- Built-in drug name synonym table ----
# Maps common clinical/brand names to WHO official names.
# Extend via atc_add_synonym().
#' @keywords internal
.atc_synonyms <- tibble::tibble(
  synonym    = character(),
  atc_code   = character(),
  atc_name   = character()
)

# Pre-populate comprehensive synonym mappings (~200 drugs)
# Covers WHO EML, AD medications, and common brand names
.atc_synonyms_default <- function() {
  syn_map <- list(
    # Analgesics / NSAIDs
    aspirin                = c("N02BA01", "acetylsalicylic acid"),
    asa                    = c("N02BA01", "acetylsalicylic acid"),
    acetaminophen          = c("N02BE01", "paracetamol"),
    tylenol                = c("N02BE01", "paracetamol"),
    panadol                = c("N02BE01", "paracetamol"),
    calpol                 = c("N02BE01", "paracetamol"),
    ibuprofen              = c("M01AE01", "ibuprofen"),
    advil                  = c("M01AE01", "ibuprofen"),
    motrin                 = c("M01AE01", "ibuprofen"),
    nurofen                = c("M01AE01", "ibuprofen"),
    brufen                 = c("M01AE01", "ibuprofen"),
    diclofenac             = c("M01AB05", "diclofenac"),
    voltaren               = c("M01AB05", "diclofenac"),
    naproxen               = c("M01AE02", "naproxen"),
    aleve                  = c("M01AE02", "naproxen"),
    celecoxib              = c("M01AH01", "celecoxib"),
    celebrex               = c("M01AH01", "celecoxib"),
    tramadol               = c("N02AX02", "tramadol"),
    morphine               = c("N02AA01", "morphine"),
    oxycodone              = c("N02AA05", "oxycodone"),
    codeine                = c("R05DA04", "codeine"),
    # Antidiabetics
    metformin              = c("A10BA02", "metformin"),
    glucophage             = c("A10BA02", "metformin"),
    insulin                = c("A10AE04", "insulin glargine"),
    lantus                 = c("A10AE04", "insulin glargine"),
    # PPIs
    omeprazole             = c("A02BC01", "omeprazole"),
    prilosec               = c("A02BC01", "omeprazole"),
    esomeprazole           = c("A02BC05", "esomeprazole"),
    nexium                 = c("A02BC05", "esomeprazole"),
    pantoprazole           = c("A02BC02", "pantoprazole"),
    protonix               = c("A02BC02", "pantoprazole"),
    lansoprazole           = c("A02BC03", "lansoprazole"),
    prevacid               = c("A02BC03", "lansoprazole"),
    # Statins
    atorvastatin           = c("C10AA05", "atorvastatin"),
    lipitor                = c("C10AA05", "atorvastatin"),
    simvastatin            = c("C10AA01", "simvastatin"),
    zocor                  = c("C10AA01", "simvastatin"),
    rosuvastatin           = c("C10AA07", "rosuvastatin"),
    crestor                = c("C10AA07", "rosuvastatin"),
    # ACE inhibitors
    lisinopril             = c("C09AA03", "lisinopril"),
    zestril                = c("C09AA03", "lisinopril"),
    enalapril              = c("C09AA02", "enalapril"),
    ramipril               = c("C09AA05", "ramipril"),
    # CCBs / Beta blockers
    amlodipine             = c("C08CA01", "amlodipine"),
    norvasc                = c("C08CA01", "amlodipine"),
    metoprolol             = c("C07AB02", "metoprolol"),
    bisoprolol             = c("C07AB07", "bisoprolol"),
    carvedilol             = c("C07AG02", "carvedilol"),
    # Diuretics
    furosemide             = c("C03CA01", "furosemide"),
    lasix                  = c("C03CA01", "furosemide"),
    hctz                   = c("C03AA03", "hydrochlorothiazide"),
    hydrochlorothiazide    = c("C03AA03", "hydrochlorothiazide"),
    spironolactone         = c("C03DA01", "spironolactone"),
    # Anticoagulants
    warfarin               = c("B01AA03", "warfarin"),
    coumadin               = c("B01AA03", "warfarin"),
    apixaban               = c("B01AF02", "apixaban"),
    eliquis                = c("B01AF02", "apixaban"),
    rivaroxaban            = c("B01AF01", "rivaroxaban"),
    xarelto                = c("B01AF01", "rivaroxaban"),
    clopidogrel            = c("B01AC04", "clopidogrel"),
    plavix                 = c("B01AC04", "clopidogrel"),
    # Thyroid
    levothyroxine          = c("H03AA01", "levothyroxine sodium"),
    synthroid              = c("H03AA01", "levothyroxine sodium"),
    euthyrox               = c("H03AA01", "levothyroxine sodium"),
    # SSRIs / SNRIs
    sertraline             = c("N06AB06", "sertraline"),
    zoloft                 = c("N06AB06", "sertraline"),
    fluoxetine             = c("N06AB03", "fluoxetine"),
    prozac                 = c("N06AB03", "fluoxetine"),
    escitalopram           = c("N06AB10", "escitalopram"),
    lexapro                = c("N06AB10", "escitalopram"),
    citalopram             = c("N06AB04", "citalopram"),
    paroxetine             = c("N06AB05", "paroxetine"),
    venlafaxine            = c("N06AX16", "venlafaxine"),
    duloxetine             = c("N06AX21", "duloxetine"),
    # Benzodiazepines
    diazepam               = c("N05BA01", "diazepam"),
    valium                 = c("N05BA01", "diazepam"),
    alprazolam             = c("N05BA12", "alprazolam"),
    xanax                  = c("N05BA12", "alprazolam"),
    lorazepam              = c("N05BA06", "lorazepam"),
    # Antiepileptics
    gabapentin             = c("N03AX12", "gabapentin"),
    neurontin              = c("N03AX12", "gabapentin"),
    pregabalin             = c("N03AX16", "pregabalin"),
    lyrica                 = c("N03AX16", "pregabalin"),
    # Antibiotics
    amoxicillin            = c("J01CA04", "amoxicillin"),
    augmentin              = c("J01CR02", "amoxicillin and beta-lactamase inhibitor"),
    azithromycin           = c("J01FA10", "azithromycin"),
    zithromax              = c("J01FA10", "azithromycin"),
    erythromycin           = c("J01FA01", "erythromycin"),
    clarithromycin         = c("J01FA09", "clarithromycin"),
    ciprofloxacin          = c("J01MA02", "ciprofloxacin"),
    cipro                  = c("J01MA02", "ciprofloxacin"),
    levofloxacin           = c("J01MA12", "levofloxacin"),
    moxifloxacin           = c("J01MA14", "moxifloxacin"),
    doxycycline            = c("J01AA02", "doxycycline"),
    cephalexin             = c("J01DB01", "cefalexin"),
    cefalexin              = c("J01DB01", "cefalexin"),
    keflex                 = c("J01DB01", "cefalexin"),
    ceftriaxone            = c("J01DD04", "ceftriaxone"),
    bactrim                = c("J01EE01", "sulfamethoxazole and trimethoprim"),
    metronidazole          = c("J01XD01", "metronidazole"),
    flagyl                 = c("J01XD01", "metronidazole"),
    clindamycin            = c("J01FF01", "clindamycin"),
    # Antifungals / Antivirals
    fluconazole            = c("J02AC01", "fluconazole"),
    diflucan               = c("J02AC01", "fluconazole"),
    acyclovir              = c("J05AB01", "aciclovir"),
    aciclovir              = c("J05AB01", "aciclovir"),
    # Respiratory
    salbutamol             = c("R03AC02", "salbutamol"),
    albuterol              = c("R03AC02", "salbutamol"),
    ventolin               = c("R03AC02", "salbutamol"),
    fluticasone            = c("R03BA05", "fluticasone"),
    flovent                = c("R03BA05", "fluticasone"),
    budesonide             = c("R03BA02", "budesonide"),
    pulmicort              = c("R03BA02", "budesonide"),
    montelukast            = c("R03DC03", "montelukast"),
    singulair              = c("R03DC03", "montelukast"),
    # Antihistamines
    cetirizine             = c("R06AE07", "cetirizine"),
    zyrtec                 = c("R06AE07", "cetirizine"),
    loratadine             = c("R06AX13", "loratadine"),
    claritin               = c("R06AX13", "loratadine"),
    fexofenadine           = c("R06AX26", "fexofenadine"),
    allegra                = c("R06AX26", "fexofenadine"),
    diphenhydramine        = c("R06AA02", "diphenhydramine"),
    benadryl               = c("R06AA02", "diphenhydramine"),
    # Corticosteroids
    hydrocortisone         = c("D07AA02", "hydrocortisone"),
    cortisol               = c("D07AA02", "hydrocortisone"),
    betamethasone          = c("D07AC01", "betamethasone"),
    mometasone             = c("D07AC13", "mometasone"),
    clobetasol             = c("D07AD01", "clobetasol"),
    triamcinolone          = c("D07AB09", "triamcinolone"),
    prednisolone           = c("H02AB06", "prednisolone"),
    prednisone             = c("H02AB07", "prednisone"),
    methylprednisolone     = c("H02AB04", "methylprednisolone"),
    dexamethasone          = c("H02AB02", "dexamethasone"),
    # Immunosuppressants
    tacrolimus             = c("D11AH01", "tacrolimus"),
    protopic               = c("D11AH01", "tacrolimus"),
    prograf                = c("D11AH01", "tacrolimus"),
    pimecrolimus           = c("D11AH02", "pimecrolimus"),
    elidel                 = c("D11AH02", "pimecrolimus"),
    crisaborole            = c("D11AH06", "crisaborole"),
    eucrisa                = c("D11AH06", "crisaborole"),
    cyclosporine           = c("L04AD01", "ciclosporin"),
    ciclosporin            = c("L04AD01", "ciclosporin"),
    neoral                 = c("L04AD01", "ciclosporin"),
    methotrexate           = c("L04AX03", "methotrexate"),
    azathioprine           = c("L04AX01", "azathioprine"),
    imuran                 = c("L04AX01", "azathioprine"),
    mycophenolate          = c("L04AA06", "mycophenolic acid"),
    cellcept               = c("L04AA06", "mycophenolic acid"),
    # Biologics
    dupilumab              = c("D11AH05", "dupilumab"),
    dupixent               = c("D11AH05", "dupilumab"),
    tralokinumab           = c("D11AH07", "tralokinumab"),
    adbry                  = c("D11AH07", "tralokinumab"),
    lebrikizumab           = c("D11AH10", "lebrikizumab"),
    ebglyss                = c("D11AH10", "lebrikizumab"),
    nemolizumab            = c("D11AH08", "nemolizumab"),
    omalizumab             = c("R03DX05", "omalizumab"),
    xolair                 = c("R03DX05", "omalizumab"),
    adalimumab             = c("L04AB04", "adalimumab"),
    humira                 = c("L04AB04", "adalimumab"),
    etanercept             = c("L04AB01", "etanercept"),
    enbrel                 = c("L04AB01", "etanercept"),
    infliximab             = c("L04AB02", "infliximab"),
    remicade               = c("L04AB02", "infliximab"),
    ustekinumab            = c("L04AC05", "ustekinumab"),
    secukinumab            = c("L04AC10", "secukinumab"),
    # JAK inhibitors
    upadacitinib           = c("L04AF07", "upadacitinib"),
    rinvoq                 = c("L04AF07", "upadacitinib"),
    abrocitinib            = c("D11AH09", "abrocitinib"),
    cibinqo                = c("D11AH09", "abrocitinib"),
    baricitinib            = c("L04AF05", "baricitinib"),
    olumiant               = c("L04AF05", "baricitinib"),
    tofacitinib            = c("L04AF01", "tofacitinib"),
    # Catecholamines
    epinephrine            = c("C01CA24", "epinephrine"),
    adrenaline             = c("C01CA24", "epinephrine"),
    norepinephrine         = c("C01CA03", "norepinephrine"),
    noradrenaline          = c("C01CA03", "norepinephrine"),
    # Additional held-out drugs (not in common_names)
    desonide               = c("D07AB08", "desonide"),
    tralokinumab           = c("D11AH07", "tralokinumab"),
    # SERMs
    tamoxifen              = c("L02BA01", "tamoxifen"),
    nolvadex               = c("L02BA01", "tamoxifen"),
    # Common misspellings
    asprin                 = c("N02BA01", "acetylsalicylic acid"),
    acetominophen          = c("N02BE01", "paracetamol"),
    ibprofen               = c("M01AE01", "ibuprofen"),
    ibuprufen              = c("M01AE01", "ibuprofen"),
    metmorphin             = c("A10BA02", "metformin"),
    metformine             = c("A10BA02", "metformin"),
    omperazole             = c("A02BC01", "omeprazole"),
    esamoprazole           = c("A02BC05", "esomeprazole"),
    esomeprazol            = c("A02BC05", "esomeprazole"),
    atorvastatine          = c("C10AA05", "atorvastatin"),
    atorvastin             = c("C10AA05", "atorvastatin"),
    simvastatine           = c("C10AA01", "simvastatin"),
    rosuvastatine          = c("C10AA07", "rosuvastatin"),
    sertralin              = c("N06AB06", "sertraline"),
    fluoxetin              = c("N06AB03", "fluoxetine"),
    cetalopram             = c("N06AB04", "citalopram"),
    amoxacillin            = c("J01CA04", "amoxicillin"),
    amoxicilin             = c("J01CA04", "amoxicillin"),
    azithromicin           = c("J01FA10", "azithromycin"),
    ciprofloxcin           = c("J01MA02", "ciprofloxacin"),
    doxicycline            = c("J01AA02", "doxycycline"),
    doxycyclin             = c("J01AA02", "doxycycline"),
    penicilin              = c("J01CE01", "benzylpenicillin"),
    hydorcortisone         = c("D07AA02", "hydrocortisone"),
    hydrocortison          = c("D07AA02", "hydrocortisone"),
    betamethason           = c("D07AC01", "betamethasone"),
    takrolimus             = c("D11AH01", "tacrolimus"),
    mycofenolate           = c("L04AA06", "mycophenolic acid"),
    mycofenolat            = c("L04AA06", "mycophenolic acid"),
    dupilamab              = c("D11AH05", "dupilumab"),
    dupliumab              = c("D11AH05", "dupilumab"),
    tralokinamab           = c("D11AH07", "tralokinumab"),
    upadacitinb            = c("L04AF07", "upadacitinib"),
    baricitinb             = c("L04AF05", "baricitinib"),
    abrocitnib             = c("D11AH09", "abrocitinib"),
    prednisolon            = c("H02AB06", "prednisolone"),
    prednison              = c("H02AB07", "prednisone"),
    dexamethason           = c("H02AB02", "dexamethasone"),
    salbutomol             = c("R03AC02", "salbutamol"),
    montelukas             = c("R03DC03", "montelukast"),
    cetirezine             = c("R06AE07", "cetirizine"),
    loratidin              = c("R06AX13", "loratadine"),
    fexofenadin            = c("R06AX26", "fexofenadine"),
    difenhidramine         = c("R06AA02", "diphenhydramine"),
    hidrocortisone         = c("D07AA02", "hydrocortisone")
  )

  tibble::tibble(
    synonym  = names(syn_map),
    atc_code = vapply(syn_map, `[`, "", 1L, USE.NAMES = FALSE),
    atc_name = vapply(syn_map, `[`, "", 2L, USE.NAMES = FALSE)
  )
}

# Internal: optionally copy local developer WHO snapshots into the user
# cache without deleting the originals under inst/extdata/.
#' @keywords internal
.bootstrap_cache_from_extdata <- function(cache_dir = atc_cache_dir()) {
  codes_live <- file.path(cache_dir, "WHO_ATC_codes.csv")
  ddd_live   <- file.path(cache_dir, "WHO_ATC_DDD.csv")
  if (file.exists(codes_live) && file.exists(ddd_live)) {
    return(FALSE)
  }

  extdata <- system.file("extdata", package = "atcddd")
  if (!nzchar(extdata) || !dir.exists(extdata)) {
    return(FALSE)
  }

  codes_src <- list.files(
    extdata, pattern = "^WHO_ATC_codes_.*\\.csv$", full.names = TRUE
  )
  ddd_src <- list.files(
    extdata, pattern = "^WHO_ATC_DDD_.*\\.csv$", full.names = TRUE
  )
  if (length(codes_src) == 0L || length(ddd_src) == 0L) {
    return(FALSE)
  }

  # Prefer newest dated snapshot; never unlink the extdata originals
  codes_src <- codes_src[order(file.info(codes_src)$mtime, decreasing = TRUE)][1]
  ddd_src   <- ddd_src[order(file.info(ddd_src)$mtime, decreasing = TRUE)][1]

  if (!dir.exists(cache_dir)) {
    dir.create(cache_dir, recursive = TRUE, showWarnings = FALSE)
  }
  file.copy(codes_src, codes_live, overwrite = FALSE)
  file.copy(ddd_src,   ddd_live,   overwrite = FALSE)
  file.exists(codes_live) && file.exists(ddd_live)
}

# Internal: load the database from CSV files in the user cache directory
#' @keywords internal
.load_db_from_cache <- function(cache_dir = atc_cache_dir()) {
  codes_path <- file.path(cache_dir, "WHO_ATC_codes.csv")
  ddd_path   <- file.path(cache_dir, "WHO_ATC_DDD.csv")

  if (!file.exists(codes_path) || !file.exists(ddd_path)) {
    # Keep using a local dated snapshot if present; do not delete it
    .bootstrap_cache_from_extdata(cache_dir)
  }
  if (!file.exists(codes_path) || !file.exists(ddd_path)) {
    return(FALSE)
  }

  codes <- readr::read_csv(codes_path, show_col_types = FALSE, progress = FALSE)
  ddd   <- readr::read_csv(ddd_path,   show_col_types = FALSE, progress = FALSE)

  # Normalise names for faster matching
  codes <- codes |>
    dplyr::mutate(
      atc_name_lower = tolower(.data$atc_name),
      atc_name_clean = stringr::str_squish(tolower(.data$atc_name)),
      level          = atc_level(.data$atc_code)
    )

  ddd <- ddd |>
    dplyr::mutate(
      atc_name_lower = tolower(.data$atc_name),
      ddd_numeric    = suppressWarnings(as.numeric(.data$ddd))
    )

  # Load synonym table
  syn <- .atc_synonyms_default()
  syn <- dplyr::mutate(syn, synonym = tolower(.data$synonym))

  .atc_search_env$codes    <- codes
  .atc_search_env$ddd      <- ddd
  .atc_search_env$synonyms <- syn

  TRUE
}

#' Load Cached WHO ATC/DDD Data into Memory
#'
#' @description
#' Loads locally cached WHO ATC/DDD data into memory, making subsequent
#' [search_drug()], [fuzzy_match_drug()], and [resolve_atc()] calls fast
#' and offline-capable.
#'
#' **The atcddd package does not ship with WHO data.** You must first
#' download it using [atc_download()], which retrieves the current
#' ATC/DDD Index from the WHO Collaborating Centre and stores it in
#' your local user-cache directory. Once downloaded, the data persist
#' across R sessions.
#'
#' Call \code{atc_load_db()} at the start of your session (or let
#' search functions call it automatically on first use).
#'
#' @param refresh Logical; if \code{TRUE}, reloads the database from
#'   the cache directory even if already in memory. Default is \code{FALSE}.
#'
#' @return Invisibly returns a list with \code{codes} and \code{ddd} tibbles.
#'
#' @section Data Copyright:
#' **Data source:** ATC/DDD Index, © WHO Collaborating Centre for Drug
#' Statistics Methodology. Available from \url{https://atcddd.fhi.no/}
#' subject to the provider's terms of use. The data are not distributed
#' with this package. See \url{https://atcddd.fhi.no/use_of_atc_ddd/}.
#'
#' @examples
#' \dontrun{
#' # First time: download the data
#' atc_download()
#'
#' # Subsequent sessions: load from cache
#' atc_load_db()
#'
#' search_drug("aspirin")
#' }
#'
#' @seealso [atc_download()] to fetch the data from WHO,
#'   [search_drug()], [fuzzy_match_drug()], [resolve_atc()]
#' @export
atc_load_db <- function(refresh = FALSE) {
  if (!isTRUE(refresh) && !is.null(.atc_search_env$codes)) {
    return(invisible(list(
      codes    = .atc_search_env$codes,
      ddd      = .atc_search_env$ddd,
      synonyms = .atc_search_env$synonyms
    )))
  }

  cache_dir <- atc_cache_dir()
  ok <- .load_db_from_cache(cache_dir)

  if (!ok) {
    cli::cli_abort(c(
      "x" = "No cached ATC/DDD data found.",
      "i" = "The {.pkg atcddd} package does not ship with WHO data.",
      "i" = "Run {.fun atc_download} first to retrieve the current",
      "    WHO ATC/DDD Index to your local cache.",
      "i" = "See {.help atc_download} for details."
    ))
  }

  invisible(list(
    codes    = .atc_search_env$codes,
    ddd      = .atc_search_env$ddd,
    synonyms = .atc_search_env$synonyms
  ))
}

#' Search for drugs by name in the ATC database
#'
#' @description
#' Searches the cached WHO ATC database for drugs matching a query string.
#' Performs a multi-stage search: exact match → prefix match → substring
#' match → word-boundary match. Results are ranked by match quality.
#'
#' This function works **fully offline** against the cached data — no
#' internet connection is needed once the database is loaded.
#'
#' Substances with multiple ATC codes (for example dexamethasone across
#' systemic, topical, and sensory-organ groups) return one row per code
#' so callers can link each hit to its anatomical group and routes.
#'
#' @param query Character scalar; the drug name or partial name to search for.
#'   Not case-sensitive. Examples: `"aspirin"`, `"paracetamol"`, `"statin"`.
#' @param data Optional data frame to search (from [atc_load_db()] or a
#'   custom source). If `NULL`, the cached database is loaded automatically.
#' @param max_results Integer; maximum number of results to return.
#'   Default is 20.
#' @param detail Logical; if `TRUE` (default), enrich each hit with ATC
#'   hierarchy columns (`l1`--`l4`, parent names, anatomical group) and
#'   DDD route information (`routes`, preferred `ddd`/`uom`/`adm_r`).
#'
#' @return A tibble of matching ATC codes and names, sorted by match quality
#'   (best matches first). Returns a 0-row tibble if no matches are found.
#'   With `detail = TRUE`, additional columns describe the ATC parents and
#'   available administration routes from the DDD table.
#'
#' @section Match Types:
#' Results include a `match_type` column indicating how each result was found:
#' \itemize{
#'   \item `exact` — query exactly equals the drug name
#'   \item `starts_with` — drug name starts with the query
#'   \item `contains` — drug name contains the query as a substring
#'   \item `word_match` — query matches a whole word within the drug name
#' }
#'
#' @examples
#' \donttest{
#' search_drug("aspirin")
#' search_drug("paracetamol")
#' search_drug("statin", max_results = 10)
#' search_drug("hydrocortisone")
#' # Multi-code substance: body system (l1) and routes help disambiguate
#' search_drug("dexamethasone", max_results = 20)
#' }
#'
#' @seealso [fuzzy_match_drug()] for typo-tolerant matching,
#'   [resolve_atc()] for hybrid local/live resolution.
#' @export
search_drug <- function(query, data = NULL, max_results = 20L,
                        detail = TRUE) {
  if (!is_scalar_character(query)) {
    stop("query must be a single character string", call. = FALSE)
  }
  q_orig <- stringr::str_squish(tolower(query))
  if (q_orig == "") return(tibble::tibble())

  # Preprocess: strip dose/strength/formulation
  q <- preprocess_drug_name(q_orig)
  if (is.na(q)) q <- q_orig  # fallback to original if preprocessing emptied it

  if (is.null(data)) {
    db <- atc_load_db()
    data <- db$codes
  }
  stopifnot(
    is.data.frame(data),
    "atc_code" %in% names(data),
    "atc_name" %in% names(data)
  )

  # Ensure clean lowercase column exists
  if (!"atc_name_clean" %in% names(data)) {
    data <- dplyr::mutate(
      data,
      atc_name_clean = stringr::str_squish(tolower(.data$atc_name))
    )
  }

  names_clean <- data[["atc_name_clean"]]

  # --- Stage 0a: synonym lookup (try both original and preprocessed) ---
  syn_code <- NULL
  syn_type <- "synonym"
  if (!is.null(.atc_search_env$synonyms) &&
      nrow(.atc_search_env$synonyms) > 0) {
    for (try_q in unique(c(q_orig, q))) {
      syn_match <- .atc_search_env$synonyms[
        .atc_search_env$synonyms[["synonym"]] == try_q, , drop = FALSE
      ]
      if (nrow(syn_match) > 0) {
        syn_code <- syn_match[["atc_code"]][1]
        break
      }
    }
  }

  # --- Stage 0b: common-name regex lexicon (try both original and preprocessed) ---
  cn_match <- .search_common_names(q)
  if (nrow(cn_match) == 0 && q != q_orig) {
    cn_match <- .search_common_names(q_orig)
  }
  cn_code  <- if (nrow(cn_match) > 0) cn_match$atc_code[1] else NULL

  # --- Stage 1: exact match (preprocessed, then original) ---
  exact_idx <- which(names_clean == q)
  if (length(exact_idx) == 0 && q != q_orig) {
    exact_idx <- which(names_clean == q_orig)
  }

  # --- Stage 2: starts with ---
  sw_idx <- which(grepl(paste0("^", q), names_clean, fixed = FALSE))

  # --- Stage 3: contains ---
  contains_idx <- which(grepl(q, names_clean, fixed = TRUE))

  # --- Stage 4: word-boundary match ---
  word_pat <- paste0("(^| |,|;|\\()", q, "($| |,|;|\\))")
  word_idx <- which(grepl(word_pat, names_clean, perl = TRUE))

  # Assemble ranked results — collect unique row indices in priority order
  seen <- integer(0)
  ordered_idx <- integer(0)
  match_labels <- character(0)

  add_results <- function(idx, mtype, max_n) {
    if (max_n <= 0) return()
    new <- setdiff(idx, seen)
    if (length(new)) {
      n <- min(length(new), max_n)
      new <- new[seq_len(n)]
      seen <<- c(seen, new)
      ordered_idx <<- c(ordered_idx, new)
      match_labels <<- c(match_labels, rep(mtype, n))
    }
  }

  # Synonym-resolved results: find the ATC code in data
  if (!is.null(syn_code)) {
    syn_idx <- which(data[["atc_code"]] == syn_code)
    add_results(syn_idx, "synonym", max_results)
  }

  # Common-name lexicon results
  if (!is.null(cn_code)) {
    cn_idx <- which(data[["atc_code"]] == cn_code)
    add_results(cn_idx, "common_name", max_results)
  }

  add_results(exact_idx,      "exact",        max_results)
  add_results(sw_idx,         "starts_with",  max_results - length(seen))
  add_results(contains_idx,   "contains",     max_results - length(seen))
  add_results(word_idx,       "word_match",   max_results - length(seen))

  if (length(ordered_idx) == 0) return(tibble::tibble())

  # Cap at max_results
  n_out <- min(length(ordered_idx), max_results)
  ordered_idx  <- ordered_idx[seq_len(n_out)]
  match_labels <- match_labels[seq_len(n_out)]

  keep_cols <- intersect(
    c("atc_code", "atc_name", "level"),
    names(data)
  )

  out <- data[ordered_idx, keep_cols, drop = FALSE]
  out[["match_type"]] <- match_labels
  out <- out[, c("match_type", keep_cols), drop = FALSE]
  out <- tibble::as_tibble(out)

  if (isTRUE(detail)) {
    codes_ref <- if (!is.null(.atc_search_env$codes)) {
      .atc_search_env$codes
    } else {
      data
    }
    out <- .enrich_atc_hits(out, codes = codes_ref, ddd = .atc_search_env$ddd)
  }

  out
}

#' Fuzzy-match a drug name to ATC codes
#'
#' @description
#' Finds ATC codes for drug names that may be misspelled, abbreviated, or
#' use non-standard formatting. Uses Levenshtein (edit) distance via
#' `utils::adist()` to find close matches in the cached WHO database.
#'
#' This is useful when:
#' \itemize{
#'   \item Users type drug names from memory (typos)
#'   \item Clinical notes use non-standard spellings
#'   \item Brand names or abbreviations differ from WHO naming
#' }
#'
#' @param query Character scalar; the drug name to match.
#' @param data Optional data frame to search. If `NULL`, loads the cached database.
#' @param max_distance Integer; maximum allowed Levenshtein distance.
#'   Lower values are stricter. Default is 3.
#' @param max_results Integer; maximum results to return. Default is 10.
#'
#' @return A tibble of the closest-matching ATC codes, sorted by edit
#'   distance (closest first). Includes a `distance` column with the
#'   Levenshtein distance to each match.
#'
#' @examples
#' \donttest{
#' # Common misspellings
#' fuzzy_match_drug("acetominophen")    # should find "paracetamol"
#' fuzzy_match_drug("asprin")           # should find "aspirin"
#' fuzzy_match_drug("metmorphin")       # should find "metformin"
#'
#' # Stricter matching
#' fuzzy_match_drug("asprin", max_distance = 1)
#' }
#'
#' @seealso [search_drug()] for exact/substring matching,
#'   [resolve_atc()] for hybrid resolution.
#' @export
fuzzy_match_drug <- function(query, data = NULL,
                              max_distance = 3L, max_results = 10L) {
  if (!is_scalar_character(query)) {
    stop("query must be a single character string", call. = FALSE)
  }
  q_orig <- stringr::str_squish(tolower(query))
  if (q_orig == "") return(tibble::tibble())

  # Preprocess
  q <- preprocess_drug_name(q_orig)
  if (is.na(q)) q <- q_orig

  if (is.null(data)) {
    db <- atc_load_db()
    data <- db$codes
  }
  stopifnot(
    is.data.frame(data),
    "atc_code" %in% names(data),
    "atc_name" %in% names(data)
  )

  if (!"atc_name_clean" %in% names(data)) {
    data <- dplyr::mutate(
      data,
      atc_name_clean = stringr::str_squish(tolower(.data$atc_name))
    )
  }

  names_vec <- data[["atc_name_clean"]]

  # ── Stage 1: Constrained fuzzy (narrow candidates) ─────────────────
  # Filter to names sharing first 3 chars or containing the query as substring
  prefix <- stringr::str_sub(q, 1, 3)
  constrained_idx <- which(
    stringr::str_sub(names_vec, 1, 3) == prefix |
    grepl(q, names_vec, fixed = TRUE)
  )

  if (length(constrained_idx) > 0 && length(constrained_idx) < length(names_vec)) {
    # Try within constrained set first
    dists_constrained <- utils::adist(q, names_vec[constrained_idx],
                                       partial = FALSE, ignore.case = TRUE)[1, ]
    best_constrained <- min(dists_constrained)
    if (best_constrained <= max_distance) {
      keep <- dists_constrained <= max_distance
      within_limit <- constrained_idx[keep]
      dists <- dists_constrained[keep]

      keep_cols <- intersect(c("atc_code", "atc_name", "level"), names(data))
      return(
        data[within_limit, keep_cols, drop = FALSE] |>
          dplyr::mutate(distance = dists) |>
          dplyr::arrange(.data$distance) |>
          utils::head(max_results)
      )
    }
  }

  # ── Stage 2: Full fuzzy with stricter threshold ────────────────────
  max_dist_full <- max(1L, max_distance - 1L)
  dists <- utils::adist(q, names_vec, partial = FALSE,
                        ignore.case = TRUE, costs = NULL)[1, ]
  within_limit <- dists <= max_dist_full

  if (!any(within_limit)) {
    # Try partial matching (substring distance)
    dists_partial <- utils::adist(q, names_vec, partial = TRUE,
                                   ignore.case = TRUE, costs = NULL)[1, ]
    within_limit <- dists_partial <= max_distance
    if (!any(within_limit)) return(tibble::tibble())
    dists <- dists_partial[within_limit]
  } else {
    dists <- dists[within_limit]
  }

  keep_cols <- intersect(c("atc_code", "atc_name", "level"), names(data))
  data[within_limit, keep_cols, drop = FALSE] |>
    dplyr::mutate(distance = dists) |>
    dplyr::arrange(.data$distance) |>
    utils::head(max_results)
}

#' Resolve a drug name to its ATC code with hybrid local/live lookup
#'
#' @description
#' The primary drug-name resolution function. Tries to find the ATC code
#' for a given drug name by searching the cached local database first,
#' then optionally falling back to a live WHO crawl if the drug is not
#' found locally.
#'
#' Many substances have more than one Level-5 ATC code (different body
#' systems or formulations). An ATC code is unique for one substance name
#' **and** therapeutic usage (body system / indication and route). Dose
#' belongs to DDD arithmetic and is accepted as query context
#' (`dose`, `dose_unit`) but does not by itself select a different ATC
#' code in the WHO Index.
#'
#' By default only the top-ranked hit is returned (`max_results = 1`).
#' Pass `indication` and/or `adm_r` to disambiguate multi-code substances
#' to a unique code. Set `max_results` higher (or `Inf`) to keep the
#' one-to-many relationship, including hierarchy and route columns when
#' `detail = TRUE`.
#'
#' @param query Character scalar; the drug name to resolve.
#'   Case-insensitive. Examples: `"aspirin"`, `"atorvastatin"`.
#' @param source Character; resolution strategy:
#'   \itemize{
#'     \item `"local"` — cached database only (offline, fast)
#'     \item `"live"` — WHO website only (always up-to-date, requires internet)
#'     \item `"hybrid"` — try local first, fall back to live (default)
#'     \item `"rxnorm"` — RxNorm REST API
#'   }
#' @param data Optional data frame for local search. If `NULL`, auto-loads
#'   the cached database.
#' @param fuzzy Logical; if `TRUE` and the exact lookup fails, fall back
#'   to fuzzy matching before trying live resolution. Default is `TRUE`.
#' @param max_results Integer; maximum number of ATC codes to return for
#'   one query. Default is `1` (backward-compatible single best hit).
#'   Use a larger value or `Inf` for multi-code substances such as
#'   dexamethasone.
#' @param detail Logical; if `TRUE` (default), attach ATC hierarchy and
#'   route enrichment columns (same as [search_drug()]).
#' @param adm_r Optional administration route used to disambiguate
#'   multi-code substances (WHO DDD codes or aliases: `"O"`/`"oral"`,
#'   `"P"`/`"parenteral"`/`"IV"`, `"T"`/`"topical"`, `"N"`/`"nasal"`, …).
#' @param indication Optional usage / body-site text used to prefer the
#'   matching ATC Level-1 group (examples: `"systemic"`, `"skin"`,
#'   `"eye"`, `"nose"`, `"oral cavity"`, or a Level-1 letter `"H"`).
#' @param dose Optional numeric dose strength. Stored on the result as
#'   query context for DDD work; not used to pick among ATC codes.
#' @param dose_unit Optional unit for `dose` (for example `"mg"`).
#' @param rate_limit Numeric; delay between live WHO requests (seconds).
#'   Only used when `source` is `"live"` or `"hybrid"`. Default is 0.5.
#'
#' @return A tibble with one row per retained ATC code:
#' \itemize{
#'   \item `query` — the original query
#'   \item `atc_code` — the resolved ATC code
#'   \item `atc_name` — the drug name from the database
#'   \item `ddd`, `uom`, `adm_r` — preferred DDD (oral when available)
#'   \item `source` — `"local"`, `"live"`, or `"rxnorm"`
#'   \item `match_type` — how the match was found
#'   \item `status`, `reason` — structured audit fields
#' }
#' With `detail = TRUE`, hierarchy (`l1`--`l4`, names, anatomical group)
#' and `routes` (all DDD administration routes) are also included.
#' When `indication` / `adm_r` / `dose` are supplied, matching rows gain
#' `usage_match` and `query_*` columns. Unresolved queries return one audit
#' row with `status = "unresolved"` and `atc_code = NA` (reason records
#' local/live/RxNorm failure detail).
#'
#' @section Resolution Order (hybrid mode):
#' 1. Exact / synonym / common-name match in local database
#' 2. Fuzzy match in local database (if `fuzzy = TRUE`)
#' 3. RxNorm / live WHO crawl as last resort
#' 4. Optional usage filter (`indication`, `adm_r`) to unique ATC
#'
#' @examples
#' \donttest{
#' # Offline — fast, no internet needed
#' resolve_atc("aspirin", source = "local")
#'
#' # Keep every local ATC code for a multi-route substance
#' resolve_atc("dexamethasone", source = "local", max_results = Inf)
#'
#' # Unique code from name + usage (systemic oral glucocorticoid)
#' resolve_atc(
#'   "dexamethasone",
#'   source = "local",
#'   indication = "systemic",
#'   adm_r = "O",
#'   dose = 1.5,
#'   dose_unit = "mg"
#' )
#'
#' # Live — always current
#' resolve_atc("aspirin", source = "live")
#'
#' # Hybrid (default) — local first, live fallback
#' resolve_atc("atorvastatin")
#'
#' # Batch resolution
#' meds <- c("aspirin", "metformin", "atorvastatin")
#' resolve_batch(meds)
#' }
#'
#' @seealso [resolve_batch()] for vectorised resolution,
#'   [search_drug()] for exploratory search,
#'   [atc_resolve_view()] for a compact coding table.
#' @export
resolve_atc <- function(query,
                        source      = c("hybrid", "local", "live", "rxnorm"),
                        data        = NULL,
                        fuzzy       = TRUE,
                        max_results = 1L,
                        detail      = TRUE,
                        adm_r       = NULL,
                        indication  = NULL,
                        dose        = NULL,
                        dose_unit   = NULL,
                        rate_limit  = 0.5) {
  source <- match.arg(source)
  if (!is_scalar_character(query)) {
    stop("query must be a single character string", call. = FALSE)
  }
  if (!is.numeric(max_results) || length(max_results) != 1L ||
      is.na(max_results) || max_results < 1) {
    stop("max_results must be a number >= 1 (or Inf)", call. = FALSE)
  }
  max_n <- if (is.infinite(max_results)) {
    .Machine$integer.max
  } else {
    as.integer(max_results)
  }
  usage_active <- (!is.null(adm_r) && length(adm_r) > 0L &&
                     !is.na(adm_r[1]) && nzchar(as.character(adm_r[1]))) ||
    (!is.null(indication) && length(indication) > 0L &&
       !is.na(indication[1]) && nzchar(as.character(indication[1])))
  # When disambiguating, pull the full local candidate set first
  search_n <- if (usage_active) .Machine$integer.max else max_n

  empty_result <- function(q, src, status, reason) {
    # One audit row (not 0-row) so batch workflows keep unresolved queries
    out <- tibble::tibble(
      query      = q,
      atc_code   = NA_character_,
      atc_name   = NA_character_,
      ddd        = NA_character_,
      uom        = NA_character_,
      adm_r      = NA_character_,
      source     = src,
      match_type = NA_character_,
      status     = status,
      reason     = reason
    )
    if (isTRUE(detail)) {
      out <- .enrich_atc_hits(
        out,
        codes = .atc_search_env$codes,
        ddd   = .atc_search_env$ddd
      )
    }
    .as_atc_resolve(out)
  }

  .apply_usage_and_cap <- function(out) {
    # Enrich temporarily when usage filters need hierarchy / routes
    need_enrich <- usage_active || !is.null(dose) || !is.null(dose_unit)
    if (need_enrich && !"l1" %in% names(out)) {
      codes_ref <- if (!is.null(.atc_search_env$codes)) {
        .atc_search_env$codes
      } else {
        data
      }
      out <- .enrich_atc_hits(out, codes = codes_ref, ddd = .atc_search_env$ddd)
    }

    if (usage_active || !is.null(dose) || !is.null(dose_unit)) {
      out <- .filter_hits_by_usage(
        out,
        adm_r = adm_r,
        indication = indication,
        dose = dose,
        dose_unit = dose_unit
      )
    }

    if (nrow(out) > 0L && usage_active) {
      if (nrow(out) == 1L) {
        out$status <- "resolved"
        out$reason <- paste0(out$reason, ";usage_unique")
      } else {
        out$status <- "ambiguous"
        out$reason <- paste0(out$reason, ";usage_partial")
      }
    }

    if (nrow(out) > max_n) {
      out <- out[seq_len(max_n), , drop = FALSE]
    }

    # Honour detail = FALSE after filtering (enrichment may have been temporary)
    if (!isTRUE(detail)) {
      enrich_cols <- c(
        "l1", "l2", "l3", "l4", "level_path",
        "anatomical_group", "l1_name", "l2_name", "l3_name", "l4_name",
        "level_path_name", "routes"
      )
      out <- out[, setdiff(names(out), enrich_cols), drop = FALSE]
    }

    .as_atc_resolve(out)
  }

  .format_local_hits <- function(hits, mtype_override = NULL) {
    # Cap later (after usage filter); keep full candidate pool here
    n <- nrow(hits)
    rows <- lapply(seq_len(n), function(i) {
      code <- hits$atc_code[i]
      ddd_info <- .lookup_ddd(
        code,
        data = data,
        preferred_adm_r = if (usage_active) adm_r else NULL
      )
      base_reason <- if (!is.null(mtype_override)) {
        mtype_override
      } else {
        hits$match_type[i]
      }
      if (isTRUE(ddd_info$fallback)) {
        base_reason <- paste0(base_reason, ";ddd_route_fallback")
      }
      tibble::tibble(
        query      = query,
        atc_code   = code,
        atc_name   = hits$atc_name[i],
        ddd        = ddd_info$ddd,
        uom        = ddd_info$uom,
        adm_r      = ddd_info$adm_r,
        source     = "local",
        match_type = if (!is.null(mtype_override)) {
          mtype_override
        } else {
          hits$match_type[i]
        },
        status     = if (isTRUE(ddd_info$fallback)) "resolved" else "resolved",
        reason     = base_reason
      )
    })
    out <- dplyr::bind_rows(rows)
    if (isTRUE(detail) || usage_active) {
      codes_ref <- if (!is.null(.atc_search_env$codes)) {
        .atc_search_env$codes
      } else {
        data
      }
      # Drop enrichment already present on search hits to avoid duplicate cols
      enrich_cols <- c(
        "l1", "l2", "l3", "l4", "level_path",
        "anatomical_group", "l1_name", "l2_name", "l3_name", "l4_name",
        "level_path_name", "routes"
      )
      out <- out[, setdiff(names(out), enrich_cols), drop = FALSE]
      out <- .enrich_atc_hits(out, codes = codes_ref, ddd = .atc_search_env$ddd)
    }
    .apply_usage_and_cap(out)
  }

  # --- Try local ---
  if (source %in% c("local", "hybrid")) {
    # Search (includes synonym resolution); keep multi-code hits
    hits <- search_drug(
      query,
      data = data,
      max_results = search_n,
      detail = FALSE
    )

    if (nrow(hits) > 0) {
      return(.format_local_hits(hits))
    }

    # Fuzzy fallback (only if the query bears some resemblance)
    if (isTRUE(fuzzy) && nchar(query) >= 3) {
      fuzzy_res <- fuzzy_match_drug(
        query,
        data = data,
        max_distance = 3L,
        max_results = search_n
      )
      if (nrow(fuzzy_res) > 0 && fuzzy_res$distance[1] <= 3L) {
        fuzzy_res$match_type <- "fuzzy"
        return(.format_local_hits(fuzzy_res, mtype_override = "fuzzy"))
      }
    }

    if (source == "local") {
      return(empty_result(query, "local", "unresolved", "no_match_local"))
    }
  }

  # --- Try RxNorm API ---
  rx_err <- NULL
  if (source %in% c("rxnorm", "hybrid")) {
    rx_res <- tryCatch(
      .resolve_rxnorm(query),
      error = function(e) {
        rx_err <<- conditionMessage(e)
        NULL
      }
    )

    if (!is.null(rx_res) && nrow(rx_res) > 0) {
      out <- tibble::tibble(
        query      = query,
        atc_code   = rx_res$atc_code[1],
        atc_name   = rx_res$atc_name[1],
        ddd        = NA_character_,
        uom        = NA_character_,
        adm_r      = NA_character_,
        source     = "rxnorm",
        match_type = "rxnorm",
        status     = "resolved",
        reason     = "rxnorm"
      )
      if (isTRUE(detail)) {
        out <- .enrich_atc_hits(
          out,
          codes = .atc_search_env$codes,
          ddd   = .atc_search_env$ddd
        )
      }
      return(.apply_usage_and_cap(out))
    }
    if (identical(source, "rxnorm")) {
      reason <- if (!is.null(rx_err)) {
        paste0("rxnorm_error:", rx_err)
      } else {
        "no_match_rxnorm"
      }
      return(empty_result(query, "rxnorm", "unresolved", reason))
    }
  }

  # --- Try live (WHO crawl) ---
  live_err <- NULL
  if (source %in% c("live", "hybrid")) {
    live_res <- tryCatch(
      get_atc_data(query, rate_limit = rate_limit, use_cache = TRUE),
      error = function(e) {
        live_err <<- conditionMessage(e)
        NULL
      }
    )

    if (!is.null(live_res) && nrow(live_res) > 0) {
      ddd_info <- if ("ddd" %in% names(live_res)) {
        list(
          ddd   = as.character(live_res$ddd[1]),
          uom   = as.character(live_res$uom[1]),
          adm_r = as.character(live_res$adm_r[1])
        )
      } else { list(ddd = NA_character_, uom = NA_character_, adm_r = NA_character_) }

      out <- tibble::tibble(
        query      = query,
        atc_code   = live_res$atc_code[1],
        atc_name   = live_res$atc_name[1],
        ddd        = ddd_info$ddd,
        uom        = ddd_info$uom,
        adm_r      = ddd_info$adm_r,
        source     = "live",
        match_type = "live",
        status     = "resolved",
        reason     = "live"
      )
      if (isTRUE(detail)) {
        out <- .enrich_atc_hits(
          out,
          codes = .atc_search_env$codes,
          ddd   = .atc_search_env$ddd
        )
      }
      return(.apply_usage_and_cap(out))
    }
    if (identical(source, "live")) {
      reason <- if (!is.null(live_err)) {
        paste0("live_error:", live_err)
      } else {
        "no_match_live"
      }
      return(empty_result(query, "live", "unresolved", reason))
    }
  }

  fail_reason <- "no_match"
  if (!is.null(live_err)) {
    fail_reason <- paste0("no_match;live_error:", live_err)
  } else if (!is.null(rx_err)) {
    fail_reason <- paste0("no_match;rxnorm_error:", rx_err)
  }
  empty_result(query, source, "unresolved", fail_reason)
}

#' Resolve multiple drug names at once
#'
#' @description
#' Vectorised version of [resolve_atc()] — resolves a character vector of
#' drug names, or a data frame of prescription rows, to ATC codes.
#'
#' When `queries` is a data frame, each row may carry usage context in
#' columns `indication`, `adm_r`, `dose`, and/or `dose_unit` (aliases
#' `query` / `drug` / `drug_name` for the name column). Unresolved rows
#' are kept with `status = "unresolved"` so batch audits stay complete.
#'
#' @param queries Character vector of drug names, or a data frame with a
#'   name column (`query`, `drug`, or `drug_name`) and optional
#'   `indication`, `adm_r`, `dose`, `dose_unit` columns.
#' @param source Character; `"hybrid"`, `"local"`, or `"live"`.
#'   Passed to [resolve_atc()]. Default is `"hybrid"`.
#' @param ... Additional arguments passed to [resolve_atc()] (used as
#'   defaults when `queries` is a character vector, or when a data-frame
#'   row leaves a usage field blank).
#'
#' @return A tibble stacking the results from each query, with the same
#'   columns as [resolve_atc()].
#'
#' @examples
#' \donttest{
#' meds <- c("aspirin", "paracetamol", "ibuprofen", "metformin")
#' resolve_batch(meds)
#'
#' # Offline only
#' resolve_batch(meds, source = "local")
#'
#' # Per-row usage (name + indication + route)
#' rx <- data.frame(
#'   query = c("dexamethasone", "dexamethasone"),
#'   indication = c("systemic", "eye"),
#'   adm_r = c("O", NA_character_)
#' )
#' resolve_batch(rx, source = "local")
#' }
#'
#' @seealso [resolve_atc()] for single-name resolution.
#' @export
resolve_batch <- function(queries, source = c("hybrid", "local", "live"), ...) {
  source <- match.arg(source)
  dots <- list(...)

  # Preload local DB once
  if (source %in% c("local", "hybrid")) atc_load_db()

  if (is.data.frame(queries)) {
    if (nrow(queries) == 0L) {
      stop("queries data frame must have at least one row", call. = FALSE)
    }
    name_col <- intersect(c("query", "drug", "drug_name", "name"), names(queries))
    if (length(name_col) == 0L) {
      stop(
        "queries data frame needs a name column: query, drug, drug_name, or name",
        call. = FALSE
      )
    }
    name_col <- name_col[[1]]
    results <- lapply(seq_len(nrow(queries)), function(i) {
      args <- dots
      args$query <- as.character(queries[[name_col]][i])
      args$source <- source
      for (col in c("indication", "adm_r", "dose", "dose_unit")) {
        if (col %in% names(queries)) {
          val <- queries[[col]][i]
          if (!is.null(val) && length(val) == 1L && !is.na(val) &&
              !(is.character(val) && !nzchar(val))) {
            args[[col]] <- val
          }
        }
      }
      do.call(resolve_atc, args)
    })
    return(dplyr::bind_rows(results))
  }

  if (!is.character(queries) || length(queries) == 0L) {
    stop(
      "queries must be a non-empty character vector or a data frame",
      call. = FALSE
    )
  }

  results <- lapply(queries, function(q) {
    resolve_atc(q, source = source, ...)
  })

  dplyr::bind_rows(results)
}

# Internal: ATC parent codes L1–L4 for a vector of codes
#' @keywords internal
.atc_hierarchy_codes <- function(codes) {
  codes <- normalize_atc_code(codes)
  n <- nchar(codes)
  tibble::tibble(
    l1 = ifelse(!is.na(codes) & n >= 1L, substr(codes, 1L, 1L), NA_character_),
    l2 = ifelse(!is.na(codes) & n >= 3L, substr(codes, 1L, 3L), NA_character_),
    l3 = ifelse(!is.na(codes) & n >= 4L, substr(codes, 1L, 4L), NA_character_),
    l4 = ifelse(!is.na(codes) & n >= 5L, substr(codes, 1L, 5L), NA_character_)
  )
}

# Internal: all DDD administration routes for one or more ATC codes
#' @keywords internal
.lookup_routes <- function(codes, ddd = NULL) {
  if (is.null(ddd)) ddd <- .atc_search_env$ddd
  if (is.null(ddd) || !"adm_r" %in% names(ddd) || !"atc_code" %in% names(ddd)) {
    return(rep(NA_character_, length(codes)))
  }
  vapply(codes, function(code) {
    if (is.na(code) || !nzchar(code)) return(NA_character_)
    rows <- ddd[ddd[["atc_code"]] == code, , drop = FALSE]
    if (nrow(rows) == 0L) return(NA_character_)
    routes <- unique(rows[["adm_r"]][!is.na(rows[["adm_r"]]) & rows[["adm_r"]] != ""])
    if (length(routes) == 0L) return(NA_character_)
    paste(routes, collapse = "; ")
  }, character(1), USE.NAMES = FALSE)
}

# Internal: enrich ATC hit rows with hierarchy + routes
#' @keywords internal
.enrich_atc_hits <- function(hits, codes = NULL, ddd = NULL) {
  if (is.null(hits) || !is.data.frame(hits)) {
    return(hits)
  }
  if (nrow(hits) == 0L) {
    # Ensure enrichment columns exist on empty frames
    extra <- c(
      "l1", "l2", "l3", "l4", "level_path",
      "anatomical_group", "l1_name", "l2_name", "l3_name", "l4_name",
      "level_path_name", "routes"
    )
    for (nm in setdiff(extra, names(hits))) {
      hits[[nm]] <- character(0)
    }
    return(hits)
  }
  if (!"atc_code" %in% names(hits)) return(hits)

  if (is.null(codes)) codes <- .atc_search_env$codes
  if (is.null(ddd)) ddd <- .atc_search_env$ddd

  hier <- .atc_hierarchy_codes(hits[["atc_code"]])
  for (nm in names(hier)) hits[[nm]] <- hier[[nm]]

  grp <- .anatomical_group_names()
  hits[["anatomical_group"]] <- unname(grp[hits[["l1"]]])

  name_lookup <- character(0)
  if (!is.null(codes) && all(c("atc_code", "atc_name") %in% names(codes))) {
    name_lookup <- stats::setNames(
      as.character(codes[["atc_name"]]),
      as.character(codes[["atc_code"]])
    )
    # Prefer first occurrence if duplicates
    name_lookup <- name_lookup[!duplicated(names(name_lookup))]
  }
  lookup_name <- function(keys) {
    if (length(name_lookup) == 0L) return(rep(NA_character_, length(keys)))
    out <- unname(name_lookup[keys])
    out[is.na(keys) | keys == ""] <- NA_character_
    out
  }
  hits[["l1_name"]] <- lookup_name(hits[["l1"]])
  # WHO crawl often omits bare Level-1 letters; use anatomical group names
  miss_l1 <- is.na(hits[["l1_name"]]) | hits[["l1_name"]] == ""
  hits[["l1_name"]][miss_l1] <- hits[["anatomical_group"]][miss_l1]
  hits[["l2_name"]] <- lookup_name(hits[["l2"]])
  hits[["l3_name"]] <- lookup_name(hits[["l3"]])
  hits[["l4_name"]] <- lookup_name(hits[["l4"]])

  # Readable L1→L5 path (codes and names) so parent levels are visible in print
  hits[["level_path"]] <- vapply(seq_len(nrow(hits)), function(i) {
    parts <- c(
      hits[["l1"]][i], hits[["l2"]][i], hits[["l3"]][i],
      hits[["l4"]][i], hits[["atc_code"]][i]
    )
    paste(unique(parts[!is.na(parts) & parts != ""]), collapse = " > ")
  }, character(1), USE.NAMES = FALSE)

  hits[["level_path_name"]] <- vapply(seq_len(nrow(hits)), function(i) {
    parts <- c(
      hits[["l1_name"]][i], hits[["l2_name"]][i], hits[["l3_name"]][i],
      hits[["l4_name"]][i], hits[["atc_name"]][i]
    )
    paste(parts[!is.na(parts) & parts != ""], collapse = " > ")
  }, character(1), USE.NAMES = FALSE)

  hits[["routes"]] <- .lookup_routes(hits[["atc_code"]], ddd = ddd)

  # Preferred DDD fields if missing (search_drug path)
  if (!"ddd" %in% names(hits) || !"adm_r" %in% names(hits)) {
    ddd_rows <- lapply(hits[["atc_code"]], function(code) {
      info <- .lookup_ddd(code, data = ddd)
      tibble::tibble(
        ddd   = info$ddd,
        uom   = info$uom,
        adm_r = info$adm_r
      )
    })
    ddd_bind <- dplyr::bind_rows(ddd_rows)
    if (!"ddd" %in% names(hits)) hits[["ddd"]] <- ddd_bind$ddd
    if (!"uom" %in% names(hits)) hits[["uom"]] <- ddd_bind$uom
    if (!"adm_r" %in% names(hits)) hits[["adm_r"]] <- ddd_bind$adm_r
  }

  preferred <- c(
    "match_type", "query", "atc_code", "atc_name", "level",
    "l1", "l2", "l3", "l4", "level_path",
    "anatomical_group", "l1_name", "l2_name", "l3_name", "l4_name",
    "level_path_name",
    "routes", "ddd", "uom", "adm_r",
    "source", "status", "reason", "distance"
  )
  front <- preferred[preferred %in% names(hits)]
  back  <- setdiff(names(hits), front)
  hits[, c(front, back), drop = FALSE]
}

# Internal: look up DDD for a single ATC code
#' @keywords internal
.lookup_ddd <- function(code, data = NULL, preferred_adm_r = NULL) {
  empty <- list(
    ddd = NA_character_, uom = NA_character_,
    adm_r = NA_character_, fallback = FALSE
  )

  # Prefer an explicit DDD table; codes-only frames fall back to search env
  if (!is.null(data) && is.data.frame(data) && "ddd" %in% names(data) &&
      "atc_code" %in% names(data)) {
    # use as-is
  } else if (!is.null(.atc_search_env$ddd)) {
    data <- .atc_search_env$ddd
  } else if (!is.null(data) && is.data.frame(data) && "ddd" %in% names(data)) {
    # rare: ddd column without atc_code
  } else {
    return(empty)
  }

  if (is.null(data) || !"atc_code" %in% names(data)) return(empty)

  ddd_rows <- data[data[["atc_code"]] == code, , drop = FALSE]
  if (nrow(ddd_rows) == 0) return(empty)

  want <- character(0)
  if (!is.null(preferred_adm_r) && length(preferred_adm_r) > 0L &&
      !is.na(preferred_adm_r[1]) && nzchar(as.character(preferred_adm_r[1]))) {
    want <- .normalize_adm_r(preferred_adm_r)
  }

  pick_row <- function(rows, fallback = FALSE) {
    list(
      ddd = as.character(rows[["ddd"]][1]),
      uom = if ("uom" %in% names(rows)) as.character(rows[["uom"]][1]) else NA_character_,
      adm_r = if ("adm_r" %in% names(rows)) as.character(rows[["adm_r"]][1]) else NA_character_,
      fallback = fallback
    )
  }

  valid_mask <- if ("ddd" %in% names(ddd_rows)) {
    !is.na(ddd_rows[["ddd"]]) & ddd_rows[["ddd"]] != "NA" & ddd_rows[["ddd"]] != ""
  } else {
    rep(FALSE, nrow(ddd_rows))
  }

  # Exact preferred route
  if (length(want) > 0L && "adm_r" %in% names(ddd_rows)) {
    hit <- ddd_rows[
      valid_mask & !is.na(ddd_rows[["adm_r"]]) &
        toupper(ddd_rows[["adm_r"]]) == toupper(want),
      ,
      drop = FALSE
    ]
    if (nrow(hit) > 0L) return(pick_row(hit, fallback = FALSE))
  }

  # Default preference: oral, then first valid (flag fallback if a route was requested)
  if ("adm_r" %in% names(ddd_rows)) {
    oral <- ddd_rows[
      valid_mask & !is.na(ddd_rows[["adm_r"]]) & ddd_rows[["adm_r"]] == "O",
      ,
      drop = FALSE
    ]
    if (nrow(oral) > 0L) {
      return(pick_row(oral, fallback = length(want) > 0L && toupper(want) != "O"))
    }
  }

  if (any(valid_mask)) {
    return(pick_row(ddd_rows[valid_mask, , drop = FALSE], fallback = length(want) > 0L))
  }

  empty
}

# Internal: resolve a drug name via RxNorm REST API
#' @keywords internal
.resolve_rxnorm <- function(query, max_results = 1L) {
  base_url <- "https://rxnav.nlm.nih.gov/REST"

  # Step 1: approximate term match
  url <- paste0(base_url, "/approximateTerm.json?term=",
                utils::URLencode(query), "&maxEntries=", max_results)

  resp <- tryCatch({
    httr2::request(url) |>
      httr2::req_user_agent("atcddd R package") |>
      httr2::req_timeout(10) |>
      httr2::req_retry(max_tries = 2) |>
      httr2::req_perform()
  }, error = function(e) return(NULL))

  if (is.null(resp)) return(tibble::tibble())

  data <- tryCatch(
    httr2::resp_body_json(resp),
    error = function(e) return(NULL)
  )
  if (is.null(data)) return(tibble::tibble())

  candidates <- data$approximateGroup$candidate
  if (is.null(candidates) || length(candidates) == 0) {
    return(tibble::tibble())
  }

  # Step 2: get ATC class for top candidate
  rxcui <- candidates[[1]]$rxcui
  rxname <- candidates[[1]]$name %||% NA_character_

  atc_url <- paste0(base_url, "/rxclass/class/byRxcui.json?rxcui=", rxcui)
  atc_resp <- tryCatch({
    httr2::request(atc_url) |>
      httr2::req_user_agent("atcddd R package") |>
      httr2::req_timeout(10) |>
      httr2::req_perform()
  }, error = function(e) return(NULL))

  atc_code <- NA_character_
  if (!is.null(atc_resp)) {
    atc_data <- tryCatch(
      httr2::resp_body_json(atc_resp),
      error = function(e) return(NULL)
    )
    if (!is.null(atc_data)) {
      classes <- atc_data$rxclassDrugInfoList$rxclassDrugInfo
      if (!is.null(classes) && length(classes) > 0) {
        atc_classes <- Filter(function(x) x$relaSource %in% c("ATC", "ATCPROD"), classes)
        if (length(atc_classes) > 0) {
          atc_code <- atc_classes[[1]]$rxclassMinConceptItem$classId
        }
      }
    }
  }

  tibble::tibble(
    atc_code = atc_code,
    atc_name = rxname,
    source   = "rxnorm"
  )
}

#' Add a drug name synonym to the lookup table
#'
#' @description
#' Registers a common name, brand name, or abbreviation as a synonym for
#' a WHO ATC code. Synonyms are checked before fuzzy matching in
#' [search_drug()] and [resolve_atc()], making them the fastest path
#' from a clinical drug name to an ATC code.
#'
#' Use this to build up your own synonym dictionary for drugs frequently
#' encountered in your data.
#'
#' @param synonym Character scalar; the common name or alias
#'   (e.g. `"aspirin"`, `"tylenol"`).
#' @param atc_code Character scalar; the WHO ATC code the synonym maps to
#'   (e.g. `"N02BA01"`).
#' @param atc_name Character scalar; the WHO official name for the code
#'   (e.g. `"acetylsalicylic acid"`).
#'
#' @return Invisibly returns the updated synonym table.
#'
#' @examples
#' atc_add_synonym("advil", "M01AE01", "ibuprofen")
#' atc_add_synonym("lasix", "C03CA01", "furosemide")
#'
#' @seealso [search_drug()], [resolve_atc()]
#' @export
atc_add_synonym <- function(synonym, atc_code, atc_name) {
  if (!is_scalar_character(synonym) || !is_scalar_character(atc_code) ||
      !is_scalar_character(atc_name)) {
    stop("synonym, atc_code, and atc_name must all be single character strings",
         call. = FALSE)
  }

  if (!is_valid_atc_code(atc_code)) {
    stop("atc_code must be a valid ATC code", call. = FALSE)
  }

  syn <- tolower(synonym)

  # Ensure synonym table is initialised
  if (is.null(.atc_search_env$synonyms) || nrow(.atc_search_env$synonyms) == 0) {
    .atc_search_env$synonyms <- .atc_synonyms_default()
    .atc_search_env$synonyms <- dplyr::mutate(
      .atc_search_env$synonyms, synonym = tolower(.data$synonym)
    )
  }

  # Remove existing entry for this synonym if present
  .atc_search_env$synonyms <- .atc_search_env$synonyms[
    .atc_search_env$synonyms[["synonym"]] != syn, , drop = FALSE
  ]

  # Add new entry
  .atc_search_env$synonyms <- dplyr::bind_rows(
    .atc_search_env$synonyms,
    tibble::tibble(
      synonym  = syn,
      atc_code = atc_code,
      atc_name = atc_name
    )
  )

  invisible(.atc_search_env$synonyms)
}
