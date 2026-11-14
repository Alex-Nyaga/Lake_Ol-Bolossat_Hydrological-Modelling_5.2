# install.packages(c("httr", "jsonlite"))   # run once if needed
# POTENTIAL EVAPOTRANSPIRATION---------------------------------------
library(httr)
library(jsonlite)

# ---- settings ----
lat <- -0.10          # Lake Olbolossat approx centre (edit if you have exact centroid)
lon <- 36.42
start_year <- 1995
end_year   <- 2025
out_dir  <- "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS"
out_file <- file.path(out_dir, "PET_monthly.csv")

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ---- pull daily FAO-56 ET0 (Open-Meteo archive, no API key), one year at a time ----
get_year <- function(y) {
  for (try in 1:5) {
    r <- GET("https://archive-api.open-meteo.com/v1/archive",
             query = list(latitude = lat, longitude = lon,
                          start_date = paste0(y, "-01-01"),
                          end_date   = paste0(y, "-12-31"),
                          daily = "et0_fao_evapotranspiration",
                          timezone = "Africa/Nairobi"))
    if (status_code(r) == 200) {
      j <- fromJSON(content(r, "text", encoding = "UTF-8"))
      return(data.frame(date = as.Date(j$daily$time),
                        et0  = j$daily$et0_fao_evapotranspiration))
    }
    Sys.sleep(5 * try)   # back off if rate-limited
  }
  stop("Failed for year ", y)
}

daily <- do.call(rbind, lapply(start_year:end_year, function(y) {
  message("Downloading ", y)
  Sys.sleep(1)
  get_year(y)
}))

# ---- daily -> monthly total (mm/month) ----
daily$month <- as.Date(format(daily$date, "%Y-%m-01"))
pet <- aggregate(et0 ~ month, data = daily, FUN = sum, na.rm = TRUE)
names(pet) <- c("date", "PET_mm_month")
pet$PET_mm_month <- round(pet$PET_mm_month, 2)

# ---- 3 columns: Year, Month_No, value ----
out <- data.frame(
  Year         = as.integer(format(pet$date, "%Y")),
  Month_No     = as.integer(format(pet$date, "%m")),
  PET_mm_month = pet$PET_mm_month
)

# ---- save ----
write.csv(out, out_file, row.names = FALSE)
print(head(out))
message("Saved: ", out_file)




# PRECIPITATION CONDITION INDEX---------------------------------------
library(httr)
library(jsonlite)

# ---- settings ----
lat <- -0.10          # Lake Olbolossat approx centre (edit if you have exact centroid)
lon <- 36.42
start_year <- 1995
end_year   <- 2025
out_dir  <- "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS"
out_file <- file.path(out_dir, "PCI_monthly.csv")

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ---- pull daily precipitation (Open-Meteo archive, no API key), one year at a time ----
get_year <- function(y) {
  for (try in 1:5) {
    r <- GET("https://archive-api.open-meteo.com/v1/archive",
             query = list(latitude = lat, longitude = lon,
                          start_date = paste0(y, "-01-01"),
                          end_date   = paste0(y, "-12-31"),
                          daily = "precipitation_sum",
                          timezone = "Africa/Nairobi"))
    if (status_code(r) == 200) {
      j <- fromJSON(content(r, "text", encoding = "UTF-8"))
      return(data.frame(date = as.Date(j$daily$time),
                        p    = j$daily$precipitation_sum))
    }
    Sys.sleep(5 * try)   # back off if rate-limited
  }
  stop("Failed for year ", y)
}

daily <- do.call(rbind, lapply(start_year:end_year, function(y) {
  message("Downloading ", y)
  Sys.sleep(1)
  get_year(y)
}))

# ---- daily -> monthly total (mm/month) ----
daily$month <- as.Date(format(daily$date, "%Y-%m-01"))
pcp <- aggregate(p ~ month, data = daily, FUN = sum, na.rm = TRUE)
names(pcp) <- c("date", "P")

