# README publication plots for atcddd — scifig / Nature house style.
# White panel, L-shaped axes, role-named colours. PNG only (no per-figure PDF).
#
# Run from the package root:
#   "C:/Program Files/R/R-4.6.1/bin/Rscript.exe" man/figures/generate_readme_plots.R

suppressPackageStartupMessages({
  library(ggplot2)
  library(dplyr)
  library(tidyr)
  library(scales)
})

.args <- commandArgs(trailingOnly = FALSE)
.file_arg <- sub("^--file=", "", grep("^--file=", .args, value = TRUE))
if (length(.file_arg) == 1L && nzchar(.file_arg)) {
  # Script lives in <pkg>/man/figures/
  pkg_root <- normalizePath(file.path(dirname(.file_arg), "..", ".."),
                            winslash = "/", mustWork = TRUE)
} else {
  pkg_root <- normalizePath(getwd(), winslash = "/", mustWork = TRUE)
}
if (!file.exists(file.path(pkg_root, "DESCRIPTION"))) {
  stop("Run from the atcddd package root, or via Rscript on this file. DESCRIPTION not found at: ",
       pkg_root, call. = FALSE)
}
setwd(pkg_root)

# scifig helpers (set SCIFIG_SKILL to the scifig-journal-figures directory)
skill <- Sys.getenv("SCIFIG_SKILL", unset = "")
if (!nzchar(skill) || !dir.exists(skill)) {
  stop("Set SCIFIG_SKILL to the scifig-journal-figures directory before running.",
       call. = FALSE)
}
source(file.path(skill, "R", "scifig_agent.R"))
scifig_library()

J <- "nature"
outdir <- file.path(pkg_root, "man", "figures")
qa_dir <- file.path(pkg_root, "_scifig_tmp", "readme_plots")
dir.create(qa_dir, recursive = TRUE, showWarnings = FALSE)

# ── Package + WHO data ─────────────────────────────────────────────
devtools::load_all(pkg_root, quiet = TRUE)

cache_dir <- rappdirs::user_cache_dir("atcddd")
codes_csv <- file.path(cache_dir, "WHO_ATC_codes.csv")
ddd_csv   <- file.path(cache_dir, "WHO_ATC_DDD.csv")

if (!file.exists(codes_csv) || !file.exists(ddd_csv)) {
  extdata <- file.path(pkg_root, "inst", "extdata")
  local_codes <- list.files(extdata, pattern = "^WHO_ATC_codes.*\\.csv$", full.names = TRUE)
  local_ddd   <- list.files(extdata, pattern = "^WHO_ATC_DDD.*\\.csv$", full.names = TRUE)
  if (length(local_codes) && length(local_ddd)) {
    codes_csv <- local_codes[[1]]
    ddd_csv   <- local_ddd[[1]]
  }
}

stopifnot(
  "WHO codes CSV not found in cache or inst/extdata (local only)" = file.exists(codes_csv),
  "WHO DDD CSV not found in cache or inst/extdata (local only)" = file.exists(ddd_csv)
)

ddd <- readr::read_csv(ddd_csv, show_col_types = FALSE)
cod <- readr::read_csv(codes_csv, show_col_types = FALSE)

# NPG palette (scifig "npg"): coral, teal, navy, sky, peach, slate, mint, red, brown, tan.
# A different family from the house blue ramp.
npg <- scifig_colours(10, journal = J, palette = "npg")
col_main    <- npg[[2]]   # teal
col_sec     <- npg[[4]]   # sky
col_red     <- npg[[1]]   # coral
col_teal    <- npg[[7]]   # mint
col_violet  <- npg[[5]]   # peach
col_green   <- npg[[3]]   # navy
col_neutral <- "#E6E6E6"
col_red2    <- npg[[9]]   # brown
col_green3  <- npg[[6]]   # slate

# Sequential fills: pale mint → teal (counts). Heatmap: pale → peach → coral.
seq_blue <- grDevices::colorRampPalette(c("#E7F6F2", col_teal, col_main))(100)
seq_heat <- grDevices::colorRampPalette(c("#F7F4F2", col_violet, col_red))(100)

