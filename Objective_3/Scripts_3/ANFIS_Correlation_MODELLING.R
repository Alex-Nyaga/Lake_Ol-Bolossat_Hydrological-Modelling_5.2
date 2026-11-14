# ==============================================================
# Lake Ol Bolossat - ANFIS input data                                                  ##########################OBJECTIVE 2 -------------------------------------------
# Step 1: Correlation of variables
# ==============================================================

# ---- 1. Packages -------------------------------------------------
if (!requireNamespace("corrplot", quietly = TRUE)) install.packages("corrplot")
library(corrplot)

# ---- 2. Paths ----------------------------------------------------
data_path <- "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS/ANFIS_Variables.csv"
out_dir   <- "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS/ANFIS_Output"
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

# ---- 3. Read data ------------------------------------------------
df <- read.csv(data_path, check.names = FALSE)
cat("Rows:", nrow(df), " Columns:", ncol(df), "\n")
cat("Missing values:", sum(is.na(df)), "\n")

# Year and Month_No are time indices, not variables, so they are left out
vars <- df[, !(names(df) %in% c("Year", "Month_No"))]

# ---- 4. Correlation matrices -------------------------------------
cor_pearson  <- cor(vars, use = "pairwise.complete.obs", method = "pearson")
cor_spearman <- cor(vars, use = "pairwise.complete.obs", method = "spearman")

write.csv(round(cor_pearson, 3),  file.path(out_dir, "correlation_pearson.csv"))
write.csv(round(cor_spearman, 3), file.path(out_dir, "correlation_spearman.csv"))

# ---- 5. Plot function --------------------------------------------
short_names <- c(
  Precipitation_mm   = "Precip",
  Temp_C             = "Temp",
  PET_mm             = "PET",
  PCI                = "PCI",
  NDVI_mean          = "NDVI",
  MNDWI_mean         = "MNDWI",
  Water              = "Water",
  Developed          = "Develop",
  Barren             = "Barren",
  Forest             = "Forest",
  Herbaceous         = "Herbaceous",
  Planted_Cultivated = "Cropland",
  Discharge_m3s      = "Discharge",
  Flooded_area_km2   = "Lake area",
  Max_depth_m        = "Depth"
)

draw_cor <- function(cmat) {
  nm <- ifelse(rownames(cmat) %in% names(short_names),
               short_names[rownames(cmat)], rownames(cmat))
  dimnames(cmat) <- list(nm, nm)
  
  corrplot(
    cmat,
    method       = "circle",   # circle size and colour show strength
    type         = "upper",    # upper triangle only
    tl.pos       = "td",       # names on top AND on the diagonal
    tl.col       = "red4",
    tl.cex       = 0.8,
    tl.srt       = 90,         # vertical names on top
    addgrid.col  = "grey25",   # darker grid lines
    outline      = "grey25",   # dark outline around each circle
    cl.cex       = 0.8,
    cl.ratio     = 0.15,
    title        = "Correlation of Variables",
    mar          = c(0, 0, 2, 0)
  )
}

plot_cor <- function(cmat, file) {
  png(file, width = 3200, height = 3200, res = 300)
  draw_cor(cmat)
  dev.off()
}

plot_cor(cor_pearson,  file.path(out_dir, "correlation_pearson.png"))
plot_cor(cor_spearman, file.path(out_dir, "correlation_spearman.png"))

# ---- 6. Show the Pearson plot in RStudio -------------------------
draw_cor(cor_pearson)

# ---- 7. Strongest pairs (|r| >= 0.9) to check for redundancy ------
idx <- which(abs(cor_pearson) >= 0.9 & upper.tri(cor_pearson), arr.ind = TRUE)
high <- data.frame(
  var1 = rownames(cor_pearson)[idx[, 1]],
  var2 = colnames(cor_pearson)[idx[, 2]],
  r    = round(cor_pearson[idx], 3)
)
high <- high[order(-abs(high$r)), ]
print(high)
write.csv(high, file.path(out_dir, "highly_correlated_pairs.csv"), row.names = FALSE)

cat("Done. Outputs saved in:", out_dir, "\n")







