# Changes and open checks

## Programming corrections
1. `nifty_bank_clean` was used but never created (the script stops there in a fresh session). Bank data are now built like the other indices.
2. `nifty_defence_clean` did not exist (the object was `defence_clean`).
3. The first GPR comparison table indexed a column as `"Estimate"`, which did not match the model's column name ("subscript out of bounds"). The later 15-model grid covers it.
4. The first "one-click" GARCH-X block used `IT_Return`, `Energy_Return`, etc., which are not in the data; only NIFTY 50 could fit. Removed as a faulty duplicate of the second block.
5. All `D:/` paths replaced by `here()` paths; outputs go to `results/`.
6. `install.packages()` and `chooseCRANmirror()` removed from analysis code.
7. Input files, columns and dates are now validated. Exact duplicate rows are dropped; conflicting duplicates stop the run.
8. Repeated inspection commands (`head`, `str`, repeated NA counts) removed.
9. The second GPR file (`data_gpr_export.xls`) was read but never used, so it is no longer required.

## Methods kept unchanged
Log returns; simple macro returns; 20-day volatility (including `na.rm = TRUE`); ADF; ARCH-LM; all seven univariate GARCH-type specifications; 15 GARCH-X models with Holm/BH; event windows and CAR tests; AIC-selected VAR; pairwise Granger tests; orthogonalised FEVD; lag 2/3 robustness.

## Methodological additions (original results remain)
| Addition | Reason |
|---|---|
| Generalised FEVD, row-normalised | Orthogonalised FEVD depends on variable order, so it is not the generalised Diebold–Yilmaz (2012) measure. |
| VAR on daily absolute returns | Overlapping 20-day windows induce serial dependence. |
| GARCH-X with GPR lagged one day | Same-day GPR may not be known at the NSE close (possible look-ahead). |
| CAR standard error with estimation error | `s*sqrt(L)` ignores uncertainty in the estimated parameters and tends to overstate significance. |
| KPSS test | Cross-check on ADF, which has a different null. |
| Holm correction for GPR-lag and ARCH tests | Several tests are run together. |
| Diagnostics for all univariate models | A model that runs is not necessarily adequate. |

## Testing done
- The full pipeline ran from a fresh session on **synthetic** data with the same layout (GPR file supplied as `.xlsx` for the test).
- On the same synthetic data, the original script (patched only enough to run) and the new code agreed: CAR, CAR p-values, orthogonalised spillover matrix and Granger F to within 1e-10; GARCH-X coefficients within 0.0001 and p-values within 0.005 (optimiser tolerance).
- **Not tested:** your real files, so no empirical result or conclusion has been verified.

## Verify manually
- [ ] Run on real data and compare with the numbers in your report.
- [ ] Residual diagnostics in `results/garch/`; do not interpret models that fail them.
- [ ] VAR portmanteau and ARCH p-values in `results/spillover/summary.csv`. If rejected, say so in the report.
- [ ] Event timing: 18 Sep 2016 was a Sunday (maps to the next session). Check the announcement times for Pulwama and Pahalgam against the NSE close; if news arrived near or after it, test day +1.
- [ ] Uri (2016) predates the Defence data, so it has no Defence result.
- [ ] Overlap of other major news with each event window.
- [ ] Missing values in `results/descriptive/missing_values.csv`.
- [ ] Provider of the global data, and redistribution terms for all data.
- [ ] `.gitignore` excludes data and results. Remove the `results` rules if you want outputs visible on GitHub.