# Categorical routes — role-named where meaning is clear; palette after that
route_palette <- c(
  "Oral"        = col_main,
  "Parenteral"  = col_red,
  "Rectal"      = col_violet,
  "Sublingual"  = col_sec,
  "Transdermal" = col_teal,
  "Inhalation"  = col_green,
  "Nasal"       = col_red2,
  "Vaginal"     = col_green3,
  "Implant"     = col_neutral
)

grp_names <- c(
  A = "Alimentary tract", B = "Blood", C = "Cardiovascular",
  D = "Dermatologicals", G = "Genito-urinary", H = "Hormonal",
  J = "Anti-infectives", L = "Anti-neoplastic", M = "Musculo-skeletal",
  N = "Nervous system", P = "Anti-parasitic", R = "Respiratory",
  S = "Sensory organs", V = "Various"
)

theme_readme <- function(base_size = NULL) {
  # Nature figure text window is 5–7 pt; keep titles inside the ceiling.
  scifig_pub_theme(J, base_font_pt = base_size) +
    theme(
      plot.title    = element_text(face = "bold", hjust = 0.5, size = rel(1.0)),
      plot.subtitle = element_text(hjust = 0.5, colour = "grey40", size = rel(0.9)),
      plot.caption  = element_text(hjust = 1, colour = "grey50", size = rel(0.8)),
      legend.position = "bottom"
    )
}

save_readme <- function(plot, name, claim, width_mm, height_mm,
                        panel_type = "bar", mapping = list(x = "x", y = "y"),
                        also = character(0)) {
  stem <- file.path(qa_dir, name)
  out <- scifig_save(
    plot, stem,
    journal = J,
    width_mm = width_mm,
    height_mm = height_mm,
    formats = "png",
    dpi = 300,
    claim = claim,
    panels = list(list(type = panel_type, mapping = mapping, options = list(), panels = 1L)),
    strict = FALSE,
    gates = TRUE
  )
  dest <- file.path(outdir, paste0(name, ".png"))
  file.copy(paste0(stem, ".png"), dest, overwrite = TRUE)
  for (alt in also) {
    file.copy(dest, file.path(outdir, paste0(alt, ".png")), overwrite = TRUE)
  }
  message(sprintf("Wrote %s [%s]", basename(dest), out$verdict))
  invisible(out)
}

# ═══════════════════════════════════════════════════════════════════
# PLOT 1 — DDD coverage by anatomical group
# Claim: DDD assignment rates differ across anatomical groups.
# ═══════════════════════════════════════════════════════════════════
ddd_group <- ddd %>%
  mutate(group = substr(atc_code, 1, 1)) %>%
  group_by(group) %>%
  summarise(
    total    = n_distinct(atc_code),
    with_ddd = n_distinct(atc_code[!is.na(ddd) & ddd != "NA"]),
    .groups  = "drop"
  ) %>%
  mutate(
    pct        = round(100 * with_ddd / total, 1),
    group_name = grp_names[group]
  )

p1 <- ddd_group %>%
  ggplot(aes(x = reorder(group_name, pct), y = pct)) +
  geom_col(aes(fill = pct), width = 0.72) +
  geom_text(aes(label = paste0(pct, "%")),
            hjust = -0.15, size = 2.8, colour = "grey20") +
  scale_fill_gradientn(colours = seq_blue, guide = "none") +
  scale_y_continuous(limits = c(0, 115), expand = c(0, 0),
                     breaks = seq(0, 100, 20)) +
  coord_flip() +
  labs(
    title    = "How many drugs have a Defined Daily Dose?",
    subtitle = "Percentage of Level-5 substances with an assigned DDD, by anatomical group",
    x = NULL, y = "Drugs with DDD (%)",
    caption = "Data: WHO ATC/DDD Index (user cache; not redistributed)"
  ) +
  theme_readme() +
  theme(legend.position = "none")

r1 <- save_readme(
  p1, "readme-ddd-coverage",
  claim = "DDD assignment rates differ across anatomical groups.",
  width_mm = 183, height_mm = 120,
  also = "readme-ddd-coverage-v2"
)