#################ANFIS MODELLING---------------------------------
# ==============================================================
# Lake Ol Bolossat - ANFIS modelling (Objective 2)
# Targets : Lake area, Max depth, Outlet discharge
# Model   : Takagi-Sugeno ANFIS, rules from subtractive clustering,
#           hybrid learning (least squares + gradient descent)
# Split   : 80 % train / 20 % test (a validation slice is taken
#           from inside the training part for tuning / early stopping)
#
# NOTE ON TERMINOLOGY
#   The target series are model/software-derived, not field gauge
#   records, so they are called "Reference" (simulated) values rather
#   than "Observed". Change `ref_label` below to rename them everywhere.
#
# NOTE ON ERROR METRICS
#   RMSE and MAE are reported normalised: divided by the range (max - min)
#   of the training-period reference values, so they are dimensionless
#   and directly comparable across lake area, depth and discharge.
#   (Multiply by 100 for % of range.) R2, NSE and KGE are dimensionless.
# ==============================================================

set.seed(123)

# ---- 1. Settings -------------------------------------------------
data_path <- Sys.getenv("ANFIS_DATA",
                        "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS/ANFIS_Variables.csv")
out_dir   <- Sys.getenv("ANFIS_OUT",
                        "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS/ANFIS_Output/Modelling")
dir.create(out_dir, showWarnings = FALSE, recursive = TRUE)

# Wording used in figures and tables (edit here only)
ref_label  <- "Reference"      # e.g. "Simulated", "Reference (simulated)"
pred_label <- "ANFIS"
shade_test_years <- FALSE   # TRUE = grey bands over test years

inputs  <- c("Precipitation_mm", "Temp_C", "PET_mm", "NDVI_mean",
             "Developed", "Barren", "Forest", "Herbaceous",
             "Planted_Cultivated")
targets <- c("Lake area" = "Flooded_area_km2",
             "Depth"     = "Max_depth_m",
             "Discharge" = "Discharge_m3s")

# Units: plain text (tables) and plotmath expressions (figures)
unit_txt  <- c("Lake area" = "km2", "Depth" = "m", "Discharge" = "m3/s")
unit_expr <- list("Lake area" = expression(km^2),
                  "Depth"     = expression(m),
                  "Discharge" = expression(m^3 ~ s^-1))

split_mode        <- Sys.getenv("ANFIS_SPLIT", "blocked")
train_frac        <- 0.80
val_frac_in_train <- 0.10

ra_grid    <- c(0.4, 0.5, 0.6, 0.7, 0.8, 1.0)
max_rules  <- 12
max_epochs <- 150
patience   <- 25

# ---- 2. Read data and split --------------------------------------
df <- read.csv(data_path, check.names = FALSE)
stopifnot(all(c(inputs, targets, "Year", "Month_No") %in% names(df)))
df$Date <- as.Date(sprintf("%d-%02d-01", df$Year, df$Month_No))
df <- df[order(df$Date), ]
n  <- nrow(df)

if (split_mode == "chronological") {
  n_test    <- round(n * (1 - train_frac))
  test_idx  <- (n - n_test + 1):n
  train_idx <- setdiff(seq_len(n), test_idx)
  val_idx   <- tail(train_idx, round(length(train_idx) * val_frac_in_train))
} else {
  yrs        <- sort(unique(df$Year))
  test_years <- yrs[seq(3, length(yrs), by = 5)]
  test_idx   <- which(df$Year %in% test_years)
  train_idx  <- setdiff(seq_len(n), test_idx)
  tr_years   <- setdiff(yrs, test_years)
  val_years  <- tr_years[seq(3, length(tr_years), by = 8)]
  val_idx    <- which(df$Year %in% val_years)
}
fit_idx <- setdiff(train_idx, val_idx)

set_label <- rep("Train", n)
set_label[val_idx]  <- "Validation"
set_label[test_idx] <- "Test"

cat("Split mode:", split_mode, "\n")
cat("Fit:", length(fit_idx), " Validation:", length(val_idx),
    " Test:", length(test_idx), " (total", n, ")\n")

