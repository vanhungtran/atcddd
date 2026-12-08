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

# Role colours (fixed identity across figures)
col_main   <- scifig_role("blue_main")
col_sec    <- scifig_role("blue_secondary")
col_red    <- scifig_role("red_strong")
col_teal   <- scifig_role("teal")
col_violet <- scifig_role("violet")
col_green  <- scifig_role("green_dark")
col_neutral <- scifig_role("neutral")
col_red2   <- scifig_role("red_2")
col_green3 <- scifig_role("green_3")

# Sequential fills: pale → blue_main (coverage / continuous)
seq_blue <- grDevices::colorRampPalette(c("#E8F0F8", col_sec, col_main))(100)
# Heatmap: low (neutral/pale) → mid (teal) → high (blue_main)
seq_heat <- grDevices::colorRampPalette(c("#F2F2F2", col_teal, col_sec, col_main))(100)

# Categorical routes — role-named where meaning is clear; palette after that
route_palette <- c(
  "Oral"        = col_main,
  "Parenteral"  = col_red,
  "Rectal"      = col_violet,
  "Sublingual"  = col_sec,
  "Transdermal" = col_teal,
  "Inhalation"  = col_green,
  "Nasal"       = col_red2,
  "Vaginal"     = scifig_role("green_3"),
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

pyramid_fill <- c(
  scifig_role("blue_main"),
  scifig_role("blue_secondary"),
  scifig_role("teal"),
  scifig_role("violet"),
  scifig_role("red_strong")
)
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
    name = "Substances with DDD",
    guide = guide_colorbar(
      barwidth = 12, barheight = 0.5,
      title.position = "top", title.hjust = 0.5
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
    axis.text.x = element_text(angle = 30, hjust = 1)
  )

r4 <- save_readme(
  p4, "readme-ddd-heatmap",
  claim = "DDD assignments concentrate in oral and parenteral routes for systemic classes.",
  width_mm = 183, height_mm = 110,
  panel_type = "heatmap",
  mapping = list(row = "group_name", col = "route_label", value = "n_ddd"),
  also = "readme-ddd-heatmap-v2"
)

cat("\nCore README plots (scifig / Nature):\n")
for (r in list(r1, r2, r3, r4)) {
  cat(sprintf("  %s\n", r$verdict))
}
cat("PNG written under man/figures/; QA receipts under _scifig_tmp/readme_plots/\n")
