# SDS207 Bayesian Statistics | Group 05
# Members: Shamurat Danial, Sultanbekov Nurkeldi, Sultangaziyev Aissultan,
#          Yerzatkhan Tomiris, Zhalgaskali Elmira
# Dataset: Cookie Cats A/B Test (Group05_Data.csv)
# Analysis: Bayesian comparison of Day 1 and Day 7 player retention

set.seed(20261119)
options(scipen = 6)

# 1. Read and validate data
# Find the directory of this script, including when Source is clicked in RStudio.
script_file <- NULL
source_frames <- sys.frames()
if (length(source_frames)) {
  for (frame in source_frames) {
    if (!is.null(frame$ofile) && length(frame$ofile) == 1L &&
        file.exists(frame$ofile)) {
      script_file <- normalizePath(frame$ofile, mustWork = TRUE)
    }
  }
}
if (is.null(script_file)) {
  file_arg <- grep("^--file=", commandArgs(trailingOnly = FALSE), value = TRUE)
  if (length(file_arg)) {
    candidate <- sub("^--file=", "", file_arg[1L])
    if (file.exists(candidate)) script_file <- normalizePath(candidate, mustWork = TRUE)
  }
}

# Prefer the supplied CSV next to this script. A working-directory fallback
# supports source() from an R session without a detectable script path.
project_dir <- if (is.null(script_file)) getwd() else dirname(script_file)
input_file <- file.path(project_dir, "Group05_Data.csv")
if (!file.exists(input_file)) {
  alternative <- file.path(getwd(), "Group05_Data.csv")
  if (file.exists(alternative)) {
    input_file <- alternative
    project_dir <- getwd()
  } else {
    stop(paste0(
      "Group05_Data.csv not found. Keep Group05_Data.csv and Group05_Analysis.R ",
      "in the same folder, then run Source. Checked: ", input_file
    ), call. = FALSE)
  }
}
input_file <- normalizePath(input_file, mustWork = TRUE)
project_dir <- dirname(input_file)
data <- read.csv(input_file, stringsAsFactors = FALSE)
required <- c("userid", "version", "sum_gamerounds", "retention_1", "retention_7")
if (!all(required %in% names(data))) stop("Required CSV columns are missing.")
if (anyNA(data[required]) || anyDuplicated(data$userid)) {
  stop("Missing values or duplicate user IDs found.")
}
if (!all(data$version %in% c("gate_30", "gate_40"))) {
  stop("Unexpected gate assignment in version.")
}
if (!all(c("gate_30", "gate_40") %in% data$version)) {
  stop("Both gate_30 and gate_40 groups must be present.")
}
if (!is.numeric(data$sum_gamerounds) ||
    any(!is.finite(data$sum_gamerounds) | data$sum_gamerounds < 0)) {
  stop("sum_gamerounds must contain nonnegative finite numbers.")
}

# In this CSV, retention may be written as True/False or 1/0.
for (column in c("retention_1", "retention_7")) {
  values <- tolower(trimws(as.character(data[[column]])))
  if (!all(values %in% c("true", "false", "1", "0"))) {
    stop(paste("Invalid binary values in", column))
  }
  data[[column]] <- as.integer(values %in% c("true", "1"))
}

output_dir <- file.path(project_dir, "output")
dir.create(output_dir, showWarnings = FALSE, recursive = TRUE)
if (!dir.exists(output_dir)) stop("Could not create the output directory.")
out <- function(name) file.path(output_dir, name)
groups <- c("gate_30", "gate_40")
draws <- 200000L

# 2. Descriptive statistics and EDA
eda <- do.call(rbind, lapply(groups, function(g) {
  d <- data[data$version == g, , drop = FALSE]
  data.frame(group = g, players = nrow(d),
             day1_count = sum(d$retention_1), day1_rate = mean(d$retention_1),
             day7_count = sum(d$retention_7), day7_rate = mean(d$retention_7),
             median_rounds = median(d$sum_gamerounds),
             mean_rounds = mean(d$sum_gamerounds))
}))
write.csv(eda, out("01_eda.csv"), row.names = FALSE)