# ═══════════════════════════════════════════════════════════════════
# PLOT 2 — ATC hierarchy fan-out by level
# Claim: ATC codes expand from few anatomical groups to many substances.
# ═══════════════════════════════════════════════════════════════════
level_names <- c(
  "1" = "Level 1\nAnatomical main groups",
  "2" = "Level 2\nTherapeutic subgroups",
  "3" = "Level 3\nPharmacological subgroups",
  "4" = "Level 4\nChemical subgroups",
  "5" = "Level 5\nChemical substances"
)

code_dist <- cod %>%
  mutate(level = atc_level(atc_code)) %>%
  filter(!is.na(level)) %>%
  count(level) %>%
  mutate(
    level_label = level_names[as.character(level)],
    pct = round(100 * n / sum(n), 1),
    pct_label = paste0(pct, "%")
  ) %>%
  mutate(level_label = factor(level_label, levels = rev(level_names)))

pyramid_fill <- c(col_main, col_sec, col_red, col_violet, col_green)
names(pyramid_fill) <- as.character(1:5)

p2 <- code_dist %>%
  ggplot(aes(x = level_label, y = n)) +
  geom_col(aes(fill = factor(level)), width = 0.7) +
  geom_text(aes(label = paste0(comma(n), " (", pct_label, ")")),
            hjust = -0.05, size = 2.8, colour = "grey20") +
  scale_fill_manual(values = pyramid_fill, guide = "none") +
  scale_y_continuous(limits = c(0, max(code_dist$n) * 1.28), labels = comma,
                     expand = c(0, 0)) +
  coord_flip() +
  labs(
    title    = "How the ATC tree fans out",
    subtitle = paste0(comma(nrow(cod)), " codes across 5 hierarchy levels"),
    x = NULL, y = "Number of ATC codes",
    caption = "Data: WHO ATC/DDD Index (user cache; not redistributed)"
  ) +
  theme_readme()

r2 <- save_readme(
  p2, "readme-atc-pyramid",
  claim = "ATC codes expand from few anatomical groups to many substances.",
  width_mm = 183, height_mm = 95,
  also = "readme-atc-pyramid-v2"
)

# ═══════════════════════════════════════════════════════════════════
# PLOT 3 — DDD by route for multi-route drugs
# Claim: The same substance can have different DDD values by route.
# ═══════════════════════════════════════════════════════════════════
multi_route_drugs <- ddd %>%
  filter(!is.na(ddd) & ddd != "NA", !is.na(adm_r), adm_r != "NA", adm_r != "") %>%
  count(atc_code, sort = TRUE) %>%
  filter(n >= 3) %>%
  slice_head(n = 8)

ddroutes <- ddd %>%
  semi_join(multi_route_drugs, by = "atc_code") %>%
  filter(!is.na(ddd) & ddd != "NA", !is.na(adm_r)) %>%
  mutate(
    ddd_num     = as.numeric(ddd),
    route_label = case_when(
      adm_r == "O"      ~ "Oral",
      adm_r == "P"      ~ "Parenteral",
      adm_r == "R"      ~ "Rectal",
      adm_r == "SL"     ~ "Sublingual",
      adm_r == "TD"     ~ "Transdermal",
      adm_r == "Inhal"  ~ "Inhalation",
      adm_r == "N"      ~ "Nasal",
      adm_r == "V"      ~ "Vaginal",
      adm_r == "Implant" ~ "Implant",
      TRUE ~ adm_r
    ),
    drug_label = paste0(atc_code, "\n", tolower(atc_name))
  )

p3 <- ddroutes %>%
  ggplot(aes(x = reorder(route_label, ddd_num), y = ddd_num)) +
  geom_col(aes(fill = route_label), width = 0.7) +
  geom_text(aes(label = paste0(ddd_num, " ", uom)),
            vjust = -0.3, size = 1.8, colour = "grey25") +
  scale_fill_manual(values = route_palette, guide = "none") +
  facet_wrap(~ drug_label, scales = "free_y", ncol = 4) +
  labs(
    title    = "DDD values differ by administration route",
    subtitle = "Same drug, different routes — different Defined Daily Doses",
    x = NULL, y = "DDD value",
    caption = "Data: WHO ATC/DDD Index (user cache; not redistributed)"
  ) +
  theme_readme() +
  theme(
    axis.text.x = element_text(angle = 35, hjust = 1, size = rel(0.85)),
    axis.text.y = element_text(size = rel(0.85)),
    strip.text  = element_text(face = "bold", size = rel(0.85)),
    panel.spacing = unit(0.4, "lines")
  )