# ---- 3. Helper functions -----------------------------------------
# RMSE, MAE : errors divided by `scale` (training range) -> dimensionless
# R2 (squared correlation), NSE, KGE : dimensionless
metrics <- function(obs, sim, scale) {
  e   <- sim - obs
  r   <- suppressWarnings(cor(obs, sim)); if (is.na(r)) r <- 0
  kge <- 1 - sqrt((r - 1)^2 + (sd(sim) / sd(obs) - 1)^2 +
                    (mean(sim) / mean(obs) - 1)^2)
  c(RMSE = sqrt(mean(e^2)) / scale, MAE = mean(abs(e)) / scale,
    R2 = r^2, NSE = 1 - sum(e^2) / sum((obs - mean(obs))^2), KGE = kge)
}

subclust <- function(X, ra, max_rules) {
  alpha <- 4 / ra^2
  beta  <- 4 / (1.5 * ra)^2
  D2 <- as.matrix(dist(X))^2
  P  <- rowSums(exp(-alpha * D2))
  P1 <- max(P)
  centers <- matrix(numeric(0), 0, ncol(X))
  while (nrow(centers) < max_rules) {
    k  <- which.max(P)
    Pk <- P[k]
    accept <- FALSE
    if (Pk > 0.5 * P1) {
      accept <- TRUE
    } else if (Pk < 0.15 * P1) {
      break
    } else {
      dmin <- if (nrow(centers) > 0)
        min(sqrt(rowSums((centers - matrix(X[k, ], nrow(centers), ncol(X),
                                           byrow = TRUE))^2))) else Inf
      if (dmin / ra + Pk / P1 >= 1) accept <- TRUE else { P[k] <- 0; next }
    }
    if (accept) {
      centers <- rbind(centers, X[k, ])
      P <- pmax(P - Pk * exp(-beta * D2[k, ]), 0)
    }
  }
  if (nrow(centers) < 2) {
    d <- apply(X, 1, function(r) min(sqrt(colSums((t(centers) - r)^2))))
    centers <- rbind(centers, X[which.max(d), ])
  }
  centers
}

anfis_wbar <- function(X, C, S) {
  R <- nrow(C)
  L <- matrix(0, nrow(X), R)
  for (j in seq_len(R)) {
    Z <- (X - matrix(C[j, ], nrow(X), ncol(X), byrow = TRUE)) /
      matrix(S[j, ], nrow(X), ncol(X), byrow = TRUE)
    L[, j] <- -0.5 * rowSums(Z^2)
  }
  L <- L - apply(L, 1, max)
  W <- exp(L)
  W / rowSums(W)
}

anfis_design <- function(Xa, Wb) {
  R <- ncol(Wb); P <- ncol(Xa)
  A <- matrix(0, nrow(Xa), R * P)
  for (j in seq_len(R)) A[, ((j - 1) * P + 1):(j * P)] <- Wb[, j] * Xa
  A
}

anfis_lse <- function(A, y, lambda = 1e-3) {
  solve(crossprod(A) + diag(lambda, ncol(A)), crossprod(A, y))
}

anfis_predict <- function(model, X) {
  Wb <- anfis_wbar(X, model$C, model$S)
  drop(anfis_design(cbind(X, 1), Wb) %*% model$theta)
}

