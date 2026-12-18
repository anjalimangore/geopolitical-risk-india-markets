# 02. Returns, 20-day volatility and the merged master dataset.
# Index returns: log(P_t / P_{t-1}) (decimal units, additive over time).
# Macro returns: simple returns (P_t - P_{t-1}) / P_{t-1}, as in the original work.
# Volatility: 20-day rolling SD of returns, not annualised. Consecutive windows
# share 19 observations, so the series is highly autocorrelated by construction.
source(here::here("R", "utils.R"))

series <- lapply(INDICES, function(ix) {
  d <- load_processed(paste0(ix, "_close.csv")) %>% arrange(Date)
  r <- log(d$Close / dplyr::lag(d$Close))
  # na.rm = TRUE is kept from the original: the first full window uses 19 returns
  v <- rollapply(r, width = 20, FUN = sd, fill = NA, align = "right", na.rm = TRUE)
  out <- data.frame(Date = d$Date, r, v)
  names(out) <- c("Date", paste0(ix, "_Return"), paste0(ix, "_Volatility_20D"))
  out
})

macro <- load_processed("Macro.csv") %>% arrange(Date)
macro_returns <- macro %>%
  mutate(across(c(SP500, Crude_Oil, Gold, USD_INR),
                ~ (.x - dplyr::lag(.x)) / dplyr::lag(.x), .names = "{.col}_Return"))
save_csv(macro_returns, "data", "processed", "Macro_returns.csv")

# NIFTY 50 trading days define the calendar; missing values stay missing
master <- Reduce(function(a, b) left_join(a, b, by = "Date"),
                 c(series, list(load_processed("GPR.csv"),
                                load_processed("India_VIX.csv"), macro)))
stopifnot(!anyDuplicated(master$Date))
save_csv(master, "data", "processed", "master_data.csv")

analysis <- master %>%
  filter(!if_any(c(NIFTY50_Volatility_20D, GPR, India_VIX, SP500, Crude_Oil,
                   Gold, USD_INR), is.na))
save_csv(analysis, "data", "processed", "analysis_data.csv")

missing_report <- data.frame(Variable = names(master),
                             Missing = colSums(is.na(master)), Rows = nrow(master))
save_csv(missing_report, "results", "descriptive", "missing_values.csv")
message("02 complete: ", nrow(master), " rows in master_data")
