# Shared packages, constants and helpers. Sourced by every script.
pkgs <- c("here", "readr", "readxl", "dplyr", "lubridate", "zoo", "moments",
          "tseries", "FinTS", "rugarch", "vars")
absent <- pkgs[!vapply(pkgs, requireNamespace, logical(1), quietly = TRUE)]
if (length(absent)) stop("Missing packages: ", paste(absent, collapse = ", "),
                         ". Run source('requirements_packages.R') first.")
suppressPackageStartupMessages({
  library(here); library(readr); library(readxl); library(dplyr); library(lubridate)
  library(zoo); library(rugarch); library(vars)
})
# vars loads MASS, which masks dplyr::select
select <- dplyr::select

# Column stems, in the order used throughout the project
INDICES <- c("NIFTY50", "NIFTY_IT", "NIFTY_Energy", "NIFTY_Bank", "NIFTY_Defence")
LABELS  <- c("NIFTY50", "IT", "Energy", "Bank", "Defence")
RETURN_COLS <- paste0(INDICES, "_Return")
VOL_COLS    <- paste0(INDICES, "_Volatility_20D")

need_file <- function(path) {
  if (!file.exists(path)) stop("Required file not found: ", path,
                               "\nSee README.md (Data and Execution).", call. = FALSE)
  path
}
need_cols <- function(df, cols, what) {
  miss <- setdiff(cols, names(df))
  if (length(miss)) stop(what, " is missing column(s): ",
                         paste(miss, collapse = ", "), call. = FALSE)
  invisible(df)
}
save_csv <- function(x, ...) {
  path <- here(...)
  dir.create(dirname(path), recursive = TRUE, showWarnings = FALSE)
  write_csv(x, path)
}
load_processed <- function(file) {
  read_csv(need_file(here("data", "processed", file)), show_col_types = FALSE)
}
stars <- function(p) ifelse(p < 0.01, "***", ifelse(p < 0.05, "**",
                     ifelse(p < 0.10, "*", "Not Significant")))
