# Run once: installs only the packages that are missing.
required <- c("here", "readr", "readxl", "dplyr", "lubridate", "zoo", "moments",
              "tseries", "FinTS", "rugarch", "vars")
missing <- required[!vapply(required, requireNamespace, logical(1), quietly = TRUE)]
if (length(missing)) install.packages(missing, repos = "https://cloud.r-project.org")
message("All required packages are installed.")
# Optional version locking: install.packages("renv"); renv::init(); renv::snapshot()
