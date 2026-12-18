# 06. Event study.
# Event day 0: first NIFTY 50 trading session on or after the event date.
# Estimation window: days -120 to -21. Event window: -5 to +5.
# NIFTY 50: constant-mean model. Sectors: market model on NIFTY 50, so sector
# abnormal returns are RELATIVE to the market, not the total effect of the event.
# Assumptions: no other major news in the windows, stable parameters, and
# approximately normal, uncorrelated abnormal returns.
source(here::here("R", "utils.R"))
d <- load_processed("master_data.csv") %>% arrange(Date) %>%
  filter(!is.na(NIFTY50_Return)) %>% as.data.frame()

events <- data.frame(
  Event = c("Uri Attack", "Pulwama Attack", "Russia Ukraine Invasion", "Pahalgam Attack"),
  Event_Date = as.Date(c("2016-09-18", "2019-02-14", "2022-02-24", "2025-04-22")))
est_window <- -120:-21
evt_window <- -5:5

ar_list <- list(); car_list <- list(); skipped <- character()
for (e in seq_len(nrow(events))) {
  i0 <- which(d$Date >= events$Event_Date[e])[1]
  if (is.na(i0) || i0 + min(est_window) < 1 || i0 + max(evt_window) > nrow(d)) {
    skipped <- c(skipped, paste(events$Event[e], ": window outside data"))
    next
  }
  for (a in seq_along(LABELS)) {
    y <- RETURN_COLS[a]
    is_market <- LABELS[a] == "NIFTY50"
    pick <- function(rows) {
      w <- data.frame(y = d[[y]][rows], mkt = d$NIFTY50_Return[rows],
                      Date = d$Date[rows], Relative_Day = rows - i0)
      w[complete.cases(w), ]
    }
    est <- pick(i0 + est_window)
    ew <- pick(i0 + evt_window)
    if (nrow(est) < 60 || nrow(ew) == 0) {
      skipped <- c(skipped, paste(events$Event[e], LABELS[a], ": insufficient data"))
      next
    }
    n <- nrow(est); L <- nrow(ew)
    if (is_market) {
      expected <- rep(mean(est$y), L)
      s <- sd(est$y)
      df <- n - 1
      pred_var <- s^2 * (L + L^2 / n)
    } else {
      mm <- lm(y ~ mkt, data = est)
      expected <- unname(predict(mm, newdata = ew))
      s <- sd(residuals(mm))
      df <- n - 2
      pred_var <- s^2 * (L + L^2 / n +
        sum(ew$mkt - mean(est$mkt))^2 / sum((est$mkt - mean(est$mkt))^2))
    }
    ar <- ew$y - expected
    car <- sum(ar)
    id <- data.frame(Event = events$Event[e], Event_Date = events$Event_Date[e],
                     Trading_Event_Date = d$Date[i0], Asset = LABELS[a])
    ar_list[[length(ar_list) + 1]] <- cbind(
      id, Date = ew$Date, Relative_Day = ew$Relative_Day, Actual_Return = ew$y,
      Expected_Return = expected, Abnormal_Return = ar, row.names = NULL)
    # CAR_SE / p_value: original test. *_pred adds parameter-estimation error.
    car_list[[length(car_list) + 1]] <- cbind(
      id, Estimation_Observations = n, Event_Observations = L, CAR = car,
      CAR_SE = s * sqrt(L), t_value = car / (s * sqrt(L)),
      p_value = 2 * pt(-abs(car / (s * sqrt(L))), df),
      CAR_SE_pred = sqrt(pred_var),
      p_value_pred = 2 * pt(-abs(car / sqrt(pred_var)), df))
  }
}
if (!length(car_list)) stop("No event study results were generated.")

ar_table <- bind_rows(ar_list)
car_table <- bind_rows(car_list) %>%
  mutate(Holm_p = p.adjust(p_value, "holm"), FDR_p = p.adjust(p_value, "BH"),
         Holm_p_pred = p.adjust(p_value_pred, "holm"),
         Significance_raw = stars(p_value))
# AAR/CAAR: descriptive averages (at most four events, so no formal test)
caar <- ar_table %>% group_by(Asset, Relative_Day) %>%
  summarise(AAR = mean(Abnormal_Return), Number_of_Events = n(), .groups = "drop") %>%
  group_by(Asset) %>% arrange(Relative_Day, .by_group = TRUE) %>%
  mutate(CAAR = cumsum(AAR)) %>% ungroup()

save_csv(ar_table, "results", "event_study", "abnormal_returns.csv")
save_csv(car_table, "results", "event_study", "car_results.csv")
save_csv(caar, "results", "event_study", "aar_caar.csv")
writeLines(if (length(skipped)) skipped else "none",
           here("results", "event_study", "skipped.txt"))
print(car_table, digits = 4)
message("06 complete")
