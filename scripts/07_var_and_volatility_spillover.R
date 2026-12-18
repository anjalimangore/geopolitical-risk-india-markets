# 07. VAR, Granger causality and FEVD-based spillovers (from 2018, when Defence
# data begin).
# "Granger causality" means lagged values improve prediction; it is not proof of
# economic causation or contagion.
# Two decompositions are reported:
#   * orthogonalised (Cholesky) FEVD - original analysis; DEPENDS ON ORDERING
#   * generalised FEVD (Pesaran-Shin 1998), row-normalised, as used by
#     Diebold-Yilmaz (2012) - does not depend on ordering
# Caveat: 20-day rolling volatility overlaps by construction, which distorts VAR
# residuals and Granger tests. A daily |return| VAR is included as a check.
source(here::here("R", "utils.R"))
master <- load_processed("master_data.csv") %>% arrange(Date) %>%
  filter(Date >= as.Date("2018-01-01"))
H <- 10
out <- function(f) here("results", "spillover", f)

prepare <- function(cols, transform = identity) {
  y <- as.data.frame(master[cols])
  names(y) <- LABELS
  y <- y[complete.cases(y), ]
  if (nrow(y) < 200) stop("Fewer than 200 complete observations for the VAR.")
  as.data.frame(lapply(y, transform))
}

connectedness <- function(theta) {   # theta: rows receive, columns transmit
  theta <- theta / rowSums(theta)
  from <- (rowSums(theta) - diag(theta)) * 100
  to <- (colSums(theta) - diag(theta)) * 100
  list(matrix = theta * 100,
       table = data.frame(Index = rownames(theta), FROM = from, TO = to, NET = to - from),
       total = (sum(theta) - sum(diag(theta))) / sum(theta) * 100)
}

generalised_fevd <- function(model, h) {
  A <- Phi(model, nstep = h - 1)           # K x K x h moving-average matrices
  S <- summary(model)$covres
  num <- den <- 0
  for (j in seq_len(h)) {
    num <- num + sweep((A[, , j] %*% S)^2, 2, diag(S), "/")
    den <- den + diag(A[, , j] %*% S %*% t(A[, , j]))
  }
  theta <- num / den
  dimnames(theta) <- list(colnames(model$y), colnames(model$y))
  theta
}

cholesky_fevd <- function(model, h) {
  f <- fevd(model, n.ahead = h)
  t(sapply(f, function(m) m[h, ]))[colnames(model$y), ]
}

granger <- function(y, p) {
  pairs <- expand.grid(Target = names(y), Cause = names(y), stringsAsFactors = FALSE)
  pairs <- pairs[pairs$Cause != pairs$Target, ]
  res <- bind_rows(Map(function(cause, target) {
    z <- embed(cbind(y[[target]], y[[cause]]), p + 1)
    yt <- z[, 1]
    own <- z[, seq(3, by = 2, length.out = p), drop = FALSE]
    oth <- z[, seq(4, by = 2, length.out = p), drop = FALSE]
    a <- anova(lm(yt ~ own), lm(yt ~ own + oth))
    data.frame(Cause = cause, Target = target, F_statistic = a$F[2],
               p_value = a$`Pr(>F)`[2])
  }, pairs$Cause, pairs$Target))
  res %>% mutate(Holm_p = p.adjust(p_value, "holm"), FDR_p = p.adjust(p_value, "BH"),
                 Significance = ifelse(Holm_p < 0.05, "Significant", "Not Significant"))
}

diagnostics <- function(model) {
  data.frame(Lags = model$p, Stable = all(vars::roots(model) < 1),
             Portmanteau_p = unname(serial.test(model, lags.pt = 16,
                                    type = "PT.asymptotic")$serial$p.value),
             ARCH_p = unname(arch.test(model, lags.multi = 5)$arch.mul$p.value))
}

save_set <- function(x, tag) {
  write.csv(x$matrix, out(paste0("matrix_", tag, ".csv")))
  write.csv(x$table, out(paste0("connectedness_", tag, ".csv")), row.names = FALSE)
}

analyse <- function(y, tag) {
  sel <- VARselect(y, lag.max = 10, type = "const")
  p <- max(1, unname(sel$selection["AIC(n)"]), na.rm = TRUE)
  model <- VAR(y, p = p, type = "const")
  write.csv(t(sel$criteria), out(paste0("lag_selection_", tag, ".csv")))
  writeLines(capture.output(summary(model)), out(paste0("var_summary_", tag, ".txt")))
  d <- diagnostics(model)
  if (!d$Stable) warning(tag, ": VAR is unstable; do not interpret its FEVD.")
  save_csv(granger(y, p), "results", "spillover", paste0("granger_", tag, ".csv"))
  chol_c <- connectedness(cholesky_fevd(model, H))
  gen_c <- connectedness(generalised_fevd(model, H))
  save_set(chol_c, paste0("cholesky_", tag))
  save_set(gen_c, paste0("generalised_", tag))
  cbind(Series = tag, d, Total_Cholesky = chol_c$total, Total_Generalised = gen_c$total)
}

y_roll <- prepare(VOL_COLS)
summary_table <- rbind(analyse(y_roll, "rolling_vol"),
                       analyse(prepare(RETURN_COLS, abs), "abs_return"))
save_csv(summary_table, "results", "spillover", "summary.csv")

# Lag robustness (original check with 2 and 3 lags)
robust <- bind_rows(lapply(2:3, function(p) {
  m <- VAR(y_roll, p = p, type = "const")
  cbind(diagnostics(m),
        Total_Cholesky = connectedness(cholesky_fevd(m, H))$total,
        Total_Generalised = connectedness(generalised_fevd(m, H))$total)
}))
save_csv(robust, "results", "spillover", "lag_robustness.csv")
print(summary_table); print(robust)
message("07 complete")
