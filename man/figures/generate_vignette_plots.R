# Vignette figures for the pkgdown articles.
# House style: figures4papers editorial look. Colour marks the level or the
# anatomical group, and the same code keeps the same colour on every chart.

source(file.path(Sys.getenv("USERPROFILE"),
                 "OneDrive/figures4papers-main/scientific-figure-making-r/R/theme_pub.R"))
devtools::load_all("C:/Users/lucas/OneDrive/Statistics/atcddd", quiet = TRUE)

J <- "figures4papers"
out_dir <- "C:/Users/lucas/OneDrive/Statistics/atcddd/vignettes"
db <- atc_load_db()
codes <- db$codes
ddd <- db$ddd

ink <- "#1C2430"

# Four stored levels. The same colour is used on the full index and on the
# nervous-system branch.
level_fill <- c(
  "Level 2\nTherapeutic"     = unname(PALETTE[["blue_main"]]),
  "Level 3\nPharmacological" = unname(PALETTE[["teal"]]),
  "Level 4\nChemical"        = unname(PALETTE[["red_strong"]]),
  "Level 5\nSubstance"       = unname(PALETTE[["violet"]])
)

# One colour per Level-1 letter, shared by the substance chart and the DDD chart.
group_fill <- c(
  "A  Alimentary"       = "#0272B2",
  "B  Blood"            = "#C93E3F",
  "C  Cardiovascular"   = "#019AA3",
  "D  Dermatologicals"  = "#EC6F00",
  "G  Genito-urinary"   = "#A84E94",
  "H  Hormonal"         = "#459434",
  "J  Antiinfectives"   = "#9C7717",
  "L  Antineoplastic"   = "#014E91",
  "M  Musculo-skeletal" = "#66771E",
  "N  Nervous system"   = "#792C74",
  "P  Antiparasitic"    = "#B74F06",
  "R  Respiratory"      = "#016879",
  "S  Sensory organs"   = "#9C2826",
  "V  Various"          = "#49566D"
)

short_group <- c(
  A = "A  Alimentary",
  B = "B  Blood",
  C = "C  Cardiovascular",
  D = "D  Dermatologicals",
  G = "G  Genito-urinary",
  H = "H  Hormonal",
  J = "J  Antiinfectives",
  L = "L  Antineoplastic",
  M = "M  Musculo-skeletal",
  N = "N  Nervous system",
  P = "P  Antiparasitic",
  R = "R  Respiratory",
  S = "S  Sensory organs",
  V = "V  Various"
)

theme_vig <- function() {
  theme_editorial(J, grid = "none", legend_position = "none") +
    theme(
      plot.margin = margin(6, 22, 4, 4),
      axis.text.y = element_text(size = 12),
      axis.text.x = element_text(size = 12)
    )
}

save_vig <- function(p, name, height) {
  save_pub(
    p,
    file.path(out_dir, name),
    width = pub_width(J, "single"),
    height = height,
    units = "mm",
    dpi = 300,
    formats = "png",
    journal = J,
    qa = TRUE,
    strict = FALSE
  )
}

# --- Codes by hierarchy level (levels stored in the cache: 2 to 5) ---
level_lab <- c(
  "2" = "Level 2\nTherapeutic",
  "3" = "Level 3\nPharmacological",
  "4" = "Level 4\nChemical",
  "5" = "Level 5\nSubstance"
)
hier <- codes |>
  dplyr::mutate(level = atc_level(atc_code)) |>
  dplyr::count(level) |>
  dplyr::mutate(label = factor(level_lab[as.character(level)], levels = level_lab))

p_hier <- ggplot2::ggplot(hier, ggplot2::aes(label, n, fill = label)) +
  ggplot2::geom_col(width = 0.72) +
  ggplot2::scale_fill_manual(values = level_fill, guide = "none") +
  ggplot2::geom_text(
    ggplot2::aes(label = scales::comma(n)),
    vjust = -0.6,
    size = 12 / .pt,
    colour = ink,
    fontface = "bold"
  ) +
  ggplot2::scale_y_continuous(
    expand = ggplot2::expansion(mult = c(0, 0.2)),
    labels = scales::comma
  ) +
  ggplot2::coord_cartesian(clip = "off") +
  ggplot2::labs(
    title = "ATC codes by hierarchy level",
    subtitle = sprintf("%s codes in the local cache.", scales::comma(nrow(codes))),
    x = NULL,
    y = "Codes",
    caption = "WHO ATC/DDD Index"
  ) +
  theme_vig()