# ---- PCI: min-max scaling within each calendar month across all years ----
pcp$mon <- format(pcp$date, "%m")
pmin <- ave(pcp$P, pcp$mon, FUN = min)
pmax <- ave(pcp$P, pcp$mon, FUN = max)
pcp$PCI <- round((pcp$P - pmin) / (pmax - pmin) * 100, 2)

# ---- 3 columns: Year, Month_No, value ----
out <- data.frame(
  Year     = as.integer(format(pcp$date, "%Y")),
  Month_No = as.integer(format(pcp$date, "%m")),
  PCI      = pcp$PCI
)

# ---- save ----
write.csv(out, out_file, row.names = FALSE)
print(head(out))
message("Saved: ", out_file)









# PRECIPITATION---------------------------------------
library(httr)
library(jsonlite)

# ---- settings ----
lat <- -0.10          # Lake Olbolossat approx centre (edit if you have exact centroid)
lon <- 36.42
start_year <- 1995
end_year   <- 2025
out_dir  <- "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS"
out_file <- file.path(out_dir, "Precipitation_monthly.csv")

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ---- pull daily precipitation (Open-Meteo archive, no API key), one year at a time ----
get_year <- function(y) {
  for (try in 1:5) {
    r <- GET("https://archive-api.open-meteo.com/v1/archive",
             query = list(latitude = lat, longitude = lon,
                          start_date = paste0(y, "-01-01"),
                          end_date   = paste0(y, "-12-31"),
                          daily = "precipitation_sum",
                          timezone = "Africa/Nairobi"))
    if (status_code(r) == 200) {
      j <- fromJSON(content(r, "text", encoding = "UTF-8"))
      return(data.frame(date = as.Date(j$daily$time),
                        p    = j$daily$precipitation_sum))
    }
    Sys.sleep(5 * try)   # back off if rate-limited
  }
  stop("Failed for year ", y)
}

daily <- do.call(rbind, lapply(start_year:end_year, function(y) {
  message("Downloading ", y)
  Sys.sleep(1)
  get_year(y)
}))

# ---- daily -> monthly total (mm/month) ----
daily$month <- as.Date(format(daily$date, "%Y-%m-01"))
pcp <- aggregate(p ~ month, data = daily, FUN = sum, na.rm = TRUE)
names(pcp) <- c("date", "P_mm_month")
pcp$P_mm_month <- round(pcp$P_mm_month, 2)

# ---- 3 columns: Year, Month_No, value ----
out <- data.frame(
  Year       = as.integer(format(pcp$date, "%Y")),
  Month_No   = as.integer(format(pcp$date, "%m")),
  P_mm_month = pcp$P_mm_month
)

# ---- save ----
write.csv(out, out_file, row.names = FALSE)
print(head(out))
message("Saved: ", out_file)







# TEMPERATURE---------------------------------------
library(httr)
library(jsonlite)

# ---- settings ----
lat <- -0.10          # Lake Olbolossat approx centre (edit if you have exact centroid)
lon <- 36.42
start_year <- 1995
end_year   <- 2025
out_dir  <- "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS"
out_file <- file.path(out_dir, "Temperature_monthly.csv")

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ---- pull daily mean temperature (Open-Meteo archive, no API key), one year at a time ----
get_year <- function(y) {
  for (try in 1:5) {
    r <- GET("https://archive-api.open-meteo.com/v1/archive",
             query = list(latitude = lat, longitude = lon,
                          start_date = paste0(y, "-01-01"),
                          end_date   = paste0(y, "-12-31"),
                          daily = "temperature_2m_mean",
                          timezone = "Africa/Nairobi"))
    if (status_code(r) == 200) {
      j <- fromJSON(content(r, "text", encoding = "UTF-8"))
      return(data.frame(date = as.Date(j$daily$time),
                        t    = j$daily$temperature_2m_mean))
    }
    Sys.sleep(5 * try)   # back off if rate-limited
  }
  stop("Failed for year ", y)
}

