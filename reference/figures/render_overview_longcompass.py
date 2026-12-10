"""Render atcddd architecture overview SVG→PNG in the longcompass visual system.

Palette and margins from `scifig reference` on longcompass_overview.png.
Layout: left rail cards + 7 content bands (longcompass geometry).
"""
from __future__ import annotations

import math
from pathlib import Path

from PIL import Image, ImageDraw, ImageFont

# Canvas matches longcompass (W x H)
W, H = 3150, 4710
OUT_MAN = Path(r"C:\Users\lucas\OneDrive\Statistics\atcddd\man\figures\atcddd_overview.png")
OUT_VIG = Path(r"C:\Users\lucas\OneDrive\Statistics\atcddd\vignettes\atcddd_overview.png")
LOGO = Path(r"C:\Users\lucas\OneDrive\Statistics\atcddd\man\figures\logo.png")

# scifig role hexes + pale band fills (longcompass geometry kept)
BG = "#FFFFFF"
MAROON = "#B64342"      # red_strong (contrast / core band)
INK = "#333333"         # primary body ink (high contrast on white)
MUTED = "#3775BA"       # blue_secondary (accents / subtitle only)
BODY = "#2A2A2A"        # card body / legend text
TEAL = "#42949E"        # teal
TEAL_INK = "#0F4D92"    # blue_main
PINK = "#E9A6A1"        # red_2 tint
PINK_DK = "#CFCECE"     # neutral
ORANGE = "#9A4D8E"      # violet (objects band accent)
CYAN = "#8BCF8B"        # green_3 tint

GREEN = "#1F7A45"  # green_dark
BANDS = [
    # fill, rail, accent, border — pale fills paired with scifig role accents
    {
        "fill": "#F8EEEE", "rail": "#FBF4F4", "acc": MAROON, "bord": "#E9A6A1",
        "title": "Input &\nprovenance",
        "blurb": "WHO index, text,\nsynonyms, checksums",
        "band": "1 · Inputs & provenance",
        "cards": [
            ("WHO ATC/DDD site", "not redistributed\nwith the package"),
            ("Prescription text", "free-text medication\nmentions"),
            ("Brand & synonyms", "curated + user\nsynonym tables"),
            ("Provenance", "SHA256 manifests\nfor frozen runs"),
        ],
    },
    {
        "fill": "#EEF3F9", "rail": "#F2F6FB", "acc": MUTED, "bord": "#9BB0C9",
        "title": "Download\n& cache",
        "blurb": "runtime crawl to\nuser cache;\noffline load",
        "band": "2 · Download & cache",
        "cards": [
            ("atc_download()", "polite httr2 crawl"),
            ("User cache", "rappdirs::user_cache_dir()"),
            ("Date-stamped CSV", "WHO_ATC_codes / _DDD"),
            ("atc_load_db()", "offline memory DB"),
        ],
    },
    {
        "fill": "#E8F0F8", "rail": "#EEF4FC", "acc": TEAL_INK, "bord": "#9BB0C9",
        "title": "Resolve\ndrug names",
        "blurb": "staged match;\nindication + adm_r\n→ unique ATC",
        "band": "3 · Resolve drug names (name + usage → unique Level-5 ATC)",
        "pipeline": ["synonym", "common", "exact", "prefix", "fuzzy", "live"],
        "hierarchy": ["N", "N02", "N02B", "N02BE", "N02BE01"],
    },
    {
        "fill": "#F5D7DF", "rail": "#FBF4F4", "acc": MAROON, "bord": MAROON,
        "title": "Core R\nfunctions",
        "blurb": "search, resolve,\nhierarchy, DDD,\nroutes",
        "band": "4 · Core R functions",
        "fns": [
            "normalize_atc_code()", "search_drug()", "fuzzy_match_drug()",
            "resolve_atc()", "resolve_batch()",
            "atc_children()", "atc_descendants()", "atc_branch_counts()",
            "compute_ddd()", "compute_did()",
            "ddd_availability()", "ddd_route_comparison()", "ddd_route_reference()",
            "ddd_route_counts()", "ddd_unit_counts()",
        ],
    },
    {
        "fill": "#F5EEF4", "rail": "#F8F2F7", "acc": ORANGE, "bord": "#C9A0C0",
        "title": "Objects &\nutilities",
        "blurb": "cached tibbles,\naudit fields,\nunit families",
        "band": "5 · Cached objects, hex sticker, audit utilities",
        "left": ["codes tibble", "ddd tibble", "synonyms", "local WHO snapshots", "X-prefix fixtures"],
        "right": ["status / reason", "usage_match", "route_fallback", "mass · IU · volume", "mmol · tablet"],
    },
    {
        "fill": "#EEF5F0", "rail": "#EFF9F3", "acc": GREEN, "bord": "#8FBF9F",
        "title": "DDD / DID\ncompute",
        "blurb": "route-aware DDD;\nDID; coverage",
        "band": "6 · DDD lookup, DID utilisation, units, coverage",
        "cards": [
            ("DDD lookup", "dose / DDD\nroute-specific"),
            ("DID", "1000 × ΣDDD\n/ (P × D)"),
            ("Unit convert", "compatible\nfamilies"),
            ("Coverage", "with and without\na DDD"),
        ],
    },
    {
        "fill": "#F8EEEE", "rail": "#FBF4F4", "acc": MAROON, "bord": "#E9A6A1",
        "title": "Outputs\n& audit",
        "blurb": "resolved table,\nutilisation,\nreplication",
        "band": "7 · Outputs & replication audit",
        "cards": [
            ("Resolved ATC table", "query → atc_code\nmatch_type"),
            ("DDD / DID results", "utilisation\nmeasures"),
            ("Replication audit", "SHA256 + code.R"),
        ],
    },
]

