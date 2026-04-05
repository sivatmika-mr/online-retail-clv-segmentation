install.packages("devtools")
install.packages("CLVTools")
library(ggplot2)

library(CLVTools)

# --- Prepare data ---
head(df_clean$InvoiceDate)
min(df_clean$InvoiceDate)
max(df_clean$InvoiceDate)
class(df_clean$InvoiceDate)
df_clean$InvoiceDate <- as.Date(df_clean$InvoiceDate)
df_clean %>%
  group_by(CustomerID) %>%
  summarise(first_date = min(InvoiceDate)) %>%
  arrange(desc(first_date)) %>%
  head(10)
# Keep only customers whose first purchase was before Oct 2011
early_customers <- df_clean %>%
  group_by(CustomerID) %>%
  summarise(first_date = min(InvoiceDate)) %>%
  filter(first_date < as.Date("2011-10-01")) %>%
  pull(CustomerID)

df_clv <- df_clean %>% filter(CustomerID %in% early_customers)
# Check the earliest and latest first purchase in df_clv
df_clv %>%
  group_by(CustomerID) %>%
  summarise(first_date = min(InvoiceDate)) %>%
  summarise(
    earliest = min(first_date),
    latest   = max(first_date)
  )

# Now create CLV data object
clv_data <- clvdata(
  data.transactions = df_clv,
  date.format       = "ymd",
  time.unit         = "week",
  estimation.split  = "2011-10-01",
  name.id           = "CustomerID",
  name.date         = "InvoiceDate",
  name.price        = "Revenue"
)
#- Prepare transaction log ---
  
model_bgnbd <- bgnbd(clv_data)
summary(model_bgnbd)

# --- Fit Gamma-Gamma model ---
model_gg <- gg(clv_data)
summary(model_gg)

# --- Predict CLV ---

clv_predictions <- predict(model_bgnbd, prediction.end = 10)
print(clv_predictions)

# --- Top 10 customers by predicted spend ---
top_clv <- clv_predictions %>%
  arrange(desc(predicted.period.spending)) %>%
  head(10) %>%
  dplyr::select(Id, predicted.mean.spending, predicted.period.spending, PAlive)

print(top_clv)

# --- Distribution plot ---
ggplot(clv_predictions, aes(x = predicted.period.spending)) +
  geom_histogram(bins = 50, fill = "#378ADD", colour = "white") +
  xlim(0, quantile(clv_predictions$predicted.period.spending, 0.99)) +
  labs(
    title    = "Predicted 10-week CLV distribution",
    subtitle = "Top 1% excluded for readability",
    x        = "Predicted spend (£)",
    y        = "Number of customers"
  ) +
  theme_minimal()

# --- Join CLV predictions with LCA segments ---
clv_segments <- clv_predictions %>%
  dplyr::rename(CustomerID = Id) %>%
  inner_join(
    rfm_bins %>% dplyr::select(CustomerID, Segment),
    by = "CustomerID"
  )

# --- Average CLV per segment ---
segment_clv <- clv_segments %>%
  group_by(Segment) %>%
  summarise(
    n                  = n(),
    Avg_CLV            = round(mean(predicted.period.spending), 0),
    Avg_PAlive         = round(mean(PAlive), 3),
    Total_CLV          = round(sum(predicted.period.spending), 0)
  ) %>%
  arrange(desc(Avg_CLV))

print(segment_clv)

# --- Visualise ---
ggplot(segment_clv, aes(x = Segment, y = Avg_CLV, fill = Segment)) +
  geom_col(show.legend = FALSE) +
  geom_text(aes(label = paste0("£", Avg_CLV)), vjust = -0.5, size = 3.5) +
  labs(
    title = "Average 10-week CLV by customer segment",
    x     = "Segment",
    y     = "Avg predicted spend (£)"
  ) +
  theme_minimal()