daily <- do.call(rbind, lapply(start_year:end_year, function(y) {
  message("Downloading ", y)
  Sys.sleep(1)
  get_year(y)
}))

# ---- daily -> monthly mean (deg C) ----
daily$month <- as.Date(format(daily$date, "%Y-%m-01"))
tmp <- aggregate(t ~ month, data = daily, FUN = mean, na.rm = TRUE)
names(tmp) <- c("date", "Temp_C")
tmp$Temp_C <- round(tmp$Temp_C, 2)

# ---- 3 columns: Year, Month_No, value ----
out <- data.frame(
  Year     = as.integer(format(tmp$date, "%Y")),
  Month_No = as.integer(format(tmp$date, "%m")),
  Temp_C   = tmp$Temp_C
)

# ---- save ----
write.csv(out, out_file, row.names = FALSE)
print(head(out))
message("Saved: ", out_file)









#LULC MONTHLY FRACTION--------------------------------------------------------------------------------
# install.packages("terra")   # run once if needed
library(terra)

# ---- settings ----
lulc_dir  <- "D:/Ol-Bollosat_Dynamics_5.2/Data/LULC"
out_dir   <- "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS"
map_years <- c(1995, 2005, 2015, 2025)

# ---- CLASS NAMES (confirmed from LULC1995.tif + your map) ----
class_names <- c("0" = "Water",
                 "1" = "Developed",
                 "2" = "Barren",
                 "3" = "Forest",
                 "4" = "Herbaceous",
                 "5" = "Planted_Cultivated")

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ---- 0. read rasters + build watershed mask ----
rasts <- lapply(map_years, function(y) rast(file.path(lulc_dir, paste0("LULC", y, ".tif"))))

# land in any year = watershed; zeros connected to the raster edge = outside
land_any <- rasts[[1]] > 0
for (i in 2:length(rasts)) land_any <- land_any | (rasts[[i]] > 0)

zero <- ifel(land_any, NA, 1)
p    <- patches(zero, directions = 4)
pm   <- as.matrix(p, wide = TRUE)
edge_ids <- unique(c(pm[1, ], pm[nrow(pm), ], pm[, 1], pm[, ncol(pm)]))
edge_ids <- edge_ids[!is.na(edge_ids)]
outside  <- p %in% edge_ids
inside   <- as.logical(values(!outside, mat = FALSE))   # TRUE = inside watershed (land + lake)

# ---- 1. class fractions from each raster (inside watershed only) ----
codes <- as.numeric(names(class_names))
lulc <- data.frame(Year = map_years)
for (cl in codes) lulc[[class_names[[as.character(cl)]]]] <- NA_real_

for (i in seq_along(map_years)) {
  v  <- values(rasts[[i]], mat = FALSE)[inside]
  tb <- table(factor(v, levels = codes))
  fr <- as.numeric(tb) / sum(tb)
  lulc[i, class_names] <- fr
  if (any(!(unique(v) %in% codes)))
    warning("Year ", map_years[i], ": unexpected codes found: ",
            paste(setdiff(unique(v), codes), collapse = ", "))
}
write.csv(lulc, file.path(out_dir, "LULC_fractions_maps.csv"), row.names = FALSE)
print(round(lulc, 4))

# ---- 2. interpolate to every month 1995-01 to 2025-12 ----
cls <- setdiff(names(lulc), "Year")
mon <- expand.grid(Month_No = 1:12, Year = 1995:2025)
mon <- mon[order(mon$Year, mon$Month_No), ]
dec_year <- mon$Year + (mon$Month_No - 1) / 12

res <- sapply(cls, function(cl) approx(lulc$Year, lulc[[cl]], xout = dec_year, rule = 2)$y)
res <- as.data.frame(res)
res <- res / rowSums(res)      # each row sums to 1

monthly <- data.frame(Year = mon$Year, Month_No = mon$Month_No, round(res, 4))
write.csv(monthly, file.path(out_dir, "LULC_fractions_monthly.csv"), row.names = FALSE)