r3 <- save_readme(
  p3, "readme-ddd-routes",
  claim = "The same substance can have different DDD values by administration route.",
  width_mm = 183, height_mm = 120,
  panel_type = "bar",
  mapping = list(x = "route_label", y = "ddd_num", fill = "route_label")
)

# ═══════════════════════════════════════════════════════════════════
# PLOT 4 — Heatmap: DDD assignment counts × route × group
# Claim: DDD assignments concentrate in oral/parenteral routes for
# systemic classes; topical classes contribute few routed DDDs.
# (Among rows with an administration route, DDD is always present in
# the WHO DDD table, so cell intensity is count, not %.)
# ═══════════════════════════════════════════════════════════════════
route_groups <- ddd %>%
  filter(
    !is.na(adm_r), adm_r != "NA", adm_r != "",
    !is.na(ddd), ddd != "NA"
  ) %>%
  mutate(group = substr(atc_code, 1, 1)) %>%
  group_by(group, adm_r) %>%
  summarise(n_ddd = n_distinct(atc_code), .groups = "drop") %>%
  filter(n_ddd >= 3) %>%
  mutate(
    group_name  = grp_names[group],
    route_label = case_when(
      adm_r == "O"     ~ "Oral",
      adm_r == "P"     ~ "Parenteral",
      adm_r == "R"     ~ "Rectal",
      adm_r == "SL"    ~ "Sublingual",
      adm_r == "TD"    ~ "Transdermal",
      adm_r == "Inhal" ~ "Inhalation",
      adm_r == "N"     ~ "Nasal",
      adm_r == "V"     ~ "Vaginal",
      TRUE ~ adm_r
    )
  ) %>%
  mutate(
    route_label = factor(route_label, levels = c(
      "Oral", "Parenteral", "Rectal", "Inhalation",
      "Nasal", "Transdermal", "Sublingual", "Vaginal"
    )),
    txt_col = ifelse(n_ddd > median(n_ddd), "white", "grey20"),
    n_label = as.character(n_ddd)
  )

p4 <- route_groups %>%
  filter(!is.na(route_label)) %>%
  ggplot(aes(x = route_label, y = reorder(group_name, desc(group_name)))) +
  geom_tile(aes(fill = n_ddd), colour = "white", linewidth = 0.6) +
  geom_text(aes(label = n_label, colour = txt_col),
            size = 2.4, fontface = "bold") +
  scale_fill_gradientn(
    colours = seq_heat,
    na.value = "grey95",
    name = NULL,
    guide = guide_colorbar(
      barwidth = 12, barheight = 0.5
    )
  ) +
  scale_colour_identity(guide = "none") +
  labs(
    title    = "Where are DDD assignments concentrated?",
    subtitle = "Distinct Level-5 substances with a DDD, by anatomical group and route",
    x = NULL, y = NULL,
    caption = "Data: WHO ATC/DDD Index (user cache; not redistributed)"
  ) +
  theme_readme() +
  theme(
    panel.grid = element_blank(),
    axis.text.x = element_text(angle = 30, hjust = 1),
    legend.box.margin = margin(t = 6, b = 0),
    plot.margin = margin(4, 8, 8, 4)
  )

r4 <- save_readme(
  p4, "readme-ddd-heatmap",
  claim = "DDD assignments concentrate in oral and parenteral routes for systemic classes.",
  width_mm = 183, height_mm = 110,
  panel_type = "heatmap",
  mapping = list(row = "group_name", col = "route_label", value = "n_ddd"),
  also = "readme-ddd-heatmap-v2"
)

# 6.5 pt sits inside Nature's 5–7 pt window. ggplot2 text size is millimetres.
txt_mm <- 6.5 / ggplot2::.pt
cap_src <- "Data: WHO ATC/DDD Index (user cache; not redistributed)"

# Exported summaries when they exist and match; otherwise the CSV tallies below.
safe_export <- function(name) {
  if (!name %in% getNamespaceExports("atcddd")) return(NULL)
  tryCatch(
    getExportedValue("atcddd", name)(),
    error = function(e) {
      message(name, "() failed; using CSV aggregation. ", conditionMessage(e))
      NULL
    }
  )
}