anfis_train <- function(Xtr, ytr, Xva, yva, ra, max_rules, epochs, patience) {
  C  <- subclust(Xtr, ra, max_rules)
  R  <- nrow(C); D <- ncol(Xtr)
  S  <- matrix(ra / sqrt(8), R, D)
  Xa <- cbind(Xtr, 1)
  
  fit_theta <- function(C, S) {
    Wb <- anfis_wbar(Xtr, C, S)
    A  <- anfis_design(Xa, Wb)
    list(Wb = Wb, A = A, theta = anfis_lse(A, ytr))
  }
  val_rmse <- function(C, S, th)
    sqrt(mean((anfis_predict(list(C = C, S = S, theta = th), Xva) - yva)^2))
  
  cur  <- fit_theta(C, S)
  yhat <- drop(cur$A %*% cur$theta)
  err  <- sqrt(mean((yhat - ytr)^2))
  best_val   <- val_rmse(C, S, cur$theta)
  best_model <- list(C = C, S = S, theta = cur$theta)
  hist <- data.frame(epoch = 0, train = err, val = best_val)
  eta <- 0.02; stall <- 0
  
  for (ep in seq_len(epochs)) {
    e  <- yhat - ytr
    TH <- matrix(cur$theta, nrow = R, byrow = TRUE)
    Fj <- Xa %*% t(TH)
    gC <- matrix(0, R, D); gS <- matrix(0, R, D)
    for (j in seq_len(R)) {
      G  <- e * (Fj[, j] - yhat) * cur$Wb[, j]
      Dx <- Xtr - matrix(C[j, ], nrow(Xtr), D, byrow = TRUE)
      gC[j, ] <- colMeans(G * Dx)   / S[j, ]^2
      gS[j, ] <- colMeans(G * Dx^2) / S[j, ]^3
    }
    mx <- max(abs(c(gC, gS)))
    if (!is.finite(mx) || mx < 1e-12) break
    
    C_new <- C - eta * gC / mx
    S_new <- pmax(S - eta * gS / mx, 0.03)
    new   <- fit_theta(C_new, S_new)
    yhat_new <- drop(new$A %*% new$theta)
    err_new  <- sqrt(mean((yhat_new - ytr)^2))
    
    if (err_new < err) {
      C <- C_new; S <- S_new; cur <- new; yhat <- yhat_new; err <- err_new
      eta <- eta * 1.2
      v <- val_rmse(C, S, cur$theta)
      hist <- rbind(hist, data.frame(epoch = ep, train = err, val = v))
      if (v < best_val - 1e-6) {
        best_val <- v; stall <- 0
        best_model <- list(C = C, S = S, theta = cur$theta)
      } else stall <- stall + 1
      if (stall >= patience) break
    } else {
      eta <- eta * 0.5
      if (eta < 1e-5) break
    }
  }
  list(model = best_model, hist = hist, val_rmse = best_val, rules = R)
}

# ---- 4. Run ANFIS for each target --------------------------------
all_metrics <- list()
has_rf <- requireNamespace("randomForest", quietly = TRUE)