print(head(monthly))
message("Saved: LULC_fractions_maps.csv and LULC_fractions_monthly.csv")









#NORMALISED DIFFERENCE VEGETATION INDEX-----------------------------------------------

## install.packages("terra")   # run once if needed
library(terra)

# ---- settings ----
ndvi_dir  <- "D:/Ol-Bollosat_Dynamics_5.2/Data/ndvi"
out_dir   <- "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS"
map_years <- c(1995, 2005, 2015, 2025)

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ---- 1. mean NDVI from each available file ----
tab <- data.frame()
n_layers <- c()
for (y in map_years) {
  f <- file.path(ndvi_dir, paste0("NDVI", y, ".tif"))
  if (!file.exists(f)) stop("Missing file: ", f)
  r <- rast(f)
  n_layers <- c(n_layers, nlyr(r))
  message(y, ": ", nlyr(r), " layer(s)")
  
  avg <- global(r, fun = mean, na.rm = TRUE)[, 1]
  if (max(abs(avg), na.rm = TRUE) > 2) avg <- avg / 10000   # fix scaled NDVI
  
  if (length(avg) == 1) avg <- rep(avg, 12)
  if (length(avg) != 12) stop(y, ": file has ", length(avg), " layers, expected 1 or 12.")
  
  tab <- rbind(tab, data.frame(Year = y, Month_No = 1:12, NDVI_mean = avg))
}
write.csv(transform(tab, NDVI_mean = round(NDVI_mean, 4)),
          file.path(out_dir, "NDVI_mean_maps.csv"), row.names = FALSE)
print(round(tab[tab$Month_No == 1, ], 4))

# ---- 2. interpolate to every month 1995-01 to 2025-12 ----
out <- expand.grid(Month_No = 1:12, Year = 1995:2025)
out <- out[order(out$Year, out$Month_No), ]
out$NDVI_mean <- NA_real_

if (all(n_layers == 12)) {
  # monthly layers: interpolate each calendar month across the 4 years (keeps seasonality)
  for (m in 1:12) {
    sub <- tab[tab$Month_No == m, ]
    idx <- out$Month_No == m
    out$NDVI_mean[idx] <- approx(sub$Year, sub$NDVI_mean, xout = out$Year[idx], rule = 2)$y
  }
} else {
  # one value per year: interpolate on decimal year, same as the land use
  sub <- tab[tab$Month_No == 1, ]
  dec_year <- out$Year + (out$Month_No - 1) / 12
  out$NDVI_mean <- approx(sub$Year, sub$NDVI_mean, xout = dec_year, rule = 2)$y
}

out$NDVI_mean <- round(out$NDVI_mean, 4)
out <- out[, c("Year", "Month_No", "NDVI_mean")]

# ---- save ----
write.csv(out, file.path(out_dir, "NDVI_mean_monthly.csv"), row.names = FALSE)
print(head(out, 12))
message("Saved: NDVI_mean_maps.csv and NDVI_mean_monthly.csv")






#NORMALISED DIFFERENECE WATER INDEX ----------------------------------------------------
# install.packages("terra")   # run once if needed
library(terra)

# ---- settings ----
mndwi_dir <- "D:/Ol-Bollosat_Dynamics_5.2/Data/mndwi"
out_dir   <- "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS"
map_years <- c(1995, 2005, 2015, 2025)

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ---- 1. mean MNDWI from each available file ----
tab <- data.frame()
n_layers <- c()
for (y in map_years) {
  f <- file.path(mndwi_dir, paste0("MNDWI", y, ".tif"))
  if (!file.exists(f)) stop("Missing file: ", f)
  r <- rast(f)
  n_layers <- c(n_layers, nlyr(r))
  message(y, ": ", nlyr(r), " layer(s)")
  
  avg <- global(r, fun = mean, na.rm = TRUE)[, 1]
  if (max(abs(avg), na.rm = TRUE) > 2) avg <- avg / 10000   # fix scaled MNDWI
  
  if (length(avg) == 1) avg <- rep(avg, 12)
  if (length(avg) != 12) stop(y, ": file has ", length(avg), " layers, expected 1 or 12.")
  
  tab <- rbind(tab, data.frame(Year = y, Month_No = 1:12, MNDWI_mean = avg))
}
write.csv(transform(tab, MNDWI_mean = round(MNDWI_mean, 4)),
          file.path(out_dir, "MNDWI_mean_maps.csv"), row.names = FALSE)
