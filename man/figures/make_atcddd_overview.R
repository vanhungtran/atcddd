# Rebuild man/figures/atcddd_overview.png (+ vignette copy).
# Requires SCIFIG_PYTHON (venv python with Pillow) or python on PATH.

py <- Sys.getenv("SCIFIG_PYTHON", unset = "")
if (!nzchar(py)) {
  py <- Sys.which("python")
}
script <- file.path("man", "figures", "render_overview_longcompass.py")

if (!file.exists(script)) {
  script <- file.path("_scifig_tmp", "render_overview_svg.py")
}
if (!nzchar(py) || !file.exists(py)) {
  stop("Set SCIFIG_PYTHON to a Python with Pillow, or put python on PATH.", call. = FALSE)
}
if (!file.exists(script)) {
  stop("Overview renderer not found: ", script, call. = FALSE)
}

status <- system2(py, shQuote(normalizePath(script)), stdout = TRUE, stderr = TRUE)
cat(paste(status, collapse = "\n"), "\n")
if (!is.null(attr(status, "status")) && attr(status, "status") != 0) {
  stop("Overview render failed", call. = FALSE)
}