save_vig(p_hier, "fig-hierarchy", 110)

# --- Level-5 substances per anatomical group ---
subs <- codes |>
  dplyr::mutate(level = atc_level(atc_code)) |>
  dplyr::filter(level == 5) |>
  dplyr::mutate(group = substr(atc_code, 1, 1)) |>
  dplyr::count(group, name = "n") |>
  dplyr::mutate(label = factor(short_group[group], levels = short_group)) |>
  dplyr::arrange(n)

p_subs <- ggplot2::ggplot(subs, ggplot2::aes(reorder(label, n), n, fill = label)) +
  ggplot2::geom_col(width = 0.72) +
  ggplot2::scale_fill_manual(values = group_fill, guide = "none") +
  ggplot2::geom_text(
    ggplot2::aes(label = scales::comma(n)),
    hjust = -0.18,
    size = 11 / .pt,
    colour = ink
  ) +
  ggplot2::scale_y_continuous(
    expand = ggplot2::expansion(mult = c(0, 0.22)),
    labels = scales::comma
  ) +
  ggplot2::coord_flip(clip = "off") +
  ggplot2::labs(
    title = "Level-5 substances by anatomical group",
    subtitle = "Chemical substances under each Level-1 letter.",
    x = NULL,
    y = "Substances",
    caption = "WHO ATC/DDD Index"
  ) +
  theme_vig()
save_vig(p_subs, "fig-substances", 160)

# --- Nervous system, levels 2-5 ---
branch <- codes |>
  dplyr::filter(grepl("^N", atc_code)) |>
  dplyr::mutate(level = atc_level(atc_code)) |>
  dplyr::count(level) |>
  dplyr::mutate(label = factor(level_lab[as.character(level)], levels = level_lab))

p_branch <- ggplot2::ggplot(branch, ggplot2::aes(label, n, fill = label)) +
  ggplot2::geom_col(width = 0.72) +
  ggplot2::scale_fill_manual(values = level_fill, guide = "none") +
  ggplot2::geom_text(
    ggplot2::aes(label = scales::comma(n)),
    vjust = -0.6,
    size = 12 / .pt,
    colour = ink,
    fontface = "bold"
  ) +
  ggplot2::scale_y_continuous(
    expand = ggplot2::expansion(mult = c(0, 0.2)),
    labels = scales::comma
  ) +
  ggplot2::coord_cartesian(clip = "off") +
  ggplot2::labs(
    title = "Nervous system (N) by level",
    subtitle = "Therapeutic subgroups down to substances.",
    x = NULL,
    y = "Codes",
    caption = "WHO ATC/DDD Index"
  ) +
  theme_vig()
save_vig(p_branch, "fig-branch-n", 110)

# --- DDD coverage ---
cov <- ddd_availability(ddd) |>
  dplyr::mutate(label = factor(short_group[anatomical_group], levels = short_group)) |>
  dplyr::arrange(pct_with_ddd)

p_cov <- ggplot2::ggplot(cov, ggplot2::aes(reorder(label, pct_with_ddd), pct_with_ddd, fill = label)) +
  ggplot2::geom_col(width = 0.72) +
  ggplot2::scale_fill_manual(values = group_fill, guide = "none") +
  ggplot2::geom_text(
    ggplot2::aes(label = paste0(pct_with_ddd, "%")),
    hjust = -0.15,
    size = 11 / .pt,
    colour = ink
  ) +
  ggplot2::scale_y_continuous(expand = ggplot2::expansion(mult = c(0, 0.28))) +
  ggplot2::coord_flip(clip = "off") +
  ggplot2::labs(
    title = "Substances with an assigned DDD",
    subtitle = "Share of Level-5 substances in the group.",
    x = NULL,
    y = "Percent with a DDD",
    caption = "WHO ATC/DDD Index"
  ) +
  theme_vig()
save_vig(p_cov, "fig-ddd-coverage", 160)

message("Wrote vignette figures to ", out_dir)