# Vertical layout: PIL y=0 is TOP — band 1 must be near the top (longcompass)
# Taller bands 3–4 / slightly taller card bands for larger body type without overlap.
YS = [0.108, 0.242, 0.400, 0.568, 0.698, 0.812, 0.922]
HS = [0.126, 0.118, 0.178, 0.140, 0.118, 0.116, 0.108]
RAIL_X0, RAIL_X1 = 0.022, 0.200
BAND_X0, BAND_X1 = 0.218, 0.978


def font(size: int, bold: bool = False) -> ImageFont.FreeTypeFont:
    name = "arialbd.ttf" if bold else "arial.ttf"
    path = Path(r"C:\Windows\Fonts") / name
    return ImageFont.truetype(str(path), size)


def px(xf: float, yf: float) -> tuple[int, int]:
    return int(xf * W), int(yf * H)


def rounded(draw: ImageDraw.ImageDraw, box, fill, outline, width=2, radius=28):
    draw.rounded_rectangle(box, radius=radius, fill=fill, outline=outline, width=width)


def text_center(draw, xy, text, fnt, fill):
    draw.text(xy, text, font=fnt, fill=fill, anchor="mm")


def text_left(draw, xy, text, fnt, fill):
    draw.text(xy, text, font=fnt, fill=fill, anchor="lm")


def multiline(draw, xy, text, fnt, fill, align="center", spacing=6):
    draw.multiline_text(xy, text, font=fnt, fill=fill, align=align, spacing=spacing, anchor="mm")


