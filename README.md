# Customer Segmentation & CLV Analysis - UK Online Retail Store

## Overview

An end-to-end business analytics project analysing 540,000+ transactions from a UK-based
online retailer (Dec 2010 – Dec 2011). The project combines probabilistic customer
segmentation with forward-looking Customer Lifetime Value modelling to identify where
the business should focus its retention and pricing strategy.

**Dataset:** [UCI Online Retail Dataset](https://archive.ics.uci.edu/dataset/352/online+retail)  
**Language:** R  
**Key packages:** `CLVTools`, `poLCA`, `dplyr`, `ggplot2`, `lubridate`

---

## Key Findings

- **26% of customers (Champions) drive 67% of predicted future revenue** — £907k of
  £1.36M total predicted 10-week spend
- The largest customer group (45% of base) is effectively dormant, with average recency
  of 150 days and predicted CLV of just £136
- A retention-first strategy is strongly indicated — protecting the Champions segment
  delivers more value than broad re-acquisition spend

---

## Analysis 1 — Latent Class Analysis (Customer Segmentation)

**File:** `apppl.R`

Traditional RFM analysis bins customers by percentile but assumes the segments are
arbitrary. Latent Class Analysis instead finds the statistically optimal number of
hidden customer profiles from the data itself.

### Method
- Computed Recency, Frequency and Monetary value per customer
- Binned each metric into quartiles (required for categorical LCA input)
- Fitted LCA models for k = 2 to 5 segments, selected best k by BIC
- Optimal k = 3 segments

### Results

| Segment | Customers | Avg Recency | Avg Frequency | Avg Spend |
|---------|-----------|-------------|---------------|-----------|
| 3 — Champions | 1,114 | 25 days | 11 orders | £5,761 |
| 1 — Mid-tier | 1,258 | 63 days | 3 orders | £1,322 |
| 2 — Dormant | 1,966 | 150 days | 1.3 orders | £423 |

---

## Analysis 2 — BG/NBD + Gamma-Gamma CLV Modelling

**File:** `clv.R`

The BG/NBD (Beta Geometric / Negative Binomial Distribution) model is a probabilistic
framework that estimates each customer's future purchase rate and churn probability
from their transaction history. The Gamma-Gamma model then estimates expected spend
per transaction. Together they produce an individual-level 10-week CLV forecast.

### Method
- Filtered to customers with first purchase before Oct 2011 (calibration requirement)
- Calibration period: Dec 2010 – Oct 2011 (43 weeks)
- Holdout period: Oct 2011 – Dec 2011 (10 weeks)
- Fitted BG/NBD model to predict transaction frequency
- Fitted Gamma-Gamma model to predict spend per transaction
- Joined CLV predictions back to LCA segments

### Results

| Segment | Customers | Avg 10-week CLV | Total Predicted Revenue |
|---------|-----------|-----------------|------------------------|
| 3 — Champions | 1,089 | £833 | £907,362 |
| 1 — Mid-tier | 1,101 | £231 | £254,151 |
| 2 — Dormant | 1,426 | £136 | £194,359 |

---

## Business Recommendations

1. **Protect Champions (Segment 3)** — loyalty programme, early product access, or
   dedicated account management. Losing 10% of this segment costs more than fully
   re-engaging all of Segment 2.

2. **Upsell Mid-tier (Segment 1)** — the £600 CLV gap between Segment 1 and Champions
   represents significant upside. Targeted product recommendations or a tiered
   loyalty scheme could move a portion of this group up.

3. **Low-cost re-engagement for Dormant (Segment 2)** — given their low predicted CLV,
   expensive campaigns are not justified. An automated email sequence or a single
   discount voucher is the appropriate investment level.

---

## How to Run

1. Download the dataset from the UCI link above and save as `Online Retail.xlsx`
2. Install dependencies:
```r
install.packages(c("readxl", "dplyr", "lubridate", "ggplot2", "poLCA", "CLVTools", "tibble"))
```
3. Run `apppl.R` first (data cleaning + segmentation)
4. Run `clv.R` second (CLV modelling — depends on objects created in step 3)

---

## Repository Structure
```
├── apppl.R          # Data cleaning and LCA segmentation
├── clv.R            # CLV modelling and segment-level value analysis
└── README.md
```
