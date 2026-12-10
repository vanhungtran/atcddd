# Structure figures for the pkgdown articles.
# House style: figures4papers editorial look. Anatomical groups and hierarchy
# levels keep the colours used on the other vignette charts.

source(file.path(Sys.getenv("USERPROFILE"),
                 "OneDrive/figures4papers-main/scientific-figure-making-r/R/theme_pub.R"))
devtools::load_all("C:/Users/lucas/OneDrive/Statistics/atcddd", quiet = TRUE)

J <- "figures4papers"
out_dir <- "C:/Users/lucas/OneDrive/Statistics/atcddd/vignettes"
db <- atc_load_db()
codes <- db$codes
ddd <- db$ddd

ink <- unname(EDITORIAL[["ink"]])
pale <- "#F4F1EE"
pale_edge <- "#C8C2BA"

level_fill <- c(
  "2" = unname(PALETTE[["blue_main"]]),
  "3" = unname(PALETTE[["teal"]]),
  "4" = unname(PALETTE[["red_strong"]]),
  "5" = unname(PALETTE[["violet"]])
)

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

# Text measurement uses an explicit PDF device so R does not open Rplots.pdf.
with_measure_device <- function(expr) {
  f <- file.path(tempdir(), "atcddd_measure.pdf")
  grDevices::cairo_pdf(f, width = 8, height = 6)
  dev <- grDevices::dev.cur()
  on.exit(if (grDevices::dev.cur() == dev) grDevices::dev.off(), add = TRUE)
  force(expr)
}

text_box_mm <- function(labels, pt = 11, face = "plain", lineheight = 0.92) {
  with_measure_device({
    width <- numeric(length(labels))
    height <- numeric(length(labels))
    for (i in seq_along(labels)) {
      g <- grid::textGrob(
        labels[[i]],
        gp = grid::gpar(
          fontsize = pt,
          fontfamily = "Arial",
          fontface = face,
          lineheight = lineheight
        )
      )
      width[[i]] <- grid::convertWidth(grid::grobWidth(g), "mm", valueOnly = TRUE)
      height[[i]] <- grid::convertHeight(grid::grobHeight(g), "mm", valueOnly = TRUE)
    }
    data.frame(width = width, height = height)
  })
}

panel_size_mm <- function(p, width_mm, height_mm) {
  f <- file.path(tempdir(), "atcddd_measure.pdf")
  grDevices::cairo_pdf(f, width = width_mm / 25.4, height = height_mm / 25.4)
  on.exit(grDevices::dev.off(), add = TRUE)
  gt <- ggplot2::ggplotGrob(p)
  resolve <- function(units, device_mm, vertical) {
    convert <- if (vertical) grid::convertHeight else grid::convertWidth
    abs_mm <- 0
    null_coef <- numeric(length(units))
    for (i in seq_along(units)) {
      typ <- grid::unitType(units[i])
      if (length(typ) == 1L && typ == "null") {
        null_coef[[i]] <- as.numeric(units[i])
      } else if (any(typ == "null")) {
        stop("A panel margin mixes null and absolute units: ", paste(typ, collapse = "+"))
      } else {
        abs_mm <- abs_mm + convert(units[i], "mm", valueOnly = TRUE)
      }
    }
    null_sum <- sum(null_coef)
    if (null_sum <= 0 || abs_mm >= device_mm) {
      stop("Panel size could not be measured.")
    }
    remain <- device_mm - abs_mm
    out <- numeric(length(units))
    for (i in seq_along(units)) {
      if (null_coef[[i]] > 0) {
        out[[i]] <- remain * null_coef[[i]] / null_sum
      } else if (!any(grid::unitType(units[i]) == "null")) {
        out[[i]] <- convert(units[i], "mm", valueOnly = TRUE)
      }
    }
    out
  }
  ws <- resolve(gt$widths, width_mm, FALSE)
  hs <- resolve(gt$heights, height_mm, TRUE)
  panel <- which(gt$layout$name == "panel")
  c(
    width = sum(ws[unique(gt$layout$l[panel])]),
    height = sum(hs[unique(gt$layout$t[panel])])
  )
}