for (tn in names(targets)) {
  tcol <- targets[[tn]]
  utxt <- unit_txt[[tn]]
  uexp <- unit_expr[[tn]][[1]]
  cat("\n=====", tn, "(", tcol, ") =====\n")
  
  X <- as.matrix(df[, inputs]); y <- df[[tcol]]
  
  lo  <- apply(X[train_idx, , drop = FALSE], 2, min)
  rng <- pmax(apply(X[train_idx, , drop = FALSE], 2, max) - lo, 1e-9)
  Xs  <- sweep(sweep(X, 2, lo, "-"), 2, rng, "/")
  ylo <- min(y[train_idx]); yrng <- max(max(y[train_idx]) - ylo, 1e-9)
  ys  <- (y - ylo) / yrng
  
  tune <- data.frame(ra = ra_grid, rules = NA, val_rmse = NA)
  fits <- vector("list", length(ra_grid))
  for (i in seq_along(ra_grid)) {
    fits[[i]] <- anfis_train(Xs[fit_idx, ], ys[fit_idx],
                             Xs[val_idx, ], ys[val_idx],
                             ra_grid[i], max_rules, max_epochs, patience)
    tune$rules[i]    <- fits[[i]]$rules
    tune$val_rmse[i] <- fits[[i]]$val_rmse
  }
  names(tune)[3] <- "val_RMSE_normalised_0to1"   # tuning is done on 0-1 scale
  print(tune)
  best_i <- which.min(tune[[3]])
  best   <- fits[[best_i]]
  cat("Chosen radius:", ra_grid[best_i], " rules:", best$rules, "\n")
  
  pred_anfis <- anfis_predict(best$model, Xs) * yrng + ylo
  
  dd  <- data.frame(y = ys, Xs)
  lmf <- lm(y ~ ., data = dd[train_idx, ])
  pred_lm <- predict(lmf, dd) * yrng + ylo
  preds <- data.frame(ANFIS = pred_anfis, LM = pred_lm)
  if (has_rf) {
    rf <- randomForest::randomForest(y ~ ., data = dd[train_idx, ])
    preds$RF <- predict(rf, dd) * yrng + ylo
  }
  
  met <- do.call(rbind, lapply(names(preds), function(m) {
    rbind(
      data.frame(Target = tn, Model = m, Set = "Train",
                 t(metrics(y[train_idx], preds[[m]][train_idx], yrng))),
      data.frame(Target = tn, Model = m, Set = "Test",
                 t(metrics(y[test_idx],  preds[[m]][test_idx], yrng))))
  }))
  met[, 4:8] <- round(met[, 4:8], 3)
  print(met, row.names = FALSE)
  all_metrics[[tn]] <- met
  
  tag <- gsub(" ", "_", tn)
  out_pred <- data.frame(Date = df$Date, Set = set_label, y, preds)
  names(out_pred)[3] <- ref_label
  write.csv(out_pred,
            file.path(out_dir, paste0("predictions_", tag, ".csv")),
            row.names = FALSE)
  write.csv(tune, file.path(out_dir, paste0("tuning_", tag, ".csv")),
            row.names = FALSE)
  saveRDS(list(model = best$model, inputs = inputs, target = tcol,
               lo = lo, rng = rng, ylo = ylo, yrng = yrng,
               ra = ra_grid[best_i]),
          file.path(out_dir, paste0("anfis_model_", tag, ".rds")))
  
  # ---- Figure ----
  tm <- met[met$Model == "ANFIS" & met$Set == "Test", ]
  
  png(file.path(out_dir, paste0("ANFIS_", tag, ".png")),
      width = 3400, height = 1400, res = 250)
  par(mfrow = c(1, 2), mar = c(5, 5, 2, 2))
  
  plot(as.numeric(df$Date), y, type = "n", xaxt = "n",
       ylim = range(c(y, pred_anfis)),
       xlab = "Year",
       ylab = bquote(.(tn) ~ "(" * .(uexp) * ")"),
       main = "")
  if (shade_test_years) for (yr in unique(df$Year[test_idx])) {
    rect(as.numeric(as.Date(sprintf("%d-01-01", yr))), par("usr")[3],
         as.numeric(as.Date(sprintf("%d-12-31", yr))), par("usr")[4],
         col = "grey88", border = NA)
  }
  yr_ticks <- seq(1995, 2025, by = 5)
  axis(1, at = as.numeric(as.Date(sprintf("%d-01-01", yr_ticks))),
       labels = yr_ticks)
  lines(as.numeric(df$Date), y,          col = "black", lwd = 2)
  lines(as.numeric(df$Date), pred_anfis, col = "red",   lwd = 2)
  box()
  legend("topleft", bty = "n", cex = 0.9,
         legend = c(ref_label, pred_label),
         col = c("black", "red"), lwd = 2)
  
  obs_t <- y[test_idx]; sim_t <- pred_anfis[test_idx]
  rg <- range(c(obs_t, sim_t))
  plot(obs_t, sim_t, type = "n", xlim = rg, ylim = rg, asp = 1,
       xlab = bquote(.(ref_label) ~ .(tolower(tn)) ~ "(" * .(uexp) * ")"),
       ylab = bquote(.(pred_label) ~ "predicted" ~ .(tolower(tn)) ~
                       "(" * .(uexp) * ")"),
       main = "")
  grid()
  abline(0, 1, lwd = 2, lty = 2)
  points(obs_t, sim_t, pch = 21, cex = 1.3,
         bg = adjustcolor("red", 0.45), col = "red4")
  legend("topleft", bty = "n", cex = 1,
         legend = c(as.expression(bquote(R^2 == .(tm$R2))),
                    as.expression(bquote(RMSE == .(tm$RMSE))),
                    as.expression(bquote(NSE == .(tm$NSE))),
                    as.expression(bquote(KGE == .(tm$KGE)))))
  dev.off()
}

# ---- 5. Summary across targets -----------------------------------
summary_tbl <- do.call(rbind, all_metrics)
write.csv(summary_tbl, file.path(out_dir, "metrics_summary.csv"),
          row.names = FALSE)

