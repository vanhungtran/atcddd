<div align="center">
  <img src="reference/figures/logo.png" width="200" alt="atcddd logo"/>
  <h1>atcddd</h1>
  <h3><em>Work with ATC Drug Classification Codes in R</em></h3>
  <br>
  
  [![Lifecycle: stable](https://img.shields.io/badge/lifecycle-stable-brightgreen.svg)](https://lifecycle.r-lib.org/articles/stages.html)
  [![R-CMD-check](https://github.com/vanhungtran/atcddd/actions/workflows/R-CMD-check.yaml/badge.svg)](https://github.com/vanhungtran/atcddd/actions)
  [![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
  [![DOI](https://zenodo.org/badge/DOI/10.5281/zenodo.21360365.svg)](https://doi.org/10.5281/zenodo.21360365)
</div>

<br>

> 🧬 A complete R toolkit for the WHO Anatomical Therapeutic Chemical (ATC) classification system and Defined Daily Doses (DDD).  
> **Download once · Search offline · Brand synonyms · Fuzzy matching · DDD computation · Hierarchy navigation · Clinical text extraction**

---

## ✨ What is atcddd?

Imagine you're a pharmacoepidemiologist with a list of drug names — aspirin, lipitor, metformin — and you need their ATC codes and Defined Daily Doses. You could browse the WHO website one drug at a time... or you could type:

```r
library(atcddd)

# Step 1: Download the WHO ATC/DDD Index (one-time setup)
atc_download()

# Step 2: Resolve drug names — instantly, offline
resolve_atc("aspirin", source = "local")
```

And get back: `N02BA01 · acetylsalicylic acid · DDD: 3 g (Oral)` — offline, after a single download.

**atcddd** is a crawler, parser, and search toolkit. Download the current WHO ATC/DDD Index (6,982 codes, 6,218 DDD entries) once with `atc_download()`, then search, resolve, compute, and explore without ever needing an internet connection again. It also knows brand names (lipitor → atorvastatin), handles typos (acetominophen → paracetamol), and can compute DDDs from raw prescription data.

---

## 🚀 Install

```r
remotes::install_github("vanhungtran/atcddd")
library(atcddd)

# Download the WHO ATC/DDD Index (required one-time step)
atc_download()
```

---

## 🧪 In 30 Seconds

<table>
<tr>
<td width="50%" valign="top">

**🔍 Instant drug lookup**
```r
resolve_atc("aspirin")
resolve_atc("lipitor")
resolve_batch(
  c("aspirin", "tylenol", "advil")
)
```

</td>
<td width="50%" valign="top">

**💊 Compute DDDs from prescriptions**
```r
compute_ddd(data.frame(
  atc_code = c("N02BA01", "C10AA05"),
  quantity = c(100, 30),
  strength = c(500, 20)
))
```

</td>
</tr>
<tr>
<td width="50%" valign="top">

**🌳 Explore the hierarchy**
```r
atc_children("C10AA", codes)
atc_descendants("N", codes)
atc_level("N02BE01")      # → 5
atc_parent("N02BE01")     # → N02BE
```

</td>
<td width="50%" valign="top">

**📝 Extract from clinical notes**
```r
atc_from_text(
  "Patient on metformin 500mg and lipitor 20mg"
)
```

</td>
</tr>
</table>

---

## 📊 What's in the Data?

The WHO ATC classification organises every drug into a 5-level tree, from broad anatomical groups down to individual substances:

| Level | Pattern | Example | Meaning |
|-------|---------|---------|---------|
| 1 · Anatomical | `N` | N | Nervous system |
| 2 · Therapeutic | `N02` | N02 | Analgesics |
| 3 · Pharmacological | `N02B` | N02B | Other analgesics & antipyretics |
| 4 · Chemical | `N02BE` | N02BE | Anilides |
| 5 · Substance | `N02BE01` | N02BE01 | Paracetamol |

**6,982 codes · 6,218 DDD entries** — downloaded on demand with `atc_download()`, cached locally for offline use. Data are crawled from WHO and are current as of your last download.

---


## Functions

`atc_download()` stores the WHO index on this machine. `atc_load_db()` reads that cache. The tables below are one local cache: 6,982 codes and 6,218 DDD rows. Level-1 letters are not rows in the codes table.

### `normalize_atc_code()` and `is_valid_atc_code()`

`normalize_atc_code()` trims spaces, strips separators, and uppercases. `is_valid_atc_code()` accepts only the canonical form, so normalise first. `is_valid_atc()` is the same check.

| Input | `normalize_atc_code()` | `is_valid_atc_code()` on the input |
|-------|------------------------|-------------------------------------|
| ` n02be01 ` | `N02BE01` | FALSE |
| `X01-AA-01` | `X01AA01` | FALSE |
| `N02BE01` | `N02BE01` | TRUE |

### `resolve_batch()`

`resolve_batch()` maps names to one ATC code, offline, after the download. `resolve_atc()` is the single-name form. `search_drug()`, `fuzzy_match_drug()`, `atc_from_text()`, `atc_add_synonym()`, `preprocess_drug_name()`, and `atc_resolve_view()` use the same cache.

| Query | ATC code | Name | DDD | Route |
|-------|----------|------|-----|-------|
| aspirin | `N02BA01` | acetylsalicylic acid | 3 g | O |
| lipitor | `C10AA05` | atorvastatin | 20 mg | O |

### `atc_code_counts()`

Codes stored in the cache, by level.

![Codes at each ATC level in the local cache](reference/figures/readme-atc-pyramid-v2.png)

| Level | Codes |
|-------|------:|
| 2 | 94 |
| 3 | 271 |
| 4 | 939 |
| 5 | 5,678 |

### `atc_children()`, `atc_parent()`, and `atc_level()`

`atc_children("C10AA", codes)` returns the statins. `atc_parent("N02BE01")` is `N02BE`. `atc_level("N02BE01")` is 5. `atc_descendants()` returns every code under a parent.

| ATC code | Name |
|----------|------|
| `C10AA01` | simvastatin |
| `C10AA02` | lovastatin |
| `C10AA03` | pravastatin |
| `C10AA04` | fluvastatin |
| `C10AA05` | atorvastatin |
| `C10AA06` | cerivastatin |
| `C10AA07` | rosuvastatin |
| `C10AA08` | pitavastatin |

### `atc_branch_counts()`

`n_substances` is the number of Level-5 codes under each node. The figure is the nervous-system branch. The table is the level-2 rows. The root `N` has 666 substances.

![Nervous-system subgroups. Block width is the Level-5 count.](reference/figures/readme-branch-icicle.png)

| Code | Name | Level-5 substances |
|------|------|-------------------:|
| `N01` | ANESTHETICS | 60 |
| `N02` | ANALGESICS | 151 |
| `N03` | ANTIEPILEPTICS | 49 |
| `N04` | ANTI-PARKINSON DRUGS | 39 |
| `N05` | PSYCHOLEPTICS | 185 |
| `N06` | PSYCHOANALEPTICS | 125 |
| `N07` | OTHER NERVOUS SYSTEM DRUGS | 57 |

### `ddd_availability()`

Share of Level-5 substances with a DDD. `without_ddd` is the remainder. The pale part of each bar is that remainder.

![Substances with a DDD (solid) and without one (pale), by anatomical group](reference/figures/readme-coverage-split.png)

| Group | Substances | With a DDD | Without | Percent |
|-------|----------:|-----------:|--------:|--------:|
| H | 93 | 58 | 35 | 62.4 |
| N | 666 | 378 | 288 | 56.8 |
| J | 615 | 344 | 271 | 55.9 |
| R | 401 | 190 | 211 | 47.4 |
| G | 291 | 131 | 160 | 45.0 |
| M | 243 | 106 | 137 | 43.6 |
| C | 657 | 285 | 372 | 43.4 |
| A | 706 | 301 | 405 | 42.6 |
| L | 562 | 236 | 326 | 42.0 |
| B | 270 | 105 | 165 | 38.9 |
| P | 139 | 50 | 89 | 36.0 |
| V | 326 | 19 | 307 | 5.8 |
| D | 395 | 16 | 379 | 4.1 |
| S | 316 | 11 | 305 | 3.5 |

### `ddd_route_reference()`

Every route of one substance, on the scale of a reference route. For sumatriptan (`N02CC01`) the reference is oral, 50 mg. `ddd_route_comparison()` returns the same rows without the ratio.

![Sumatriptan routes on the oral DDD scale. The line is 50 mg.](reference/figures/readme-route-reference.png)

| Route | DDD | Ratio to oral |
|-------|-----|--------------:|
| Oral | 50 mg | 1 |
| Nasal | 20 mg | 0.40 |
| Parenteral | 6 mg | 0.12 |
| Rectal | 25 mg | 0.50 |

### `ddd_route_counts()`

Substances that have a DDD, by anatomical group and route.

![DDD coverage by anatomical group and route](reference/figures/readme-ddd-heatmap-v2.png)

### `ddd_unit_counts()`

Mass (mg, g, mcg) is 2,663 of the 2,767 DDD rows in this cache.

![Unit families of assigned DDDs](reference/figures/readme-ddd-units.png)

| Family | DDD rows | Substances |
|--------|--------:|-----------:|
| mass | 2,663 | 2,137 |
| unit | 91 | 83 |
| volume | 8 | 8 |
| tablet | 2 | 2 |
| lsu | 2 | 1 |
| mmol | 1 | 1 |

### `compute_ddd()` and `compute_did()`

100 tablets of 500 mg aspirin, and 30 tablets of 20 mg atorvastatin, both oral.

| ATC code | Quantity | Strength | DDD | DDD ratio |
|----------|--------:|----------|-----|----------:|
| `N02BA01` | 100 | 500 mg | 3 g | 16.7 |
| `C10AA05` | 30 | 20 mg | 20 mg | 30 |

`compute_did()` on those two rows, for a population of 10,000 over 30 days, is 0.156 DDD per 1,000 inhabitants per day (46.7 DDD in total).

### Live retrieval and export

| Function | What it returns |
|----------|-----------------|
| `atc_download()` | WHO index, written to the user cache |
| `atc_load_db()` | Cached codes and DDD tables |
| `atc_load_common_names()` | Packaged brand and synonym patterns |
| `atc_roots_default()` | The 14 Level-1 letters |
| `atc_crawl()` | Codes and DDD rows for selected roots |
| `get_atc_data()` | Live rows for one code, or its children |
| `get_atc_hierarchy()` | Live parent-child tree |
| `atc_write_csv()` | Stamped CSV files |
| `atc_manifest()` / `atc_write_manifest()` | SHA256 checksums for those files |

The [overview vignette](https://vanhungtran.github.io/atcddd/articles/atcddd-overview.html) runs every exported function once.

---

## 🎯 Why atcddd?

| Feature | **atcddd** | AMR (CRAN) |
|---------|:----------:|:----------:|
| **All ATC groups** (not just antimicrobials) | ✅ | ❌ |
| **Offline drug name lookup** | ✅ | ❌ |
| **Fuzzy matching** (typos) | ✅ | ❌ |
| **Brand name synonyms** | ✅ | ❌ |
| **Free-text extraction** | ✅ | ⚠️ limited |
| **DDD computation** with unit conversion | ✅ | ❌ |
| **Hierarchy tools** | ✅ | ❌ |
| **ATC/DDD coverage** | 6,982 codes (downloaded) | ~620 drugs |

---

## 📖 Vignettes

| Vignette | What you'll learn |
|----------|-------------------|
| [Getting Started](https://vanhungtran.github.io/atcddd/articles/vignettes.html) | ATC levels, the DDD definition, and the local cache |
| [Overview](https://vanhungtran.github.io/atcddd/articles/atcddd-overview.html) | One example of each exported function |
| [Navigating the ATC Hierarchy](https://vanhungtran.github.io/atcddd/articles/atc-hierarchy.html) | Parents, children, descendants, ancestry |
| [Working with DDDs](https://vanhungtran.github.io/atcddd/articles/ddd-analysis.html) | Understanding DDD coverage and data quality |
| [Computing DDDs](https://vanhungtran.github.io/atcddd/articles/computing-ddd.html) | Prescription data → DDDs, step by step |

---

## 📖 Citation

If you use `atcddd` in your work, please cite:

> Van Hung (Huynh) TRAN. (2026). vanhungtran/atcddd: v0.2.0 (Version v0.2.0) [Computer software]. Zenodo. https://doi.org/10.5281/zenodo.21360365

```bibtex
@software{tran2026atcddd,
  author    = {Van Hung (Huynh) TRAN},
  title     = {vanhungtran/atcddd: v0.2.0},
  year      = {2026},
  publisher = {Zenodo},
  version   = {v0.2.0},
  doi       = {10.5281/zenodo.21360365}
}
```

---

## 🤝 Contributing

Bug reports, feature requests, and pull requests are welcome.  
See [CONTRIBUTING.md](CONTRIBUTING.md) and the [Code of Conduct](CODE_OF_CONDUCT.md).

---

## 📜 License

**Package source code:** MIT © 2025 Lucas VHH TRAN. See [LICENSE.md](LICENSE.md).

**ATC/DDD data:** © WHO Collaborating Centre for Drug Statistics Methodology. Available from <https://atcddd.fhi.no/> subject to the provider's terms of use. **Built source packages exclude WHO data.** Users retrieve the data via `atc_download()`. Downloaded data retain the original copyright and terms of the WHO Collaborating Centre. See <https://atcddd.fhi.no/use_of_atc_ddd/> for details.

---

<div align="center">
<br>
<em>Built with 💊 and 🧬 for the R health data science community.</em>
<br><br>
</div>