luminance <- function(hex) {
  rgb <- grDevices::col2rgb(hex) / 255
  lin <- ifelse(rgb <= 0.04045, rgb / 12.92, ((rgb + 0.055) / 1.055)^2.4)
  0.2126 * lin[1, ] + 0.7152 * lin[2, ] + 0.0722 * lin[3, ]
}

label_on <- function(fill, ink) {
  contrast <- function(a, b) {
    L1 <- luminance(a)
    L2 <- luminance(b)
    (pmax(L1, L2) + 0.05) / (pmin(L1, L2) + 0.05)
  }
  ifelse(contrast("#FFFFFF", fill) >= contrast(ink, fill), "#FFFFFF", ink)
}

fmt_ddd <- function(x) {
  ifelse(
    is.na(x),
    NA_character_,
    ifelse(
      abs(x - round(x)) < 1e-6,
      sprintf("%.0f", x),
      sub("\\.$", "", sub("0+$", "", sprintf("%.4f", x)))
    )
  )
}

scale_range <- function(p, axis = "x") {
  prm <- ggplot2::ggplot_build(p)$layout$panel_params[[1]]
  key <- paste0(axis, ".range")
  if (!is.null(prm[[key]])) return(prm[[key]])
  rng <- prm[[axis]]$range$range
  if (!is.null(rng)) return(rng)
  stop("Could not read the ", axis, " scale.")
}

# --- Figure 1. Assigned DDD and the share with none ---
cov <- ddd_availability(ddd)
cov$short <- short_group[cov$anatomical_group]
cov <- cov[order(cov$pct_with_ddd, cov$anatomical_group), ]
cov$short <- factor(cov$short, levels = cov$short)
cov$fill <- unname(group_fill[as.character(cov$short)])
cov$end_lab <- paste0(
  scales::comma(cov$total_substances),
  " (",
  formatC(cov$pct_with_ddd, format = "f", digits = 1),
  "%)"
)
cov$count_lab <- scales::comma(cov$with_ddd)

fig_w <- pub_width(J, "single")
draft <- ggplot2::ggplot(cov, ggplot2::aes(y = short)) +
  ggplot2::geom_col(
    ggplot2::aes(x = total_substances),
    fill = pale, colour = pale_edge, width = 0.72, linewidth = 0.35
  ) +
  ggplot2::geom_col(
    ggplot2::aes(x = with_ddd, fill = short),
    width = 0.72, colour = NA
  ) +
  ggplot2::scale_fill_manual(values = group_fill, guide = "none") +
  ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = c(0.01, 0.2)),
                              labels = scales::comma) +
  ggplot2::labs(title = "Substances with and without a DDD", x = "Substances", y = NULL) +
  theme_vig()

panel <- panel_size_mm(draft, fig_w, 160)
end_box <- text_box_mm(cov$end_lab, pt = 11)
count_box <- text_box_mm(cov$count_lab, pt = 11, face = "bold")
max_total <- max(cov$total_substances)
left_mult <- 0.012

room_mm <- function(total, mult, panel_w) {
  scale_max <- max_total * (1 + mult)
  span <- max_total * (1 + mult + left_mult)
  (scale_max - total) / span * panel_w
}

choose_mult <- function() {
  need <- end_box$width + 2.6
  ok <- function(mult) all(room_mm(cov$total_substances, mult, panel[["width"]]) >= need)
  if (!ok(0.9)) stop("The totals do not fit beside the bars.")
  lo <- 0.05
  hi <- 0.9
  for (i in seq_len(16)) {
    mid <- (lo + hi) / 2
    if (ok(mid)) hi <- mid else lo <- mid
  }
  hi
}

expand_mult <- choose_mult()
mm_per <- panel[["width"]] / (max_total * (1 + expand_mult + left_mult))
inset_mm <- 1.5
cov$show_count <- cov$with_ddd * mm_per > (count_box$width + inset_mm + 1.4)
cov$count_colour <- label_on(cov$fill, ink)

