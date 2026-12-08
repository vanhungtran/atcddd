# Rebuild man/figures/atcddd_overview.png (+ vignette copy).
# Uses the AI4SciFig-measured longcompass palette (scifig reference) via
# the Python renderer in _scifig_tmp/render_overview_svg.py.

py <- file.path(
  Sys.getenv("USERPROFILE"),
  "OneDrive", "AI4SciFig", "engine", ".venv", "Scripts", "python.exe"
)
script <- file.path("man", "figures", "render_overview_longcompass.py")

# Prefer packaged copy under man/figures; fall back to _scifig_tmp
if (!file.exists(script)) {
  script <- file.path("_scifig_tmp", "render_overview_svg.py")
}
if (!file.exists(py)) {
  stop("AI4SciFig venv python not found: ", py, call. = FALSE)
}
if (!file.exists(script)) {
  stop("Overview renderer not found: ", script, call. = FALSE)
}

status <- system2(py, shQuote(normalizePath(script)), stdout = TRUE, stderr = TRUE)
cat(paste(status, collapse = "\n"), "\n")
if (!is.null(attr(status, "status")) && attr(status, "status") != 0) {
  stop("Overview render failed", call. = FALSE)
}