as_code_counts <- function(obj) {
  if (is.null(obj) || !is.data.frame(obj)) return(NULL)
  gcol <- intersect(names(obj), c("group", "anatomical_group"))
  lcol <- intersect(names(obj), c("level", "atc_level"))
  ncol <- intersect(names(obj), c("n", "n_codes", "count"))
  if (length(gcol) != 1L || length(lcol) != 1L || length(ncol) != 1L) return(NULL)
  data.frame(
    group = as.character(obj[[gcol]]),
    level = as.integer(obj[[lcol]]),
    n = as.integer(obj[[ncol]]),
    stringsAsFactors = FALSE
  )
}

as_unit_counts <- function(obj) {
  if (is.null(obj) || !is.data.frame(obj)) return(NULL)
  fcol <- intersect(names(obj), c("family", "unit_family"))
  ncol <- intersect(names(obj), c("n", "n_rows", "count"))
  if (length(fcol) != 1L || length(ncol) != 1L) return(NULL)
  data.frame(
    family = as.character(obj[[fcol]]),
    n = as.integer(obj[[ncol]]),
    stringsAsFactors = FALSE
  )
}

as_route_counts <- function(obj) {
  if (is.null(obj) || !is.data.frame(obj)) return(NULL)
  if (all(c("bin", "n") %in% names(obj))) {
    return(data.frame(
      bin = as.character(obj$bin),
      n = as.integer(obj$n),
      stringsAsFactors = FALSE
    ))
  }
  if (all(c("n_routes", "n") %in% names(obj))) {
    return(data.frame(
      n_routes = as.integer(obj$n_routes),
      n = as.integer(obj$n),
      stringsAsFactors = FALSE
    ))
  }
  NULL
}

# mg/g/mcg = mass, u/tu/mu = unit, ml = volume, mmol = mmol; everything else is other.
unit_family <- function(unit) {
  x <- tolower(trimws(as.character(unit)))
  x[is.na(unit)] <- ""
  case_when(
    x %in% c("mg", "g", "mcg") ~ "Mass",
    x %in% c("u", "tu", "mu") ~ "Unit / IU",
    x == "ml" ~ "Volume",
    x == "mmol" ~ "mmol",
    TRUE ~ "Other"
  )
}

pct_label <- function(n, total) {
  pct <- 100 * n / total
  if_else(
    pct >= 1,
    sprintf("%s (%.0f%%)", comma(n), pct),
    sprintf("%s (<1%%)", comma(n))
  )
}

# Horizontal count bars. Fill follows the value on the pale-mint-to-teal ramp.
# Labels sit inside an expanded scale so they are not clipped.
h_count_bars <- function(df, title, subtitle, y_axis, claim, name, height_mm,
                         sort_by_n = TRUE, pad = 1.30) {
  df$x <- if (isTRUE(sort_by_n)) reorder(df$label_y, df$n) else df$label_y
  p <- ggplot(df, aes(x = .data$x, y = .data$n)) +
    geom_col(aes(fill = .data$n), width = 0.72) +
    geom_text(
      aes(label = .data$bar_label),
      hjust = -0.12, size = txt_mm, colour = "grey20",
      show.legend = FALSE
    ) +
    scale_fill_gradientn(colours = seq_blue, guide = "none") +
    scale_y_continuous(
      limits = c(0, max(df$n) * pad),
      expand = c(0, 0),
      labels = comma
    ) +
    coord_flip() +
    labs(
      title = title, subtitle = subtitle,
      x = NULL, y = y_axis, caption = cap_src
    ) +
    theme_readme() +
    theme(
      legend.position = "none",
      plot.margin = margin(6, 14, 8, 6)
    )
  save_readme(
    p, name, claim = claim,
    width_mm = 183, height_mm = height_mm,
    panel_type = "bar",
    mapping = list(x = "x", y = "n")
  )
}