p_cov <- ggplot2::ggplot(cov, ggplot2::aes(y = short)) +
  ggplot2::geom_col(
    ggplot2::aes(x = total_substances),
    fill = pale, colour = pale_edge, width = 0.72, linewidth = 0.35
  ) +
  ggplot2::geom_col(
    ggplot2::aes(x = with_ddd, fill = short),
    width = 0.72, colour = NA
  ) +
  ggplot2::scale_fill_manual(values = group_fill, guide = "none") +
  ggplot2::geom_text(
    data = cov[cov$show_count, ],
    ggplot2::aes(x = with_ddd, label = count_lab, colour = count_colour),
    hjust = 1,
    nudge_x = -inset_mm / mm_per,
    size = 11 / ggplot2::.pt,
    fontface = "bold"
  ) +
  ggplot2::geom_text(
    ggplot2::aes(x = total_substances, label = end_lab),
    hjust = 0,
    nudge_x = 1.8 / mm_per,
    size = 11 / ggplot2::.pt,
    colour = ink
  ) +
  ggplot2::scale_colour_identity(guide = "none") +
  ggplot2::scale_x_continuous(
    expand = ggplot2::expansion(mult = c(left_mult, expand_mult)),
    labels = scales::comma
  ) +
  ggplot2::coord_cartesian(clip = "off") +
  ggplot2::labs(
    title = "Substances with and without a DDD",
    subtitle = "Solid bar: assigned DDD. Pale bar: none.",
    x = "Substances",
    y = NULL,
    caption = "WHO ATC/DDD Index"
  ) +
  theme_vig()
save_vig(p_cov, "fig-coverage-split", 160)
message(
  "Coverage labels inside the solid bar: ",
  sum(cov$show_count), " of ", nrow(cov)
)

# --- Figure 2. One substance, routes against the oral DDD ---
usable_routes <- function(code, data) {
  ref <- ddd_route_reference(code, data = data, reference = "O")
  if (nrow(ref) == 0) return(ref)
  ref[!is.na(ref$ddd_in_reference_unit), , drop = FALSE]
}

spread_ok <- function(ref) {
  if (nrow(ref) < 2L) return(FALSE)
  r <- ref$ratio[!is.na(ref$ratio) & ref$ratio > 0]
  length(unique(ref$adm_r)) >= 3 && length(r) >= 2 && max(r) / min(r) >= 1.5
}

routes <- usable_routes("N02CC01", ddd)
if (!spread_ok(routes)) {
  d5 <- ddd[!is.na(ddd$ddd_numeric) & !is.na(ddd$adm_r), c("atc_code", "adm_r")]
  d5 <- d5[atc_level(d5$atc_code) == 5, ]
  oral <- unique(d5$atc_code[tolower(trimws(d5$adm_r)) == "o"])
  n_routes <- tapply(d5$adm_r, d5$atc_code, function(x) length(unique(x)))
  cands <- sort(names(n_routes)[n_routes >= 3 & names(n_routes) %in% oral])
  found <- NULL
  for (code in cands) {
    trial <- usable_routes(code, ddd)
    if (spread_ok(trial)) {
      found <- trial
      break
    }
  }
  if (is.null(found)) {
    stop("No Level-5 code with an oral DDD and two other convertible routes.")
  }
  routes <- found
}

if (anyDuplicated(routes$route_label)) {
  routes$route_label <- paste0(routes$route_label, " (", routes$adm_r, ")")
}
routes <- routes[order(routes$is_reference, routes$ddd_in_reference_unit, routes$adm_r), ]
routes$route_label <- factor(routes$route_label, levels = unique(routes$route_label))
routes$value_lab <- paste(fmt_ddd(routes$ddd), routes$uom)
ref_row <- which(routes$is_reference)[1]
ref_x <- routes$ddd_in_reference_unit[[ref_row]]
ref_uom <- routes$uom[[ref_row]]
substance <- routes$atc_name[[ref_row]]
if (is.na(substance) || !nzchar(substance)) {
  substance <- routes$atc_code[[ref_row]]
} else {
  substance <- paste0(toupper(substr(substance, 1, 1)), substring(substance, 2))
}
route_code <- routes$atc_code[[ref_row]]

value_box <- text_box_mm(routes$value_lab, pt = 11)
# Clear the point (radius plus stroke) before the value label starts.
label_gap_mm <- 5.5 / 2 + 1.1 / 2 + 2.4
x_max_data <- max(routes$ddd_in_reference_unit)
draft_route <- ggplot2::ggplot(routes, ggplot2::aes(ddd_in_reference_unit, route_label)) +
  ggplot2::geom_vline(xintercept = ref_x, linewidth = 0.7, colour = unname(PALETTE[["blue_main"]])) +
  ggplot2::geom_point(size = 5.5) +
  ggplot2::scale_x_continuous(limits = c(0, NA), expand = ggplot2::expansion(mult = c(0, 0.2))) +
  ggplot2::labs(title = paste0(substance, " (", route_code, ")"), x = "DDD", y = NULL) +
  theme_vig()