png(out("01_retention.png"), width = 1100, height = 650, res = 140)
barplot(rbind(eda$day1_rate, eda$day7_rate), beside = TRUE,
        names.arg = c("Gate 30", "Gate 40"),
        col = c("steelblue3", "darkorange2"), ylim = c(0, 0.55),
        ylab = "Share of players", main = "Day 1 and Day 7 retention")
legend("topright", c("Day 1", "Day 7"),
       fill = c("steelblue3", "darkorange2"), bty = "n")
dev.off()

png(out("02_rounds.png"), width = 1100, height = 650, res = 140)
boxplot(log1p(sum_gamerounds) ~ version, data = data,
        col = c("steelblue3", "darkorange2"),
        xlab = "Randomized assignment", ylab = "log(1 + game rounds)",
        main = "Game rounds by assigned gate")
dev.off()

# 3. Beta-Binomial posterior for Day 7
# Y_j | theta_j ~ Binomial(n_j, theta_j); theta_j ~ Beta(a, b).
# theta_j | data ~ Beta(a + y_j, b + n_j - y_j).
n <- setNames(eda$players, eda$group)
y <- setNames(eda$day7_count, eda$group)
post_draw <- function(y, n, a = 1, b = 1, count = draws) {
  rbeta(count, a + y, b + n - y)
}
summary95 <- function(x) {
  c(mean = mean(x), lower95 = unname(quantile(x, 0.025)),
    upper95 = unname(quantile(x, 0.975)))
}

alpha30 <- 1 + y["gate_30"]
beta30 <- 1 + n["gate_30"] - y["gate_30"]
alpha40 <- 1 + y["gate_40"]
beta40 <- 1 + n["gate_40"] - y["gate_40"]
theta30 <- post_draw(y["gate_30"], n["gate_30"])
theta40 <- post_draw(y["gate_40"], n["gate_40"])
delta <- theta30 - theta40  # Positive delta favors gate_30.
posterior <- data.frame(parameter = c("theta30", "theta40", "delta"),
                        rbind(summary95(theta30), summary95(theta40),
                              summary95(delta)), row.names = NULL)
p_positive <- mean(delta > 0)
p_practical <- mean(delta > 0.005)  # 0.5 percentage points.
write.csv(posterior, out("02_posterior.csv"), row.names = FALSE)

png(out("03_posterior_rates.png"), width = 1100, height = 650, res = 140)
range_x <- range(qbeta(c(0.001, 0.999), alpha30, beta30),
                 qbeta(c(0.001, 0.999), alpha40, beta40))
curve(dbeta(x, alpha30, beta30), from = range_x[1], to = range_x[2],
      n = 500, col = "steelblue4", lwd = 3,
      xlab = "Day 7 retention probability", ylab = "Posterior density",
      main = "Day 7 retention: posterior distributions")
curve(dbeta(x, alpha40, beta40), add = TRUE, n = 500,
      col = "darkorange3", lwd = 3)
legend("topright", c("Gate 30", "Gate 40"),
       col = c("steelblue4", "darkorange3"), lwd = 3, bty = "n")
dev.off()

png(out("04_difference.png"), width = 1100, height = 650, res = 140)
plot(density(100 * delta), col = "steelblue4", lwd = 3,
     xlab = "Gate 30 - Gate 40 (percentage points)",
     ylab = "Posterior density", main = "Difference in Day 7 retention")
abline(v = c(0, 0.5), lty = 2, col = c("gray40", "darkorange3"))
legend("topright", c("No improvement", "0.5 percentage-point threshold"),
       col = c("gray40", "darkorange3"), lty = 2, bty = "n")
dev.off()

# 4. Prior sensitivity
# Beta(1,1) is the weak baseline (mean 0.5).
# Beta(2,8), Beta(20,80), Beta(200,800) have the same mean (0.2)
# but increasing strength a+b. These are illustrative sensitivity priors,
# not externally elicited prior beliefs.
priors <- data.frame(prior = c("Beta(1,1)", "Beta(2,8)",
                               "Beta(20,80)", "Beta(200,800)"),
                     a = c(1, 2, 20, 200), b = c(1, 8, 80, 800))
