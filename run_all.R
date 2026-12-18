# Runs the whole pipeline in order, each script in a clean environment.
for (f in sort(list.files(here::here("scripts"), "\\.R$", full.names = TRUE))) {
  message("\n>>> ", basename(f))
  sys.source(f, envir = new.env(parent = globalenv()))
}
writeLines(capture.output(sessionInfo()), here::here("results", "session_info.txt"))