route_panel <- panel_size_mm(draft_route, fig_w, 110)
need_mm <- max(value_box$width) + label_gap_mm + 1.5
route_mult <- need_mm / (route_panel[["width"]] - need_mm)
if (!is.finite(route_mult) || route_mult <= 0) stop("Route labels do not fit.")
route_mult <- max(0.16, route_mult)

p_route <- ggplot2::ggplot(routes, ggplot2::aes(ddd_in_reference_unit, route_label)) +
  ggplot2::geom_vline(
    xintercept = ref_x,
    linewidth = 0.7,
    colour = unname(PALETTE[["blue_main"]])
  ) +
  ggplot2::geom_point(
    ggplot2::aes(fill = is_reference),
    shape = 21,
    size = 5.5,
    stroke = 1.1,
    colour = ink
  ) +
  ggplot2::scale_fill_manual(
    values = c("TRUE" = unname(PALETTE[["blue_main"]]), "FALSE" = "white"),
    guide = "none"
  ) +
  ggplot2::geom_text(
    ggplot2::aes(label = value_lab),
    hjust = 0,
    nudge_x = label_gap_mm / (route_panel[["width"]] / (x_max_data * (1 + route_mult))),
    size = 11 / ggplot2::.pt,
    colour = ink
  ) +
  ggplot2::scale_x_continuous(
    limits = c(0, NA),
    expand = ggplot2::expansion(mult = c(0, route_mult)),
    labels = function(x) fmt_ddd(x)
  ) +
  ggplot2::scale_y_discrete(expand = ggplot2::expansion(add = 0.55)) +
  ggplot2::coord_cartesian(clip = "off") +
  ggplot2::labs(
    title = paste0(substance, " (", route_code, ")"),
    subtitle = "Line: oral DDD.",
    x = paste0("DDD (", ref_uom, ")"),
    y = NULL,
    caption = "WHO ATC/DDD Index"
  ) +
  theme_vig()
save_vig(p_route, "fig-route-reference", 110)
message("Route figure: ", substance, " (", route_code, "), ", nrow(routes), " routes")

# --- Figure 3. Nervous system as nested blocks ---
branch <- atc_branch_counts("N", codes, max_level = 3L)
max_level <- 3L
if (sum(branch$level == 3L) > 24L) {
  branch <- atc_branch_counts("N", codes, max_level = 2L)
  max_level <- 2L
}

# The root is the anatomical group, so it keeps that group's colour.
# Deeper rows use the level palette.
level_colour <- c("1" = unname(group_fill[["N  Nervous system"]]), level_fill)

lay <- as.data.frame(branch)
lay <- lay[order(lay$level, lay$atc_code), ]
lay$xmin <- NA_real_
lay$xmax <- NA_real_
root <- which(is.na(lay$parent_code))
if (length(root) != 1L) stop("The branch does not have one root.")
lay$xmin[root] <- 0
lay$xmax[root] <- lay$n_substances[root]
for (lv in sort(unique(lay$level))[-1]) {
  idx <- which(lay$level == lv)
  for (p in unique(lay$parent_code[idx])) {
    kids <- idx[lay$parent_code[idx] == p]
    kids <- kids[order(lay$atc_code[kids])]
    prow <- which(lay$atc_code == p)
    if (length(prow) != 1L) stop("Missing parent in the icicle: ", p)
    x0 <- lay$xmin[prow]
    for (k in kids) {
      lay$xmin[k] <- x0
      lay$xmax[k] <- x0 + lay$n_substances[k]
      x0 <- lay$xmax[k]
    }
    if (x0 - lay$xmax[prow] > 1e-6) {
      stop("Children of ", p, " are wider than the parent.")
    }
  }
}
if (anyNA(lay$xmin)) stop("A branch node was not placed.")