sensitivity <- do.call(rbind, lapply(seq_len(nrow(priors)), function(i) {
  a <- priors$a[i]; b <- priors$b[i]
  d <- post_draw(y["gate_30"], n["gate_30"], a, b) -
       post_draw(y["gate_40"], n["gate_40"], a, b)
  data.frame(prior = priors$prior[i], prior_mean = a / (a + b),
             prior_strength = a + b, t(summary95(d)),
             p_positive = mean(d > 0), p_practical = mean(d > 0.005))
}))
write.csv(sensitivity, out("03_prior_sensitivity.csv"), row.names = FALSE)

png(out("05_prior_sensitivity.png"), width = 1100, height = 650, res = 140)
k <- seq_len(nrow(sensitivity))
plot(k, 100 * sensitivity$mean,
     ylim = 100 * range(sensitivity[, c("lower95", "upper95")]),
     xaxt = "n", pch = 19, xlab = "Prior (both groups)",
     ylab = "Day 7 retention difference (percentage points)",
     main = "Prior sensitivity: 95% credible intervals")
axis(1, at = k, labels = sensitivity$prior)
arrows(k, 100 * sensitivity$lower95, k, 100 * sensitivity$upper95,
       angle = 90, code = 3, length = 0.05)
abline(h = c(0, 0.5), lty = 2, col = c("gray40", "darkorange3"))
dev.off()

# 5. Sample-size sensitivity
# Repeat subsampling 100 times per group size: one subsample is too noisy.
# Fixed-seed Monte Carlo yields comparable uncertainty summaries.
sizes <- c(250L, 1000L, 5000L, 15000L)
repetitions <- 100L
subsample_draws <- 3000L
r30 <- data$retention_7[data$version == "gate_30"]
r40 <- data$retention_7[data$version == "gate_40"]
sample_repeats <- do.call(rbind, lapply(sizes, function(m) {
  do.call(rbind, lapply(seq_len(repetitions), function(rep_id) {
    s30 <- sum(sample(r30, m, replace = FALSE))
    s40 <- sum(sample(r40, m, replace = FALSE))
    d <- post_draw(s30, m, count = subsample_draws) -
         post_draw(s40, m, count = subsample_draws)
    ci <- unname(quantile(d, c(0.025, 0.975)))
    data.frame(players_per_group = m, replicate = rep_id,
               difference = mean(d), ci_width = ci[2] - ci[1],
               p_practical = mean(d > 0.005))
  }))
}))
sample_check <- do.call(rbind, lapply(sizes, function(m) {
  d <- sample_repeats[sample_repeats$players_per_group == m, ]
  data.frame(players_per_group = m, repetitions = nrow(d),
             median_difference = median(d$difference),
             median_ci_width = median(d$ci_width),
             width_p10 = unname(quantile(d$ci_width, 0.10)),
             width_p90 = unname(quantile(d$ci_width, 0.90)),
             median_p_practical = median(d$p_practical))
}))
write.csv(sample_check, out("04_sample_size.csv"), row.names = FALSE)

png(out("06_sample_size.png"), width = 1100, height = 650, res = 140)
plot(sample_check$players_per_group, 100 * sample_check$median_ci_width,
     type = "b", pch = 19, lwd = 2, col = "steelblue4",
     ylim = 100 * range(c(sample_check$width_p10, sample_check$width_p90,
                          diff(quantile(delta, c(0.025, 0.975))))),
     xlab = "Players per group", ylab = "95% credible interval width (percentage points)",
     main = "Sample-size sensitivity (100 repeated subsamples)")
arrows(sample_check$players_per_group, 100 * sample_check$width_p10,
       sample_check$players_per_group, 100 * sample_check$width_p90,
       angle = 90, code = 3, length = 0.06, col = "steelblue4")
