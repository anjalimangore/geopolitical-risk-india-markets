# 03. Descriptive statistics and correlations.
# Kurtosis is raw (normal = 3); values above 3 indicate fat tails.
# Correlations are descriptive only: they do not show causation, and p-values of
# cor.test() assume independent observations, which time series violate.
source(here::here("R", "utils.R"))
master <- load_processed("master_data.csv")
need_cols(master, c(RETURN_COLS, VOL_COLS, "GPR", "India_VIX"), "master_data")

describe <- function(cols) {
  bind_rows(lapply(seq_along(cols), function(i) {
    x <- na.omit(master[[cols[i]]])
    data.frame(Index = LABELS[i], N = length(x), Mean = mean(x), SD = sd(x),
               Min = min(x), Max = max(x), Skewness = moments::skewness(x),
               Kurtosis = moments::kurtosis(x))
  }))
}
save_csv(describe(RETURN_COLS), "results", "descriptive", "return_statistics.csv")
save_csv(describe(VOL_COLS), "results", "descriptive", "volatility_statistics.csv")

save_cor <- function(df, file) {
  m <- cor(df, use = "pairwise.complete.obs")
  save_csv(data.frame(Variable = rownames(m), m), "results", "descriptive", file)
}
save_cor(master[VOL_COLS], "correlation_volatility.csv")
save_cor(master[c("GPR", VOL_COLS)], "correlation_gpr_volatility.csv")
save_cor(master[c("India_VIX", VOL_COLS)], "correlation_vix_volatility.csv")
# Price LEVELS are trending: treat this table with caution (spurious correlation)
save_cor(master[c("GPR", "SP500", "Crude_Oil", "Gold", "USD_INR")],
         "correlation_gpr_macro_levels.csv")
save_cor(load_processed("Macro_returns.csv") %>% select(ends_with("_Return")),
         "correlation_macro_returns.csv")

# Daily change in GPR (lags 0, 1, 3, 5) against NIFTY 50 volatility
lagged <- master %>% arrange(Date) %>% mutate(GPR_Change = GPR - dplyr::lag(GPR))
lag_table <- bind_rows(lapply(c(0, 1, 3, 5), function(k) {
  t <- cor.test(dplyr::lag(lagged$GPR_Change, k), lagged$NIFTY50_Volatility_20D)
  data.frame(Lag = k, Correlation = unname(t$estimate), p_value = t$p.value)
}))
lag_table$Holm_p <- p.adjust(lag_table$p_value, "holm")
save_csv(lag_table, "results", "descriptive", "gpr_change_lag_correlations.csv")
message("03 complete")