levs <- sort(unique(lay$level))
y_of <- setNames(rev(seq_along(levs)), levs)
lay$y <- unname(y_of[as.character(lay$level)])
half <- 0.46
lay$ymin <- lay$y - half
lay$ymax <- lay$y + half
lay$fill <- unname(level_colour[as.character(lay$level)])
lay$lab <- paste0(lay$atc_code, "\n", scales::comma(lay$n_substances))

y_names <- c(
  "1" = "Anatomical",
  "2" = "Therapeutic",
  "3" = "Pharmacological",
  "4" = "Chemical",
  "5" = "Substance"
)
y_breaks <- unname(y_of[as.character(levs)])
y_labels <- unname(y_names[as.character(levs)])

p_ice_draft <- ggplot2::ggplot(lay) +
  ggplot2::geom_rect(
    ggplot2::aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax, fill = fill),
    colour = pale_edge, linewidth = 0.2
  ) +
  ggplot2::scale_fill_identity(guide = "none") +
  ggplot2::scale_x_continuous(expand = ggplot2::expansion(mult = 0.012), labels = scales::comma) +
  ggplot2::scale_y_continuous(breaks = y_breaks, labels = y_labels, expand = ggplot2::expansion(add = 0.1)) +
  ggplot2::labs(title = "Nervous system (N) by subgroup", x = "Substances", y = NULL) +
  theme_vig()

ice_panel <- panel_size_mm(p_ice_draft, fig_w, 120)
ice_x <- scale_range(p_ice_draft, "x")
ice_y <- scale_range(p_ice_draft, "y")
lab_box <- text_box_mm(lay$lab, pt = 11, lineheight = 0.92)
lay$rect_w <- (lay$xmax - lay$xmin) / diff(ice_x) * ice_panel[["width"]]
lay$rect_h <- (lay$ymax - lay$ymin) / diff(ice_y) * ice_panel[["height"]]
# Keep the label inside the rectangle, clear of the border.
lay$show_lab <- lay$rect_w > (lab_box$width + 1.8) & lay$rect_h > (lab_box$height + 2.2)
lay$lab_short <- lay$atc_code
short_box <- text_box_mm(lay$lab_short, pt = 11)
lay$show_short <- !lay$show_lab & lay$level == 2L &
  lay$rect_w > (short_box$width + 1.2) &
  lay$rect_h > (short_box$height + 1.6)
lay$lab_colour <- label_on(lay$fill, ink)
labelled <- lay[lay$show_lab, ]
labelled_short <- lay[lay$show_short, ]

p_ice <- ggplot2::ggplot(lay) +
  ggplot2::geom_rect(
    ggplot2::aes(xmin = xmin, xmax = xmax, ymin = ymin, ymax = ymax, fill = fill),
    colour = pale_edge, linewidth = 0.2
  ) +
  ggplot2::scale_fill_identity(guide = "none") +
  ggplot2::geom_text(
    data = labelled,
    ggplot2::aes(
      x = (xmin + xmax) / 2,
      y = y,
      label = lab,
      colour = lab_colour
    ),
    size = 11 / ggplot2::.pt,
    lineheight = 0.92,
    hjust = 0.5,
    vjust = 0.5
  ) +
  ggplot2::geom_text(
    data = labelled_short,
    ggplot2::aes(
      x = (xmin + xmax) / 2,
      y = y,
      label = lab_short,
      colour = lab_colour
    ),
    size = 11 / ggplot2::.pt,
    hjust = 0.5,
    vjust = 0.5
  ) +
  ggplot2::scale_colour_identity(guide = "none") +
  ggplot2::scale_x_continuous(
    expand = ggplot2::expansion(mult = 0.012),
    labels = scales::comma
  ) +
  ggplot2::scale_y_continuous(
    breaks = y_breaks,
    labels = y_labels,
    expand = ggplot2::expansion(add = 0.1)
  ) +
  ggplot2::coord_cartesian(clip = "on") +
  ggplot2::labs(
    title = "Nervous system (N) by subgroup",
    subtitle = "Width is the number of Level-5 substances.",
    x = "Substances",
    y = NULL,
    caption = "WHO ATC/DDD Index"
  ) +
  theme_vig()
save_vig(p_ice, "fig-branch-icicle", 120)
message(
  "Icicle max_level: ", max_level,
  "; labelled rectangles: ", nrow(labelled), " of ", nrow(lay)
)
message("Wrote structure figures to ", out_dir)
