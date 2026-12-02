# 🐱🍪 Cookie Cats: Bayesian A/B Analysis of Player Retention

**Course:** SDS 207 — Bayesian Statistics (Group 05)  
**Group Members:** Danial Shamurat, Nurkeldi Sultanbekov, Aissultan Sultangaziyev, Tomiris Yerzatkhan, Elmira Zhalgaskali  
**Dataset:** Cookie Cats Mobile Games A/B Testing (`Group05_Data.csv`, $N = 90,189$)  

---

## 📌 Project Overview & Research Question

In the mobile puzzle game **Cookie Cats**, players encounter progress gates that require them to either wait a certain amount of time or make an in-app purchase to advance. 

> **Research Question:** *Does moving the first progress gate from level 30 (`gate_30`) to level 40 (`gate_40`) reduce player retention on Day 7?*

Unlike classical frequentist hypothesis testing—which yields only a binary $p$-value—**Bayesian inference** directly quantifies both the magnitude of the retention shift ($\delta = \theta_{30} - \theta_{40}$) and the full posterior probability distribution of its uncertainty, allowing us to evaluate business-relevant practical thresholds.

### 🎯 Key Findings at a Glance
- **Gate 30 Day 7 Retention:** **$19.02\%$** ($95\%$ CrI: $[18.66\%, 19.39\%]$)
- **Gate 40 Day 7 Retention:** **$18.20\%$** ($95\%$ CrI: $[17.85\%, 18.56\%]$)
- **Estimated Lift ($\delta = \theta_{30} - \theta_{40}$):** **$+0.820\text{ percentage points}$** ($95\%$ CrI: $[0.312, 1.328]\text{ pp}$), translating to roughly **8 extra returning players per 1,000**.
- **Statistical & Practical Certainty:**
  - $P(\delta > 0 \mid \text{data}) = \mathbf{99.92\%}$ (probability that Gate 30 outperforms Gate 40)
  - $P(\delta > 0.005 \mid \text{data}) = \mathbf{89.16\%}$ (probability that the improvement exceeds a practical $0.5\text{ pp}$ threshold)
- **Product Recommendation:** **Keep the first progress gate at level 30.**

---

## 📊 Dataset & Experimental Design

