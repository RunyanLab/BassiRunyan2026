# Fit every model written by build_model_inputs.py with lme4 + lmerTest (REML, Satterthwaite df)
# and apply Holm within each family. Writes tests/oracle/work/oracle_results.csv.
# Usage (from the repository root):  Rscript tests/oracle/fit_lmer.R
suppressPackageStartupMessages({ library(lme4); library(lmerTest) })
args <- commandArgs(trailingOnly = FALSE)
here <- dirname(normalizePath(sub("^--file=", "", args[grep("^--file=", args)])))
work <- file.path(here, "work")
M <- read.csv(file.path(work, "models.csv"), stringsAsFactors = FALSE)
T <- read.csv(file.path(work, "tests.csv"), stringsAsFactors = FALSE, na.strings = character(0))
ctl <- lmerControl(check.conv.singular = "ignore", calc.derivs = TRUE)
T$estimate <- T$se <- T$df <- T$t <- T$p <- NA_real_; T$singular <- NA
for (i in seq_len(nrow(M))) {
  d <- read.csv(file.path(work, "models", paste0(M$id[i], ".csv")), stringsAsFactors = FALSE)
  d$mouse <- factor(d$mouse); d$session <- factor(d$session)
  if (M$kind[i] == "group") {
    lv <- unique(d$g)                       # one indicator column per group level (works for a single level too)
    d$G <- sapply(lv, function(l) as.numeric(d$g == l)); colnames(d$G) <- paste0("L", seq_along(lv))
    f <- if (M$session_re[i] %in% c(TRUE, "True")) y ~ 0 + G + (1 | mouse) + (1 | session) else y ~ 0 + G + (1 | mouse)
  } else if (M$kind[i] == "trial") {
    f <- y ~ x + (1 | mouse) + (1 | session) + (0 + x | mouse) + (0 + x | session)
  } else {
    f <- y ~ x + cov + (1 | mouse) + (1 | session) + (0 + x | mouse) + (0 + x | session)
  }
  fit <- suppressMessages(suppressWarnings(lmer(f, data = d, REML = TRUE, control = ctl)))
  nm <- names(fixef(fit))
  for (j in which(T$model == M$id[i])) {
    L <- setNames(rep(0, length(nm)), nm)
    if (M$kind[i] == "group") {
      L[match(T$a[j], lv)] <- 1            # fixed effects are the indicator columns, in lv order
      if (!is.na(T$b[j]) && nzchar(T$b[j])) L[match(T$b[j], lv)] <- -1
      stopifnot(sum(abs(L)) == 1 + (!is.na(T$b[j]) && nzchar(T$b[j])))
    } else L["x"] <- 1
    if (length(L) != length(nm)) stop(sprintf("%s: contrast %s / %s not found among %s", M$id[i], T$a[j], T$b[j], paste(lv, collapse = ";")))
    r <- contest1D(fit, L, ddf = "Satterthwaite")
    T$estimate[j] <- r$Estimate; T$se[j] <- r$`Std. Error`; T$df[j] <- r$df
    T$t[j] <- r$`t value`; T$p[j] <- r$`Pr(>|t|)`; T$singular[j] <- isSingular(fit)
  }
}
T$p_holm <- ave(T$p, T$family, FUN = function(p) p.adjust(p, "holm"))
out <- file.path(work, "oracle_results.csv")   # unquoted header (bassi.read_csv does not unquote header names)
writeLines(paste(names(T), collapse = ","), out)
write.table(T, out, sep = ",", row.names = FALSE, col.names = FALSE, append = TRUE,
            quote = which(sapply(T, is.character)), qmethod = "double")
cat(sprintf("%d tests from %d models (lme4 %s, lmerTest %s) -> %s\n", nrow(T), nrow(M),
            packageVersion("lme4"), packageVersion("lmerTest"), file.path(work, "oracle_results.csv")))