writeLines(c(
  "Metric definitions (all dimensionless; RMSE and MAE are normalised)",
  "RMSE  : root mean square error / training range of the reference (max - min)",
  "MAE   : mean absolute error / training range of the reference",
  "R2    : squared Pearson correlation (0-1)",
  "NSE   : Nash-Sutcliffe efficiency (1 = perfect, <0 worse than the mean)",
  "KGE   : Kling-Gupta efficiency (1 = perfect)"),
  file.path(out_dir, "metrics_glossary.txt"))
cat("\nDone. Outputs saved in:", out_dir, "\n")
























#################   -------------- OBJECTIVE 3 ---------------------------------------------------------------------------------------------------------------------------------
## ==============================================================
# Lake Ol Bolossat - Objective 3
# Sensitivity of the lake to hydroclimatic and land-use drivers
#
#   SHAP : what the ANFIS model relied on in the real 1995-2025 record
#   GSA  : Global Sensitivity Analysis (Sobol total-order index), how
#          much each driver matters when varied across its full range
#
# Run AFTER the ANFIS modelling script (it uses anfis_model_*.rds).
# No extra packages are needed.
# All results are shown as percentages of the total (each set sums
# to 100 %). Blue bars = climate variables, green bars = land cover &
# vegetation variables. Darker shade = larger percentage.
# ==============================================================

set.seed(123)

# ---- 1. Settings -------------------------------------------------
data_path <- Sys.getenv("ANFIS_DATA",
                        "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS/ANFIS_Variables.csv")
out_dir   <- Sys.getenv("ANFIS_OUT",
                        "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS/ANFIS_Output/Modelling")

targets <- c("Lake area", "Depth", "Discharge")

display <- c(Precipitation_mm = "Precipitation", Temp_C = "Temperature",
             PET_mm = "PET", NDVI_mean = "NDVI", Developed = "Developed",
             Barren = "Barren", Forest = "Forest", Herbaceous = "Herbaceous",
             Planted_Cultivated = "Cropland")

# Climate group (edit here to change the grouping)
climate_vars <- c("Precipitation_mm", "Temp_C", "PET_mm")
group_names  <- c("Climate", "Land cover & vegetation")

P_shap  <- 100    # random permutations per month for SHAP
N_sobol <- 5000   # Sobol base sample size

# Colour gradients: blue = climate, green = land cover & vegetation
ramp_blue  <- colorRampPalette(c("#C6DBEF", "#6BAED6", "#2171B5", "#08306B"))(100)
ramp_green <- colorRampPalette(c("#C7E9C0", "#74C476", "#238B45", "#00441B"))(100)

# ---- 2. ANFIS prediction (same as the modelling script) ----------
anfis_wbar <- function(X, C, S) {
  R <- nrow(C)
  L <- matrix(0, nrow(X), R)
  for (j in seq_len(R)) {
    Z <- (X - matrix(C[j, ], nrow(X), ncol(X), byrow = TRUE)) /
      matrix(S[j, ], nrow(X), ncol(X), byrow = TRUE)
    L[, j] <- -0.5 * rowSums(Z^2)
  }
  L <- L - apply(L, 1, max)
  W <- exp(L)
  W / rowSums(W)
}
anfis_design <- function(Xa, Wb) {
  R <- ncol(Wb); P <- ncol(Xa)
  A <- matrix(0, nrow(Xa), R * P)
  for (j in seq_len(R)) A[, ((j - 1) * P + 1):(j * P)] <- Wb[, j] * Xa
  A
}
anfis_predict <- function(model, X) {
  Wb <- anfis_wbar(X, model$C, model$S)
  drop(anfis_design(cbind(X, 1), Wb) %*% model$theta)
}

# ---- 3. SHAP: permutation Shapley values -------------------------
# One SHAP value per month and per variable, in the units of the target
shap_values <- function(f, X, bg, P = 100) {
  D <- ncol(X); n <- nrow(X)
  phi <- matrix(0, n, D)
  for (i in seq_len(n)) {
    cur  <- bg[sample(nrow(bg), P, replace = TRUE), , drop = FALSE]
    xi   <- matrix(X[i, ], P, D, byrow = TRUE)
    ord  <- t(replicate(P, sample(D)))
    prev <- f(cur)
    for (s in seq_len(D)) {
      j <- ord[, s]
      cur[cbind(seq_len(P), j)] <- xi[cbind(seq_len(P), j)]
      now <- f(cur)
      rs  <- rowsum(now - prev, j)
      idx <- as.integer(rownames(rs))
      phi[i, idx] <- phi[i, idx] + rs[, 1]
      prev <- now
    }
  }
  phi / P
}