# ═══════════════════════════════════════════════════════════════════
# PLOT 5 — Waffle: Level-5 substances with a DDD vs without
# Claim: the share of Level-5 substances that has an assigned DDD.
# One overall grid. A 14-group waffle does not fit at this width.
# ═══════════════════════════════════════════════════════════════════
l5_ddd <- ddd %>%
  mutate(level = atc_level(atc_code)) %>%
  filter(level == 5L) %>%
  group_by(atc_code) %>%
  summarise(has_ddd = any(!is.na(ddd)), .groups = "drop")

n_substances <- nrow(l5_ddd)
n_with <- sum(l5_ddd$has_ddd)
n_without <- n_substances - n_with
pct_with <- 100 * n_with / n_substances

# 10 x 10 grid: one tile is 1% of Level-5 substances. A tile per substance
# crowds the last row into the legend.
n_blue <- as.integer(round(pct_with))
n_blue <- max(0L, min(100L, n_blue))
waffle_h <- 125
waffle_df <- data.frame(
  i = 0:99,
  status = rep(c("Has a DDD", "No DDD"), c(n_blue, 100L - n_blue)),
  stringsAsFactors = FALSE
) %>%
  mutate(
    status = factor(status, levels = c("Has a DDD", "No DDD")),
    x = (i %% 10L) + 1L,
    y = (i %/% 10L) + 1L
  )

p5 <- ggplot(waffle_df, aes(x = x, y = y, fill = status)) +
  geom_tile(colour = "white", linewidth = 0.12, width = 0.92, height = 0.92) +
  scale_fill_manual(
    values = c("Has a DDD" = col_main, "No DDD" = col_neutral),
    labels = c(
      "Has a DDD" = sprintf("Has a DDD (%s)", comma(n_with)),
      "No DDD" = sprintf("No DDD (%s)", comma(n_without))
    ),
    name = NULL
  ) +
  scale_x_continuous(expand = c(0, 0)) +
  scale_y_reverse(expand = c(0, 0)) +
  coord_equal() +
  guides(fill = guide_legend(
    nrow = 1, byrow = TRUE,
    keywidth = unit(4, "mm"), keyheight = unit(3, "mm")
  )) +
  labs(
    title = sprintf("%.1f%% of substances have a DDD", pct_with),
    subtitle = "Each tile is 1% of Level-5 substances",
    x = NULL, y = NULL,
    caption = cap_src
  ) +
  theme_readme() +
  theme(
    axis.text = element_blank(),
    axis.ticks = element_blank(),
    axis.title = element_blank(),
    axis.line = element_blank(),
    panel.grid = element_blank(),
    legend.position = "bottom",
    legend.box.margin = margin(t = 8, b = 2),
    plot.margin = margin(6, 10, 14, 10)
  )

r5 <- save_readme(
  p5, "readme-ddd-waffle",
  claim = sprintf("%.1f%% of Level-5 substances have an assigned DDD.", pct_with),
  width_mm = 183, height_mm = waffle_h,
  panel_type = "heatmap",
  mapping = list(x = "x", y = "y", fill = "status")
)

# ═══════════════════════════════════════════════════════════════════
# PLOT 6 — Level-2 therapeutic subgroups per anatomical group
# Claim: the 14 groups do not branch equally.
# ═══════════════════════════════════════════════════════════════════
code_counts <- as_code_counts(safe_export("atc_code_counts"))
if (is.null(code_counts)) {
  code_counts <- cod %>%
    mutate(level = atc_level(atc_code), group = substr(atc_code, 1, 1)) %>%
    filter(level %in% 2:5, group %in% names(grp_names)) %>%
    count(group, level, name = "n") %>%
    mutate(group = as.character(group), level = as.integer(level), n = as.integer(n))
}

l2 <- code_counts %>%
  filter(level == 2L, group %in% names(grp_names)) %>%
  mutate(
    label_y = grp_names[group],
    bar_label = comma(n)
  )

r6 <- h_count_bars(
  l2,
  title = "The 14 groups do not branch equally",
  subtitle = "Level-2 therapeutic subgroups in each anatomical group",
  y_axis = "Therapeutic subgroups",
  claim = "The 14 anatomical groups do not branch into equally many therapeutic subgroups.",
  name = "readme-atc-l1l2",
  height_mm = 125,
  pad = 1.35
)