print(round(tab[tab$Month_No == 1, ], 4))

# ---- 2. interpolate to every month 1995-01 to 2025-12 ----
out <- expand.grid(Month_No = 1:12, Year = 1995:2025)
out <- out[order(out$Year, out$Month_No), ]
out$MNDWI_mean <- NA_real_

if (all(n_layers == 12)) {
  # monthly layers: interpolate each calendar month across the 4 years (keeps seasonality)
  for (m in 1:12) {
    sub <- tab[tab$Month_No == m, ]
    idx <- out$Month_No == m
    out$MNDWI_mean[idx] <- approx(sub$Year, sub$MNDWI_mean, xout = out$Year[idx], rule = 2)$y
  }
} else {
  # one value per year: interpolate on decimal year, same as the land use
  sub <- tab[tab$Month_No == 1, ]
  dec_year <- out$Year + (out$Month_No - 1) / 12
  out$MNDWI_mean <- approx(sub$Year, sub$MNDWI_mean, xout = dec_year, rule = 2)$y
}

out$MNDWI_mean <- round(out$MNDWI_mean, 4)
out <- out[, c("Year", "Month_No", "MNDWI_mean")]

# ---- save ----
write.csv(out, file.path(out_dir, "MNDWI_mean_monthly.csv"), row.names = FALSE)
print(head(out, 12))
message("Saved: MNDWI_mean_maps.csv and MNDWI_mean_monthly.csv")







#DEPTH OF LAKE--------------------------------------------------------------------------
# GPR (Gaussian Process Regression): annual max depth -> monthly, 1995-2025
# ---- settings ----
in_file  <- "D:/Ol-Bollosat_Dynamics_5.2/HEC-RAS/Output_HECRAS/annual_Max_DEPTH---.csv"
out_dir  <- "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS"
out_file <- file.path(out_dir, "Depth_max_monthly_GPR.csv")

# FALSE = curve passes through every annual value (pure interpolation)
# TRUE  = allows noise, so the curve is smoother and may not touch every point
smooth <- FALSE

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ---- read annual data ----
d <- read.csv(in_file)
names(d) <- c("year", "depth")
d <- d[order(d$year), ]

t  <- d$year + 0.5                 # annual value placed at mid-year
ym <- mean(d$depth); ys <- sd(d$depth)
z  <- (d$depth - ym) / ys          # standardise

# ---- GPR with RBF kernel ----
rbf <- function(a, b, ell, sf2) sf2 * exp(-0.5 * outer(a, b, "-")^2 / ell^2)

nll <- function(p) {               # negative log marginal likelihood
  ell <- exp(p[1]); sf2 <- exp(p[2])
  sn2 <- if (smooth) exp(p[3]) else 1e-4
  K <- rbf(t, t, ell, sf2) + diag(sn2 + 1e-8, length(t))
  R <- tryCatch(chol(K), error = function(e) NULL)
  if (is.null(R)) return(1e10)
  a <- backsolve(R, forwardsolve(t(R), z))
  0.5 * sum(z * a) + sum(log(diag(R)))
}

lower <- c(log(0.5), log(0.01), if (smooth) log(1e-4))
upper <- c(log(30),  log(10),   if (smooth) log(1))

best <- NULL
for (l0 in c(1, 3, 10)) {          # a few starting points, keep the best fit
  p0  <- c(log(l0), 0, if (smooth) log(0.1))
  fit <- optim(p0, nll, method = "L-BFGS-B", lower = lower, upper = upper)
  if (is.null(best) || fit$value < best$value) best <- fit
}
ell <- exp(best$par[1]); sf2 <- exp(best$par[2])
sn2 <- if (smooth) exp(best$par[3]) else 1e-4
message(sprintf("GPR fitted: lengthscale = %.2f years, signal var = %.2f, noise var = %.4f",
                ell, sf2, sn2))