def arrow_down(draw, x, y0, y1, color=MAROON, shaft=10):
    # chunky filled arrow
    draw.rectangle([x - shaft // 2, y0, x + shaft // 2, y1 - 28], fill=color)
    draw.polygon([(x, y1), (x - 22, y1 - 32), (x + 22, y1 - 32)], fill=color)


def arrow_right(draw, x0, x1, y, color=MAROON):
    draw.line([(x0, y), (x1 - 18, y)], fill=color, width=5)
    draw.polygon([(x1, y), (x1 - 22, y - 12), (x1 - 22, y + 12)], fill=color)


def draw_matrix(draw, box, accent):
    x0, y0, x1, y1 = box
    cols, rows = 7, 5
    cw, rh = (x1 - x0) / cols, (y1 - y0) / rows
    for r in range(rows):
        for c in range(cols):
            on = (r * 3 + c * 2) % 5 != 0
            fill = accent if on else "#FFFFFF"
            draw.rectangle(
                [x0 + c * cw + 1, y0 + r * rh + 1, x0 + (c + 1) * cw - 1, y0 + (r + 1) * rh - 1],
                fill=fill, outline="#FFFFFF",
            )


def draw_bars(draw, box, colors):
    x0, y0, x1, y1 = box
    n = len(colors)
    gap = 6
    bw = (x1 - x0 - gap * (n - 1)) / n
    heights = [0.85, 0.55, 0.70, 0.40, 0.60][:n]
    for i, (col, hfrac) in enumerate(zip(colors, heights)):
        bh = (y1 - y0) * hfrac
        bx0 = x0 + i * (bw + gap)
        draw.rounded_rectangle([bx0, y1 - bh, bx0 + bw, y1], radius=6, fill=col)


def draw_lines(draw, box, color):
    x0, y0, x1, y1 = box
    for i in range(4):
        yy = y0 + 8 + i * ((y1 - y0 - 16) / 3)
        draw.line([(x0 + 8, yy), (x1 - 8, yy)], fill=color, width=4)


def main():
    img = Image.new("RGB", (W, H), BG)
    draw = ImageDraw.Draw(img)
    # Type scale for README / pkgdown (canvas is 3150px wide — sizes look small when scaled)
    f_title = font(86, bold=True)
    f_sub = font(40)
    f_band = font(48, bold=True)
    f_rail_t = font(40, bold=True)
    f_rail_b = font(36)
    f_card_t = font(42, bold=True)
    f_card_b = font(40)
    f_chip = font(42, bold=True)
    f_mono = font(36, bold=True)
    f_tag = font(32, bold=True)
    f_foot = font(36)
    f_num = font(40, bold=True)
    f_fn = font(40, bold=True)
    f_fn_sm = font(36, bold=True)

    # Title
    text_center(draw, (W // 2, int(0.024 * H)), "Architectural overview of the atcddd R package", f_title, MAROON)
    multiline(
        draw, (W // 2, int(0.048 * H)),
        "WHO ATC/DDD retrieval · name resolution with usage disambiguation · hierarchy · DDD/DID utilisation",
        f_sub, MUTED, spacing=8,
    )

    for i, (b, yf, hf) in enumerate(zip(BANDS, YS, HS)):
        # Rail card
        rx0, ry0 = px(RAIL_X0, yf - hf / 2)
        rx1, ry1 = px(RAIL_X1, yf + hf / 2)
        rounded(draw, [rx0, ry0, rx1, ry1], b["rail"], b["bord"], width=3, radius=32)
        # number circle top-left; title beside it (longcompass rail anatomy)
        circ_x = rx0 + 48
        circ_y = ry0 + 52
        draw.ellipse([circ_x - 34, circ_y - 34, circ_x + 34, circ_y + 34], fill=b["acc"])
        text_center(draw, (circ_x, circ_y), str(i + 1), f_num, "#FFFFFF")
        title_lines = b["title"].split("\n")
        ty = circ_y - (22 if len(title_lines) > 1 else 0)
        for j, line in enumerate(title_lines):
            text_left(draw, (circ_x + 46, ty + j * 40), line, f_rail_t, b["acc"])
        # blurb fills remaining rail body
        multiline(
            draw,
            ((rx0 + rx1) // 2, int(ry0 + 0.64 * (ry1 - ry0))),
            b["blurb"],
            f_rail_b,
            BODY,
            spacing=8,
        )

        # Content band
        bx0, by0 = px(BAND_X0, yf - hf / 2)
        bx1, by1 = px(BAND_X1, yf + hf / 2)
        lty_w = 5 if i == 3 else 3
        # dashed for resolve + outputs
        if i in (2, 6):
            rounded(draw, [bx0, by0, bx1, by1], b["fill"], b["bord"], width=4, radius=36)
        else:
            rounded(draw, [bx0, by0, bx1, by1], b["fill"], b["bord"], width=lty_w, radius=36)

        # in-band title — leave clear gap above card content
        text_left(draw, (bx0 + 28, by0 + 40), b["band"], f_band, b["acc"])

        inner_top = by0 + 90
        inner_bot = by1 - 24
        inner_h = inner_bot - inner_top
        caption_reserve = 112  # px under glyph for 1–2 line legends

        if i in (0, 1, 5):
            cards = b["cards"]
            n = len(cards)
            gap = 24
            cw = (bx1 - bx0 - 56 - gap * (n - 1)) / n
            for k, (ct, cb) in enumerate(cards):
                cx0 = bx0 + 28 + k * (cw + gap)
                cx1 = cx0 + cw
                rounded(draw, [cx0, inner_top, cx1, inner_bot], "#FFFFFF", b["bord"], width=2, radius=22)
                text_center(draw, ((cx0 + cx1) / 2, inner_top + 44), ct, f_card_t, b["acc"])
                # glyph area — keep clear of title and caption
                gbox = [cx0 + 22, inner_top + 88, cx1 - 22, inner_bot - caption_reserve]
                if i == 0 and k == 0:
                    draw_matrix(draw, gbox, MAROON)
                elif i == 0 and k == 1:
                    draw_lines(draw, gbox, PINK_DK)
                elif i == 0 and k == 2:
                    tag_w, tag_h, tag_gap = 100, 46, 12
                    total = 3 * tag_w + 2 * tag_gap
                    tx_start = (cx0 + cx1) / 2 - total / 2
                    mid_y = (gbox[1] + gbox[3]) / 2
                    for ti, lab in enumerate(["brand", "INN", "alias"]):
                        tx0 = tx_start + ti * (tag_w + tag_gap)
                        rounded(
                            draw,
                            [tx0, mid_y - tag_h / 2, tx0 + tag_w, mid_y + tag_h / 2],
                            PINK if ti == 0 else CYAN if ti == 1 else "#F5D7DF",
                            MAROON, width=2, radius=12,
                        )
                        text_center(draw, (tx0 + tag_w / 2, mid_y), lab, f_tag, INK)
                elif i == 0 and k == 3:
                    draw_bars(draw, gbox, [MAROON, TEAL, ORANGE, MUTED, PINK_DK])
                elif i == 1:
                    draw_bars(draw, gbox, [TEAL, MUTED, TEAL_INK, CYAN][:3])
                elif i == 5:
                    if k == 0:
                        draw_bars(draw, gbox, [TEAL, MUTED, ORANGE, MAROON, GREEN])
                    elif k == 1:
                        pts = []
                        steps = 20
                        for s in range(steps + 1):
                            xx = gbox[0] + s / steps * (gbox[2] - gbox[0])
                            yy = gbox[3] - (0.25 + 0.55 * s / steps + 0.05 * math.sin(s)) * (gbox[3] - gbox[1])
                            pts.append((xx, yy))
                        draw.line(pts, fill=TEAL, width=6)
                    elif k == 2:
                        cell_w, cell_h, cg = 108, 50, 14
                        grid_w = 2 * cell_w + cg
                        grid_h = 2 * cell_h + cg
                        gx0 = (cx0 + cx1) / 2 - grid_w / 2
                        gy0 = (gbox[1] + gbox[3]) / 2 - grid_h / 2
                        for ti, lab in enumerate(["mg", "IU", "mL", "mmol"]):
                            tx0 = gx0 + (ti % 2) * (cell_w + cg)
                            ty0 = gy0 + (ti // 2) * (cell_h + cg)
                            rounded(draw, [tx0, ty0, tx0 + cell_w, ty0 + cell_h], CYAN, TEAL_INK, 2, 10)
                            text_center(draw, (tx0 + cell_w / 2, ty0 + cell_h / 2), lab, f_tag, INK)
                    else:
                        draw_bars(draw, gbox, [MAROON, PINK_DK, TEAL, ORANGE, GREEN, MUTED])
                # caption under glyph — dark body ink, clear of bars
                multiline(
                    draw, ((cx0 + cx1) / 2, inner_bot - 52), cb, f_card_b, BODY, spacing=8,
                )

            # horizontal arrows between download cards (mid glyph band, not text)
            if i == 1:
                for k in range(n - 1):
                    cx0 = bx0 + 28 + k * (cw + gap)
                    cx1 = cx0 + cw
                    nx0 = bx0 + 28 + (k + 1) * (cw + gap)
                    arrow_right(
                        draw, cx1 + 2, nx0 - 2,
                        (inner_top + 88 + inner_bot - caption_reserve) / 2, b["acc"],
                    )

        elif i == 2:
            # Left: pipeline + hierarchy. Right: usage callout (no overlap).
            callout_w = 400
            left_right = bx1 - 28 - callout_w - 28
            stages = b["pipeline"]
            gap = 12
            total_w = left_right - bx0 - 28
            cw = (total_w - gap * (len(stages) - 1)) / len(stages)
            py = inner_top + 24
            chip_h = 80
            for k, st in enumerate(stages):
                sx0 = bx0 + 28 + k * (cw + gap)
                rounded(draw, [sx0, py, sx0 + cw, py + chip_h], "#FFFFFF", b["bord"], 2, 16)
                text_center(draw, (sx0 + cw / 2, py + chip_h / 2), st, f_chip, MAROON)
                if k < len(stages) - 1:
                    arrow_right(draw, sx0 + cw + 2, sx0 + cw + gap - 2, py + chip_h / 2, MAROON)
            # usage callout — dedicated right column
            ux0, uy0 = bx1 - 28 - callout_w, inner_top + 8
            uy1 = inner_bot - 8
            mid_x = (ux0 + bx1 - 28) / 2
            rounded(draw, [ux0, uy0, bx1 - 28, uy1], "#FFF8FB", MAROON, 3, 18)
            text_center(draw, (mid_x, uy0 + 70), "Usage filter", f_card_t, MAROON)
            multiline(
                draw, (mid_x, (uy0 + uy1) / 2 + 28),
                "indication +\nadm_r\n→ unique ATC",
                f_card_b, BODY, spacing=16,
            )
            # hierarchy under pipeline only — pull down to reduce empty band
            hy = py + chip_h + 56
            hcols = b["hierarchy"]
            hcolors = [MAROON, TEAL_INK, TEAL, MUTED, ORANGE]
            hw = (total_w - 16 * (len(hcols) - 1)) / len(hcols)
            hh = 76
            for k, (lab, col) in enumerate(zip(hcols, hcolors)):
                hx0 = bx0 + 28 + k * (hw + 16)
                rounded(draw, [hx0, hy, hx0 + hw, hy + hh], col, col, 1, 14)
                text_center(draw, (hx0 + hw / 2, hy + hh / 2), lab, f_mono, "#FFFFFF")
                if k < len(hcols) - 1:
                    arrow_right(draw, hx0 + hw + 2, hx0 + hw + 14, hy + hh / 2, BODY)
            text_left(
                draw, (bx0 + 28, hy + hh + 56),
                "ATC L1–L5  ·  match_type · status/reason  ·  name + usage → one code",
                f_card_b, BODY,
            )

        elif i == 3:
            fns = b["fns"]
            rows = [fns[0:5], fns[5:10], fns[10:15]]
            gap_x, gap_y = 12, 16
            chip_h = 96
            footer_h = 48
            block_h = 3 * chip_h + 2 * gap_y
            avail = (inner_bot - footer_h) - inner_top
            start_y = inner_top + max(6, (avail - block_h) / 2)
            for r, row in enumerate(rows):
                cw = (bx1 - bx0 - 56 - gap_x * (len(row) - 1)) / len(row)
                for k, lab in enumerate(row):
                    fx0 = bx0 + 28 + k * (cw + gap_x)
                    fy0 = start_y + r * (chip_h + gap_y)
                    rounded(draw, [fx0, fy0, fx0 + cw, fy0 + chip_h], "#FCE8E8", MAROON, 2, 16)
                    ff = f_fn if f_fn.getlength(lab) <= cw - 28 else f_fn_sm
                    text_center(draw, (fx0 + cw / 2, fy0 + chip_h / 2), lab, ff, MAROON)
            text_center(
                draw, ((bx0 + bx1) / 2, inner_bot - 20),
                "atc_from_text()   ·   atc_code_counts()   ·   atc_add_synonym()   ·   preprocess_drug_name()   ·   atc_resolve_view()",
                f_foot, BODY,
            )

        elif i == 4:
            # left list
            lx0, lx1 = bx0 + 28, bx0 + 480
            rounded(draw, [lx0, inner_top, lx1, inner_bot], "#FFFFFF", b["bord"], 2, 22)
            text_center(draw, ((lx0 + lx1) / 2, inner_top + 42), "Cached objects", f_card_t, b["acc"])
            for j, lab in enumerate(b["left"]):
                text_left(draw, (lx0 + 36, inner_top + 100 + j * 48), "•  " + lab, f_card_b, BODY)
            # logo
            if LOGO.exists():
                logo = Image.open(LOGO).convert("RGBA")
                target = 250
                logo.thumbnail((target, target), Image.Resampling.LANCZOS)
                lx = int((bx0 + bx1) / 2 - logo.size[0] / 2)
                ly = int((inner_top + inner_bot) / 2 - logo.size[1] / 2)
                img.paste(logo, (lx, ly), logo)
            # right list
            rx0, rx1 = bx1 - 480, bx1 - 28
            rounded(draw, [rx0, inner_top, rx1, inner_bot], "#FFFFFF", b["bord"], 2, 22)
            text_center(draw, ((rx0 + rx1) / 2, inner_top + 42), "Audit utilities", f_card_t, b["acc"])
            for j, lab in enumerate(b["right"]):
                text_left(draw, (rx0 + 36, inner_top + 100 + j * 48), "•  " + lab, f_card_b, BODY)

        elif i == 6:
            cards = b["cards"]
            n = len(cards)
            gap = 26
            cw = (bx1 - bx0 - 56 - gap * (n - 1)) / n
            for k, (ct, cb) in enumerate(cards):
                cx0 = bx0 + 28 + k * (cw + gap)
                cx1 = cx0 + cw
                rounded(draw, [cx0, inner_top, cx1, inner_bot], "#FFFFFF", b["bord"], 2, 22)
                text_center(draw, ((cx0 + cx1) / 2, inner_top + 44), ct, f_card_t, b["acc"])
                gbox = [cx0 + 28, inner_top + 88, cx1 - 28, inner_bot - caption_reserve]
                if k == 0:
                    labs = ["H02AB02", "S01BA01", "D07AB19", "R01AD03"]
                    cols = [MAROON, TEAL, ORANGE, MUTED]
                    row_h = (gbox[3] - gbox[1]) / 4
                    for j, (lab, col) in enumerate(zip(labs, cols)):
                        yy = gbox[1] + j * row_h
                        ww = (gbox[2] - gbox[0]) * (0.95 - j * 0.08)
                        rounded(
                            draw,
                            [gbox[0], yy + 4, gbox[0] + ww, yy + row_h - 4],
                            col, col, 1, 10,
                        )
                        text_left(draw, (gbox[0] + 14, yy + row_h / 2), lab, f_tag, "#FFFFFF")
                elif k == 1:
                    pts = []
                    for s in range(24):
                        xx = gbox[0] + s / 23 * (gbox[2] - gbox[0])
                        yy = gbox[3] - (0.3 + 0.5 * s / 23 + 0.08 * math.sin(s / 2)) * (gbox[3] - gbox[1])
                        pts.append((xx, yy))
                    draw.line(pts, fill=MAROON, width=6)
                else:
                    draw_bars(draw, gbox, [MAROON, TEAL, ORANGE, GREEN])
                multiline(
                    draw, ((cx0 + cx1) / 2, inner_bot - 52), cb, f_card_b, BODY, spacing=8,
                )

        # down arrow between rail cards
        if i < len(BANDS) - 1:
            next_yf = YS[i + 1]
            next_hf = HS[i + 1]
            y_start = int((yf + hf / 2) * H) + 4
            y_end = int((next_yf - next_hf / 2) * H) - 4
            if y_end > y_start + 40:
                arrow_down(draw, int(((RAIL_X0 + RAIL_X1) / 2) * W), y_start, y_end, MAROON, shaft=12)

    # Footer
    text_center(
        draw, (W // 2, int(0.985 * H)),
        "Package code MIT; WHO ATC/DDD retrieved at runtime under WHOCC terms (not redistributed).",
        f_foot, BODY,
    )

    OUT_MAN.parent.mkdir(parents=True, exist_ok=True)
    OUT_VIG.parent.mkdir(parents=True, exist_ok=True)
    img.save(OUT_MAN, "PNG", optimize=True)
    img.save(OUT_VIG, "PNG", optimize=True)
    print("Wrote", OUT_MAN)
    print("Wrote", OUT_VIG)


if __name__ == "__main__":
    main()
