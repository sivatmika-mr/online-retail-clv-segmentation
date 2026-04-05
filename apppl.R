install.packages(c(
  "readxl", "dplyr", "lubridate", "ggplot2",
  "poLCA", "BTYDplus", "fixest", "tibble"
))
library(readxl)
library(dplyr)
library(lubridate)
library(stats)
df <- read_excel("Online Retail.xlsx")
df_clean <- df %>%
  dplyr::filter(
    !startsWith(InvoiceNo, "C"),
    Quantity > 0,
    UnitPrice > 0,
    !is.na(CustomerID)
  ) %>%
  mutate(
    CustomerID  = as.character(CustomerID),
    InvoiceDate = as.POSIXct(InvoiceDate),
    Revenue     = Quantity * UnitPrice
  )

library(poLCA)
library(ggplot2)

# --- Build RFM features ---
snapshot_date <- max(df_clean$InvoiceDate) + days(1)

rfm <- df_clean %>%
  group_by(CustomerID) %>%
  summarise(
    Recency   = as.numeric(difftime(snapshot_date, max(InvoiceDate), units = "days")),
    Frequency = n_distinct(InvoiceNo),
    Monetary  = sum(Revenue)
  ) %>%
  ungroup()

# --- Bin into quartiles (poLCA needs categorical inputs) ---
rfm_bins <- rfm %>%
  mutate(
    R_bin = ntile(desc(Recency),  4),  # lower recency = better
    F_bin = ntile(Frequency,      4),
    M_bin = ntile(Monetary,       4)
  )

# --- Fit LCA models for k = 2 to 5, pick best BIC ---
set.seed(42)
lca_data <- rfm_bins %>% dplyr::select(R_bin, F_bin, M_bin) %>% as.data.frame()

f <- cbind(R_bin, F_bin, M_bin) ~ 1

bic_scores <- sapply(2:5, function(k) {
  m <- poLCA(f, lca_data, nclass = k, maxiter = 500, verbose = FALSE)
  m$bic
})

best_k <- which.min(bic_scores) + 1
cat("Best number of segments:", best_k, "\n")

# --- Fit final model ---
final_lca <- poLCA(f, lca_data, nclass = best_k, maxiter = 500, verbose = FALSE)

rfm_bins$Segment <- as.factor(final_lca$predclass)

# --- Profile each segment ---
segment_profile <- rfm_bins %>%
  group_by(Segment) %>%
  summarise(
    n          = n(),
    Avg_Recency   = round(mean(Recency),  1),
    Avg_Frequency = round(mean(Frequency), 1),
    Avg_Monetary  = round(mean(Monetary),  0)
  )

print(segment_profile)

# --- Visualise ---
ggplot(rfm_bins, aes(x = Frequency, y = Monetary, colour = Segment)) +
  geom_point(alpha = 0.4, size = 1.5) +
  scale_y_log10() +
  labs(title = "Customer segments (LCA)", x = "Frequency", y = "Monetary (log)") +
  theme_minimal()