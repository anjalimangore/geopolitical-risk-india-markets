# Impact of Geopolitical Events on Financial Markets
**An event study, volatility spillover and sector-sensitivity analysis with focus on the Indian market**
M.Sc. Applied Statistics and Informatics project (R)

## Objectives
- Model volatility of NIFTY 50 (GARCH, GJR-GARCH, eGARCH).
- Test whether geopolitical risk (GPR, acts, threats) enters the conditional variance of five indices.
- Measure abnormal returns around four geopolitical events (Uri, Pulwama, Russia–Ukraine, Pahalgam).
- Study volatility linkages between NIFTY 50, IT, Energy, Bank and Defence.
## Key findings (NIFTY 50 and four sector indices, 2014–2025)

| Question | Result |
|---|---|
| Does daily geopolitical risk (GPR) explain volatility? | No. None of the 15 GARCH-X coefficients is significant after Holm or FDR correction. Bank looked significant before correction (raw p = 0.010–0.041) but not after, and its model failed the residual checks. |
| Which volatility model fits best? | MA(1)-EGARCH(1,1) with skewed Student-t errors has the lowest AIC and BIC. It captures persistence and the leverage effect, but its residuals still show some remaining dependence. |
| Do specific events move markets? | Only 1 of 19 event–index results survives multiple-testing correction (Pahalgam, NIFTY 50, CAR +9.04%). About 7.8 points came before the attack, so it reflects the rally after the US tariff pause, not an attack effect. |
| Is volatility connected across indices? | Yes. The total spillover index is 48% (Cholesky) to 56% (generalised). NIFTY 50 and Energy are net transmitters; Defence is the largest net receiver. |

**Methodological notes**
- Cholesky spillover directions change with variable ordering (NIFTY 50 net spillover ranges from −91 to +189 across 120 orderings), so directions are taken from the generalised FEVD.
- The VAR residuals keep serial correlation and ARCH effects, so spillover results are descriptive.
- Absence of significance is not proof of no effect.
## Structure
```
├── run_all.R                 runs everything in order
├── requirements_packages.R   installs missing packages
├── R/utils.R                 shared packages, checks, helpers
├── scripts/01 … 07           analysis pipeline
├── data/raw/                 you add the input files (not committed)
├── data/processed/           created by scripts 01–02
├── results/                  descriptive, tests, garch, event_study, spillover
└── docs/CHANGES.md           corrections and open checks
```

## Data
| Put here | File(s) | Required columns | Source |
|---|---|---|---|
| `data/raw/nifty50/`, `nifty_it/`, `nifty_energy/`, `nifty_bank/`, `nifty_defence/` | index history CSVs | `Date` (day-month-year), `Close` | NSE Indices |
| `data/raw/india_vix/` | VIX history CSVs | `Date`, `Close` | NSE |
| `data/raw/global/Global_Data.xlsx` | sheet `master`; first two data rows are extra headers | `Price` (Excel date serial), `sp500_close`, `crude_oil_close`, `gold_close`, `usd_inr_close` | Yahoo Finance |
| `data/raw/gpr/data_gpr_daily_recent.xls` | sheet `Sheet1` | `date`, `GPRD`, `GPRD_ACT`, `GPRD_THREAT`, `GPRD_MA7`, `GPRD_MA30` | Caldara & Iacoviello GPR index |

Study period: 2014–2025 (Defence from 2018).

## Software and execution
R with: here, readr, readxl, dplyr, lubridate, zoo, moments, tseries, FinTS, rugarch, vars.

From the project root, in a fresh R session:
```r
source("requirements_packages.R")
source("run_all.R")
```
Scripts 01 and 02 must run before 03–07. To lock package versions, use `renv::init()` then `renv::snapshot()`.

## Methods and how to read the output
| Step | Method and purpose | Key assumption | Interpretation |
|---|---|---|---|
| 02 | Log returns; 20-day rolling SD (not annualised) | windows overlap | values are decimals (0.01 ≈ 1%) |
| 03 | Moments and correlations | association only | kurtosis above 3 means fat tails |
| 04 | ADF, KPSS, ARCH-LM | adequate sample | small ADF p rejects a unit root; small ARCH p supports GARCH |
| 05 | GARCH family; GARCH-X | correct mean, variance and error distribution | check convergence and residual p-values before coefficients; use Holm p |
| 06 | Mean and market-model event study | no overlapping news, stable parameters | sector CAR is relative to NIFTY 50 |
| 07 | VAR, Granger tests, orthogonalised and generalised FEVD | stable VAR, well-behaved residuals | Granger means predictive precedence, not causation; positive NET means net transmitter |

## Limitations
- Rolling volatility is overlapping by construction, so VAR and Granger inference on it is weak.
- Four hand-picked events give little power and cannot be generalised.
- Sector indices share constituents with NIFTY 50, which affects market-model and spillover results.
- GPR is built from international newspapers and may not reflect India-specific risk.
- US closing prices dated day *t* occur after the Indian close.
- Spillovers are full-sample and static (no rolling window).