# ---- 4. GSA: Sobol total-order index (Jansen estimator) ----------
sobol_total <- function(yA, yB, yAB) {
  0.5 * colMeans((yA - yAB)^2) / var(c(yA, yB))
}
# Each variable varied independently over its observed (training) range
sobol_ind <- function(f, D, N) {
  A <- matrix(runif(N * D), N, D); B <- matrix(runif(N * D), N, D)
  yAB <- sapply(seq_len(D), function(k) { M <- A; M[, k] <- B[, k]; f(M) })
  sobol_total(f(A), f(B), yAB)
}
# Each GROUP varied as a block of real months, so combinations inside a
# group stay realistic (e.g. cropland and forest move together)
sobol_grp <- function(f, Xs, grp_idx, N) {
  n <- nrow(Xs); K <- length(grp_idx)
  iA <- sapply(seq_len(K), function(k) sample(n, N, replace = TRUE))
  iB <- sapply(seq_len(K), function(k) sample(n, N, replace = TRUE))
  build <- function(I) {
    Z <- matrix(0, N, ncol(Xs))
    for (k in seq_len(K))
      Z[, grp_idx[[k]]] <- Xs[I[, k], grp_idx[[k]], drop = FALSE]
    Z
  }
  yAB <- sapply(seq_len(K), function(k) { I <- iA; I[, k] <- iB[, k]; f(build(I)) })
  sobol_total(f(build(iA)), f(build(iB)), yAB)
}

# ---- 5. Plot: horizontal bars, blue/green, darker = larger ------
plot_pct <- function(file, vars, pct, xlab, height = 1500, left = 9) {
  is_clim <- vars %in% c(unname(display[climate_vars]), group_names[1])
  o   <- order(pct)
  idx <- pmax(1, round(100 * pct[o] / max(pct)))
  col <- ifelse(is_clim[o], ramp_blue[idx], ramp_green[idx])
  png(file, width = 2000, height = height, res = 250)
  par(mar = c(5, left, 2, 3))
  bp <- barplot(pct[o], names.arg = vars[o], horiz = TRUE, las = 1,
                col = col, border = "grey30",
                xlim = c(0, max(pct) * 1.2), xlab = xlab)
  text(pct[o], bp, paste0(round(pct[o], 1), "%"), pos = 4, cex = 0.9,
       xpd = TRUE)
  if (length(vars) > 2)
    legend("bottomright", group_names, bty = "n", cex = 0.95,
           fill = c(ramp_blue[75], ramp_green[75]))
  dev.off()
}

# Average of the three targets (equal weight) -> figures and tables
save_overall <- function(prefix, tabs, grps) {
  vars <- sort(unique(tabs[[1]]$Variable))
  mat  <- sapply(tabs, function(t) t$Share_pct[match(vars, t$Variable)])
  rownames(mat) <- vars
  avg  <- rowMeans(mat)
  lab  <- "Average importance across the three targets (%)"
  plot_pct(file.path(out_dir, paste0(prefix, "_Overall.png")),
           vars, avg, lab)
  
  gmat <- sapply(grps, identity)
  gavg <- rowMeans(gmat)
  plot_pct(file.path(out_dir, paste0(prefix, "_groups_Overall.png")),
           names(gavg), unname(gavg), lab, height = 900, left = 12)
  
  vt <- data.frame(Variable = vars, round(mat, 1),
                   Overall_pct = round(avg, 1),
                   row.names = NULL, check.names = FALSE)
  vt <- vt[order(-vt$Overall_pct), ]
  gt <- data.frame(Group = names(gavg), round(gmat, 1),
                   Overall_pct = round(gavg, 1),
                   row.names = NULL, check.names = FALSE)
  cat("\n", prefix, "overall\n"); print(vt, row.names = FALSE)
  print(gt, row.names = FALSE)
  write.csv(vt, file.path(out_dir, paste0(tolower(prefix), "_importance_overall.csv")),
            row.names = FALSE)
  write.csv(gt, file.path(out_dir, paste0(tolower(prefix), "_importance_groups.csv")),
            row.names = FALSE)
}

