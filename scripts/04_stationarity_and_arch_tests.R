# 04. Stationarity and ARCH-effect tests.
# ADF (H0: unit root). KPSS (H0: stationary) is added as a cross-check.
# tseries truncates p-values to its table range (e.g. 0.01 means "<= 0.01").
# ARCH-LM (H0: no ARCH effect, 12 lags) justifies GARCH-type models.
source(here::here("R", "utils.R"))
master <- load_processed("master_data.csv")
vars_to_test <- c(RETURN_COLS, VOL_COLS, "GPR", "GPR_ACT", "GPR_THREAT",
                  "GPR_MA7", "GPR_MA30", "India_VIX")
need_cols(master, vars_to_test, "master_data")

stationarity <- bind_rows(lapply(vars_to_test, function(v) {
  x <- as.numeric(na.omit(master[[v]]))
  a <- suppressWarnings(tseries::adf.test(x))
  k <- suppressWarnings(tseries::kpss.test(x))
  data.frame(Variable = v, N = length(x), ADF_stat = unname(a$statistic),
             ADF_p = a$p.value, KPSS_stat = unname(k$statistic), KPSS_p = k$p.value)
}))
save_csv(stationarity, "results", "tests", "stationarity.csv")

arch <- bind_rows(lapply(RETURN_COLS, function(v) {
  t <- FinTS::ArchTest(as.numeric(na.omit(master[[v]])), lags = 12)
  data.frame(Variable = v, LM_stat = unname(t$statistic), p_value = t$p.value)
}))
arch$Holm_p <- p.adjust(arch$p_value, "holm")
save_csv(arch, "results", "tests", "arch_lm.csv")
print(stationarity); print(arch)
message("04 complete")