# ═══════════════════════════════════════════════════════════════════
# PLOT 7 — Level-5 substance counts by anatomical group
# Claim: substance counts differ several-fold across the 14 groups.
# ═══════════════════════════════════════════════════════════════════
l5_counts <- code_counts %>%
  filter(level == 5L, group %in% names(grp_names)) %>%
  mutate(
    label_y = grp_names[group],
    bar_label = comma(n)
  )

r7 <- h_count_bars(
  l5_counts,
  title = "Substance counts differ several-fold",
  subtitle = "Level-5 substances in each anatomical group",
  y_axis = "Level-5 substances",
  claim = "Level-5 substance counts differ several-fold across anatomical groups.",
  name = "readme-atc-substances",
  height_mm = 125,
  pad = 1.22
)

# ═══════════════════════════════════════════════════════════════════
# PLOT 8 — DDD unit families
# Claim: assigned DDDs are concentrated in mass units.
# ═══════════════════════════════════════════════════════════════════
unit_counts <- as_unit_counts(safe_export("ddd_unit_counts"))
if (is.null(unit_counts)) {
  unit_counts <- ddd %>%
    mutate(level = atc_level(atc_code)) %>%
    filter(level == 5L, !is.na(ddd)) %>%
    mutate(family = unit_family(uom)) %>%
    count(family, name = "n")
}

family_levels <- c("Mass", "Unit / IU", "Volume", "mmol", "Other")
unit_counts <- unit_counts %>%
  mutate(
    family = ifelse(family %in% family_levels, family, "Other"),
    n = as.integer(n)
  ) %>%
  group_by(family) %>%
  summarise(n = sum(n), .groups = "drop") %>%
  right_join(data.frame(family = family_levels, stringsAsFactors = FALSE), by = "family") %>%
  mutate(
    n = coalesce(n, 0L),
    family = factor(family, levels = family_levels),
    # First factor level sits at the bottom after coord_flip, so Mass is last.
    label_y = factor(as.character(family), levels = rev(family_levels)),
    bar_label = pct_label(n, sum(n))
  )

mass_pct <- 100 * unit_counts$n[unit_counts$family == "Mass"] / sum(unit_counts$n)

r8 <- h_count_bars(
  unit_counts,
  title = sprintf("%.0f%% of assigned DDDs are in mass units", mass_pct),
  subtitle = "Unit family of each assigned DDD (mg, g, and mcg count as mass)",
  y_axis = "Assigned DDDs",
  claim = "Almost all assigned DDDs are expressed in mass units.",
  name = "readme-ddd-units",
  height_mm = 100,
  sort_by_n = FALSE,
  pad = 1.42
)

# ═══════════════════════════════════════════════════════════════════
# PLOT 9 — How many administration routes a substance has
# Claim: most substances with a route have one; a minority have several.
# ═══════════════════════════════════════════════════════════════════
route_counts <- as_route_counts(safe_export("ddd_route_counts"))
if (!is.null(route_counts) && "n_routes" %in% names(route_counts)) {
  route_counts <- route_counts %>%
    mutate(bin = if_else(n_routes >= 4L, "4+", as.character(n_routes))) %>%
    group_by(bin) %>%
    summarise(n = sum(n), .groups = "drop")
}
if (is.null(route_counts) || !"bin" %in% names(route_counts)) {
  route_counts <- ddd %>%
    mutate(level = atc_level(atc_code)) %>%
    filter(level == 5L, !is.na(adm_r), adm_r != "", adm_r != "NA") %>%
    group_by(atc_code) %>%
    summarise(n_routes = n_distinct(adm_r), .groups = "drop") %>%
    mutate(bin = if_else(n_routes >= 4L, "4+", as.character(n_routes))) %>%
    count(bin, name = "n")
}

route_levels <- c("4+", "3", "2", "1")
route_df <- route_counts %>%
  mutate(bin = factor(as.character(bin), levels = route_levels)) %>%
  complete(bin, fill = list(n = 0L)) %>%
  mutate(
    n = as.integer(n),
    label_y = factor(as.character(bin), levels = route_levels),
    bar_label = pct_label(n, sum(n))
  )

one_n <- route_df$n[route_df$label_y == "1"]
one_pct <- 100 * one_n / sum(route_df$n)
route_title <- if (one_pct >= 50) {
  "Most substances have a single route"
} else {
  "How many routes does a substance have?"
}