The dataset (`Group05_Data.csv`, sourced from [Kaggle](https://www.kaggle.com/datasets/yufengsui/mobile-games-ab-testing)) contains **90,189 player records** with zero missing values and zero duplicate user IDs.

| Variant Group | Total Players ($n_j$) | Day 1 Retained | Day 1 Rate | Day 7 Retained ($y_j$) | Day 7 Rate | Median Game Rounds |
| :--- | :---: | :---: | :---: | :---: | :---: | :---: |
| **`gate_30` (Control)** | 44,700 | 20,034 | $44.82\%$ | 8,502 | **$19.02\%$** | 17 |
| **`gate_40` (Treatment)** | 45,489 | 20,119 | $44.23\%$ | 8,279 | **$18.20\%$** | 16 |
| **Total** | **90,189** | **40,153** | $44.52\%$ | **16,781** | $18.61\%$ | — |

### Variables
- `userid`: Unique player identifier
- `version`: Randomized experiment assignment (`gate_30` vs. `gate_40`)
- `sum_gamerounds`: Total game rounds played during the first 14 days after installation (right-skewed; extreme outlier of $49,854$ rounds retained)
- `retention_1`: Secondary outcome — player returned 1 day after installing ($0/1$)
- `retention_7`: Primary outcome — player returned 7 days after installing ($0/1$)

---

## 🧠 Bayesian Statistical Methodology

### 1. Conjugate Beta-Binomial Model
Each player's return on Day 7 is modeled as an independent Bernoulli trial with group-specific retention probability $\theta_j$:

$$Y_j \mid \theta_j \sim \text{Binomial}(n_j, \theta_j)$$

Using a uniform, non-informative baseline prior $\theta_j \sim \text{Beta}(1, 1)$ (prior strength $\alpha + \beta = 2$), conjugacy yields exact analytical Beta posterior distributions without requiring MCMC:

$$\theta_j \mid \text{data} \sim \text{Beta}(1 + y_j,\; 1 + n_j - y_j)$$

- **Gate 30 Posterior:** $\theta_{30} \mid \text{data} \sim \text{Beta}(8503,\; 36199)$
- **Gate 40 Posterior:** $\theta_{40} \mid \text{data} \sim \text{Beta}(8280,\; 37211)$

Using **200,000 independent direct Monte Carlo draws** (`rbeta` in base R, `seed = 20261119`), we compute the posterior distribution of the retention difference $\delta = \theta_{30} - \theta_{40}$ and equal-tailed $95\%$ credible intervals (CrI).

---

## 📈 Results & Robustness Checks

### 1. Primary & Secondary Posterior Summaries

| Outcome Metric | Posterior Mean Difference ($\delta$) | $95\%$ Credible Interval | $P(\delta > 0 \mid \text{data})$ | $P(\delta > 0.5\text{ pp} \mid \text{data})$ |
| :--- | :---: | :---: | :---: | :---: |
| **Day 7 Retention (Primary)** | **$+0.820\text{ pp}$** | **$[+0.312,\; +1.328]\text{ pp}$** | **$99.92\%$** | **$89.16\%$** |
| **Day 1 Retention (Secondary)** | $+0.590\text{ pp}$ | $[-0.058,\; +1.239]\text{ pp}$ | — | — |

*Note: For Day 1 retention, the $95\%$ credible interval crosses zero, indicating weaker immediate evidence compared to the pronounced Day 7 retention drop.*

### 2. Prior Sensitivity Analysis
To ensure conclusions are not driven by prior choice, we tested three increasingly skeptical priors centered at a $20\%$ retention rate ($\text{mean} = 0.20$) with prior strengths $\alpha + \beta \in \{10, 100, 1000\}$:

| Prior (Both Groups) | Prior Mean | Prior Strength ($\alpha + \beta$) | Posterior Mean Difference ($\delta$) | Conclusion Stability |
| :--- | :---: | :---: | :---: | :---: |
| **`Beta(1, 1)` (Baseline)** | $0.50$ | $2$ | $+0.820\text{ pp}$ | Stable |
| **`Beta(2, 8)`** | $0.20$ | $10$ | $+0.820\text{ pp}$ | Stable |
| **`Beta(20, 80)`** | $0.20$ | $100$ | $+0.818\text{ pp}$ | Stable |
| **`Beta(200, 800)`** | $0.20$ | $1,000$ | $+0.803\text{ pp}$ | Stable |

Because the dataset contains over $90,000$ observations, the empirical likelihood dominates even strong skeptical priors.

### 3. Sample-Size Sensitivity & Posterior Predictive Checks
- **Sample-Size Sensitivity:** Across 100 repeated random subsamples at $n \in \{250,\; 1{,}000,\; 5{,}000,\; 15{,}000\}$ players per group (with $3,000$ posterior draws per replicate), the median $95\%$ CrI width shrinks steadily as sample size grows, demonstrating how large A/B tests tighten posterior precision.
- **Posterior Predictive Check:** Simulating $200,000$ replicated Day 7 retained counts produces $95\%$ predictive intervals of **$[8{,}274,\; 8{,}733]$** for Gate 30 (observed: $8,502$) and **$[8{,}052,\; 8{,}509]$** for Gate 40 (observed: $8,279$). Both observed counts fall squarely at the center of their predictive distributions.

---

## 💻 Repository Structure & How to Run

### Files
```text
├── Group05_Analysis.R      # Complete reproducible analysis script (base R only)
├── Group05_Data.csv        # Cookie Cats A/B-test dataset (90,189 records)
├── README.md               # Project documentation
└── output/                 # Auto-generated directory containing 7 PNGs, 6 CSVs, and summary report
