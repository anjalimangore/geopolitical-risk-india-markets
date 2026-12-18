# 01. Import and clean raw data.
# Why: NSE downloads arrive as several files per index; they must be combined,
# typed and de-duplicated before returns can be computed.
# Assumptions: NSE dates are day-month-year; Close is the index closing level.
source(here::here("R", "utils.R"))

# Identical repeated rows (overlapping downloads) are dropped. Two different
# values for one date stop the run, because choosing one needs your judgement.
check_dates <- function(df, what) {
  df <- distinct(df)
  if (anyNA(df$Date)) stop(what, ": unparseable dates found.", call. = FALSE)
  dup <- unique(df$Date[duplicated(df$Date)])
  if (length(dup)) stop(what, ": conflicting rows for ",
                        paste(head(dup), collapse = ", "), call. = FALSE)
  arrange(df, Date)
}

read_index <- function(folder) {
  dir <- here("data", "raw", folder)
  files <- list.files(dir, pattern = "\\.csv$", full.names = TRUE, ignore.case = TRUE)
  if (!length(files)) stop("No CSV files in ", dir, call. = FALSE)
  df <- bind_rows(lapply(files, read_csv, col_types = cols(.default = col_character()),
                         name_repair = trimws))
  need_cols(df, c("Date", "Close"), folder)
  df <- df %>%
    transmute(Date = dmy(Date),
              Close = suppressWarnings(parse_number(Close, na = c("", "NA", "-"))))
  df <- check_dates(df, folder)
  if (anyNA(df$Close)) message(folder, ": ", sum(is.na(df$Close)), " missing Close value(s)")
  df
}

folders <- c("nifty50", "nifty_it", "nifty_energy", "nifty_bank", "nifty_defence")
for (i in seq_along(folders)) {
  save_csv(read_index(folders[i]), "data", "processed", paste0(INDICES[i], "_close.csv"))
}

vix <- read_index("india_vix") %>% rename(India_VIX = Close)
save_csv(vix, "data", "processed", "India_VIX.csv")

# Global data: sheet "master"; its first two data rows are extra header rows and
# the column called "Price" holds Excel date serial numbers.
macro_raw <- read_excel(need_file(here("data", "raw", "global", "Global_Data.xlsx")),
                        sheet = "master")
need_cols(macro_raw, c("Price", "sp500_close", "crude_oil_close",
                       "gold_close", "usd_inr_close"), "Global_Data.xlsx")
macro <- macro_raw[-c(1, 2), ] %>%
  transmute(Date = as.Date(as.numeric(Price), origin = "1899-12-30"),
            SP500 = as.numeric(sp500_close), Crude_Oil = as.numeric(crude_oil_close),
            Gold = as.numeric(gold_close), USD_INR = as.numeric(usd_inr_close))
macro <- check_dates(macro, "Global_Data.xlsx")
save_csv(macro, "data", "processed", "Macro.csv")

# Caldara-Iacoviello daily Geopolitical Risk index
gpr_raw <- read_excel(need_file(here("data", "raw", "gpr", "data_gpr_daily_recent.xls")),
                      sheet = "Sheet1")
need_cols(gpr_raw, c("date", "GPRD", "GPRD_ACT", "GPRD_THREAT", "GPRD_MA7",
                     "GPRD_MA30"), "GPR file")
gpr <- gpr_raw %>%
  transmute(Date = as.Date(date), GPR = GPRD, GPR_ACT = GPRD_ACT,
            GPR_THREAT = GPRD_THREAT, GPR_MA7 = GPRD_MA7, GPR_MA30 = GPRD_MA30) %>%
  filter(Date >= as.Date("2014-01-01"), Date <= as.Date("2025-12-31"))
save_csv(check_dates(gpr, "GPR"), "data", "processed", "GPR.csv")
message("01 complete")