abline(h = 100 * diff(quantile(delta, c(0.025, 0.975))), lty = 2,
       col = "darkorange3")
legend("topright", c("Median width; 10th-90th percentile", "Full sample width"),
       col = c("steelblue4", "darkorange3"), lty = c(1, 2), bty = "n")
dev.off()

# 6. Posterior predictive check: simulated vs observed retained counts
pred30 <- rbinom(draws, n["gate_30"], theta30)
pred40 <- rbinom(draws, n["gate_40"], theta40)
predictive <- data.frame(group = groups, observed = as.integer(y[groups]),
                         predicted_mean = c(mean(pred30), mean(pred40)),
                         lower95 = c(unname(quantile(pred30, 0.025)),
                                     unname(quantile(pred40, 0.025))),
                         upper95 = c(unname(quantile(pred30, 0.975)),
                                     unname(quantile(pred40, 0.975))),
                         p_pred_ge_observed = c(mean(pred30 >= y["gate_30"]),
                                                mean(pred40 >= y["gate_40"])))
write.csv(predictive, out("05_predictive_check.csv"), row.names = FALSE)

png(out("07_predictive_check.png"), width = 1100, height = 650, res = 140)
par(mfrow = c(1, 2))
hist(pred30, breaks = 40, col = "lightsteelblue", border = "white",
     main = "Gate 30", xlab = "Simulated Day 7 retained count")
abline(v = y["gate_30"], col = "red3", lwd = 2)
hist(pred40, breaks = 40, col = "moccasin", border = "white",
     main = "Gate 40", xlab = "Simulated Day 7 retained count")
abline(v = y["gate_40"], col = "red3", lwd = 2)
dev.off()
# Limitation: this in-sample count check cannot test individual independence
# or whether retention differs among players with different playing histories.

# 7. Secondary outcome: Day 1 retention
y1 <- setNames(eda$day1_count, eda$group)
day1_delta <- post_draw(y1["gate_30"], n["gate_30"]) -
              post_draw(y1["gate_40"], n["gate_40"])
day1 <- data.frame(outcome = "Day 1: gate_30 - gate_40",
                   t(summary95(day1_delta)), p_positive = mean(day1_delta > 0))
write.csv(day1, out("06_day1.csv"), row.names = FALSE)

# 8. Save concise summary and R environment details
capture.output({
  cat("COOKIE CATS | BAYESIAN A/B TEST\n")
  cat("Data:", normalizePath(input_file, winslash = "/"), "\n")
  cat("Seed: 20261119 | Posterior draws:", draws,
      "| Repeated subsamples:", repetitions, "per size\n\n")
  cat("DATA AND RETENTION\n"); print(eda, row.names = FALSE)
  cat("\nDAY 7 POSTERIOR (probability units)\n"); print(posterior, row.names = FALSE)
  cat(sprintf("P(delta > 0 | data)     = %.6f\n", p_positive))
  cat(sprintf("P(delta > 0.005 | data) = %.6f\n", p_practical))
  cat("\nPRIOR SENSITIVITY\n"); print(sensitivity, row.names = FALSE)
  cat("\nSAMPLE-SIZE SENSITIVITY (100 repetitions per size)\n")
  print(sample_check, row.names = FALSE)
  cat("\nPOSTERIOR PREDICTIVE COUNTS\n"); print(predictive, row.names = FALSE)
  cat("Note: fitted and checked on the same group counts; diagnostic power is limited.\n")
  cat("\nSECONDARY DAY 1 OUTCOME\n"); print(day1, row.names = FALSE)
  cat("\nSESSION INFO\n"); print(sessionInfo())
}, file = out("RESULTS_README.txt"))

cat("\nCookie Cats analysis completed.\n")
cat(sprintf("Day 7: P(gate_30 > gate_40) = %.4f; P(delta > 0.005) = %.4f\n",
            p_positive, p_practical))
cat("Saved 7 figures, 6 CSV tables, and RESULTS_README.txt in: ",
    normalizePath(output_dir, winslash = "/"), "\n", sep = "")