# ---- 6. Run for each target --------------------------------------
df <- read.csv(data_path, check.names = FALSE)
df$Date <- as.Date(sprintf("%d-%02d-01", df$Year, df$Month_No))
df <- df[order(df$Date), ]

shap_tabs <- list(); gsa_tabs <- list()
shap_grps <- list(); gsa_grps <- list()

for (tn in targets) {
  tag <- gsub(" ", "_", tn)
  rds <- file.path(out_dir, paste0("anfis_model_", tag, ".rds"))
  if (!file.exists(rds)) { cat("Missing", rds, "- run the ANFIS script first\n"); next }
  cat("\n=====", tn, "=====\n")
  
  m      <- readRDS(rds)
  inputs <- m$inputs
  X      <- as.matrix(df[, inputs])
  Xs     <- sweep(sweep(X, 2, m$lo, "-"), 2, m$rng, "/")
  f      <- function(Z) anfis_predict(m$model, Z) * m$yrng + m$ylo
  is_clim <- inputs %in% climate_vars
  vars    <- unname(display[inputs])
  
  # SHAP (every month 1995-2025, background = the same months)
  phi      <- shap_values(f, Xs, Xs, P_shap)
  imp      <- colMeans(abs(phi))
  shap_pct <- 100 * imp / sum(imp)
  shap_grp <- c(sum(shap_pct[is_clim]), sum(shap_pct[!is_clim]))
  names(shap_grp) <- group_names
  
  # GSA (Sobol total-order, rescaled to percentages)
  st      <- sobol_ind(f, length(inputs), N_sobol)
  gsa_pct <- 100 * st / sum(st)
  st_g    <- sobol_grp(f, Xs, list(which(is_clim), which(!is_clim)), N_sobol)
  gsa_grp <- 100 * st_g / sum(st_g)
  names(gsa_grp) <- group_names
  
  shap_tabs[[tn]] <- data.frame(Target = tn, Variable = vars,
                                Mean_abs_SHAP = round(imp, 4),
                                Share_pct = round(shap_pct, 1))
  gsa_tabs[[tn]]  <- data.frame(Target = tn, Variable = vars,
                                Sobol_total = round(st, 3),
                                Share_pct = round(gsa_pct, 1))
  shap_grps[[tn]] <- shap_grp
  gsa_grps[[tn]]  <- gsa_grp
  print(shap_tabs[[tn]][order(-shap_pct), ], row.names = FALSE)
  print(gsa_tabs[[tn]][order(-gsa_pct), ], row.names = FALSE)
  
  shap_out <- data.frame(Date = df$Date, phi)
  names(shap_out) <- c("Date", vars)
  write.csv(shap_out, file.path(out_dir, paste0("shap_values_", tag, ".csv")),
            row.names = FALSE)
  
  lab <- paste0("Importance for ", tolower(tn), " (%)")
  plot_pct(file.path(out_dir, paste0("SHAP_", tag, ".png")),
           vars, shap_pct, lab)
  plot_pct(file.path(out_dir, paste0("SHAP_groups_", tag, ".png")),
           group_names, unname(shap_grp), lab,
           height = 900, left = 12)
  plot_pct(file.path(out_dir, paste0("GSA_", tag, ".png")),
           vars, gsa_pct, lab)
  plot_pct(file.path(out_dir, paste0("GSA_groups_", tag, ".png")),
           group_names, unname(gsa_grp), lab,
           height = 900, left = 12)
}

# ---- 7. Overall and tables ----------------------------------------
save_overall("SHAP", shap_tabs, shap_grps)
save_overall("GSA",  gsa_tabs,  gsa_grps)

write.csv(do.call(rbind, shap_tabs), file.path(out_dir, "shap_importance.csv"),
          row.names = FALSE)
write.csv(do.call(rbind, gsa_tabs),  file.path(out_dir, "gsa_importance.csv"),
          row.names = FALSE)
cat("\nDone. Outputs saved in:", out_dir, "\n")