r9 <- h_count_bars(
  route_df,
  title = route_title,
  subtitle = sprintf(
    "%.0f%% have one route; the rest have two or more",
    one_pct
  ),
  y_axis = "Substances with a route",
  claim = "Most substances with an administration route have a single route; a minority have several.",
  name = "readme-ddd-nroutes",
  height_mm = 95,
  sort_by_n = FALSE,
  pad = 1.38
)

# ═══════════════════════════════════════════════════════════════════
# PLOT 10 — Fan-out within each anatomical group
# Claim: counts rise from level 2 to level 5, and the rise is uneven.
# Role colour and shape both carry the level, so the series still separate in greyscale.
# ═══════════════════════════════════════════════════════════════════
fan <- code_counts %>%
  filter(level %in% 2:5, group %in% names(grp_names), n > 0) %>%
  mutate(
    group_name = grp_names[group],
    level_name = factor(paste0("Level ", level), levels = paste0("Level ", 2:5))
  )

l5_order <- fan %>%
  filter(level == 5L) %>%
  arrange(n) %>%
  pull(group_name)
fan <- fan %>%
  mutate(group_name = factor(group_name, levels = l5_order)) %>%
  arrange(group_name, level)

fan_cols <- c(
  "Level 2" = col_sec,
  "Level 3" = col_teal,
  "Level 4" = col_violet,
  "Level 5" = col_main
)
fan_shapes <- c("Level 2" = 1, "Level 3" = 0, "Level 4" = 2, "Level 5" = 16)

p10 <- ggplot(fan, aes(x = n, y = group_name, group = group_name)) +
  geom_path(colour = col_sec, linewidth = 0.28) +
  geom_point(
    aes(colour = level_name, shape = level_name),
    size = 2.3, stroke = 0.3
  ) +
  scale_x_log10(
    breaks = c(3, 10, 30, 100, 300, 700),
    labels = comma,
    limits = c(2.2, 1100),
    expand = c(0, 0)
  ) +
  scale_colour_manual(values = fan_cols, name = NULL, drop = FALSE) +
  scale_shape_manual(values = fan_shapes, name = NULL, drop = FALSE) +
  guides(
    colour = guide_legend(
      nrow = 1,
      override.aes = list(size = 2.4, stroke = 0.35, shape = unname(fan_shapes))
    ),
    shape = "none"
  ) +
  labs(
    title = "The 14 groups fan out unevenly",
    subtitle = "Code counts at levels 2–5 (log scale)",
    x = "Number of codes (log scale)",
    y = NULL,
    caption = cap_src
  ) +
  theme_readme() +
  theme(
    legend.position = "bottom",
    legend.box.margin = margin(t = 2, b = 1),
    legend.margin = margin(t = 0, b = 3),
    axis.title.x = element_text(margin = margin(t = 3, b = 1)),
    plot.caption = element_text(
      hjust = 1, colour = "grey50", size = rel(0.8),
      margin = margin(t = 8)
    ),
    panel.grid = element_blank(),
    plot.margin = margin(6, 12, 8, 6)
  )

r10 <- save_readme(
  p10, "readme-atc-fanout",
  claim = "Within every anatomical group, code counts rise from level 2 to level 5, and the rise is uneven.",
  width_mm = 183, height_mm = 145,
  panel_type = "line",
  mapping = list(x = "n", y = "group_name", colour = "level_name", shape = "level_name")
)

message(sprintf(
  "Aggregates: DDD share %.1f%% (%s/%s); L2 %d-%d; L5 %s-%s; mass %.1f%%; one route %.1f%% of %s",
  pct_with, comma(n_with), comma(n_substances),
  min(l2$n), max(l2$n),
  comma(min(l5_counts$n)), comma(max(l5_counts$n)),
  mass_pct, one_pct, comma(sum(route_df$n))
))

cat("\nCore README plots (scifig / Nature):\n")
for (r in list(r1, r2, r3, r4, r5, r6, r7, r8, r9, r10)) {
  cat(sprintf("  %s  %s\n", r$verdict, basename(r$files[1])))
}
cat("PNG written under man/figures/; QA receipts under _scifig_tmp/readme_plots/\n")