K     <- rbf(t, t, ell, sf2) + diag(sn2 + 1e-8, length(t))
alpha <- solve(K, z)

# ---- predict every month (mid-month time) ----
out <- expand.grid(Month_No = 1:12, Year = 1995:2025)
out <- out[order(out$Year, out$Month_No), ]
tp  <- out$Year + (out$Month_No - 0.5) / 12
tp  <- pmin(pmax(tp, min(t)), max(t))     # before mid-1995 / after mid-2025: hold edge value
mu  <- as.vector(rbf(tp, t, ell, sf2) %*% alpha)

out$Max_depth_m <- round(mu * ys + ym, 3)
out <- out[, c("Year", "Month_No", "Max_depth_m")]

# ---- save ----
write.csv(out, out_file, row.names = FALSE)
print(head(out, 14))
message("Saved: ", out_file)















#LAKE AREA ---------------------------------------------------------------------------------
# GPR: annual wet/dry flooded area + stage -> monthly, 1995-2025
# ---- settings ----
in_file  <- "D:/Ol-Bollosat_Dynamics_5.2/HEC-RAS/Output_HECRAS/annual_flooded_area_wet_dry--.csv"
out_dir  <- "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS"
out_file <- file.path(out_dir, "Flooded_area_stage_monthly_GPR.csv")

# months that count as WET season (EDIT to match how you defined wet/dry)
wet_months <- c(3, 4, 5, 10, 11, 12)

# FALSE = curve passes through every annual value; TRUE = smoother, allows noise
smooth <- FALSE

dir.create(out_dir, recursive = TRUE, showWarnings = FALSE)

# ---- GPR function (RBF kernel, base R only) ----
rbf <- function(a, b, ell, sf2) sf2 * exp(-0.5 * outer(a, b, "-")^2 / ell^2)

gpr_predict <- function(t, y, tp, smooth) {
  ym <- mean(y); ys <- sd(y); z <- (y - ym) / ys
  
  nll <- function(p) {             # negative log marginal likelihood
    ell <- exp(p[1]); sf2 <- exp(p[2])
    sn2 <- if (smooth) exp(p[3]) else 1e-4
    K <- rbf(t, t, ell, sf2) + diag(sn2 + 1e-8, length(t))
    R <- tryCatch(chol(K), error = function(e) NULL)
    if (is.null(R)) return(1e10)
    a <- backsolve(R, forwardsolve(t(R), z))
    0.5 * sum(z * a) + sum(log(diag(R)))
  }
  lower <- c(log(0.5), log(0.01), if (smooth) log(1e-4))
  upper <- c(log(30),  log(10),   if (smooth) log(1))
  
  best <- NULL
  for (l0 in c(1, 3, 10)) {
    p0  <- c(log(l0), 0, if (smooth) log(0.1))
    fit <- optim(p0, nll, method = "L-BFGS-B", lower = lower, upper = upper)
    if (is.null(best) || fit$value < best$value) best <- fit
  }
  ell <- exp(best$par[1]); sf2 <- exp(best$par[2])
  sn2 <- if (smooth) exp(best$par[3]) else 1e-4
  
  K     <- rbf(t, t, ell, sf2) + diag(sn2 + 1e-8, length(t))
  alpha <- solve(K, z)
  mu    <- as.vector(rbf(tp, t, ell, sf2) %*% alpha) * ys + ym
  mu    <- pmin(pmax(mu, min(y)), max(y))     # never go outside the observed range
  list(pred = mu, ell = ell)
}

# ---- read annual data ----
d <- read.csv(in_file)
names(d) <- c("year", "stage", "area", "period")
d$period <- trimws(d$period)

