# 05. GARCH-family and GARCH-X models.
# GARCH: symmetric volatility clustering. GJR and eGARCH: allow bad and good news
# to differ. GARCH-X: standardised GPR enters the VARIANCE equation; in eGARCH
# its coefficient (vxreg1) acts on log variance. Compare AIC/BIC (lower is better)
# only across models fitted to the same sample.
# A model is usable only if it converged AND its standardised residuals show no
# remaining autocorrelation or ARCH effect. Read the diagnostics before quoting it.
source(here::here("R", "utils.R"))
master <- load_processed("master_data.csv") %>% arrange(Date)
need_cols(master, c(RETURN_COLS, "GPR", "GPR_ACT", "GPR_THREAT"), "master_data")
out_dir <- here("results", "garch")
set.seed(123)  # the hybrid solver may use random restarts

fit_garch <- function(returns, model, arma, dist, xreg = NULL) {
  spec <- ugarchspec(
    variance.model = list(model = model, garchOrder = c(1, 1),
                          external.regressors = xreg),
    mean.model = list(armaOrder = arma, include.mean = TRUE),
    distribution.model = dist)
  ugarchfit(spec, data = returns, solver = "hybrid")
}

diagnose <- function(fit) {
  if (convergence(fit) != 0) stop("did not converge")
  z <- as.numeric(residuals(fit, standardize = TRUE))
  ic <- infocriteria(fit)
  data.frame(Convergence = convergence(fit), AIC = ic[1], BIC = ic[2],
             LB_Residual_p = Box.test(z, 10, "Ljung-Box")$p.value,
             LB_Squared_p  = Box.test(z^2, 10, "Ljung-Box")$p.value,
             ARCH_LM_p = unname(FinTS::ArchTest(z, lags = 10)$p.value))
}

## A. Univariate models for NIFTY 50 ----------------------------------------
r50 <- na.omit(master$NIFTY50_Return)
candidates <- list(
  GARCH_const = list("sGARCH", c(0, 0), "std"),
  GARCH_ARMA11 = list("sGARCH", c(1, 1), "std"),
  GJR_const = list("gjrGARCH", c(0, 0), "std"),
  GJR_ARMA11 = list("gjrGARCH", c(1, 1), "std"),
  EGARCH_ARMA11 = list("eGARCH", c(1, 1), "std"),
  EGARCH_ARMA11_sstd = list("eGARCH", c(1, 1), "sstd"),
  EGARCH_MA1_sstd = list("eGARCH", c(0, 1), "sstd"))
fits <- lapply(candidates, function(s) fit_garch(r50, s[[1]], s[[2]], s[[3]]))
comparison <- bind_rows(lapply(names(fits), function(n) {
  tryCatch(cbind(Model = n, diagnose(fits[[n]])),
           error = function(e) { warning(n, ": ", conditionMessage(e)); NULL })
}))
save_csv(comparison, "results", "garch", "univariate_comparison.csv")
writeLines(unlist(lapply(names(fits), function(n) {
  c(paste("=====", n, "====="), capture.output(show(fits[[n]])))
})), file.path(out_dir, "univariate_full_output.txt"))

# Diagnostics for the preferred specification in the original work
main <- fits$EGARCH_MA1_sstd
if (convergence(main) == 0) {
  for (w in c(4, 5)) {
    png(file.path(out_dir, paste0("egarch_diagnostic_", w, ".png")), 900, 600)
    plot(main, which = w)
    dev.off()
  }
  extremes <- data.frame(
    Date = master$Date[!is.na(master$NIFTY50_Return)],
    Std_Residual = as.numeric(residuals(main, standardize = TRUE))) %>%
    arrange(desc(abs(Std_Residual))) %>% head(10) %>%
    left_join(select(master, Date, NIFTY50_Return, GPR, GPR_ACT, GPR_THREAT,
                     India_VIX), by = "Date")
  save_csv(extremes, "results", "garch", "largest_standardised_residuals.csv")
}

## B. GARCH-X: 5 indices x 3 GPR measures ------------------------------------
# lag = 0 is the original specification. lag = 1 is a sensitivity check: the GPR
# value for day t (from that day's newspapers) may not be known at the NSE close.
run_garch_x <- function(return_var, risk_var, lag) {
  d <- master
  d$x <- if (lag > 0) dplyr::lag(d[[risk_var]], lag) else d[[risk_var]]
  d <- d[complete.cases(d[, c(return_var, "x")]), ]
  if (nrow(d) < 100) stop("fewer than 100 observations")
  fit <- fit_garch(d[[return_var]], "eGARCH", c(0, 1), "sstd",
                   xreg = as.matrix(as.numeric(scale(d$x))))
  diag <- diagnose(fit)
  b <- fit@fit$robust.matcoef["vxreg1", ]
  cbind(data.frame(Sector = return_var, Risk_Measure = risk_var, Lag = lag,
                   Observations = nrow(d), Coefficient = b[1], Robust_SE = b[2],
                   t_value = b[3], Robust_p_value = b[4]), diag)
}

grid <- expand.grid(risk = c("GPR", "GPR_ACT", "GPR_THREAT"), sector = RETURN_COLS,
                    lag = 0:1, stringsAsFactors = FALSE)
failures <- character()
results <- bind_rows(lapply(seq_len(nrow(grid)), function(i) {
  g <- grid[i, ]
  tryCatch(run_garch_x(g$sector, g$risk, g$lag), error = function(e) {
    failures <<- c(failures, paste(g$sector, g$risk, "lag", g$lag, ":",
                                   conditionMessage(e)))
    NULL
  })
}))
if (!nrow(results)) stop("No GARCH-X model converged.")
writeLines(if (length(failures)) failures else "none",
           file.path(out_dir, "garch_x_failed_models.txt"))

# Multiple-testing correction, separately for each specification
results <- results %>% group_by(Lag) %>%
  mutate(Holm_p = p.adjust(Robust_p_value, "holm"),
         FDR_p = p.adjust(Robust_p_value, "BH")) %>%
  ungroup() %>% mutate(Significance_raw = stars(Robust_p_value))
save_csv(filter(results, Lag == 0), "results", "garch", "garch_x_results.csv")
save_csv(filter(results, Lag == 1), "results", "garch", "garch_x_results_lag1.csv")
save_csv(filter(results, Lag == 0, Holm_p < 0.05), "results", "garch",
         "garch_x_significant_after_holm.csv")
print(as.data.frame(results), digits = 4)
message("05 complete: ", nrow(results), " of ", nrow(grid), " GARCH-X models converged")