# ---- monthly grid ----
out <- expand.grid(Month_No = 1:12, Year = 1995:2025)
out <- out[order(out$Year, out$Month_No), ]
tp_raw <- out$Year + (out$Month_No - 0.5) / 12           # mid-month time

# ---- fit each season / variable ----
for (per in c("Wet season", "Dry season")) {
  s <- d[d$period == per, ]
  s <- s[order(s$year), ]
  t <- s$year + 0.5                                      # annual value at mid-year
  tp <- pmin(pmax(tp_raw, min(t)), max(t))               # edges hold first/last value
  tag <- if (per == "Wet season") "Wet" else "Dry"
  
  g1 <- gpr_predict(t, s$stage, tp, smooth)
  g2 <- gpr_predict(t, s$area,  tp, smooth)
  out[[paste0(tag, "_stage")]] <- g1$pred
  out[[paste0(tag, "_area")]]  <- g2$pred
  message(sprintf("%s: lengthscale stage = %.2f y, area = %.2f y", per, g1$ell, g2$ell))
}

# ---- pick the curve that matches each month's season ----
is_wet <- out$Month_No %in% wet_months
final <- data.frame(
  Year             = out$Year,
  Month_No         = out$Month_No,
  Flooded_area_km2 = round(ifelse(is_wet, out$Wet_area, out$Dry_area), 3)
)

# ---- save ----
write.csv(final, out_file, row.names = FALSE)
print(head(final, 14))
message("Saved: ", out_file)





#COMBINING ALL IN ONE CSV ------------------------------------------------------------------------------------
# COMBINE ALL MONTHLY VARIABLES -> ANFIS_Variables.csv
dir <- "D:/Ol-Bollosat_Dynamics_5.2/Data/ANFIS"

# file names (without extension), in the column order you want
files <- c("Precipitation_monthly",
           "Temperature_monthly",
           "PET_monthly",
           "PCI_monthly",
           "NDVI_mean_monthly",
           "MNDWI_mean_monthly",
           "LULC_fractions_monthly",
           "Discharge_monthly",
           "Flooded_area_monthly",
           "Depth_max_monthly")

read_one <- function(nm) {
  f_csv <- file.path(dir, paste0(nm, ".csv"))
  f_xls <- file.path(dir, paste0(nm, ".xlsx"))
  if (file.exists(f_csv)) {
    d <- read.csv(f_csv, check.names = FALSE)
  } else if (file.exists(f_xls)) {
    if (!requireNamespace("readxl", quietly = TRUE))
      stop(nm, " is .xlsx: run install.packages('readxl') first")
    d <- as.data.frame(readxl::read_excel(f_xls, sheet = 1))
    d <- d[, !grepl("^(\\.\\.\\.|Notes)", names(d)), drop = FALSE]   # drop note columns
    d <- d[!is.na(d$Year), ]
  } else {
    stop("File not found: ", nm, " (.csv or .xlsx) in ", dir)
  }
  if (!all(c("Year", "Month_No") %in% names(d)))
    stop(nm, " must have columns Year and Month_No. Found: ", paste(names(d), collapse = ", "))
  message(sprintf("%-26s %d rows, columns: %s", nm, nrow(d),
                  paste(setdiff(names(d), c("Year", "Month_No")), collapse = ", ")))
  d
}

dfs <- lapply(files, read_one)

# ---- merge on Year + Month_No ----
all <- Reduce(function(a, b) merge(a, b, by = c("Year", "Month_No"), all = TRUE), dfs)
all <- all[order(all$Year, all$Month_No), ]

# ---- checks ----
message("Rows: ", nrow(all), " (expected 372)   Columns: ", ncol(all))
na_count <- colSums(is.na(all))
if (any(na_count > 0)) {
  message("Columns with missing values:")
  print(na_count[na_count > 0])
} else {
  message("No missing values.")
}

# ---- save ----
out_file <- file.path(dir, "ANFIS_Variables.csv")
write.csv(all, out_file, row.names = FALSE)
print(head(all))
message("Saved: ", out_file)